--!strict
-- Client-side atmosphere controller for local environmental particles and camera effects.
-- ZoneLightingController is the sole owner of ambient, atmosphere and post-processing values.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local AtmosphereConfig = require(ReplicatedStorage.Config.AtmosphereConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("AtmosphereController")

local AtmosphereController = {}

-- Current state
local currentAreaId: string? = nil
local currentProfile: any = nil
local effectEmitters: { ParticleEmitter } = {}
local machineryConnection: RBXScriptConnection? = nil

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

	table.insert(effectEmitters, emitter)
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
				emitter.Rotation = NumberRange.new(-180, 180)
				emitter.RotSpeed = NumberRange.new(-500, 500)
				emitter.LightEmission = 1
				emitter.LightInfluence = 0
				emitter.Enabled = true
				emitter.ZOffset = 0

				emitter.Parent = descendant
				table.insert(effectEmitters, emitter)
			end
		end
	end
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
	for _, emitter in effectEmitters do
		emitter.Enabled = false
		task.delay(5, function()
			if emitter.Parent then
				emitter:Destroy()
			end
		end)
	end
	effectEmitters = {}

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
	elseif areaId == "F" then -- Archives: dust; fog comes from the zone preset
		spawnDustEmitters(effectsConfig.Dust)
	elseif areaId == "B" then -- Corridors: dust
		spawnDustEmitters(effectsConfig.Dust)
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
		log:info(`Entered area {newAreaId} ({newZoneName}); zone lighting owns the look`)
	else
		log:info("Left zoned area; zone lighting keeps the default look")
	end

	-- Update environmental effects for new area
	updateEnvironmentalEffects(newAreaId)
end

-- Initialize
function AtmosphereController.Init()
	-- Listen for zone changes from server
	Net.waitForServerEvent("ZoneChanged").OnClientEvent:Connect(function(zoneName: string?)
		onZoneChanged(zoneName)
	end)

	-- Also listen for session phase changes to reapply base profile
	Net.waitForServerEvent("PhaseChanged").OnClientEvent:Connect(function(phase: string)
		if phase == "Lobby" or phase == "Loading" or phase == "Intro" then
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
