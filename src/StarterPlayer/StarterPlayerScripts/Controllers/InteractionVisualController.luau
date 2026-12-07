--!strict
-- Client-side visual feedback for interactive objects.
-- Handles animations: fan spinning, keypad button presses, lever movement, screen transitions, etc.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)

local INTERACTABLE_TAG = "TLS_Interactable"

local log = Logger.new("InteractionVisuals")

local InteractionVisualController = {}

-- Tracked objects with their visual components
type TrackedObject = {
	model: Instance,
	kind: string,
	connections: { RBXScriptConnection },
	-- Visual components
	screen: BasePart?,
	fanBlade: BasePart?,
	lever: BasePart?,
	needle: BasePart?,
	keypadButtons: { BasePart },
	signalBars: { BasePart },
	industrialLights: { BasePart },
	statusDisplay: BasePart?,
}

local tracked: { [Instance]: TrackedObject } = {}

-- Initialize visual components for a specific kind
local function initVisuals(model: Instance, kind: string): TrackedObject
	local data: TrackedObject = {
		model = model,
		kind = kind,
		connections = {},
		keypadButtons = {},
		signalBars = {},
		industrialLights = {},
	}

	-- Find visual components
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			if child.Name == "Screen" then
				data.screen = child
			elseif child.Name == "FanBlade" then
				data.fanBlade = child
				child:SetAttribute("ClientFanSpinning", false)
			elseif child.Name == "Lever" then
				data.lever = child
			elseif child.Name == "Needle" then
				data.needle = child
			elseif child.Name:find("KeyBtn") then
				table.insert(data.keypadButtons, child)
			elseif child.Name:find("SignalBar") then
				table.insert(data.signalBars, child)
			elseif child:GetAttribute("IndustrialLight") then
				table.insert(data.industrialLights, child)
			elseif child.Name == "StatusDisplay" then
				data.statusDisplay = child
			end
		end
	end

	return data
end

-- Fan spinning animation
local function updateFan(data: TrackedObject, dt: number)
	if not data.fanBlade then
		return
	end

	local spinning = data.fanBlade:GetAttribute("ClientFanSpinning")
	local targetSpinning = data.model:GetAttribute("FanState") == "Running"

	if spinning ~= targetSpinning then
		data.fanBlade:SetAttribute("ClientFanSpinning", targetSpinning)
	end

	if targetSpinning then
		-- Spin the fan blade
		local speed = 12 -- radians per second
		local currentCFrame = data.fanBlade.CFrame
		data.fanBlade.CFrame = currentCFrame * CFrame.Angles(0, speed * dt, 0)
	end
end

-- Keypad button press feedback
local function updateKeypad(data: TrackedObject)
	if #data.keypadButtons == 0 then
		return
	end

	local state = data.model:GetAttribute("KeypadState")
	local targetColor = state == "Unlocked" and Color3.fromRGB(70, 170, 120)
		or Color3.fromRGB(170, 50, 40)

	for _, btn in data.keypadButtons do
		local tween = TweenService:Create(
			btn,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad),
			{ Color = targetColor }
		)
		tween:Play()
	end
end

-- Industrial status lights
local function updateIndustrial(data: TrackedObject)
	if #data.industrialLights == 0 then
		return
	end

	local state = data.model:GetAttribute("IndustrialState")

	for _, light in data.industrialLights do
		local pl = light:FindFirstChild("PointLight")
		if not pl then
			continue
		end

		if state == "Online" then
			local tween = TweenService:Create(
				light,
				TweenInfo.new(0.3),
				{ Color = Color3.fromRGB(70, 170, 120) }
			)
			tween:Play()
			if pl then
				local tween2 = TweenService:Create(
					pl,
					TweenInfo.new(0.3),
					{ Color = Color3.fromRGB(70, 170, 120), Brightness = 0.8 }
				)
				tween2:Play()
				pl.Enabled = true
			end
		elseif state == "Warning" then
			-- Blinking amber
			light:SetAttribute("Blink", true)
			light:SetAttribute("BlinkColor", Color3.fromRGB(220, 160, 30))
		else
			local tween = TweenService:Create(
				light,
				TweenInfo.new(0.3),
				{ Color = Color3.fromRGB(170, 50, 40) }
			)
			tween:Play()
			if pl then
				pl.Enabled = false
			end
		end
	end
