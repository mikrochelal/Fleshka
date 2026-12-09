--!strict
-- Server-authoritative archive keypad. The code remains in ServerScriptService.Data and is
-- revealed to players only through the Personnel Records clue document.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SecurityCodes = require(script.Parent.Parent.Data.SecurityCodes)
local PuzzleConfig = require(ReplicatedStorage.Config.SecurityPuzzleConfig)
local InteractionConfig = require(ReplicatedStorage.Config.InteractionConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local InteractionSystem = require(script.Parent.InteractionSystem)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldProps = require(script.Parent.WorldProps)
local PowerSystem = require(script.Parent.PowerSystem)
local DoorSystem = require(script.Parent.DoorSystem)

type ActiveSession = {
	target: Instance,
	openedAt: number,
}

local PUZZLE_ID = "ArchiveTerminal"
local RESTRICTED_ARCHIVE_DOOR = "Door_F_DocumentArchive_F_RestrictedArchive"

local log = Logger.new("SecurityPuzzle")
local SecurityPuzzle = {}
SecurityPuzzle.solved = Signal.new()

local activeSessions: { [Player]: ActiveSession } = {}
local solved = false

local function notify(player: Player, key: string, kind: string)
	NetService.fire("Notify", player, LocalizationManager.translate(key, nil, player), kind)
end

local function result(player: Player, success: boolean, messageKey: string)
	NetService.fire("KeypadResult", player, PUZZLE_ID, success, messageKey)
end

local function onArchiveTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if not ObjectiveService.isActive("AccessRestrictedArchive") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	if solved then
		notify(player, "notify.interaction_blocked", "info")
		return
	end

	activeSessions[player] = {
		target = target,
		openedAt = os.clock(),
	}
	NetService.fire("OpenKeypad", player, PUZZLE_ID)
end

local function onSubmit(player: Player, puzzleId: string, enteredCode: string)
	if not SessionService.isPlaying() or puzzleId ~= PUZZLE_ID or solved then
		return
	end

	local active = activeSessions[player]
	if not active then
		result(player, false, "keypad.session_expired")
		return
	end
	if not ObjectiveService.isActive("AccessRestrictedArchive") then
		activeSessions[player] = nil
		result(player, false, "keypad.session_expired")
		return
	end
	if os.clock() - active.openedAt > PuzzleConfig.SessionSeconds then
		activeSessions[player] = nil
		result(player, false, "keypad.session_expired")
		return
	end
	if not active.target:IsDescendantOf(Workspace) then
		activeSessions[player] = nil
		result(player, false, "keypad.session_expired")
		return
	end

	local root = PlayerService.getAliveRoot(player)
	local part = WorldProps.partOf(active.target)
	local maxDistance = InteractionConfig.MaxDistance + InteractionConfig.DistanceTolerance
	if not root or not part or (part.Position - root.Position).Magnitude > maxDistance then
		activeSessions[player] = nil
		result(player, false, "keypad.too_far")
		return
	end
	if #enteredCode ~= PuzzleConfig.CodeLength or not enteredCode:match("^%d+$") then
		result(player, false, "keypad.enter_four_digits")
		return
	end

	if enteredCode ~= SecurityCodes.ArchiveAccessCode then
		NoiseService.emit(
			part.Position,
			PuzzleConfig.FailureNoiseRadius,
			"WrongArchiveCode",
			player
		)
		log:info(player.Name .. " entered an incorrect archive code")
		result(player, false, "keypad.wrong_code")
		return
	end

	solved = true
	activeSessions[player] = nil
	part.Color = Color3.fromRGB(70, 170, 120)
	WorldProps.setState(active.target, "Unlocked", Color3.fromRGB(70, 170, 120))
	WorldProps.setLabel(active.target, "ARCHIVE CLEARANCE\nGRANTED", Color3.fromRGB(70, 170, 120))
	if DoorSystem.hasDoor(RESTRICTED_ARCHIVE_DOOR) then
		DoorSystem.unlockAndOpen(RESTRICTED_ARCHIVE_DOOR)
	end

	log:info(player.Name .. " cleared archive security")
	result(player, true, "keypad.unlocked")
	SecurityPuzzle.solved:Fire(player)
end

function SecurityPuzzle.Start(_self: any)
	InteractionSystem.registerKind("ArchiveTerminal", onArchiveTerminal)
	NetService.on("SubmitKeypad", onSubmit)
	Players.PlayerRemoving:Connect(function(player)
		activeSessions[player] = nil
	end)
end

return SecurityPuzzle
