--!strict
-- Client-side atmosphere controller: applies per-area lighting profiles with smooth
-- transitions when the player moves between zones. Also manages environmental effects
-- (dust, sparks, fog, flicker, machinery, steam) as particle emitters and post-processing.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local AtmosphereConfig = require(ReplicatedStorage.Config.AtmosphereConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)

local COLOR_CORRECTION_NAME = "TLS_ColorCorrection"
local BLOOM_NAME = "TLS_Bloom"
local ATMOSPHERE_NAME = "TLS_Atmosphere"

local log = Logger.new("AtmosphereController")

local AtmosphereController = {}

-- Current state
local currentAreaId: string? = nil
local currentProfile: any = nil
local transitionTween: Tween? = nil
local effectEmitters: { [string]: { ParticleEmitter } } = {}
local flickerGeneration = 0
local flickerTween: Tween? = nil
local machineryConnection: RBXScriptConnection? = nil

-- Lighting instances (created once, updated per area)
local atmosphereInstance: Atmosphere?
local colorCorrectionInstance: ColorCorrectionEffect?
local bloomInstance: BloomEffect?

-- Initialize lighting instances
local function initLightingInstances()
	-- Atmosphere
	atmosphereInstance = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphereInstance then
		atmosphereInstance = Instance.new("Atmosphere")
		atmosphereInstance.Name = ATMOSPHERE_NAME
		atmosphereInstance.Parent = Lighting
	end

	-- ColorCorrection
	colorCorrectionInstance =
		Lighting:FindFirstChild(COLOR_CORRECTION_NAME) :: ColorCorrectionEffect?
	if not colorCorrectionInstance then
		colorCorrectionInstance = Instance.new("ColorCorrectionEffect")
		colorCorrectionInstance.Name = COLOR_CORRECTION_NAME
		colorCorrectionInstance.Parent = Lighting
	end

	-- Bloom
	bloomInstance = Lighting:FindFirstChild(BLOOM_NAME) :: BloomEffect?
	if not bloomInstance then
		bloomInstance = Instance.new("BloomEffect")
		bloomInstance.Name = BLOOM_NAME
		bloomInstance.Parent = Lighting
	end
end

-- Apply a profile with optional tween
local function applyProfile(profile: any, tweenTime: number?)
	if not profile then
		return
	end

	local props = profile.properties
	local atmo = profile.atmosphere
	local cc = profile.colorCorrection
	local bloom = profile.bloom

	-- Cancel any ongoing transition
	if transitionTween then
		transitionTween:Cancel()
		transitionTween = nil
	end

	local duration = tweenTime or AtmosphereConfig.TransitionTime

	-- Tween Lighting properties
	if props then
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		transitionTween = TweenService:Create(Lighting, tweenInfo, props)
		transitionTween:Play()
	end

	-- Tween Atmosphere
	if atmo and atmosphereInstance then
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local atmoTween = TweenService:Create(atmosphereInstance, tweenInfo, atmo)
		atmoTween:Play()
	end

	-- Tween ColorCorrection
	if cc and colorCorrectionInstance then
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local ccTween = TweenService:Create(colorCorrectionInstance, tweenInfo, cc)
		ccTween:Play()
	end

	-- Tween Bloom
	if bloom and bloomInstance then
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local bloomTween = TweenService:Create(bloomInstance, tweenInfo, bloom)
		bloomTween:Play()
	end

	log:info(`Applied area profile (tween={duration}s)`)
end

-- Get area ID from zone name (e.g., "A_Elevator" -> "A")
local function getAreaIdFromZone(zoneName: string): string?
	local prefix = zoneName:sub(1, 1)
	if AtmosphereConfig.AreaProfiles[prefix] then
		return prefix
	end
	return nil
end

-- Dust particle emitters (attached to player camera for local effect)
local function spawnDustEmitters(config: any)
	if not config.Enabled then
		return
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	-- Create dust emitter on camera
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "TLS_Dust"
	emitter.Rate = config.Rate
	emitter.Lifetime = NumberRange.new(config.Lifetime * 0.8, config.Lifetime * 1.2)
	emitter.Size = config.Size
	emitter.Color = config.Color
	emitter.Transparency = config.Transparency
	emitter.Speed = NumberRange.new(config.Speed * 0.5, config.Speed * 1.5)
	emitter.SpreadAngle = config.SpreadAngle
	emitter.Drag = 0.1
	emitter.VelocitySpread = 180
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = NumberRange.new(-30, 30)
	emitter.LightEmission = 0
	emitter.LightInfluence = 0
	emitter.Enabled = true
	emitter.ZOffset = -2

	-- Attach to camera
	local attachment = Instance.new("Attachment")
	attachment.Name = "TLS_DustAttachment"
	attachment.Parent = camera
	emitter.Parent = attachment

	table.insert(effectEmitters, { emitter })