end

-- Signal strength bars
local function updateSignal(data: TrackedObject)
	if #data.signalBars == 0 then
		return
	end

	local strength = data.model:GetAttribute("SignalStrength")
	if type(strength) ~= "number" then
		return
	end

	for _, bar in data.signalBars do
		local level = bar:GetAttribute("BarLevel")
		if level <= strength then
			local tween = TweenService:Create(
				bar,
				TweenInfo.new(0.3),
				{ Transparency = 0.1, Color = Color3.fromRGB(70, 170, 120) }
			)
			tween:Play()
		else
			local tween = TweenService:Create(
				bar,
				TweenInfo.new(0.3),
				{ Transparency = 0.7, Color = Color3.fromRGB(220, 160, 30) }
			)
			tween:Play()
		end
	end
end

-- Screen/terminal transitions
local function updateScreen(data: TrackedObject)
	if not data.screen then
		return
	end

	local state = data.model:GetAttribute("ScreenState")
	if not state then
		return
	end

	local targetColor = data.model:GetAttribute("VisualColor") or Color3.fromRGB(70, 170, 120)
	local pl = data.screen:FindFirstChild("PointLight")

	local tween = TweenService:Create(
		data.screen,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad),
		{ Color = targetColor }
	)
	tween:Play()
	if pl then
		local tween2 = TweenService:Create(pl, TweenInfo.new(0.5), { Color = targetColor })
		tween2:Play()
	end
end

-- Radio display
local function updateRadio(data: TrackedObject)
	if not data.model:GetAttribute("HasScreen") then
		return
	end

	local state = data.model:GetAttribute("RadioState")
	local display = data.model:FindFirstChild("FrequencyDisplay")
	if not display then
		return
	end

	local pl = display:FindFirstChild("PointLight")
	local targetColor: Color3

	if state == "Calibrated" then
		targetColor = Color3.fromRGB(70, 170, 120)
	elseif state == "Active" then
		targetColor = Color3.fromRGB(52, 180, 200)
	else
		targetColor = Color3.fromRGB(220, 160, 30)
	end

	local tween = TweenService:Create(display, TweenInfo.new(0.5), { Color = targetColor })
	tween:Play()
	if pl then
		local tween2 = TweenService:Create(pl, TweenInfo.new(0.5), { Color = targetColor })
		tween2:Play()
	end
end

-- System status display (cooling, servers)
local function updateSystemDisplay(data: TrackedObject)
	if not data.statusDisplay then
		return
	end

	local state = data.model:GetAttribute("SystemState")
	local targetColor: Color3

	if state == "Active" then
		targetColor = Color3.fromRGB(70, 170, 120)
	elseif state == "Warning" then
		targetColor = Color3.fromRGB(220, 160, 30)
	else
		targetColor = Color3.fromRGB(100, 100, 100)
	end

	local pl = data.statusDisplay:FindFirstChild("PointLight")
	local tween =
		TweenService:Create(data.statusDisplay, TweenInfo.new(0.5), { Color = targetColor })
	tween:Play()
	if pl then
		local tween2 = TweenService:Create(pl, TweenInfo.new(0.5), { Color = targetColor })
		tween2:Play()
	end
end

-- Breaker lever animation (handled server-side, but we sync visual state)
local function updateBreaker(data: TrackedObject)
	if not data.lever then
		return
	end

	local state = data.model:GetAttribute("BreakerState")
	-- Server handles the actual lever animation; client just ensures visual consistency
end

-- Valve/gauge needle
local function updateValve(data: TrackedObject)
	if not data.needle then
		return
	end

	local state = data.model:GetAttribute("ValveState")
	-- Server handles needle animation
end

-- Locker open/close (subtle)
local function updateLocker(data: TrackedObject)
	local state = data.model:GetAttribute("LockerState")
	-- Could add subtle animation here
end

