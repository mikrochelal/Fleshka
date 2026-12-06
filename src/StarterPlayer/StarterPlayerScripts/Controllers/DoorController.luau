--!strict
-- Client-side door visual feedback: status light blinking, smooth state transitions.
-- Listens to TLS_Door model attribute changes and updates visual indicators.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.Logger)

local DOOR_TAG = "TLS_Door"
local LIGHT_NAME_PATTERN = "StatusLight_"

local log = Logger.new("DoorController")

local DoorController = {}

-- Active door models being tracked
local trackedDoors: { [Model]: { lights: { BasePart }, lastState: string } } = {}

-- Blink timing
local BLINK_SPEED = 2.5 -- blinks per second
local BLINK_DUTY_CYCLE = 0.5 -- on/off ratio

-- Updates the visual state of a door's status lights based on attributes
local function updateDoorVisuals(model: Model)
	local lights = trackedDoors[model]
	if not lights then
		return
	end

	-- Read current state from attributes
	local sealed = model:GetAttribute("Sealed") == true
	local locked = model:GetAttribute("Locked") == true
	local powered = model:GetAttribute("Powered") == true
	local requiresPower = model:GetAttribute("RequiresPower") == true
	local open = model:GetAttribute("Open") == true
	local opening = model:GetAttribute("Opening") == true
	local closing = model:GetAttribute("Closing") == true

	-- Determine light state
	local state = "Closed"
	local blink = false
	local color: Color3

	if sealed then
		state = "Sealed"
		blink = true
		color = Color3.fromRGB(180, 30, 30)
	elseif locked then
		state = "Locked"
		blink = true
		color = Color3.fromRGB(180, 40, 40)
	elseif requiresPower and not powered then
		state = "Unpowered"
		blink = true
		color = Color3.fromRGB(220, 160, 30)
	elseif opening then
		state = "Opening"
		blink = true
		color = Color3.fromRGB(220, 180, 40)
	elseif closing then
		state = "Closing"
		blink = true
		color = Color3.fromRGB(220, 180, 40)
	elseif open then
		state = "Open"
		color = Color3.fromRGB(70, 170, 120)
	else
		state = "Closed"
		color = Color3.fromRGB(170, 50, 40)
	end

	-- Update each light
	for _, light in lights.lights do
		light.Color = color
		local pointLight = light:FindFirstChild("PointLight")
		if pointLight then
			pointLight.Color = color
			pointLight.Enabled = true
		end
		light:SetAttribute("Blink", blink)
		light:SetAttribute("BlinkColor", color)
		light:SetAttribute("BlinkState", state)
	end

	lights.lastState = state
end

-- Handles blinking animation for lights that need it
local function updateBlinking(deltaTime: number)
	for model, data in trackedDoors do
		if not model:IsDescendantOf(workspace) then
			continue
		end
		for _, light in data.lights do
			local blink = light:GetAttribute("Blink")
			if blink then
				local pointLight = light:FindFirstChild("PointLight")
				if pointLight then
					-- Sine wave pulsing
					local t = tick() * BLINK_SPEED * math.pi * 2
					local intensity = (math.sin(t) * 0.5 + 0.5) * BLINK_DUTY_CYCLE
						+ (1 - BLINK_DUTY_CYCLE)
					pointLight.Brightness = intensity * 2
					light.Transparency = 1 - intensity * 0.5
				end
			else
				-- Solid light
				local pointLight = light:FindFirstChild("PointLight")
				if pointLight then
					pointLight.Brightness = 1
					light.Transparency = 0
				end
			end
		end
	end
end

-- Starts tracking a door model
local function trackDoor(model: Model)
	if trackedDoors[model] then
		return
	end

	-- Find status lights
	local lights: { BasePart } = {}
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") and child.Name:find(LIGHT_NAME_PATTERN) then
			table.insert(lights, child)
			-- Ensure point light exists
			if not child:FindFirstChild("PointLight") then
				local pl = Instance.new("PointLight")
				pl.Name = "PointLight"
				pl.Range = 4
				pl.Brightness = 1
				pl.Shadows = false
				pl.Parent = child
			end
		end
	end

	if #lights == 0 then
		return
	end

	trackedDoors[model] = {
		lights = lights,
		lastState = "Closed",
	}

	-- Initial update
	updateDoorVisuals(model)

	-- Watch for attribute changes
	for _, attr in { "Locked", "Powered", "Sealed", "Open", "Opening", "Closing" } do
		model:GetAttributeChangedSignal(attr):Connect(function()
			updateDoorVisuals(model)
		end)
	end

	log:debug(`Tracking door {model.Name} with {#lights} status lights`)
end

-- Stops tracking a door model
local function untrackDoor(model: Model)
	trackedDoors[model] = nil
end

function DoorController.Start(_self: any)
	-- Track existing doors
	for _, model in CollectionService:GetTagged(DOOR_TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			trackDoor(model)
		end
	end

	-- Watch for new doors
	CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(function(model)
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			trackDoor(model)
		end
	end)

	CollectionService:GetInstanceRemovedSignal(DOOR_TAG):Connect(function(model)
		untrackDoor(model)
	end)

	-- Blinking update loop
	RunService.Heartbeat:Connect(updateBlinking)

	log:info("DoorController started")
end

return DoorController