end

-- Spark emitters (placed at generator/transformer locations)
local function spawnSparkEmitters(config: any)
	if not config.Enabled then
		return
	end

	-- Find generator/transformer parts in Workspace
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("BasePart") then
			local name = descendant.Name:lower()
			if
				name:find("generator")
				or name:find("transformer")
				or name:find("breaker")
				or name:find("electrical")
			then
				local emitter = Instance.new("ParticleEmitter")
				emitter.Name = "TLS_Sparks"
				emitter.Rate = config.Rate
				emitter.Lifetime = NumberRange.new(config.Lifetime * 0.5, config.Lifetime * 1.5)
				emitter.Size = config.Size
				emitter.Color = config.Color
				emitter.Transparency = config.Transparency
				emitter.Speed = NumberRange.new(config.Speed * 0.5, config.Speed * 2)
				emitter.SpreadAngle = config.SpreadAngle
				emitter.Acceleration = config.Acceleration
				emitter.Drag = 0
				emitter.VelocitySpread = 180
				emitter.Rotation = NumberRange.new(-180, 180)
				emitter.RotSpeed = NumberRange.new(-500, 500)
				emitter.LightEmission = 1
				emitter.LightInfluence = 0
				emitter.Enabled = true
				emitter.ZOffset = 0

				emitter.Parent = descendant
				table.insert(effectEmitters["sparks"] or {}, emitter)
			end
		end
	end

	if not effectEmitters["sparks"] then
		effectEmitters["sparks"] = {}
	end
end

-- Fog effect (modifies Atmosphere)
local function applyFogEffect(config: any)
	if not config.Enabled or not atmosphereInstance then
		return
	end

	-- Enhance the existing atmosphere with fog settings
	local tweenInfo = TweenInfo.new(
		AtmosphereConfig.TransitionTime,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out
	)
	local fogTween = TweenService:Create(atmosphereInstance, tweenInfo, {
		Density = math.max(atmosphereInstance.Density, config.Density),
		Color = config.Color,
		Decay = config.Color,
		Haze = math.max(atmosphereInstance.Haze, config.End / 50),
	})
	fogTween:Play()
end

-- Light flicker effect
local function cancelFlickerEffect()
	flickerGeneration += 1
	if flickerTween then
		flickerTween:Cancel()
		flickerTween = nil
	end
end

