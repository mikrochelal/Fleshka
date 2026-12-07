--!strict
-- Enhanced interaction prompt controller: context-aware visual prompts with state-based
-- feedback, hover effects, and accessibility support. Works alongside the server's
-- InteractionSystem ProximityPrompt but provides richer client-side presentation.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local GameState = require(Shared:WaitForChild("GameState"))
local Theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Logger = require(Shared:WaitForChild("Logger"))

local INTERACTABLE_TAG = "TLS_Interactable"
local DOOR_TAG = "TLS_Door"

local log = Logger.new("InteractionPrompt")

local InteractionPromptController = {}

-- Tracked interactable objects with enhanced visual state
type TrackedPrompt = {
	model: Instance,
	anchor: BasePart,
	kind: string,
	id: string,
	connections: { RBXScriptConnection },
	baseOffsetY: number,
	-- UI elements
	billboard: BillboardGui?,
	label: TextLabel?,
	icon: ImageLabel?,
	-- State
	lastActionText: string,
	lastObjectText: string,
	lastEnabled: boolean,
	lastState: string,
	-- Animation
	fadeTween: Tween?,
	pulseTween: Tween?,
}

local tracked: { [Instance]: TrackedPrompt } = {}

-- Kind-specific state configurations
local KIND_STATE_CONFIG = {
	Door = {
		Locked = { text = "Locked", color = Theme.Color.Warning, icon = "rbxassetid://0" },
		Unpowered = {
			text = "Unpowered",
			color = Color3.fromRGB(220, 160, 30),
			icon = "rbxassetid://0",
		},
		Sealed = { text = "Sealed", color = Theme.Color.Warning, icon = "rbxassetid://0" },
		Opening = { text = "Opening...", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Closing = { text = "Closing...", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Open = { text = "Close", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Closed = { text = "Open", color = Theme.Color.Text, icon = "rbxassetid://0" },
	},
	Terminal = {
		Default = { text = "Access Terminal", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Active = { text = "Reading...", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Locked = { text = "Access Denied", color = Theme.Color.Warning, icon = "rbxassetid://0" },
	},
	Radio = {
		Default = { text = "Use Radio", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Calibrating = {
			text = "Calibrating...",
			color = Theme.Color.Accent,
			icon = "rbxassetid://0",
		},
		Active = { text = "Transmitting", color = Theme.Color.Accent, icon = "rbxassetid://0" },
	},
	Breaker = {
		Default = { text = "Toggle Breaker", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Engaged = { text = "Breaker Engaged", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Online = { text = "Power restored", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Tripped = { text = "Breaker Tripped", color = Theme.Color.Warning, icon = "rbxassetid://0" },
	},
	MainLever = {
		Default = { text = "Throw the main lever", color = Theme.Color.Text, icon = "rbxassetid://0" },
		NotReady = { text = "Engage the breakers first", color = Theme.Color.Warning, icon = "rbxassetid://0" },
		Ready = { text = "Pull to restore power", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Restoring = { text = "Restoring power...", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		On = { text = "Power restored", color = Theme.Color.Accent, icon = "rbxassetid://0" },
	},
	Keypad = {
		Default = { text = "Enter Code", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Unlocked = { text = "Access Granted", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Denied = { text = "Access Denied", color = Theme.Color.Warning, icon = "rbxassetid://0" },
	},
	Document = {
		Default = { text = "Read Document", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Reading = { text = "Reading...", color = Theme.Color.Accent, icon = "rbxassetid://0" },
	},
	Battery = {
		Default = { text = "Pick Up Battery", color = Theme.Color.Text, icon = "rbxassetid://0" },
	},
	Valve = {
		Default = { text = "Turn Valve", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Open = { text = "Close Valve", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Closed = { text = "Open Valve", color = Theme.Color.Text, icon = "rbxassetid://0" },
	},
	Locker = {
		Default = { text = "Open Locker", color = Theme.Color.Text, icon = "rbxassetid://0" },
		Open = { text = "Close Locker", color = Theme.Color.Accent, icon = "rbxassetid://0" },
		Closed = { text = "Open Locker", color = Theme.Color.Text, icon = "rbxassetid://0" },
	},
}

local function isTrackable(target: Instance): boolean
	return target:IsA("Model") or target:IsA("BasePart")
end

local function anchorPart(target: Instance): BasePart?
	if target:IsA("BasePart") then
		return target
	end
	if target:IsA("Model") then
		return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- Creates the billboard UI for an interactable.
local function createBillboard(target: Instance, kind: string): TrackedPrompt?
	local primary = anchorPart(target)
	if not primary then
		return nil
	end

	local offsetY = math.max(1.35, math.min(3.2, primary.Size.Y * 0.5 + 0.9))
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TLS_InteractionPrompt"
	billboard.Adornee = primary
	billboard.Size = UDim2.fromOffset(280, 70)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 15
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	billboard.Parent = primary

	local frame = Theme.make("Frame", {
		Name = "PromptFrame",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, billboard)
	Theme.corner(frame, 8)
	Theme.border(frame, Theme.Color.Accent, 0.6)

	Theme.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
	}, frame)
	Theme.padding(frame, 12, 8)

	local icon = Theme.make("ImageLabel", {
		Name = "PromptIcon",
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		Image = "",
		ImageColor3 = Theme.Color.Text,
	}, frame)

	local label = Theme.make("TextLabel", {
		Name = "PromptLabel",
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Theme.Font.Medium,
		TextSize = 15,
		TextColor3 = Theme.Color.Text,
		Text = "Interact",
		TextXAlignment = Enum.TextXAlignment.Center,
	}, frame)

	return {
		model = target,
		anchor = primary,
		kind = kind,
		id = tostring(target:GetAttribute("Id") or ""),
		connections = {},
		baseOffsetY = offsetY,
		billboard = billboard,
		label = label,
		icon = icon,
		lastActionText = "",
		lastObjectText = "",
		lastEnabled = true,
		lastState = "Default",
	}
end

-- Gets the current state key for an interactable based on its attributes
local function getCurrentState(model: Instance, kind: string): string
	if kind == "Door" then
		if model:GetAttribute("Sealed") == true then
			return "Sealed"
		end
		if model:GetAttribute("Locked") == true then
			return "Locked"
		end
		if
			model:GetAttribute("RequiresPower") == true
			and model:GetAttribute("Powered") ~= true
		then
			return "Unpowered"
		end
		if model:GetAttribute("Opening") == true then
			return "Opening"
		end
		if model:GetAttribute("Closing") == true then
			return "Closing"
		end
		if model:GetAttribute("Open") == true then
			return "Open"
		end
		return "Closed"
	elseif kind == "Terminal" then
		if model:GetAttribute("ScreenState") == "Active" then
			return "Active"
		end
		if model:GetAttribute("Locked") == true then
			return "Locked"
		end
		return "Default"
	elseif kind == "Radio" or kind == "RadioDesk" then
		local state = model:GetAttribute("RadioState")
		if state == "Calibrated" then
			return "Calibrating"
		end
		if state == "Active" then
			return "Active"
		end
		return "Default"
	elseif kind == "MainLever" then
		local state = model:GetAttribute("LeverState")
		if state == "On" or state == "Ready" or state == "Restoring" or state == "NotReady" then
			return state
		end
		return "Default"
	elseif kind:find("Breaker") then
		local state = model:GetAttribute("BreakerState")
		if state == "Engaged" then
			return "Engaged"
		end
		if state == "Tripped" then
			return "Tripped"
		end
		if state == "Online" then
			return "Online"
		end
		return "Default"
	elseif kind == "Keypad" then
		local state = model:GetAttribute("KeypadState")
		if state == "Unlocked" then
			return "Unlocked"
		end
		if state == "Denied" then
			return "Denied"
		end
		return "Default"
	elseif kind == "Document" then
		if model:GetAttribute("Reading") == true then
			return "Reading"
		end
		return "Default"
	elseif kind:find("Valve") or kind:find("Gauge") then
		local state = model:GetAttribute("ValveState")
		if state == "Open" then
			return "Open"
		end
		if state == "Closed" then
			return "Closed"
		end
		return "Default"
	elseif kind:find("Locker") or kind:find("Cache") or kind:find("BodyLocker") then
		local state = model:GetAttribute("LockerState")
		if state == "Open" then
			return "Open"
		end
		if state == "Closed" then
			return "Closed"
		end
		return "Default"
	end
	return "Default"
end

-- Gets the config for the current state
local function getStateConfig(kind: string, state: string)
	local kindConfig = KIND_STATE_CONFIG[kind]
	if not kindConfig and kind:find("Breaker") then
		kindConfig = KIND_STATE_CONFIG.Breaker
	end
	if not kindConfig then
		return { text = "Interact", color = Theme.Color.Text, icon = "" }
	end
	return kindConfig[state]
		or kindConfig.Default
		or { text = "Interact", color = Theme.Color.Text, icon = "" }
end

-- Updates the billboard with current state
local function updatePrompt(data: TrackedPrompt)
	if not data.billboard or not data.label then
		return
	end

	local enabled = data.model:GetAttribute("InteractEnabled") ~= false
	local actionValue = data.model:GetAttribute("ActionText")
	local objectValue = data.model:GetAttribute("ObjectText")
	local actionText = if type(actionValue) == "string" then actionValue else nil
	local objectText = if type(objectValue) == "string" then objectValue else nil
	local state = getCurrentState(data.model, data.kind)
	local config = getStateConfig(data.kind, state)

	-- State text takes over once the object changes state; default actions can be localized by the server.
	local displayText = if state == "Default" then actionText or config.text else config.text
	if objectText and #objectText > 0 then
		displayText = objectText .. "\n" .. displayText
	end

	-- Check if anything changed
	if
		data.lastActionText == (actionText or "")
		and data.lastObjectText == (objectText or "")
		and data.lastEnabled == enabled
		and data.lastState == state
	then
		return
	end

	data.lastActionText = actionText or ""
	data.lastObjectText = objectText or ""
	data.lastEnabled = enabled
	data.lastState = state

	-- Update label
	data.label.Text = displayText
	data.label.TextColor3 = config.color

	-- Update icon
	if data.icon and config.icon and config.icon ~= "" then
		data.icon.Image = config.icon
		data.icon.ImageColor3 = config.color
	end

	-- Update border color
	local frame = data.billboard:FindFirstChild("PromptFrame")
	if frame then
		local stroke = frame:FindFirstChild("UIStroke")
		if stroke then
			stroke.Color = config.color
		end
	end

	-- Fade animation
	if enabled then
		if data.fadeTween then
			data.fadeTween:Cancel()
		end
		data.billboard.Enabled = true
		data.billboard.StudsOffset = Vector3.new(0, data.baseOffsetY, 0)
		data.fadeTween = TweenService:Create(
			data.billboard,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				StudsOffset = Vector3.new(0, data.baseOffsetY + 0.12, 0),
			}
		)
		data.fadeTween:Play()

		-- Pulse animation for important states
		if state == "Locked" or state == "Sealed" or state == "Unpowered" or state == "Denied" then
			if data.pulseTween then
				data.pulseTween:Cancel()
			end
			local originalSize = data.label.TextSize
			data.pulseTween = TweenService:Create(
				data.label,
				TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{
					TextSize = originalSize + 2,
				}
			)
			data.pulseTween:Play()
		elseif data.pulseTween then
			data.pulseTween:Cancel()
			data.pulseTween = nil
			data.label.TextSize = 15
		end
	else
		if data.fadeTween then
			data.fadeTween:Cancel()
		end
		data.fadeTween = TweenService:Create(
			data.billboard,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				StudsOffset = Vector3.new(0, data.baseOffsetY + 0.35, 0),
			}
		)
		data.fadeTween:Play()
		task.delay(0.2, function()
			if data.billboard then
				data.billboard.Enabled = false
			end
		end)
		if data.pulseTween then
			data.pulseTween:Cancel()
			data.pulseTween = nil
			if data.label then
				data.label.TextSize = 15
			end
		end
	end
end

-- Watch state and text changes so each prompt stays in sync with its server-owned target.
local function watchAttributes(data: TrackedPrompt)
	local attrs = {
		"ActionText",
		"ObjectText",
		"InteractEnabled",
		"Locked",
		"Powered",
		"Sealed",
		"Open",
		"Opening",
		"Closing",
		"RequiresPower",
		"ScreenState",
		"RadioState",
		"BreakerState",
		"LeverState",
		"KeypadState",
		"ValveState",
		"LockerState",
		"Reading",
	}

	for _, attr in attrs do
		local conn = data.model:GetAttributeChangedSignal(attr):Connect(function()
			updatePrompt(data)
		end)
		table.insert(data.connections, conn)
	end
end

local function track(target: Instance)
	if not isTrackable(target) or tracked[target] then
		return
	end

	local kindValue = target:GetAttribute("Kind")
	if type(kindValue) ~= "string" then
		return
	end

	local data = createBillboard(target, kindValue)
	if not data then
		return
	end

	tracked[target] = data
	watchAttributes(data)
	updatePrompt(data)
end

local function untrack(target: Instance)
	local data = tracked[target]
	if not data then
		return
	end

	if data.fadeTween then
		data.fadeTween:Cancel()
	end
	if data.pulseTween then
		data.pulseTween:Cancel()
	end
	for _, conn in data.connections do
		conn:Disconnect()
	end
	if data.billboard then
		data.billboard:Destroy()
	end

	tracked[target] = nil
end

function InteractionPromptController.Start(_self: any)
	for _, target in CollectionService:GetTagged(INTERACTABLE_TAG) do
		if isTrackable(target) and target:IsDescendantOf(workspace) then
			track(target)
		end
	end

	for _, target in CollectionService:GetTagged(DOOR_TAG) do
		if isTrackable(target) and target:IsDescendantOf(workspace) then
			track(target)
		end
	end

	CollectionService:GetInstanceAddedSignal(INTERACTABLE_TAG):Connect(function(target)
		if isTrackable(target) and target:IsDescendantOf(workspace) then
			track(target)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(INTERACTABLE_TAG):Connect(untrack)

	CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(function(target)
		if isTrackable(target) and target:IsDescendantOf(workspace) then
			track(target)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(DOOR_TAG):Connect(untrack)

	log:info("InteractionPromptController started")
end

return InteractionPromptController
