--!strict
-- The always-visible HUD: current objective with history, stamina and flashlight battery,
-- power status, and touch controls for mobile.
-- Merges Stage 8 visual polish (category colors, state icons, fade/pulse animations)
-- with pre-Stage 8 functionality (stamina, battery, objective history, touch buttons, power).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local GameState = require(Shared:WaitForChild("GameState"))
local ObjectiveConfig = require(Config:WaitForChild("ObjectiveConfig"))
local FlashlightConfig = require(Config:WaitForChild("FlashlightConfig"))
local Theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local Net = require(Shared:WaitForChild("Net"))
local Logger = require(Shared:WaitForChild("Logger"))
local LocalizationManager = require(Shared:WaitForChild("LocalizationManager"))
local localPlayer = Players.LocalPlayer

local ATTRIBUTE = GameState.PlayerAttribute
local BAR_WIDTH = 200

local log = Logger.new("HudController")

local HudController = {}

local OBJECTIVE_ACCENT = Color3.fromRGB(177, 134, 67)

-- Objective states for HUD (Stage 8)
export type ObjectiveState =
	"Available"
	| "InProgress"
	| "Completed"
	| "Failed"
	| "Locked"
	| "Optional"
	| "Discovered"

-- UI references
local root: Frame
local staminaFill: Frame
local batteryFill: Frame
local batteryLabel: TextLabel
local sprintButton: TextButton?

-- Objective HUD (Stage 8 visual style) references
local objectiveLabelNew: TextLabel?
local hintLabelNew: TextLabel?
local objectiveChainLabel: TextLabel?
local categoryIndicatorNew: Frame?
local progressBarNew: Frame?
local progressFillNew: Frame?
local stateIconNew: TextLabel?
local objectiveFrameNew: Frame?

-- Current state
local currentObjectiveIndex = 0
local isObjectiveHUDVisible = false
local fadeTween: Tween?

local function getObjectiveTranslationKey(objectiveId: string, field: string): string
	local snakeCaseId = string.gsub(objectiveId, "(%u)", "_%1")
	snakeCaseId = string.gsub(snakeCaseId, "(%d+)", "_%1")
	snakeCaseId = string.lower(string.sub(snakeCaseId, 2))
	return `objective.{snakeCaseId}.{field}`
end

local function translateObjective(
	objective: ObjectiveConfig.Objective,
	field: "text" | "hint"
): string
	local key = getObjectiveTranslationKey(objective.id, field)
	local translated = LocalizationManager.translate(key)
	if translated ~= key then
		return translated
	end

	-- Keep the HUD readable if a translation key is missing from the catalog.
	if field == "text" then
		return objective.text
	end
	return objective.hint or ""
end

-- ============================================================================
-- UI BUILDING (merges old Theme-based layout with new visual style)
-- ============================================================================

-- Helper functions (must be declared before build() which uses them)
local function createBar(parent: Instance, titleKey: string, order: number): (Frame, TextLabel)
	local title = LocalizationManager.translate(titleKey)
	local row = Theme.make("Frame", {
		Name = title,
		Size = UDim2.fromOffset(BAR_WIDTH, 26),
		BackgroundTransparency = 1,
		LayoutOrder = order,
	}, parent)
	local label = Theme.make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Font = Theme.Font.Medium,
		TextSize = 11,
		TextColor3 = Theme.Color.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
	}, row)
	local track = Theme.make("Frame", {
		Position = UDim2.fromOffset(0, 17),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Theme.Color.PanelLight,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, row)
	local fill = Theme.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Text,
		BorderSizePixel = 0,
	}, track)
	return fill, label
end

local function createTouchButton(textKey: string, offsetY: number): TextButton
	local text = LocalizationManager.translate(textKey)
	local button = Theme.make("TextButton", {
		Name = text,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.5, offsetY),
		Size = UDim2.fromOffset(76, 76),
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.25,
		AutoButtonColor = true,
		Font = Theme.Font.Medium,
		TextSize = 13,
		TextColor3 = Theme.Color.Text,
		Text = text,
	}, root)
	Theme.autoScale(button)
	Theme.corner(button, 38)
	Theme.border(button, Theme.Color.Accent, 0.5)
	return button
end

