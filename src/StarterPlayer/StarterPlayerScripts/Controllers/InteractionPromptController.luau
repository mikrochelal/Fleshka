--!strict
-- Enhanced interaction prompt controller: context-aware visual prompts with state-based
-- feedback, hover effects, and accessibility support. Works alongside the server's
-- InteractionSystem ProximityPrompt but provides richer client-side presentation.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
	model: Model,
	kind: string,
	id: string,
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

local tracked: { [Model]: TrackedPrompt } = {}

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
		Tripped = { text = "Breaker Tripped", color = Theme.Color.Warning, icon = "rbxassetid://0" },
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

-- Creates the billboard UI for an interactable
local function createBillboard(model: Model, kind: string): TrackedPrompt
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not primary then
		return {} :: TrackedPrompt
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TLS_InteractionPrompt"
	billboard.Adornee = primary
	billboard.Size = UDim2.fromOffset(280, 70)
	billboard.StudsOffset = Vector3.new(0, 5, 3)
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

	local layout = Theme.make("UIListLayout", {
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
		model = model,
		kind = kind,
		id = model:GetAttribute("Id") or "",
		billboard = billboard,
		label = label,
		icon = icon,
		lastActionText = "",
		lastObjectText = "",
		lastEnabled = true,
		lastState = "Default",
	}
end

-- Gets the current state key for a model based on its attributes
local function getCurrentState(model: Model, kind: string): string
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
	elseif kind:find("Breaker") then
		local state = model:GetAttribute("BreakerState")
		if state == "Engaged" then
			return "Engaged"
		end
		if state == "Tripped" then
			return "Tripped"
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
	local actionText = data.model:GetAttribute("ActionText")
	local objectText = data.model:GetAttribute("ObjectText")
	local state = getCurrentState(data.model, data.kind)
	local config = getStateConfig(data.kind, state)

	-- Use server-provided text if available, otherwise use state config
	local displayText = actionText or config.text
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
		data.billboard.StudsOffset = Vector3.new(0, 5, 3)
		data.fadeTween = TweenService:Create(
			data.billboard,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				StudsOffset = Vector3.new(0, 5, 2.5),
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
				StudsOffset = Vector3.new(0, 5, 4),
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

-- Watch for attribute changes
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
		"KeypadState",
		"ValveState",
		"LockerState",
		"Reading",
	}

	for _, attr in attrs do
		local conn = data.model:GetAttributeChangedSignal(attr):Connect(function()
			updatePrompt(data)
		end)
		-- Store connection for cleanup (could add to data.connections if needed)
	end
end

-- Starts tracking an interactable
local function track(model: Model)
	if tracked[model] then
		return
	end

	local kind = model:GetAttribute("Kind")
	if not kind then
		return
	end

	local data = createBillboard(model, kind)
	if not data.billboard then
		return
	end

	tracked[model] = data

	watchAttributes(data)

	-- Initial update
	updatePrompt(data)
end

-- Stops tracking
local function untrack(model: Model)
	local data = tracked[model]
	if not data then
		return
	end

	if data.fadeTween then
		data.fadeTween:Cancel()
	end
	if data.pulseTween then
		data.pulseTween:Cancel()
	end
	if data.billboard then
		data.billboard:Destroy()
	end

	tracked[model] = nil
end

-- Handles proximity-based fading (optional enhancement)
local function updateProximity()
	local player = game.Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	for model, data in tracked do
		if data.billboard and data.billboard.Enabled then
			local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
			if primary then
				local dist = (primary.Position - root.Position).Magnitude
				local maxDist = 15
				local alpha = math.clamp(1 - (dist / maxDist), 0, 1)
				data.billboard.StudsOffset = Vector3.new(0, 5, 2.5 + (1 - alpha) * 0.5)
			end
		end
	end
end

function InteractionPromptController.Start(_self: any)
	-- Track existing interactables
	for _, model in CollectionService:GetTagged(INTERACTABLE_TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			track(model)
		end
	end

	-- Also track doors
	for _, model in CollectionService:GetTagged(DOOR_TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			track(model)
		end
	end

	-- Watch for new/removed
	CollectionService:GetInstanceAddedSignal(INTERACTABLE_TAG):Connect(function(model)
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			track(model)
		end
	end)

	CollectionService:GetInstanceRemovedSignal(INTERACTABLE_TAG):Connect(function(model)
		untrack(model)
	end)

	CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(function(model)
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			track(model)
		end
	end)

	CollectionService:GetInstanceRemovedSignal(DOOR_TAG):Connect(function(model)
		untrack(model)
	end)

	-- Update proximity-based effects
	RunService.RenderStepped:Connect(updateProximity)

	log:info("InteractionPromptController started")
end

return InteractionPromptController
