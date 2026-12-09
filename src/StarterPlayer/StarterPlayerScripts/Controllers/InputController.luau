--!strict
-- Player controls beyond Roblox's built-in movement: sprint and flashlight. This module
-- only reports intent to the server; stamina, speed and the light itself are server-owned.
--
--   Keyboard: hold Left Shift to sprint, tap F to draw or stow the flashlight.
--   Gamepad:  hold L3 to sprint, Y to draw or stow the flashlight.
--   Touch:    on-screen buttons (created by HudController) call the functions below.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local GameState = require(Shared:WaitForChild("GameState"))

local SPRINT_KEYS = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 }
local FLASHLIGHT_KEYS = { Enum.KeyCode.F, Enum.KeyCode.ButtonY }

local InputController = {}

local sprintRemote: RemoteEvent? = nil
local flashlightRemote: RemoteEvent? = nil
local sprinting = false
local heldFlashlightKeys: { [Enum.KeyCode]: boolean } = {}
local flashlightFeedback: (() -> ())? = nil
local cursorOwners: { [string]: boolean } = {}
local cursorBound = false
local previousMouseBehavior: Enum.MouseBehavior? = nil
local previousMouseIconEnabled: boolean? = nil

local function hasCursorOwner(): boolean
	return next(cursorOwners) ~= nil
end

-- Modal task interfaces need a visible pointer even while the first-person camera is active.
-- Multiple interfaces can hold the cursor without restoring it prematurely.
function InputController.setCursorUnlocked(owner: string, unlocked: boolean)
	if owner == "" then
		return
	end
	if unlocked then
		if cursorOwners[owner] then
			return
		end
		if not hasCursorOwner() then
			previousMouseBehavior = UserInputService.MouseBehavior
			previousMouseIconEnabled = UserInputService.MouseIconEnabled
		end
		cursorOwners[owner] = true
	else
		cursorOwners[owner] = nil
	end

	if hasCursorOwner() then
		if not cursorBound then
			RunService:BindToRenderStep(
				"TLS_CursorUnlocked",
				Enum.RenderPriority.Last.Value,
				function()
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					UserInputService.MouseIconEnabled = true
				end
			)
			cursorBound = true
		end
		return
	end

	if cursorBound then
		RunService:UnbindFromRenderStep("TLS_CursorUnlocked")
		cursorBound = false
	end
	if previousMouseBehavior then
		UserInputService.MouseBehavior = previousMouseBehavior
	end
	if previousMouseIconEnabled ~= nil then
		UserInputService.MouseIconEnabled = previousMouseIconEnabled
	end
	previousMouseBehavior = nil
	previousMouseIconEnabled = nil
end

-- Reports whether the sprint control is held. Repeated identical values are not re-sent.
function InputController.setSprint(wants: boolean)
	if wants == sprinting then
		return
	end
	sprinting = wants
	if sprintRemote then
		sprintRemote:FireServer(wants)
	end
end

function InputController.isSprintHeld(): boolean
	return sprinting
end

function InputController.toggleFlashlight()
	if
		not flashlightRemote
		or Players.LocalPlayer:GetAttribute(GameState.PlayerAttribute.FlashlightAvailable)
			== false
	then
		return
	end
	if flashlightFeedback then
		flashlightFeedback()
	end
	flashlightRemote:FireServer()
end

function InputController.setFlashlightFeedback(callback: (() -> ())?)
	flashlightFeedback = callback
end

function InputController.Start(_self: any)
	sprintRemote = Net.waitForClientEvent("SprintIntent")
	flashlightRemote = Net.waitForClientEvent("FlashlightToggle")

	UserInputService.InputBegan:Connect(function(input, processed)
		if table.find(FLASHLIGHT_KEYS, input.KeyCode) then
			if heldFlashlightKeys[input.KeyCode] then
				return
			end
			heldFlashlightKeys[input.KeyCode] = true
			-- A focused TextBox must never receive F as a flashlight command.
			if processed or UserInputService:GetFocusedTextBox() then
				return
			end
			InputController.toggleFlashlight()
			return
		end
		-- `processed` is true while typing in chat or pressing a GUI button.
		if processed then
			return
		end
		if table.find(SPRINT_KEYS, input.KeyCode) then
			InputController.setSprint(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if table.find(FLASHLIGHT_KEYS, input.KeyCode) then
			heldFlashlightKeys[input.KeyCode] = nil
		end
		if table.find(SPRINT_KEYS, input.KeyCode) then
			InputController.setSprint(false)
		end
	end)
	-- A new character starts walking on the server, so the local state must match.
	Players.LocalPlayer.CharacterAdded:Connect(function()
		InputController.setSprint(false)
	end)
	-- Losing focus swallows the key release, so stop sprinting explicitly.
	UserInputService.WindowFocusReleased:Connect(function()
		InputController.setSprint(false)
		table.clear(heldFlashlightKeys)
	end)
end

return InputController