-- Old style: renders stamina and battery bars
local function renderBars()
	local stamina = Players.LocalPlayer:GetAttribute(ATTRIBUTE.Stamina)
	local battery = Players.LocalPlayer:GetAttribute(ATTRIBUTE.Battery)
	local exhausted = Players.LocalPlayer:GetAttribute(ATTRIBUTE.Exhausted) == true
	local lightOn = Players.LocalPlayer:GetAttribute(ATTRIBUTE.FlashlightOn) == true

	local staminaRatio =
		math.clamp((if type(stamina) == "number" then stamina else 100) / 100, 0, 1)
	local batteryRatio =
		math.clamp((if type(battery) == "number" then battery else 100) / 100, 0, 1)

	staminaFill.Size = UDim2.fromScale(staminaRatio, 1)
	staminaFill.BackgroundColor3 = if exhausted then Theme.Color.Warning else Theme.Color.Text

	local low = batteryRatio * 100 < FlashlightConfig.LowBattery
	batteryFill.Size = UDim2.fromScale(batteryRatio, 1)
	batteryFill.BackgroundColor3 = if low then Theme.Color.Warning else Theme.Color.Accent

	-- Localized battery status: "{label} {status} {percent}%"
	local flashlightLabel = LocalizationManager.translate("hud.flashlight")
	local statusLabel = lightOn and LocalizationManager.translate("misc.on")
		or LocalizationManager.translate("misc.off")
	local percent = math.floor(batteryRatio * 100)
	batteryLabel.Text = LocalizationManager.translate("hud.flashlight_status", {
		label = flashlightLabel,
		status = statusLabel,
		percent = percent,
	})
	batteryLabel.TextColor3 = if lightOn then Theme.Color.Accent else Theme.Color.Dim

	if sprintButton then
		local held = InputController.isSprintHeld()
		sprintButton.BackgroundColor3 = if held then Theme.Color.Accent else Theme.Color.Panel
		sprintButton.TextColor3 = if held then Theme.Color.Ink else Theme.Color.Text
	end
end

local function createObjectiveHUD()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TLS_ObjectiveHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Keep the task card away from the screen center, where world interaction prompts appear.
	local frame = Instance.new("Frame")
	frame.Name = "ObjectiveFrame"
	frame.Size = UDim2.new(0.42, 0, 0, 166)
	frame.AnchorPoint = Vector2.new(0, 0)
	frame.Position = UDim2.new(0, 24, 0, 64)
	frame.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MinSize = Vector2.new(280, 166)
	sizeConstraint.MaxSize = Vector2.new(420, 166)
	sizeConstraint.Parent = frame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(60, 60, 70)
	stroke.Thickness = 1
	stroke.Transparency = 0.5
	stroke.Parent = frame

	-- Category indicator bar (left side)
	local catIndicator = Instance.new("Frame")
	catIndicator.Name = "CategoryIndicator"
	catIndicator.Size = UDim2.new(0, 4, 1, -16)
	catIndicator.Position = UDim2.fromOffset(8, 8)
	catIndicator.BackgroundColor3 = OBJECTIVE_ACCENT
	catIndicator.BorderSizePixel = 0
	catIndicator.Parent = frame

	local catCorner = Instance.new("UICorner")
	catCorner.CornerRadius = UDim.new(0, 2)
	catCorner.Parent = catIndicator

	-- State icon (small indicator)
	local icon = Instance.new("TextLabel")
	icon.Name = "StateIcon"
	icon.Size = UDim2.fromOffset(20, 20)
	icon.Position = UDim2.fromOffset(20, 8)
	icon.BackgroundTransparency = 1
	icon.Font = Enum.Font.Code
	icon.Text = "●"
	icon.TextSize = 12
	icon.TextColor3 = OBJECTIVE_ACCENT
	icon.Visible = false
	icon.Parent = frame

	-- Objective text
	local label = Instance.new("TextLabel")
	label.Name = "ObjectiveLabel"
	label.Size = UDim2.new(1, -60, 0, 32)
	label.Position = UDim2.fromOffset(50, 10)
	label.BackgroundTransparency = 1
	label.Text = ""
	label.TextColor3 = Color3.fromRGB(230, 230, 235)
	label.TextSize = 17
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Parent = frame

	-- Hint text
	local hint = Instance.new("TextLabel")
	hint.Name = "HintLabel"
	hint.Size = UDim2.new(1, -60, 0, 40)
	hint.Position = UDim2.fromOffset(50, 44)
	hint.BackgroundTransparency = 1
	hint.Text = ""
	hint.TextColor3 = Color3.fromRGB(184, 189, 201)
	hint.TextSize = 14
	hint.Font = Enum.Font.Gotham
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.TextWrapped = true
	hint.Parent = frame

	local chain = Instance.new("TextLabel")
	chain.Name = "ObjectiveChainLabel"
	chain.Size = UDim2.new(1, -60, 0, 48)
	chain.Position = UDim2.fromOffset(50, 88)
	chain.BackgroundTransparency = 1
	chain.Text = ""
	chain.TextColor3 = Color3.fromRGB(198, 202, 212)
	chain.TextSize = 13
	chain.Font = Enum.Font.Gotham
	chain.TextXAlignment = Enum.TextXAlignment.Left
	chain.TextYAlignment = Enum.TextYAlignment.Top
	chain.TextWrapped = true
	chain.Parent = frame

	-- Progress bar (bottom)
	local pbar = Instance.new("Frame")
	pbar.Name = "ProgressBar"
	pbar.Size = UDim2.new(1, -32, 0, 4)
	pbar.Position = UDim2.new(0, 16, 1, -14)
	pbar.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	pbar.BorderSizePixel = 0
	pbar.Visible = false
	pbar.Parent = frame

	local pbarCorner = Instance.new("UICorner")
	pbarCorner.CornerRadius = UDim.new(0, 2)
	pbarCorner.Parent = pbar

	local pfill = Instance.new("Frame")
	pfill.Name = "ProgressFill"
	pfill.Size = UDim2.fromScale(0, 1)
	pfill.BackgroundColor3 = Color3.fromRGB(255, 140, 0)
	pfill.BorderSizePixel = 0
	pfill.Parent = pbar

	local pfillCorner = Instance.new("UICorner")
	pfillCorner.CornerRadius = UDim.new(0, 2)
	pfillCorner.Parent = pfill

	-- Store references (Stage 8)
	objectiveFrameNew = frame
	objectiveLabelNew = label
	hintLabelNew = hint
	objectiveChainLabel = chain
	categoryIndicatorNew = catIndicator
	progressBarNew = pbar
	progressFillNew = pfill
	stateIconNew = icon

	return gui
