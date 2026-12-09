--!strict
-- Server-authoritative audio service. Coordinates all gameplay sound playback.
-- Clients receive sound events through NetService ("Sound" event) and play them via AudioController.
--
-- This module contains NO Roblox sound instances. All actual playback happens on clients.
-- The server only decides WHAT to play, WHEN, and WHERE.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioConfig = require(ReplicatedStorage.Config.AudioConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local NetService = require(script.Parent.Parent.Services.NetService)
local SessionService = require(script.Parent.Parent.Services.SessionService)

local log = Logger.new("Audio")

local AudioService = {}

-- Internal: sounds that are currently looping on the server (for state tracking only).
-- We track these so we can stop them cleanly when the session ends or state changes.
type LoopingSound = {
	cueName: string,
	position: Vector3,
	room: string?,
	startedAt: number,
}
local loopingSounds: { LoopingSound } = {}

-- Plays a one-shot sound to all clients (or one client if player provided).
function AudioService.play(cueName: string, position: Vector3?, player: Player?)
	if not AudioConfig.Cues[cueName] then
		log:warn(`Unknown cue "{cueName}"`)
		return
	end
	local cue = AudioConfig.Cues[cueName]
	if cue.id == "" then
		-- Asset not configured yet; skip silently per design.
		return
	end
	if player then
		NetService.fire("Sound", player, cueName, position)
	else
		NetService.fireAll("Sound", cueName, position)
	end
end

-- Starts a looping sound at a position. Returns a handle that can be used to stop it.
function AudioService.startLoop(cueName: string, position: Vector3, room: string?): () -> ()
	if not AudioConfig.Cues[cueName] then
		log:warn(`Unknown cue "{cueName}"`)
		return function() end
	end
	local cue = AudioConfig.Cues[cueName]
	if cue.id == "" or not cue.looped then
		return function() end
	end

	NetService.fireAll("Sound", cueName, position)

	local handle: LoopingSound = {
		cueName = cueName,
		position = position,
		room = room,
		startedAt = os.clock(),
	}
	table.insert(loopingSounds, handle)

	-- Return a stop function
	return function()
		AudioService.stopLoop(handle)
	end
end

-- Stops a looping sound started by startLoop.
function AudioService.stopLoop(handle: LoopingSound)
	local index = table.find(loopingSounds, handle)
	if index then
		table.remove(loopingSounds, index)
		-- Tell clients to stop this specific loop. We use a special cue name pattern.
		NetService.fireAll("Sound", `StopLoop_{handle.cueName}`, handle.position)
	end
end

-- Stops all looping sounds.
function AudioService.stopAllLoops()
	for _, handle in loopingSounds do
		NetService.fireAll("Sound", `StopLoop_{handle.cueName}`, handle.position)
	end
	table.clear(loopingSounds)
end

-- Called when facility power is restored: starts powered ambients, stops emergency ones.
function AudioService.onPowerRestored()
	log:info("Power restored - updating ambient sounds")
	-- The client's AudioController handles ambient start/stop based on phase.
	-- We just notify that power state changed by playing the machinery spin-up.
	local PowerSystem = require(script.Parent.PowerSystem)
	if PowerSystem.isOn() then
		-- Play machinery sound at the power room
		local WorldService = require(script.Parent.Parent.Services.WorldService)
		local powerRoom = WorldService.getZone("B_PowerRoom")
		if powerRoom then
			AudioService.play("Machinery", powerRoom.CFrame.Position)
			AudioService.play("PowerOn", powerRoom.CFrame.Position)
		end
	end
end

-- Called when an objective completes: may trigger specific audio cues.
function AudioService.onObjectiveCompleted(objectiveId: string)
	if objectiveId == "RestorePower" then
		AudioService.onPowerRestored()
	elseif objectiveId == "RestoreSystems" then
		-- Comms coming online
		local WorldService = require(script.Parent.Parent.Services.WorldService)
		local commCenter = WorldService.getZone("D_CommCenter")
		if commCenter then
			AudioService.play("Machinery", commCenter.CFrame.Position)
		end
	elseif objectiveId == "InvestigateRadio" then
		-- Radio receiver activates
		local WorldService = require(script.Parent.Parent.Services.WorldService)
		local monitorRoom = WorldService.getZone("B_MonitorRoom")
		if monitorRoom then
			AudioService.play("RadioStatic", monitorRoom.CFrame.Position)
		end
	elseif objectiveId == "ReachCommCenter" then
		-- Elevator recall
		local WorldService = require(script.Parent.Parent.Services.WorldService)
		local freightElevator = WorldService.getZone("H_FreightElevator")
		if freightElevator then
			AudioService.play("Machinery", freightElevator.CFrame.Position)
		end
	end
end

-- Door audio: called by Doors system when a door opens/closes.
function AudioService.onDoorStateChanged(_doorId: string, position: Vector3, isOpen: boolean)
	if isOpen then
		AudioService.play("DoorOpen", position)
	else
		AudioService.play("DoorClose", position)
	end
end

-- Flashlight audio: called by FlashlightSystem when toggled.
function AudioService.onFlashlightToggled(player: Player, _isOn: boolean)
	-- Play locally for the player only (they know their own flashlight state)
	AudioService.play("FlashlightClick", nil, player)
end

-- Uses the owner's existing pickup/interact recordings at restrained volumes.
function AudioService.onFlashlightEquipped(player: Player, equipped: boolean)
	AudioService.play(if equipped then "FlashlightDraw" else "FlashlightStow", nil, player)
end

-- Battery pickup audio.
function AudioService.onBatteryPickup(player: Player)
	AudioService.play("BatteryPickup", nil, player)
end

-- Breaker panel audio.
function AudioService.onBreakerEngaged(position: Vector3)
	AudioService.play("BreakerEngage", position)
end

function AudioService.onBreakerTripped(position: Vector3)
	AudioService.play("BreakerTrip", position)
end

-- Interaction sound (generic button/lever press).
function AudioService.onInteract(position: Vector3)
	AudioService.play("Interact", position)
end

-- Document interaction sound.
function AudioService.onDocumentOpened(player: Player)
	AudioService.play("DocumentOpen", nil, player)
end

-- Horror sounds triggered by HorrorDirector / CopyAI.
function AudioService.onDistantMetal(position: Vector3)
	AudioService.play("DistantMetal", position)
end

function AudioService.onLightFlicker(position: Vector3)
	AudioService.play("LightFlicker", position)
end

-- THE_COPY sounds
function AudioService.onCopyPresence(position: Vector3)
	AudioService.play("CopyPresence", position)
end

function AudioService.onCopyAlert(position: Vector3)
	AudioService.play("CopyAlert", position)
end

function AudioService.onCopyFootstep(position: Vector3, isRunning: boolean)
	AudioService.play(if isRunning then "CopyFootstepRun" else "CopyFootstepWalk", position)
end

function AudioService.onCopyBreathing(position: Vector3)
	AudioService.play("CopyBreathing", position)
end

function AudioService.onCopyDisappear(position: Vector3)
	AudioService.play("CopyDisappear", position)
end

-- THE_LISTENER sounds
function AudioService.onListenerAlert(position: Vector3)
	AudioService.play("ListenerAlert", position)
end

function AudioService.onListenerFootstep(position: Vector3)
	AudioService.play("ListenerFootstep", position)
end

function AudioService.onListenerHeadTurn(position: Vector3)
	AudioService.play("ListenerHeadTurn", position)
end

function AudioService.onListenerDisappear(position: Vector3)
	AudioService.play("ListenerDisappear", position)
end

-- THE_CRAWLER sounds
function AudioService.onCrawlerCrawl(position: Vector3, isFast: boolean)
	AudioService.play(if isFast then "CrawlerFastCrawl" else "CrawlerCrawl", position)
end

function AudioService.onCrawlerScrape(position: Vector3)
	AudioService.play("CrawlerScrape", position)
end

function AudioService.onCrawlerAmbush(position: Vector3)
	AudioService.play("CrawlerAmbush", position)
end

function AudioService.onCrawlerEmerge(position: Vector3)
	AudioService.play("CrawlerEmerge", position)
end

function AudioService.onCrawlerDisappear(position: Vector3)
	AudioService.play("CrawlerDisappear", position)
end

-- THE_WARDEN sounds
function AudioService.onWardenFootstep(position: Vector3)
	AudioService.play("WardenFootstepHeavy", position)
end

function AudioService.onWardenPatrol(position: Vector3)
	AudioService.play("WardenPatrol", position)
end

function AudioService.onWardenAlert(position: Vector3)
	AudioService.play("WardenAlert", position)
end

function AudioService.onWardenArmorClank(position: Vector3)
	AudioService.play("WardenArmorClank", position)
end

function AudioService.onWardenDisappear(position: Vector3)
	AudioService.play("WardenDisappear", position)
end

function AudioService.onCaught(player: Player)
	AudioService.play("Caught", nil, player)
	AudioService.play("Caught", nil)
end

function AudioService.onFinalSignal(position: Vector3)
	AudioService.play("FinalSignal", position)
end

-- Radio transmission audio (called by RadioSystem).
function AudioService.onRadioStatic(position: Vector3)
	AudioService.play("RadioStatic", position)
end

function AudioService.onRadioVoice(position: Vector3)
	AudioService.play("RadioVoice", position)
end

-- Environment sounds
function AudioService.onPowerRestoredAt(position: Vector3)
	AudioService.play("PowerOn", position)
	AudioService.play("Machinery", position)
end

function AudioService.onPowerFailed(position: Vector3)
	AudioService.play("PowerOff", position)
end

function AudioService.onDoorOpen(position: Vector3)
	AudioService.play("DoorOpen", position)
end

function AudioService.onDoorClose(position: Vector3)
	AudioService.play("DoorClose", position)
end

-- Initializes the audio service: connects to other systems' signals.
function AudioService.Start(_self: any)
	-- Listen for power restoration
	local PowerSystem = require(script.Parent.PowerSystem)
	PowerSystem.restored:Connect(function()
		AudioService.onPowerRestored()
	end)

	-- Listen for objective completion
	local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
	ObjectiveService.completed:Connect(function(objectiveId: string, _nextId: string?)
		AudioService.onObjectiveCompleted(objectiveId)
	end)

	-- Clean up on session end
	SessionService.phaseChanged:Connect(function(phase: string)
		if phase == "Lobby" then
			AudioService.stopAllLoops()
		end
	end)

	log:info("AudioService initialized")
end

return AudioService
