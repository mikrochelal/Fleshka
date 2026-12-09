--!strict
-- Radio frequency tuning interface: visual dial, signal strength meter, and calibration
-- feedback. Opened when interacting with a Radio or RadioDesk (Kind attribute).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Logger = require(Shared:WaitForChild("Logger"))
local LocalizationManager = require(Shared:WaitForChild("LocalizationManager"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local CLOSE_ACTION = "TLS_CloseRadio"
local TUNE_ACTION = "TLS_TuneRadio"
local CALIBRATE_ACTION = "TLS_CalibrateRadio"

local log = Logger.new("RadioInterface")

local RadioInterfaceController = {}

-- UI references
local screen: ScreenGui?
local dim: Frame?
local panel: Frame?
local frequencyDial: Frame?
local dialNeedle: Frame?
local signalMeter: Frame?
local signalBars: { Frame } = {}
local frequencyDisplay: TextLabel?
local statusLabel: TextLabel?
local calibrateButton: TextButton?
local closeButton: TextButton?

-- State
local isOpen = false
local currentFrequency = 0
local targetFrequency = 0
local signalStrength = 0
local isCalibrated = false
local isCalibrating = false
local currentRadioId = ""
local dialRotation = 0
local tuneConnection: RBXScriptConnection?
local meterConnection: RBXScriptConnection?
local transitionId = 0

-- Frequency range (MHz)
local MIN_FREQ = 88.0
local MAX_FREQ = 108.0
local CALIBRATION_FREQ = 94.5 -- The "correct" frequency for the puzzle
local FREQ_SENSITIVITY = 0.5 -- MHz per input step

-- Converts frequency to needle rotation (-135 to +135 degrees)
local function frequencyToRotation(freq: number): number
	local normalized = (freq - MIN_FREQ) / (MAX_FREQ - MIN_FREQ)
	return math.clamp(normalized * 270 - 135, -135, 135)
end

-- Converts needle rotation to frequency
local function rotationToFrequency(rot: number): number
	local normalized = (math.clamp(rot, -135, 135) + 135) / 270
	return MIN_FREQ + normalized * (MAX_FREQ - MIN_FREQ)
end

-- Updates the needle position
local function updateNeedle()
	if not dialNeedle then
		return
	end
	local targetRot = frequencyToRotation(currentFrequency)
	TweenService
		:Create(dialNeedle, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Rotation = targetRot,
		})
		:Play()
end

-- Updates the frequency display text
local function updateFrequencyDisplay()
	if not frequencyDisplay then
		return
	end
	frequencyDisplay.Text = string.format("%.2f MHz", currentFrequency)

	-- Color based on proximity to calibration frequency
	local diff = math.abs(currentFrequency - CALIBRATION_FREQ)
	if diff < 0.1 then
		frequencyDisplay.TextColor3 = Theme.Color.Accent
	elseif diff < 0.5 then
		frequencyDisplay.TextColor3 = Color3.fromRGB(220, 160, 30)
	else
		frequencyDisplay.TextColor3 = Theme.Color.Text
	end
end

-- Updates signal strength bars
local function updateSignalMeter()
	if not signalMeter or #signalBars == 0 then
		return
	end

	-- Signal strength based on frequency proximity
	local diff = math.abs(currentFrequency - CALIBRATION_FREQ)
	local strength = math.clamp(1 - (diff / 2.0), 0, 1)
	signalStrength = strength

	for i, bar in signalBars do
		local threshold = (i - 1) / 4
		local active = strength > threshold

		if active then
			local intensity = (strength - threshold) * 4
			TweenService:Create(bar, TweenInfo.new(0.15), {
				BackgroundTransparency = 0.1,
				BackgroundColor3 = Theme.Color.Accent,
			}):Play()
			local stroke = bar:FindFirstChild("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.15), {
					Transparency = 0.2,
				}):Play()
			end
		else
			TweenService:Create(bar, TweenInfo.new(0.15), {
				BackgroundTransparency = 0.5,
				BackgroundColor3 = Theme.Color.Panel,
			}):Play()
			local stroke = bar:FindFirstChild("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.15), {
					Transparency = 0.7,
				}):Play()
			end
		end
	end

	-- Update status text
	if statusLabel then
		if isCalibrated then
			statusLabel.Text = LocalizationManager.translate("radio_ui.calibrated")
			statusLabel.TextColor3 = Theme.Color.Accent
		elseif strength > 0.8 then
			statusLabel.Text = LocalizationManager.translate("radio_ui.strong_signal")
			statusLabel.TextColor3 = Color3.fromRGB(220, 160, 30)
			if calibrateButton then
				calibrateButton.Visible = true
			end
		elseif strength > 0.4 then
			statusLabel.Text = LocalizationManager.translate("radio_ui.weak_signal")
			statusLabel.TextColor3 = Theme.Color.Text
			if calibrateButton then
				calibrateButton.Visible = false
			end
		else
			statusLabel.Text = LocalizationManager.translate("radio_ui.no_signal")
			statusLabel.TextColor3 = Theme.Color.Dim
			if calibrateButton then
				calibrateButton.Visible = false
			end
		end
	end
