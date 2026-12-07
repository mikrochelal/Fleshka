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

local ATTRIBUTE = GameState.PlayerAttribute
local BAR_WIDTH = 200

local log = Logger.new("HudController")

local HudController = {}

-- Category colors for visual distinction (Stage 8)
local CATEGORY_COLORS = {
	Power = Color3.fromRGB(255, 140, 0),
	Research = Color3.fromRGB(70, 130, 255),
	Security = Color3.fromRGB(255, 60, 60),
	Communication = Color3.fromRGB(70, 255, 140),
	Exploration = Color3.fromRGB(255, 180, 50),
	Cooperative = Color3.fromRGB(180, 70, 255),
}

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
local flashlightButton: TextButton?

-- Objective HUD (Stage 8 visual style) references
local objectiveLabelNew: TextLabel?
local hintLabelNew: TextLabel?
local objectiveChainLabel: TextLabel?
local categoryIndicatorNew: Frame?
local progressBarNew: Frame?
local progressFillNew: Frame?
local stateIconNew: ImageLabel?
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

	-- Main container (top-left, slightly inset) - Stage 8 style
	local frame = Instance.new("Frame")
	frame.Name = "ObjectiveFrame"
	frame.Size = UDim2.new(0.42, 0, 0, 166)
	frame.Position = UDim2.fromOffset(24, 64)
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
	catIndicator.BackgroundColor3 = Color3.fromRGB(255, 140, 0)
	catIndicator.BorderSizePixel = 0
	catIndicator.Parent = frame

	local catCorner = Instance.new("UICorner")
	catCorner.CornerRadius = UDim.new(0, 2)
	catCorner.Parent = catIndicator

	-- State icon (small indicator)
	local icon = Instance.new("ImageLabel")
	icon.Name = "StateIcon"
	icon.Size = UDim2.fromOffset(20, 20)
	icon.Position = UDim2.fromOffset(20, 8)
	icon.BackgroundTransparency = 1
	icon.Image = ""
	icon.ImageColor3 = Color3.fromRGB(200, 200, 200)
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
		flashlightButton = createTouchButton("hud.light_btn", -70)
		flashlightButton.Activated:Connect(InputController.toggleFlashlight)

		sprintButton = createTouchButton("hud.run_btn", 20)
		sprintButton.Activated:Connect(function()
			InputController.setSprint(not InputController.isSprintHeld())
			renderBars()
		end)
	end

	-- Create the Stage 8 objective HUD overlay
	createObjectiveHUD()
end

-- Objective row (OLD STYLE - with history and strikethrough for completed)
local function objectiveRow(text: string, completed: boolean, order: number): TextLabel
	return Theme.make("TextLabel", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = if completed then Theme.Font.Regular else Theme.Font.Medium,
		TextSize = if completed then 13 else 16,
		TextColor3 = if completed then Theme.Color.Dim else Theme.Color.Text,
		TextTransparency = if completed then 0.35 else 0,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		RichText = true,
		Text = if completed then `<s>{text}</s>` else text,
		LayoutOrder = order,
	}, objectiveList)
end

-- ============================================================================
-- STAGE 8 VISUAL HELPERS
-- ============================================================================

-- Removed old style objective row and renderObjectives - keeping only Stage 8 HUD

local function getStatePrefix(state: ObjectiveState): string
	local prefixes = {
		Available = "▸ ",
		InProgress = "● ",
		Completed = "✓ ",
		Failed = "✗ ",
		Locked = "🔒 ",
		Optional = "◇ ",
		Discovered = "◆ ",
	}
	return prefixes[state] or ""
end

local function getStateColor(state: ObjectiveState): Color3
	local colors = {
		Available = Color3.fromRGB(180, 180, 190),
		InProgress = Color3.fromRGB(255, 180, 50),
		Completed = Color3.fromRGB(80, 255, 120),
		Failed = Color3.fromRGB(255, 80, 80),
		Locked = Color3.fromRGB(120, 120, 130),
		Optional = Color3.fromRGB(180, 100, 255),
		Discovered = Color3.fromRGB(100, 200, 255),
	}
	return colors[state] or Color3.fromRGB(200, 200, 200)
end

local function getObjectiveState(index: number, total: number): ObjectiveState
	if index > total then
		return "Completed"
	elseif index == 1 then
		return "Available"
	elseif index <= total then
		return "Locked"
	else
		return "Completed"
	end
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
		if progressBarNew then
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

	local state = getObjectiveState(currentObjectiveIndex, total)

	-- Update category color
	local catColor = CATEGORY_COLORS[objective.category] or Color3.fromRGB(200, 200, 200)
	if categoryIndicatorNew then
		categoryIndicatorNew.BackgroundColor3 = catColor
	end

	-- Update state icon
	if stateIconNew then
		local stateColor = getStateColor(state)
		stateIconNew.ImageColor3 = stateColor
		stateIconNew.Visible = true
	end

	-- Update objective text with state prefix
	local prefix = getStatePrefix(state)
	objectiveLabelNew.Text = prefix
		.. LocalizationManager.translate(getObjectiveTranslationKey(objective.id, "text"))
	objectiveLabelNew.TextColor3 = getStateColor(state)

	-- Update hint
	if objective.hint and #objective.hint > 0 then
		hintLabelNew.Text = LocalizationManager.translate(
			getObjectiveTranslationKey(objective.id, "hint")
		)
		hintLabelNew.TextColor3 = Color3.fromRGB(184, 189, 201)
	else
		hintLabelNew.Text = ""
	end

	if objectiveChainLabel then
		local upcoming = {}
		for index = currentObjectiveIndex + 1, math.min(currentObjectiveIndex + 2, total) do
			local nextObjective = objectives[index]
			if nextObjective then
				local text = LocalizationManager.translate(
					getObjectiveTranslationKey(nextObjective.id, "text")
				)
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
		if child:IsA("TextLabel") or child:IsA("TextButton") then
			child.TextTransparency = 1
		elseif child:IsA("Frame") or child:IsA("ImageLabel") then
			child.BackgroundTransparency = 1
		end
	end

	fadeTween = TweenService:Create(
		objectiveFrameNew,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.15 }
	)
	fadeTween:Play()

	for _, child in objectiveFrameNew:GetDescendants() do
		if child:IsA("TextLabel") or child:IsA("TextButton") then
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

	fadeTween = TweenService:Create(
		objectiveFrameNew,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	)
	fadeTween:Play()

	for _, child in objectiveFrameNew:GetDescendants() do
		if child:IsA("TextLabel") or child:IsA("TextButton") then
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
	local newIndex = ReplicatedStorage:GetAttribute(GameState.OBJECTIVE_ATTRIBUTE) or 1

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

		-- STAGE 8: visibility handling
		if newIndex > 0 then
			showObjectiveHUD()
		else
			hideObjectiveHUD()
		end
	end
end

local function onPhaseChanged()
	local phase = ReplicatedStorage:GetAttribute(GameState.PHASE_ATTRIBUTE)
	if
		phase == GameState.Phase.Intro
		or phase == GameState.Phase.Playing
		or phase == GameState.Phase.Finale
	then
		if currentObjectiveIndex > 0 then
			showObjectiveHUD()
		end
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
	Players.LocalPlayer:GetAttributeChangedSignal("TLS_Locale"):Connect(function()
		renderBars()
		updateObjectiveHUD()
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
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
