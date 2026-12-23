--!strict
-- The radio receiver (object with Kind = "Radio"). It is dead until the mission script
-- wakes it (once the communications relay is online), then starts receiving; listening plays the scripted transmission to every player: subtitles,
-- timed silences, flickering lights and screen interference.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Transmissions = require(script.Parent.Parent.Data.Transmissions)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local FacilityLights = require(script.Parent.FacilityLights)
local InteractionSystem = require(script.Parent.InteractionSystem)
local WorldProps = require(script.Parent.WorldProps)
local AudioService = require(script.Parent.AudioService)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

type RadioState = "Dead" | "Receiving" | "Playing" | "Finished"

local COLOR_RECEIVING = Color3.fromRGB(70, 170, 185)
local COLOR_IDLE = Color3.fromRGB(90, 96, 100)
local NOISE_RADIUS = 50

local log = Logger.new("Radio")

local RadioSystem = {}

-- Helper function for localized notifications to all players
local function notifyAll(key: string, kind: string, params: { [string]: string }?)
	for _, player in Players:GetPlayers() do
		NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
	end
end

-- Helper function for localized subtitles to all players
local function subtitleAll(
	speaker: string,
	key: string,
	hold: number,
	params: { [string]: string }?
)
	for _, player in Players:GetPlayers() do
		NetService.fire(
			"Subtitle",
			player,
			speaker,
			LocalizationManager.translate(key, params, player),
			hold
		)
	end
end

-- Helper function for localized subtitle to specific player
local function subtitlePlayer(
	player: Player,
	speaker: string,
	key: string,
	hold: number,
	params: { [string]: string }?
)
	NetService.fire(
		"Subtitle",
		player,
		speaker,
		LocalizationManager.translate(key, params, player),
		hold
	)
end

-- Fired once when the first transmission has played to the end.
RadioSystem.finished = Signal.new()

local state: RadioState = "Dead"
local radio: Instance? = nil

-- Plays a transmission to everyone. `origin` is where it is heard from; `room` is the room
-- whose lights react. Yields until it is over.
local Queue = require(script.Parent.Parent.Services.SignalQueue)
function RadioSystem.play(steps: { Transmissions.Step }, origin: Vector3?, room: string?)
	Queue.story(true)
	local ok, err = pcall(function()
		local totalDuration = 0
		for _, step in steps do
			totalDuration += math.max(step.hold, 0)
		end
		if totalDuration > 0 then
			NetService.fireAll("Effect", "SignalSurge", totalDuration)
		end

		for _, step in steps do
			if step.text then
				subtitleAll(step.speaker or "", step.text, step.hold)
			end
			if step.cue then
				if step.cue == "RadioStatic" then
					AudioService.onRadioStatic(origin or Vector3.zero)
				elseif step.cue == "RadioVoice" then
					AudioService.onRadioVoice(origin or Vector3.zero)
				else
					NetService.fireAll("Sound", step.cue, origin)
				end
			end
			if step.interference then
				NetService.fireAll("Effect", "Interference", step.hold)
			end
			if step.flicker and room then
				FacilityLights.flickerRooms({ room }, step.hold)
			end
			task.wait(step.hold)
		end
		return true
	end)
	Queue.story(false)
	if not ok then
		warn("[TLS:Radio]", err)
	end
end

local function setAppearance(text: string, color: Color3, glowing: boolean)
	local part = radio and WorldProps.partOf(radio)
	if radio and part then
		part.Color = color
		part.Material = if glowing then Enum.Material.Neon else Enum.Material.Metal
		WorldProps.setLabel(radio, text, color)
	end
end

-- Brings the receiver to life (called by the mission script). Does nothing if it already is.
function RadioSystem.wake()
	if state ~= "Dead" or not radio then
		return
	end
	state = "Receiving"
	radio:SetAttribute("InteractEnabled", true)
	setAppearance("RECEIVER\nINCOMING SIGNAL", COLOR_RECEIVING, true)
	task.delay(4, function()
		notifyAll("notify.radio.receiver_online", "info")
	end)
end

local function onListen(player: Player, _target: Instance, _id: string)
	local part = radio and WorldProps.partOf(radio)
	if not radio or not part or not SessionService.isPlaying() then
		return
	end
	if state == "Finished" then
		subtitlePlayer(player, "RADIO", "radio.static", 2)
		return
	elseif state ~= "Receiving" then
		return
	end

	state = "Playing"
	log:info(`Transmission started by {player.Name}`)
	radio:SetAttribute("InteractEnabled", false)
	NoiseService.emit(part.Position, NOISE_RADIUS, "RadioTransmission", player)
	RadioSystem.play(Transmissions.FirstContact, part.Position, WorldService.zoneAt(part.Position))

	state = "Finished"
	radio:SetAttribute("ActionText", "Listen again")
	radio:SetAttribute("InteractEnabled", true)
	setAppearance("RECEIVER\nNO SIGNAL", COLOR_IDLE, false)
	RadioSystem.finished:Fire()
end

function RadioSystem.Start(_self: any)
	-- Idempotent registration: RadioSystem.Start may be called in edge cases (e.g. dev hot-reload).
	-- InteractionSystem.registerKind asserts on duplicate, so guard here.
	if not InteractionSystem.isKindRegistered("Radio") then
		InteractionSystem.registerKind("Radio", onListen)
	end

	WorldService.onReady(function()
		WorldProps.ensure()
		radio = WorldProps.get("Radio")
		if not radio then
			log:warn("The radio was not placed: the transmission cannot be played")
			return
		end
		setAppearance("RECEIVER\nOFFLINE", COLOR_IDLE, false)
	end)
end

return RadioSystem
