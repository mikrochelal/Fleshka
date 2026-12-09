--!strict
-- Touch-friendly archive keypad. The server owns the code and validates every submission.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local LocalizationManager = require(Shared:WaitForChild("LocalizationManager"))
local PuzzleConfig = require(ReplicatedStorage.Config.SecurityPuzzleConfig)
local Theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local PUZZLE_ID = "ArchiveTerminal"
local CODE_LENGTH = PuzzleConfig.CodeLength

local KeypadController = {}

local screen: ScreenGui
local entryDisplay: TextLabel
local statusLabel: TextLabel
local submitRemote: RemoteEvent

local activePuzzle = ""
local enteredDigits = ""
local waitingForResult = false

local function updateDisplay()
	entryDisplay.Text = string.rep("●", #enteredDigits)
		.. string.rep("—", CODE_LENGTH - #enteredDigits)
end

local function close()
	if screen then
		screen.Enabled = false
	end
	InputController.setCursorUnlocked("ArchiveKeypad", false)
	activePuzzle = ""
	enteredDigits = ""
	waitingForResult = false
end

local function makeButton(
	text: string,
	parent: Instance,
	layoutOrder: number,
	size: UDim2,
	callback: () -> ()
): TextButton
	local button: TextButton = Theme.make("TextButton", {
		LayoutOrder = layoutOrder,
		Size = size,
		BackgroundColor3 = Theme.Color.PanelLight,
		AutoButtonColor = true,
		Font = Theme.Font.Bold,
		TextSize = 17,
		TextColor3 = Theme.Color.Text,
		Text = text,
	}, parent)
	Theme.corner(button, 7)
	Theme.border(button, Theme.Color.Dim, 0.55)
	button.Activated:Connect(callback)
	return button
end

local function pressDigit(digit: string)
	if waitingForResult or #enteredDigits >= CODE_LENGTH then
		return
	end
	enteredDigits ..= digit
	updateDisplay()
end

local function submit()
	if waitingForResult or activePuzzle ~= PUZZLE_ID then
		return
	end
	if #enteredDigits ~= CODE_LENGTH then
		statusLabel.Text = LocalizationManager.translate("keypad.enter_four_digits")
		return
	end
	waitingForResult = true
	statusLabel.Text = LocalizationManager.translate("keypad.checking")
	submitRemote:FireServer(activePuzzle, enteredDigits)
end

local function build()
	screen = Theme.screen("TLS_ArchiveKeypad", 40)
	screen.Enabled = false

	local dim: Frame = Theme.make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Black,
		BackgroundTransparency = 0.38,
		BorderSizePixel = 0,
		Active = true,
	}, screen)

	local panel: Frame = Theme.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 480),
		BackgroundColor3 = Theme.Color.Panel,
		BorderSizePixel = 0,
	}, dim)
	Theme.corner(panel, 12)
	Theme.border(panel, Theme.Color.Accent, 0.25)
	Theme.padding(panel, 18, 14)

	Theme.make("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		Font = Theme.Font.Bold,
		TextSize = 19,
		TextColor3 = Theme.Color.Accent,
		Text = LocalizationManager.translate("keypad.archive_title"),
	}, panel)

	Theme.make("TextLabel", {
		Name = "Instruction",
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		Font = Theme.Font.Regular,
		TextSize = 14,
		TextColor3 = Theme.Color.Dim,
		TextWrapped = true,
		Text = LocalizationManager.translate("keypad.instruction"),
	}, panel)

	entryDisplay = Theme.make("TextLabel", {
		Name = "CodeDisplay",
		Position = UDim2.fromOffset(0, 82),
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = Theme.Color.Black,
		BackgroundTransparency = 0.18,
		Font = Theme.Font.Mono,
		TextSize = 28,
		TextColor3 = Theme.Color.Text,
		Text = "",
	}, panel)
	Theme.corner(entryDisplay, 6)
	Theme.border(entryDisplay, Theme.Color.Dim, 0.65)

	statusLabel = Theme.make("TextLabel", {
		Name = "Status",
		Position = UDim2.fromOffset(0, 140),
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Font = Theme.Font.Medium,
		TextSize = 13,
		TextColor3 = Theme.Color.Text,
		TextWrapped = true,
		Text = "",
	}, panel)

	local grid: Frame = Theme.make("Frame", {
		Name = "Digits",
		Position = UDim2.fromOffset(0, 178),
		Size = UDim2.new(1, 0, 0, 188),
		BackgroundTransparency = 1,
	}, panel)
	Theme.make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.new(1 / 3, -8, 0, 41),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	for digit = 1, 9 do
		local value = tostring(digit)
		makeButton(value, grid, digit, UDim2.new(), function()
			pressDigit(value)
		end)
	end
	makeButton(LocalizationManager.translate("keypad.clear"), grid, 10, UDim2.new(), function()
		if not waitingForResult then
			enteredDigits = ""
			updateDisplay()
		end
	end)
	makeButton("0", grid, 11, UDim2.new(), function()
		pressDigit("0")
	end)
	makeButton(LocalizationManager.translate("keypad.backspace"), grid, 12, UDim2.new(), function()
		if not waitingForResult then
			enteredDigits = string.sub(enteredDigits, 1, -2)
			updateDisplay()
		end
	end)

	local submitButton = makeButton(
		LocalizationManager.translate("keypad.submit"),
		panel,
		1,
		UDim2.new(0.58, -4, 0, 40),
		submit
	)
	submitButton.Name = "Submit"
	submitButton.Position = UDim2.new(0, 0, 1, -54)
	submitButton.BackgroundColor3 = Theme.Color.Accent
	submitButton.TextColor3 = Theme.Color.Black

	local closeButton = makeButton(
		LocalizationManager.translate("keypad.cancel"),
		panel,
		2,
		UDim2.new(0.42, -4, 0, 40),
		close
	)
	closeButton.Name = "Close"
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, 0, 1, -54)

	updateDisplay()
	Theme.autoScale(screen)
end

function KeypadController.Start(_self: any)
	build()
	submitRemote = Net.waitForClientEvent("SubmitKeypad")

	Net.waitForServerEvent("OpenKeypad").OnClientEvent:Connect(function(puzzleId: any)
		if puzzleId ~= PUZZLE_ID then
			return
		end
		activePuzzle = puzzleId
		enteredDigits = ""
		waitingForResult = false
		statusLabel.Text = LocalizationManager.translate("keypad.instruction")
		updateDisplay()
		screen.Enabled = true
		InputController.setCursorUnlocked("ArchiveKeypad", true)
	end)

	Net.waitForServerEvent("KeypadResult").OnClientEvent
		:Connect(function(puzzleId: any, success: any, messageKey: any)
			if
				puzzleId ~= activePuzzle
				or type(success) ~= "boolean"
				or type(messageKey) ~= "string"
			then
				return
			end
			waitingForResult = false
			statusLabel.Text = LocalizationManager.translate(messageKey)
			if success then
				task.delay(0.8, close)
			else
				enteredDigits = ""
				updateDisplay()
			end
		end)
end

return KeypadController