end

-- Handles tuning input (keyboard/gamepad)
local function handleTuneInput(
	actionName: string,
	inputState: Enum.UserInputState,
	_inputObject: InputObject
)
	if not isOpen or isCalibrating then
		return Enum.ContextActionResult.Pass
	end

	if inputState == Enum.UserInputState.Begin or inputState == Enum.UserInputState.Change then
		local delta = 0
		-- Right/DPadRight = increase frequency, Left/DPadLeft = decrease
		if actionName == TUNE_ACTION .. "_Right" then
			delta = FREQ_SENSITIVITY
		elseif actionName == TUNE_ACTION .. "_Left" then
			delta = -FREQ_SENSITIVITY
		end

		currentFrequency = math.clamp(currentFrequency + delta, MIN_FREQ, MAX_FREQ)
		updateNeedle()
		updateFrequencyDisplay()
		updateSignalMeter()
	end
	return Enum.ContextActionResult.Sink
end

-- Closes the radio interface
local function close()
	if not isOpen then
		return
	end
	transitionId += 1
	local closingId = transitionId
	isOpen = false

	ContextActionService:UnbindAction(CLOSE_ACTION)
	ContextActionService:UnbindAction(TUNE_ACTION .. "_Right")
	ContextActionService:UnbindAction(TUNE_ACTION .. "_Left")
	if tuneConnection then
		tuneConnection:Disconnect()
	end

	Theme.tween(dim, 0.15, { BackgroundTransparency = 1 })
	Theme.tween(panel, 0.2, { Position = UDim2.fromScale(0.5, 0.6) })
	task.delay(0.25, function()
		if transitionId ~= closingId then
			return
		end
		if screen then
			screen.Enabled = false
		end
		InputController.setCursorUnlocked("Radio", false)
	end)
end

-- Calibration action
local function onCalibrate()
	if isCalibrating or isCalibrated then
		return
	end
	isCalibrating = true

	if calibrateButton then
		calibrateButton.Text = LocalizationManager.translate("radio_ui.calibrating")
		calibrateButton.BackgroundColor3 = Color3.fromRGB(220, 160, 30)
		calibrateButton.AutoButtonColor = false
	end

	-- Simulate calibration process
	task.delay(1.5, function()
		if not isOpen then
			return
		end

		local diff = math.abs(currentFrequency - CALIBRATION_FREQ)
		if diff < 0.15 then
			-- Success
			isCalibrated = true
			isCalibrating = false
			if calibrateButton then
				calibrateButton.Text = LocalizationManager.translate("radio_ui.calibrated_btn")
				calibrateButton.BackgroundColor3 = Theme.Color.Accent
			end
			if statusLabel then
				statusLabel.Text = LocalizationManager.translate("radio_ui.frequency_locked")
				statusLabel.TextColor3 = Theme.Color.Accent
			end

			-- Notify server
			local netFolder = ReplicatedStorage:FindFirstChild(Net.FOLDER_NAME)
			if netFolder then
				local event = netFolder:FindFirstChild("RadioCalibrate")
				if event then
					event:FireServer(currentRadioId, currentFrequency)
				end
			end

			-- Play success effect
			local notifyEvent = netFolder and netFolder:FindFirstChild("Notify")
			if notifyEvent then
				notifyEvent:FireServer(
					LocalizationManager.translate(
						"radio_ui.calibrated_notify",
						{ freq = string.format("%.2f MHz", currentFrequency) }
					),
					"objective"
				)
			end
		else
			-- Failed
			isCalibrating = false
			if calibrateButton then
				calibrateButton.Text = LocalizationManager.translate("radio_ui.calibrate_btn")
				calibrateButton.BackgroundColor3 = Theme.Color.Accent
				calibrateButton.AutoButtonColor = true
			end
			if statusLabel then
				statusLabel.Text = LocalizationManager.translate("radio_ui.calibration_failed")
				statusLabel.TextColor3 = Theme.Color.Warning
			end
			task.delay(2, function()
				if statusLabel and not isCalibrated then
					updateSignalMeter()
				end
			end)
		end
	end)
end