end

local function build()
	local screen = Theme.screen("TLS_HUD", 10)
	root = Theme.make("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, screen)

	-- Status bars (bottom left)
	local status = Theme.make("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 24, 1, -28),
		Size = UDim2.fromOffset(BAR_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, root)
	Theme.make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, status)
	Theme.autoScale(status)
	staminaFill = createBar(status, "hud.stamina", 1)
	batteryFill, batteryLabel = createBar(status, "hud.flashlight", 2)

	-- Touch controls (right edge)
	if UserInputService.TouchEnabled then
		local lightButton = createTouchButton("hud.light_btn", -70)
		lightButton.Activated:Connect(InputController.toggleFlashlight)

		local runButton = createTouchButton("hud.run_btn", 20)
		sprintButton = runButton
		runButton.Activated:Connect(function()
			InputController.setSprint(not InputController.isSprintHeld())
			renderBars()
		end)
	end

	-- Create the Stage 8 objective HUD overlay
	createObjectiveHUD()
end

-- ============================================================================
-- STAGE 8 VISUAL HELPERS
-- ============================================================================

-- Removed old style objective row and renderObjectives - keeping only Stage 8 HUD

local function getStateColor(state: ObjectiveState): Color3
	local colors = {
		Available = Color3.fromRGB(161, 161, 154),
		InProgress = OBJECTIVE_ACCENT,
		Completed = Color3.fromRGB(129, 151, 122),
		Failed = Color3.fromRGB(166, 87, 76),
		Locked = Color3.fromRGB(105, 108, 108),
		Optional = Color3.fromRGB(145, 132, 108),
		Discovered = Color3.fromRGB(132, 153, 158),
	}
	return colors[state] or Color3.fromRGB(188, 189, 184)
end

local function getObjectiveState(index: number, total: number): ObjectiveState
	if index > total then
		return "Completed" :: ObjectiveState
	end
	return "InProgress" :: ObjectiveState
end

-- ============================================================================
-- RENDERING FUNCTIONS
-- ============================================================================

-- Removed old renderObjectives and renderPower - keeping only Stage 8 HUD

-- Stage 8 style: update the new visual HUD
local function updateObjectiveHUD()
	if not objectiveFrameNew or not objectiveLabelNew or not hintLabelNew then
		return
	end

	local objectives = ObjectiveConfig.List
	local total = #objectives

	if currentObjectiveIndex > total then
		objectiveLabelNew.Text = LocalizationManager.translate("hud.mission_complete")
		objectiveLabelNew.TextColor3 = Color3.fromRGB(80, 255, 120)
		hintLabelNew.Text = LocalizationManager.translate("hud.escape_facility")
		if objectiveChainLabel then
			objectiveChainLabel.Text = ""
		end
		hintLabelNew.TextColor3 = Color3.fromRGB(150, 200, 160)
		if categoryIndicatorNew then
			categoryIndicatorNew.BackgroundColor3 = Color3.fromRGB(80, 255, 120)
		end
		if progressBarNew and progressFillNew then
			progressBarNew.Visible = true
			progressFillNew.Size = UDim2.fromScale(1, 1)
			progressFillNew.BackgroundColor3 = Color3.fromRGB(80, 255, 120)
		end
		if stateIconNew then
			stateIconNew.Visible = false
		end
		return
	end

	local objective = objectives[currentObjectiveIndex]
	if not objective then
		return
	end

	local state: ObjectiveState = getObjectiveState(currentObjectiveIndex, total)

	-- Update category color
	local catColor = OBJECTIVE_ACCENT
	if categoryIndicatorNew then
		categoryIndicatorNew.BackgroundColor3 = catColor
	end

	-- Update state icon
	if stateIconNew then
		local stateColor = getStateColor(state)
		stateIconNew.TextColor3 = stateColor
		stateIconNew.Visible = true
	end

	objectiveLabelNew.Text = translateObjective(objective, "text")
	objectiveLabelNew.TextColor3 = Color3.fromRGB(224, 222, 214)

	-- Story text is server-owned; clients never load Data/ObjectiveStory.
	if objective.hint and #objective.hint > 0 then
		local storyHint = localPlayer:GetAttribute(GameState.OBJECTIVE_HINT_ATTRIBUTE)
		hintLabelNew.Text = if type(storyHint) == "string" and storyHint ~= ""
			then storyHint
			else translateObjective(objective, "hint")
		hintLabelNew.TextColor3 = Color3.fromRGB(184, 189, 201)
	else
		hintLabelNew.Text = ""
	end

	if objectiveChainLabel then
		local upcoming = {}
		for index = currentObjectiveIndex + 1, math.min(currentObjectiveIndex + 2, total) do
			local nextObjective = objectives[index]
			if nextObjective then
				local text = translateObjective(nextObjective, "text")
				table.insert(upcoming, `› {index}/{total}  {text}`)
			end
		end
		objectiveChainLabel.Text = table.concat(upcoming, "\n")
	end

	-- Update progress bar
	if progressBarNew and progressFillNew then
		progressBarNew.Visible = true
		local progress = math.clamp((currentObjectiveIndex - 1) / math.max(1, total - 1), 0, 1)
		progressFillNew.Size = UDim2.fromScale(progress, 1)
		progressFillNew.BackgroundColor3 = catColor
	end
end

-- Stage 8 style: fade in
local function showObjectiveHUD()
	if not objectiveFrameNew or isObjectiveHUDVisible then
		return
	end
	isObjectiveHUDVisible = true

	if fadeTween then
		fadeTween:Cancel()
	end

	objectiveFrameNew.Visible = true
	objectiveFrameNew.BackgroundTransparency = 1
	for _, child in objectiveFrameNew:GetDescendants() do
		if child:IsA("TextLabel") then
			child.TextTransparency = 1
		elseif child:IsA("TextButton") then
			child.TextTransparency = 1
		elseif child:IsA("Frame") then
			child.BackgroundTransparency = 1
		elseif child:IsA("ImageLabel") then
			child.BackgroundTransparency = 1
		end
	end

	local tween = TweenService:Create(
		objectiveFrameNew,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.15 }
	)
	fadeTween = tween
	tween:Play()

	for _, child in objectiveFrameNew:GetDescendants() do
		if child:IsA("TextLabel") then
			TweenService:Create(
				child,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ TextTransparency = 0 }
			):Play()
		elseif child:IsA("TextButton") then
			TweenService:Create(
				child,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ TextTransparency = 0 }
			):Play()
		elseif child:IsA("Frame") then
			TweenService:Create(
				child,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = child.Name == "ObjectiveFrame" and 0.15 or 0 }
			):Play()
		elseif child:IsA("ImageLabel") then
			TweenService:Create(
				child,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 1, ImageTransparency = 0 }
			):Play()
		end
	end
