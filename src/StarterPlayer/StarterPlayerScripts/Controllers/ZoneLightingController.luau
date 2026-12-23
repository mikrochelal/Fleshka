--!strict
-- Blends Lighting, Atmosphere and post effects to the look of the area the local camera is in.
-- Client-only and session-only: every change stays on this client and is never saved.
-- Areas come from TLS_Zone volumes (attribute Area = "A".."H"), see GAME_DESIGN_DOCUMENT.md section 11.
-- Events can push a temporary look with ZoneLightingController.pushOverride("Blackout", seconds).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.ZoneLightingConfig)
local ZoneLighting = require(ReplicatedStorage.Shared.ZoneLighting)

local ZoneLightingController = {}

local ZONE_TAG = "TLS_Zone"

local currentKey: string? = nil -- area letter or override name currently shown
local currentArea: string = Config.Default
local overrideName: string? = nil
local overrideToken = 0
local tier: string = "Medium"

local atmosphere: Atmosphere
local colorCorrection: ColorCorrectionEffect
local bloom: BloomEffect
local depthOfField: DepthOfFieldEffect

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function tween(instance: Instance, props: { [string]: any })
	local info =
		TweenInfo.new(Config.BlendSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(instance, info, props):Play()
end

local function ensureEffects()
	-- Reuse the film grade on this client so the first playable frame has one exposure.
	local existing = Lighting:FindFirstChildOfClass("Atmosphere")
	if existing then
		atmosphere = existing
	else
		local a = Instance.new("Atmosphere")
		a.Name = "TLS_ZoneAtmosphere"
		a.Parent = Lighting
		atmosphere = a
	end
	local camera = Workspace.CurrentCamera
	local cc = Lighting:FindFirstChild("TLS_Grade")
	if not cc or not cc:IsA("ColorCorrectionEffect") then
		local fresh = Instance.new("ColorCorrectionEffect")
		fresh.Name = "TLS_ZoneColor"
		fresh.Parent = camera
		cc = fresh
	end
	colorCorrection = cc :: ColorCorrectionEffect
	colorCorrection.Enabled = true
	local fallback = Lighting:FindFirstChild("TLS_ColorCorrection")
	if fallback and fallback:IsA("ColorCorrectionEffect") then
		fallback.Enabled = false
	end
	local b = Lighting:FindFirstChild("TLS_Bloom")
	if not b or not b:IsA("BloomEffect") then
		local fresh = Instance.new("BloomEffect")
		fresh.Name = "TLS_ZoneBloom"
		fresh.Parent = camera
		b = fresh
	end
	bloom = b :: BloomEffect
	local d = Instance.new("DepthOfFieldEffect")
	d.Name = "TLS_ZoneDepth"
	d.Parent = camera
	depthOfField = d
end

local function detectTier(): string
	local ok, saved = pcall(function(): number
		local level = UserSettings():GetService("UserGameSettings").SavedQualityLevel
		return level.Value
	end)
	local override = Players.LocalPlayer:GetAttribute(Config.QualityAttribute)
	return ZoneLighting.pickTier({
		override = if type(override) == "string" then override else nil,
		touch = UserInputService.TouchEnabled,
		keyboard = UserInputService.KeyboardEnabled,
		savedQuality = if ok then saved else 0,
	})
end

local function apply(key: string, preset: Config.Preset)
	if key == currentKey then
		return
	end
	currentKey = key
	local t = Config.Tiers[tier] or Config.Tiers.Medium
	tween(Lighting, {
		Ambient = rgb(preset.ambient),
		Brightness = preset.brightness,
		ExposureCompensation = preset.exposure,
	})
	tween(atmosphere, {
		Density = math.clamp(preset.fogDensity * t.fogScale, 0, 1),
		Offset = preset.fogOffset,
		Color = rgb(preset.fogColor),
		Decay = rgb(preset.fogDecay),
		Haze = preset.fogHaze,
	})
	tween(colorCorrection, {
		Brightness = preset.ccBrightness,
		Contrast = preset.ccContrast,
		Saturation = preset.ccSaturation,
		TintColor = rgb(preset.ccTint),
	})
	bloom.Enabled = t.bloom
	tween(bloom, {
		Intensity = preset.bloomIntensity,
		Size = preset.bloomSize,
		Threshold = preset.bloomThreshold,
	})
	depthOfField.Enabled = t.depthOfField
	tween(depthOfField, {
		FarIntensity = preset.dofFar,
		FocusDistance = preset.dofFocus,
		InFocusRadius = preset.dofRadius,
		NearIntensity = 0,
	})
end

local function refresh()
	if overrideName then
		local o = Config.Overrides[overrideName]
		if o then
			apply("override:" .. overrideName, o)
			return
		end
	end
	local preset = Config.Presets[currentArea] or Config.Presets[Config.Default]
	apply("area:" .. currentArea, preset)
end

local function sampleZones(position: Vector3): { ZoneLighting.ZoneSample }
	local samples = {}
	for _, inst in CollectionService:GetTagged(ZONE_TAG) do
		-- Ignore tagged copies outside Workspace (map backups in ServerStorage).
		if inst:IsA("BasePart") and inst:IsDescendantOf(Workspace) then
			local area = inst:GetAttribute("LightingArea") or inst:GetAttribute("Area")
			if type(area) == "string" then
				local p = inst.CFrame:PointToObjectSpace(position)
				local s = inst.Size
				table.insert(samples, {
					area = area,
					localPos = { x = p.X, y = p.Y, z = p.Z },
					size = { x = s.X, y = s.Y, z = s.Z },
				})
			end
		end
	end
	return samples
end

-- Shows a temporary look (a name from ZoneLightingConfig.Overrides) for `seconds`,
-- or until clearOverride is called when seconds is nil.
function ZoneLightingController.pushOverride(name: string, seconds: number?)
	if Config.Overrides[name] == nil then
		warn(`[TLS:Lighting] unknown override {name}`)
		return
	end
	overrideName = name
	overrideToken += 1
	local token = overrideToken
	refresh()
	if seconds then
		task.delay(seconds, function()
			if overrideToken == token then
				ZoneLightingController.clearOverride()
			end
		end)
	end
end

function ZoneLightingController.clearOverride()
	overrideName = nil
	refresh()
end

function ZoneLightingController.currentArea(): string
	return currentArea
end

function ZoneLightingController.Init()
	local state = require(ReplicatedStorage.Shared.GameState)
	if ReplicatedStorage:GetAttribute(state.DESCENT_ATTRIBUTE) == true then
		currentArea = "A"
	end
	ensureEffects()
	tier = detectTier()
end

function ZoneLightingController.Start()
	print(`[TLS:Lighting] quality tier {tier}`)
	Players.LocalPlayer:GetAttributeChangedSignal(Config.QualityAttribute):Connect(function()
		tier = detectTier()
		currentKey = nil
		refresh()
	end)
	refresh()
	task.spawn(function()
		while true do
			local camera = Workspace.CurrentCamera
			if camera then
				local area = ZoneLighting.areaAt(sampleZones(camera.CFrame.Position))
				if area and area ~= currentArea then
					currentArea = area
					refresh()
				end
			end
			task.wait(Config.PollSeconds)
		end
	end)
end

return ZoneLightingController