local function startFlickerEffect(config: any)
	if not config.Enabled then
		return
	end

	local generation = flickerGeneration
	task.spawn(function()
		while generation == flickerGeneration and currentProfile do
			task.wait(math.random(config.MinInterval, config.MaxInterval))
			if generation ~= flickerGeneration or not currentProfile then
				break
			end

			local originalAmbient = Lighting.Ambient
			local flickerColor = Color3.new(
				originalAmbient.R * config.IntensityMultiplier,
				originalAmbient.G * config.IntensityMultiplier,
				originalAmbient.B * config.IntensityMultiplier
			)
			local tweenInfo =
				TweenInfo.new(config.Duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

			local downTween = TweenService:Create(Lighting, tweenInfo, { Ambient = flickerColor })
			flickerTween = downTween
			downTween:Play()
			local downResult = downTween.Completed:Wait()
			if flickerTween == downTween then
				flickerTween = nil
			end
			if generation ~= flickerGeneration or downResult ~= Enum.PlaybackState.Completed then
				break
			end

			local upTween = TweenService:Create(Lighting, tweenInfo, { Ambient = originalAmbient })
			flickerTween = upTween
			upTween:Play()
			local upResult = upTween.Completed:Wait()
			if flickerTween == upTween then
				flickerTween = nil
			end
			if generation ~= flickerGeneration or upResult ~= Enum.PlaybackState.Completed then
				break
			end
		end
	end)
end

-- Machinery vibration/subtle screen shake
local function startMachineryEffect(config: any)
	if not config.Enabled then
		return
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	machineryConnection = RunService.RenderStepped:Connect(function()
		if not currentProfile or currentAreaId ~= "G" then
			if machineryConnection then
				machineryConnection:Disconnect()
				machineryConnection = nil
			end
			return
		end

		-- Subtle camera shake
		local intensity = config.VibrationIntensity
		local shake =
			Vector3.new((math.random() - 0.5) * intensity, (math.random() - 0.5) * intensity, 0)
		camera.CFrame = camera.CFrame * CFrame.new(shake)
	end)
end

-- Environmental effects management
local function updateEnvironmentalEffects(areaId: string?)
	-- Clean up old emitters
	for _, emitters in effectEmitters do
		for _, emitter in emitters do
			emitter.Enabled = false
			task.delay(5, function()
				if emitter and emitter.Parent then
					emitter:Destroy()
				end
			end)
		end
	end
	effectEmitters = {}

	-- Clean up flicker connections
	cancelFlickerEffect()

	-- Clean up machinery
	if machineryConnection then
		machineryConnection:Disconnect()
		machineryConnection = nil
	end

	if not areaId then
		return
	end

	local effectsConfig = AtmosphereConfig.Effects
	if not effectsConfig then
		return
	end

	-- Area-specific effects
	if areaId == "G" then -- Power: sparks, machinery, steam (handled separately for G_PipeTunnel)
		spawnSparkEmitters(effectsConfig.Sparks)
		startMachineryEffect(effectsConfig.Machinery)
	elseif areaId == "H" then -- Containment: fog, heavy atmosphere
		applyFogEffect(effectsConfig.Fog)
	elseif areaId == "F" then -- Archives: dust, fog
		spawnDustEmitters(effectsConfig.Dust)
		applyFogEffect(effectsConfig.Fog)
	elseif areaId == "B" then -- Corridors: dust, flicker
		spawnDustEmitters(effectsConfig.Dust)
		startFlickerEffect(effectsConfig.Flicker)
	elseif areaId == "E" then -- Medical: flicker (emergency lights)
		startFlickerEffect(effectsConfig.Flicker)
	end
end

-- Handle zone change from WorldService (server -> client via Net)
local function onZoneChanged(newZoneName: string?)
	local newAreaId = newZoneName and getAreaIdFromZone(newZoneName)
	if newAreaId == currentAreaId then
		return -- Same area, no transition needed
	end

	currentAreaId = newAreaId
	local profile = newAreaId and AtmosphereConfig.AreaProfiles[newAreaId]
	currentProfile = profile

	if profile then
		applyProfile(profile)
		log:info(`Entered area {newAreaId} ({newZoneName})`)
	else
		-- Fallback to base profile
		applyProfile({
			properties = AtmosphereConfig.Properties,
			atmosphere = AtmosphereConfig.Atmosphere.Properties,
			colorCorrection = AtmosphereConfig.ColorCorrection.Properties,
			bloom = { Enabled = true, Intensity = 0.1, Size = 24, Threshold = 0.95 },
		})
		log:info(`Left zoned area, using base profile`)
	end

	-- Update environmental effects for new area
	updateEnvironmentalEffects(newAreaId)
end

-- Initialize
function AtmosphereController.Init()
	initLightingInstances()

	-- Listen for zone changes from server
	Net.waitForServerEvent("ZoneChanged").OnClientEvent:Connect(function(zoneName: string?)
		onZoneChanged(zoneName)
	end)

	-- Also listen for session phase changes to reapply base profile
	Net.waitForServerEvent("PhaseChanged").OnClientEvent:Connect(function(phase: string)
		if phase == "Lobby" or phase == "Loading" or phase == "Intro" then
			-- Reset to base profile in non-play phases
			applyProfile({
				properties = AtmosphereConfig.Properties,
				atmosphere = AtmosphereConfig.Atmosphere.Properties,
				colorCorrection = AtmosphereConfig.ColorCorrection.Properties,
				bloom = { Enabled = true, Intensity = 0.1, Size = 24, Threshold = 0.95 },
			})
			currentAreaId = nil
			currentProfile = nil
			updateEnvironmentalEffects(nil)
		end
	end)

	log:info("AtmosphereController initialized")
end

function AtmosphereController.Start(_self: any)
	-- Request initial zone from server
	local remote = Net.waitForClientEvent("RequestZone")
	remote:FireServer()
end

return AtmosphereController
