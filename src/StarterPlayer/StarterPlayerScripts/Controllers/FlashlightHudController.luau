--!strict
-- Compact, responsive flashlight instructions. The server-replicated attributes decide
-- when the controls are available; InputController supplies the local key-press feedback.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameState = require(Shared:WaitForChild("GameState"))
local LocalizationManager = require(Shared:WaitForChild("LocalizationManager"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local Theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local player = Players.LocalPlayer

local ATTRIBUTE = GameState.PlayerAttribute
local GUI_NAME = "TLS_FlashlightControls"
local FLASH_DURATION = 0.24
local VISIBLE_SECONDS = 7

local FlashlightHudController = {}
local panel: CanvasGroup? = nil
local keycap: Frame? = nil
local fadeTween: Tween? = nil
local pulseTween: Tween? = nil
local visibilityToken = 0

local function cancelFade()
	if fadeTween then
		fadeTween:Cancel()
		fadeTween = nil
	end
end

local function setPanelVisible(visible: boolean)
	local group = panel
	if not group then
		return
	end
	visibilityToken += 1
	local token = visibilityToken
	cancelFade()
	if visible then
		group.Visible = true
		local tween = TweenService:Create(
			group,
			TweenInfo.new(FLASH_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ GroupTransparency = 0 }
		)
		fadeTween = tween
		tween:Play()
		task.delay(VISIBLE_SECONDS, function()
			if visibilityToken == token then
				setPanelVisible(false)
			end
		end)
	else
		local tween = TweenService:Create(
			group,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ GroupTransparency = 1 }
		)
		fadeTween = tween
		tween:Play()
		task.delay(0.32, function()
			if visibilityToken == token and panel == group then
				group.Visible = false
			end
		end)
	end
end

local function pulseKeycap()
	local button = keycap
	if not button then
		return
	end
	if pulseTween then
		pulseTween:Cancel()
	end
	button.BackgroundColor3 = Color3.fromRGB(89, 84, 70)
	local tween = TweenService:Create(
		button,
		TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundColor3 = Color3.fromRGB(35, 40, 43) }
	)
	pulseTween = tween
	tween:Play()
	setPanelVisible(player:GetAttribute(ATTRIBUTE.FlashlightAvailable) == true)
end

local function createControls()
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild(GUI_NAME)
	if existing and existing:IsA("ScreenGui") then
		existing:Destroy()
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = GUI_NAME
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 20
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = playerGui

	local group = Instance.new("CanvasGroup")
	group.Name = "Panel"
	group.AnchorPoint = Vector2.new(0, 1)
	group.Position = UDim2.new(0, 24, 1, -110)
	group.Size = UDim2.fromOffset(264, 82)
	group.BackgroundColor3 = Color3.fromRGB(13, 16, 18)
	group.BackgroundTransparency = 0.16
	group.BorderSizePixel = 0
	group.GroupTransparency = 1
	group.Visible = false
	group.Active = false
	group.Parent = screen
	panel = group

	Theme.corner(group, 7)
	Theme.border(group, Color3.fromRGB(161, 169, 171), 0.78)
	Theme.autoScale(group)

	local heading = Instance.new("TextLabel")
	heading.Name = "Heading"
	heading.Position = UDim2.fromOffset(13, 8)
	heading.Size = UDim2.new(1, -26, 0, 16)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamMedium
	heading.Text = LocalizationManager.translate("hud.controls.heading")
	heading.TextColor3 = Color3.fromRGB(166, 174, 177)
	heading.TextSize = 10
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Parent = group

	local key = Instance.new("Frame")
	key.Name = "KeyF"
	key.Position = UDim2.fromOffset(13, 30)
	key.Size = UDim2.fromOffset(28, 27)
	key.BackgroundColor3 = Color3.fromRGB(35, 40, 43)
	key.BorderSizePixel = 0
	key.Parent = group
	keycap = key
	Theme.corner(key, 4)
	Theme.border(key, Color3.fromRGB(184, 192, 194), 0.58)

	local keyText = Instance.new("TextLabel")
	keyText.Size = UDim2.fromScale(1, 1)
	keyText.BackgroundTransparency = 1
	keyText.Font = Enum.Font.GothamBold
	keyText.Text = "F"
	keyText.TextColor3 = Color3.fromRGB(235, 238, 238)
	keyText.TextSize = 13
	keyText.Parent = key

	local instruction = Instance.new("TextLabel")
	instruction.Name = "DrawStowInstruction"
	instruction.Position = UDim2.fromOffset(51, 30)
	instruction.Size = UDim2.new(1, -62, 0, 27)
	instruction.BackgroundTransparency = 1
	instruction.Font = Enum.Font.GothamMedium
	instruction.Text = LocalizationManager.translate("hud.controls.flashlight_toggle")
	instruction.TextColor3 = Color3.fromRGB(222, 226, 227)
	instruction.TextSize = 11
	instruction.TextWrapped = true
	instruction.TextXAlignment = Enum.TextXAlignment.Left
	instruction.Parent = group

	local beamInstruction = Instance.new("TextLabel")
	beamInstruction.Name = "BeamInstruction"
	beamInstruction.Position = UDim2.fromOffset(13, 61)
	beamInstruction.Size = UDim2.new(1, -26, 0, 14)
	beamInstruction.BackgroundTransparency = 1
	beamInstruction.Font = Enum.Font.Gotham
	beamInstruction.Text = LocalizationManager.translate("hud.controls.switch_beam")
	beamInstruction.TextColor3 = Color3.fromRGB(139, 148, 151)
	beamInstruction.TextSize = 9
	beamInstruction.TextXAlignment = Enum.TextXAlignment.Left
	beamInstruction.Parent = group

	InputController.setFlashlightFeedback(pulseKeycap)
	player:GetAttributeChangedSignal(ATTRIBUTE.FlashlightAvailable):Connect(function()
		setPanelVisible(player:GetAttribute(ATTRIBUTE.FlashlightAvailable) == true)
	end)
	player:GetAttributeChangedSignal(ATTRIBUTE.FlashlightEquipped):Connect(function()
		if player:GetAttribute(ATTRIBUTE.FlashlightAvailable) == true then
			setPanelVisible(true)
		end
	end)
	player:GetAttributeChangedSignal(ATTRIBUTE.FlashlightOn):Connect(function()
		if player:GetAttribute(ATTRIBUTE.FlashlightAvailable) == true then
			setPanelVisible(true)
		end
	end)
	setPanelVisible(player:GetAttribute(ATTRIBUTE.FlashlightAvailable) == true)
end

function FlashlightHudController.Start(_self: any)
	createControls()
end

return FlashlightHudController