-- Builds the radio UI
local function build()
	local playerGui = game.Players.LocalPlayer:WaitForChild("PlayerGui")

	screen = Theme.screen("TLS_RadioInterface", 60)
	screen.Enabled = false

	dim = Theme.make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Black,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
	}, screen)

	-- Main panel (centered, industrial look)
	panel = Theme.make("Frame", {
		Name = "RadioPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 380),
		BackgroundColor3 = Theme.Color.Panel,
		BorderSizePixel = 0,
	}, screen)
	Theme.corner(panel, 12)
	Theme.border(panel, Theme.Color.Accent, 0.4)
	Theme.padding(panel, 24, 20)

	-- Title
	Theme.make("TextLabel", {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		Font = Theme.Font.Bold,
		TextSize = 22,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = LocalizationManager.translate("radio_ui.title"),
	}, panel)

	-- Frequency display (top)
	local freqFrame = Theme.make("Frame", {
		Name = "FrequencyDisplay",
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = Theme.Color.PanelLight,
		BorderSizePixel = 0,
	}, panel)
	Theme.corner(freqFrame, 8)
	Theme.border(freqFrame, Theme.Color.Accent, 0.3)

	frequencyDisplay = Theme.make("TextLabel", {
		Name = "FrequencyValue",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Theme.Font.Mono,
		TextSize = 36,
		TextColor3 = Theme.Color.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "94.50 MHz",
	}, freqFrame)

	-- Frequency dial (center)
	local dialFrame = Theme.make("Frame", {
		Name = "DialFrame",
		Position = UDim2.fromOffset(0, 110),
		Size = UDim2.new(0.55, -12, 1, -180),
		BackgroundTransparency = 1,
	}, panel)

	frequencyDial = Theme.make("Frame", {
		Name = "FrequencyDial",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(220, 220),
		BackgroundColor3 = Theme.Color.PanelLight,
		BorderSizePixel = 0,
	}, dialFrame)
	Theme.corner(frequencyDial, UDim.new(1, 0))
	Theme.border(frequencyDial, Theme.Color.Accent, 0.3)

	-- Dial markings
	for i = 0, 11 do
		local angle = math.rad(i * 30 - 90)
		local isMajor = i % 3 == 0
		local mark = Theme.make("Frame", {
			Name = `Mark_{i}`,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.42, 0.5 + math.sin(angle) * 0.42),
			Size = UDim2.fromOffset(isMajor and 3 or 1, isMajor and 18 or 10),
			BackgroundColor3 = Theme.Color.Text,
			BackgroundTransparency = isMajor and 0 or 0.5,
			BorderSizePixel = 0,
			Rotation = i * 30,
			ZIndex = 2,
		}, frequencyDial)
		Theme.corner(mark, 1)

		if isMajor then
			local freq = MIN_FREQ + (MAX_FREQ - MIN_FREQ) * (i / 12)
			local label = Theme.make("TextLabel", {
				Name = `Label_{i}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(
					0.5 + math.cos(angle) * 0.58,
					0.5 + math.sin(angle) * 0.58
				),
				Size = UDim2.fromOffset(40, 20),
				BackgroundTransparency = 1,
				Font = Theme.Font.Mono,
				TextSize = 11,
				TextColor3 = Theme.Color.Dim,
				Text = string.format("%.1f", freq),
				Rotation = -i * 30,
				ZIndex = 3,
			}, frequencyDial)
		end
	end

	-- Dial needle (rotates to show current frequency)
	dialNeedle = Theme.make("Frame", {
		Name = "Needle",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(3, 95),
		BackgroundColor3 = Theme.Color.Warning,
		BorderSizePixel = 0,
		Rotation = 0,
		ZIndex = 4,
	}, frequencyDial)
	Theme.corner(dialNeedle, 2)

	-- Center cap
	Theme.make("Frame", {
		Name = "Cap",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Theme.Color.Text,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, frequencyDial)
	Theme.corner(
		Theme.make("Frame", {
			Name = "CapInner",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Color.Accent,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, frequencyDial),
		UDim.new(1, 0)
	)

	-- Signal strength meter (right side)
	local meterFrame = Theme.make("Frame", {
		Name = "MeterFrame",
		Position = UDim2.fromScale(0.55, 110 / 380),
		Size = UDim2.new(0.45, -12, 1, -180),
		BackgroundTransparency = 1,
	}, panel)

	local meterTitle = Theme.make("TextLabel", {
		Name = "MeterTitle",
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Font = Theme.Font.Medium,
		TextSize = 14,
		TextColor3 = Theme.Color.Dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = LocalizationManager.translate("radio_ui.signal_strength"),
	}, meterFrame)

	signalMeter = Theme.make("Frame", {
		Name = "SignalMeter",
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -90),
		BackgroundColor3 = Theme.Color.PanelLight,
		BorderSizePixel = 0,
	}, meterFrame)
	Theme.corner(signalMeter, 8)
	Theme.border(signalMeter, Theme.Color.Accent, 0.2)

	-- Signal bars (5 bars)
	local barLayout = Theme.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 6),
	}, signalMeter)
	Theme.padding(signalMeter, 20, 16)

	for i = 1, 5 do
		local bar = Theme.make("Frame", {
			Name = `Bar_{i}`,
			Size = UDim2.new(0.6, 0, 0, 22),
			BackgroundColor3 = Theme.Color.Panel,
			BorderSizePixel = 0,
			BackgroundTransparency = 0.3,
		}, signalMeter)
		Theme.corner(bar, 4)
		Theme.border(bar, Theme.Color.Accent, 0.5)
		signalBars[i] = bar
	end

	-- Status label
	statusLabel = Theme.make("TextLabel", {
		Name = "StatusLabel",
		Position = UDim2.fromOffset(0, -40),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Font = Theme.Font.Medium,
		TextSize = 14,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = LocalizationManager.translate("radio_ui.no_signal"),
	}, meterFrame)

	-- Calibrate button
	calibrateButton = Theme.make("TextButton", {
		Name = "CalibrateButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(200, 44),
		BackgroundColor3 = Theme.Color.Accent,
		AutoButtonColor = true,
		Font = Theme.Font.Bold,
		TextSize = 16,
		TextColor3 = Theme.Color.Black,
		Text = LocalizationManager.translate("radio_ui.calibrate_btn"),
		Visible = false,
	}, panel)
	Theme.corner(calibrateButton, 8)

	-- Close button
	closeButton = Theme.make("TextButton", {
		Name = "CloseButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -10),
		Size = UDim2.fromOffset(100, 36),
		BackgroundColor3 = Theme.Color.PanelLight,
		AutoButtonColor = true,
		Font = Theme.Font.Medium,
		TextSize = 14,
		TextColor3 = Theme.Color.Text,
		Text = LocalizationManager.translate("radio_ui.close_btn"),
	}, panel)
	Theme.corner(closeButton, 6)
	Theme.border(closeButton, Theme.Color.Dim, 0.5)

	-- Button events
	calibrateButton.Activated:Connect(onCalibrate)
	closeButton.Activated:Connect(close)

	Theme.autoScale(panel)
	Theme.autoScale(dim)
end

-- Opens the radio interface
local function open(radioId: string)
	if isOpen then
		return
	end
	transitionId += 1
	isOpen = true
	currentRadioId = radioId
	currentFrequency = MIN_FREQ + math.random() * (MAX_FREQ - MIN_FREQ)
	isCalibrated = false
	isCalibrating = false

	if not screen then
		build()
	end

	screen.Enabled = true
	InputController.setCursorUnlocked("Radio", true)
	dim.BackgroundTransparency = 1
	panel.Position = UDim2.fromScale(0.5, 0.6)
	Theme.tween(dim, 0.2, { BackgroundTransparency = 0.4 })
	Theme.tween(panel, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)

	updateNeedle()
	updateFrequencyDisplay()
	updateSignalMeter()

	-- Bind tuning controls
	ContextActionService:BindAction(
		TUNE_ACTION .. "_Right",
		handleTuneInput,
		false,
		Enum.KeyCode.Right,
		Enum.KeyCode.DPadRight
	)
	ContextActionService:BindAction(
		TUNE_ACTION .. "_Left",
		handleTuneInput,
		false,
		Enum.KeyCode.Left,
		Enum.KeyCode.DPadLeft
	)
	ContextActionService:BindAction(CLOSE_ACTION, function(_name, state)
		if state == Enum.UserInputState.Begin then
			close()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.X, Enum.KeyCode.ButtonB)

	-- Also bind mouse wheel for tuning
	tuneConnection = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			currentFrequency =
				math.clamp(currentFrequency - input.Position.Z * 0.1, MIN_FREQ, MAX_FREQ)
			updateNeedle()
			updateFrequencyDisplay()
			updateSignalMeter()
		end
	end)
end

function RadioInterfaceController.Start(_self: any)
	build()

	-- Listen for server event to open radio
	Net.waitForServerEvent("OpenRadio").OnClientEvent:Connect(function(radioId: any)
		if type(radioId) == "string" then
			open(radioId)
		end
	end)

	-- Listen for server calibration result (if server-authoritative)
	Net.waitForServerEvent("RadioCalibrationResult").OnClientEvent
		:Connect(function(success: boolean, freq: number)
			if isOpen then
				if success then
					isCalibrated = true
					currentFrequency = freq
					updateNeedle()
					updateFrequencyDisplay()
					updateSignalMeter()
				else
					-- Reset on failure
					isCalibrated = false
					if calibrateButton then
						calibrateButton.Text =
							LocalizationManager.translate("radio_ui.calibrate_btn")
						calibrateButton.BackgroundColor3 = Theme.Color.Accent
						calibrateButton.AutoButtonColor = true
					end
				end
			end
		end)

	log:info("RadioInterfaceController started")
end

return RadioInterfaceController