-- Watch for attribute changes on a model
local function watchAttributes(model: Instance, data: TrackedObject)
	local attrs = {
		"VisualState",
		"FanState",
		"KeypadState",
		"IndustrialState",
		"SignalStrength",
		"ScreenState",
		"RadioState",
		"SystemState",
		"BreakerState",
		"ValveState",
		"LockerState",
	}

	for _, attr in attrs do
		local conn = model:GetAttributeChangedSignal(attr):Connect(function()
			-- Trigger visual update based on kind
			if data.kind:find("Fan") or data.kind:find("Ventilation") then
				updateFan(data, 0)
			elseif data.kind == "Keypad" then
				updateKeypad(data)
			elseif
				data.kind:find("Generator")
				or data.kind:find("SwitchGear")
				or data.kind:find("Transformer")
				or data.kind:find("Fuel")
			then
				updateIndustrial(data)
			elseif
				data.kind:find("Antenna")
				or data.kind:find("SignalMeter")
				or data.kind:find("Mast")
			then
				updateSignal(data)
			elseif
				data.kind:find("Terminal")
				or data.kind:find("Console")
				or data.kind:find("Analyzer")
			then
				updateScreen(data)
			elseif data.kind == "Radio" or data.kind == "RadioDesk" then
				updateRadio(data)
			elseif
				data.kind:find("Cooling")
				or data.kind:find("Server")
				or data.kind:find("DataRecovery")
			then
				updateSystemDisplay(data)
			elseif data.kind:find("Breaker") then
				updateBreaker(data)
			elseif data.kind:find("Valve") or data.kind:find("Gauge") then
				updateValve(data)
			elseif
				data.kind:find("Locker")
				or data.kind:find("Cache")
				or data.kind:find("BodyLocker")
			then
				updateLocker(data)
			end
		end)
		table.insert(data.connections, conn)
	end
end

-- Main update loop
local function updateAll(dt: number)
	for _, data in tracked do
		if not data.model:IsDescendantOf(workspace) then
			continue
		end

		-- Continuous animations
		if data.kind:find("Fan") or data.kind:find("Ventilation") then
			updateFan(data, dt)
		end

		-- Blinking lights for industrial warning state
		for _, light in data.industrialLights do
			if light:GetAttribute("Blink") then
				local t = tick() * 4
				local intensity = (math.sin(t) * 0.5 + 0.5)
				light.Transparency = 0.3 + intensity * 0.5
				local pl = light:FindFirstChild("PointLight")
				if pl then
					pl.Brightness = 0.4 + intensity * 0.6
				end
			end
		end
	end
end

-- Start tracking a model or a tagged BasePart anchor.
local function isTrackable(target: Instance): boolean
	return target:IsA("Model") or target:IsA("BasePart")
end

local function track(model: Instance)
	if not isTrackable(model) or tracked[model] then
		return
	end

	local kind = model:GetAttribute("Kind")
	if not kind then
		return
	end

	local data = initVisuals(model, kind)
	tracked[model] = data

	watchAttributes(model, data)

	-- Initial state sync
	if (data.kind:find("Fan") or data.kind:find("Ventilation")) and data.fanBlade then
		data.fanBlade:SetAttribute(
			"ClientFanSpinning",
			data.model:GetAttribute("FanState") == "Running"
		)
	end
end

-- Stop tracking
local function untrack(model: Instance)
	local data = tracked[model]
	if not data then
		return
	end

	for _, conn in data.connections do
		conn:Disconnect()
	end
	tracked[model] = nil
end

function InteractionVisualController.Start(_self: any)
	-- Track existing interactables
	for _, model in CollectionService:GetTagged(INTERACTABLE_TAG) do
		if isTrackable(model) and model:IsDescendantOf(workspace) then
			track(model)
		end
	end

	-- Watch for new/removed
	CollectionService:GetInstanceAddedSignal(INTERACTABLE_TAG):Connect(function(model)
		if isTrackable(model) and model:IsDescendantOf(workspace) then
			track(model)
		end
	end)

	CollectionService:GetInstanceRemovedSignal(INTERACTABLE_TAG):Connect(function(model)
		untrack(model)
	end)

	-- Update loop
	RunService.Heartbeat:Connect(updateAll)

	log:info("InteractionVisualController started")
end

return InteractionVisualController
