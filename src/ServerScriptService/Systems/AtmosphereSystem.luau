--!strict
-- Applies the look from Config/AtmosphereConfig when the game starts: dark base lighting,
-- a thin haze and a restrained colour grade. Runtime only: nothing is saved into the
-- place, and the Lighting the owner set up in Studio comes back when the game stops.
--
-- Per-area profiles are applied when the local player enters a zone (client-side via
-- AtmosphereController). Server only sets the global base profile.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AtmosphereConfig = require(ReplicatedStorage.Config.AtmosphereConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local SessionService = require(script.Parent.Parent.Services.SessionService)

local COLOR_CORRECTION_NAME = "TLS_ColorCorrection"
local BLOOM_NAME = "TLS_Bloom"

local log = Logger.new("Atmosphere")

local AtmosphereSystem = {}

local function setProperties(instance: Instance, properties: { [string]: any })
	local target = instance :: any
	for property, value in properties do
		local ok, err = pcall(function()
			target[property] = value
		end)
		if not ok then
			log:warn(`Could not set {instance.ClassName}.{property}: {err}`)
		end
	end
end

function AtmosphereSystem.Start(_self: any)
	if not AtmosphereConfig.Enabled or SessionService.getDescentState() then
		return
	end
	-- Apply global base properties
	setProperties(Lighting, AtmosphereConfig.Properties)

	-- Global atmosphere (fallback)
	if AtmosphereConfig.Atmosphere.Enabled then
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		if not atmosphere then
			atmosphere = Instance.new("Atmosphere")
			atmosphere.Parent = Lighting
		end
		setProperties(atmosphere :: Instance, AtmosphereConfig.Atmosphere.Properties)
	end

	-- Global color correction (fallback)
	if AtmosphereConfig.ColorCorrection.Enabled then
		local existing = Lighting:FindFirstChild(COLOR_CORRECTION_NAME)
		local grade = if existing and existing:IsA("ColorCorrectionEffect")
			then existing
			else Instance.new("ColorCorrectionEffect")
		grade.Name = COLOR_CORRECTION_NAME
		setProperties(grade, AtmosphereConfig.ColorCorrection.Properties)
		grade.Parent = Lighting
	end

	-- Global bloom (fallback)
	local existingBloom = Lighting:FindFirstChild(BLOOM_NAME)
	local bloom = if existingBloom and existingBloom:IsA("BloomEffect")
		then existingBloom
		else Instance.new("BloomEffect")
	bloom.Name = BLOOM_NAME
	setProperties(bloom, {
		Enabled = true,
		Intensity = 0.1,
		Size = 24,
		Threshold = 0.95,
	})
	bloom.Parent = Lighting

	-- Disable unwanted effects
	for _, child in Lighting:GetChildren() do
		if
			child:IsA("PostEffect")
			and table.find(AtmosphereConfig.DisableEffects, child.ClassName)
		then
			child.Enabled = false
		end
	end

	log:info("Underground base lighting, haze and colour grade applied for this play session")
end

-- Called by AtmosphereController (client) to get area profile for a zone
function AtmosphereSystem.getAreaProfile(areaId: string): any?
	return AtmosphereConfig.AreaProfiles[areaId]
end

-- Called by AtmosphereController to get global effects config
function AtmosphereSystem.getEffectsConfig(): any
	return AtmosphereConfig.Effects
end

return AtmosphereSystem