end

-- Stage 8 style: fade out
local function hideObjectiveHUD()
	if not objectiveFrameNew or not isObjectiveHUDVisible then
		return
	end
	isObjectiveHUDVisible = false

	if fadeTween then
		fadeTween:Cancel()
	end

	local tween = TweenService:Create(
		objectiveFrameNew,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	)
	fadeTween = tween
	tween:Play()

	for _, child in objectiveFrameNew:GetDescendants() do
		if child:IsA("TextLabel") then
			TweenService:Create(
				child,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ TextTransparency = 1 }
			):Play()
		elseif child:IsA("TextButton") then
			TweenService:Create(
				child,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ TextTransparency = 1 }
			):Play()
		elseif child:IsA("Frame") then
			TweenService:Create(
				child,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ BackgroundTransparency = 1 }
			):Play()
		elseif child:IsA("ImageLabel") then
			TweenService:Create(
				child,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ ImageTransparency = 1 }
			):Play()
		end
	end

	task.delay(0.4, function()
		if objectiveFrameNew and not isObjectiveHUDVisible then
			objectiveFrameNew.Visible = false
		end
	end)
end

-- Stage 8 style: pulse animation
local function pulseObjectiveHUD()
	if not objectiveFrameNew then
		return
	end

	local originalSize = objectiveFrameNew.Size
	local pulseTween = TweenService:Create(
		objectiveFrameNew,
		TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Size = UDim2.new(
				originalSize.X.Scale,
				originalSize.X.Offset + 8,
				originalSize.Y.Scale,
				originalSize.Y.Offset + 4
			),
		}
	)
	pulseTween:Play()

	pulseTween.Completed:Connect(function()
		TweenService:Create(
			objectiveFrameNew,
			TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = originalSize }
		):Play()
	end)
end

-- ============================================================================
-- EVENT HANDLERS
-- ============================================================================

local function onObjectiveChanged()
	local rawIndex = ReplicatedStorage:GetAttribute(GameState.OBJECTIVE_ATTRIBUTE)
	local newIndex = if type(rawIndex) == "number" then math.max(1, math.floor(rawIndex)) else 1

	if newIndex ~= currentObjectiveIndex then
		local oldIndex = currentObjectiveIndex
		currentObjectiveIndex = newIndex

		-- STAGE 8: update new visual HUD
		updateObjectiveHUD()

		if oldIndex > 0 and newIndex > oldIndex then
			-- Objective completed - pulse HUD
			pulseObjectiveHUD()

			-- Notify server for audio cue
			local netFolder = ReplicatedStorage:FindFirstChild(Net.FOLDER_NAME)
			if netFolder then
				local notifyEvent = netFolder:FindFirstChild("Notify")
				if notifyEvent then
					notifyEvent:FireServer("Objective completed", "objective")
				end
			end
		end

		-- Keep the first mission task visible in Lobby; this project has no separate menu yet.
		local phase = ReplicatedStorage:GetAttribute(GameState.PHASE_ATTRIBUTE)
		if
			newIndex > 0
			and phase ~= GameState.Phase.Loading
			and phase ~= GameState.Phase.Ending
		then
			showObjectiveHUD()
		else
			hideObjectiveHUD()
		end
	end
end

local function onPhaseChanged()
	local phase = ReplicatedStorage:GetAttribute(GameState.PHASE_ATTRIBUTE)
	if
		currentObjectiveIndex > 0
		and phase ~= GameState.Phase.Loading
		and phase ~= GameState.Phase.Ending
	then
		showObjectiveHUD()
	else
		hideObjectiveHUD()
	end
end

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function HudController.Start(_self: any)
	build()

	-- Event connections for bars
	for _, attribute in ATTRIBUTE do
		Players.LocalPlayer:GetAttributeChangedSignal(attribute):Connect(renderBars)
	end
	localPlayer:GetAttributeChangedSignal("TLS_Locale"):Connect(function()
		renderBars()
		updateObjectiveHUD()
	end)
	localPlayer
		:GetAttributeChangedSignal(GameState.OBJECTIVE_HINT_ATTRIBUTE)
		:Connect(updateObjectiveHUD)
	localPlayer.CharacterAdded:Connect(function()
		task.defer(renderBars)
	end)

	-- STAGE 8: event connections for new visual HUD
	ReplicatedStorage:GetAttributeChangedSignal(GameState.OBJECTIVE_ATTRIBUTE)
		:Connect(onObjectiveChanged)
	ReplicatedStorage:GetAttributeChangedSignal(GameState.PHASE_ATTRIBUTE):Connect(onPhaseChanged)

	-- Initial render
	renderBars()
	onObjectiveChanged()
	onPhaseChanged()

	log:info("HudController started (Stage 8)")
end

return HudController
