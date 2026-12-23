--!strict
-- Plays the sounds named in Config/AudioConfig. A cue whose asset id is empty is skipped
-- without any warning, so the game runs correctly before audio assets have been chosen.
--
-- Looping sounds started by the server (via AudioService.startLoop) can be stopped with
-- a "StopLoop_<cueName>" message from the server.
--
-- Robust error handling: Sound creation/playback is wrapped in pcall to prevent any
-- audio failure from breaking gameplay. Invalid asset IDs are logged once per session.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local AudioConfig = require(Config:WaitForChild("AudioConfig"))
local GameState = require(Shared:WaitForChild("GameState"))
local Net = require(Shared:WaitForChild("Net"))
local SessionController = require(script.Parent:WaitForChild("SessionController"))

local UI = require(script.Parent.StationUI)
local AudioController = {}

local ambient: { Sound } = {}
-- Active looping sounds keyed by cue name + position hash (for multiple instances).
local loopingSounds: { [string]: Sound } = {}

-- Tracks which cues have logged a missing/invalid asset warning this session (prevents spam).
local warnedCues: { [string]: boolean } = {}

-- Debounce table to prevent duplicate playback of the same cue at the same position
-- within a short window (e.g., rapid door open/close).
local playbackDebounce: { [string]: number } = {}
local DEBOUNCE_WINDOW = 0.15 -- seconds

local function newSound(cue: AudioConfig.Cue, parent: Instance): Sound?
	-- Validate cue.id before creating Sound - must be non-empty string
	if not cue.id or cue.id == "" then
		return nil
	end
	local success, sound = pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = cue.id
		s.Volume = cue.volume
			* UI.scale(
				if cue.looped
					then "Music"
					elseif cue == AudioConfig.Cues.RadioVoice then "Voice"
					else "Effects"
			)
		s.Looped = cue.looped == true
		if cue.rollOff then
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMaxDistance = cue.rollOff
		end
		s.Parent = parent
		return s
	end)
	if not success then
		warn(`[AudioController] Failed to create Sound for cue id "{cue.id}": {sound}`)
		return nil
	end
	return sound
end

local function positionKey(position: Vector3): string
	return `{math.floor(position.X)},{math.floor(position.Y)},{math.floor(position.Z)}`
end

-- Checks and updates debounce for a cue at a position.
-- Returns true if playback should proceed, false if debounced.
local function checkDebounce(cueName: string, position: Vector3?): boolean
	local key = cueName .. (position and ("_" .. positionKey(position)) or "")
	local now = os.clock()
	local lastPlay = playbackDebounce[key]
	if lastPlay and now - lastPlay < DEBOUNCE_WINDOW then
		return false
	end
	playbackDebounce[key] = now
	return true
end

-- Logs a missing/invalid asset warning once per session per cue.
local function warnOnce(cueName: string, cueId: string)
	if not warnedCues[cueName] then
		warn(
			`[AudioController] Cue "{cueName}" has invalid/empty asset id ("{cueId}") — skipping playback.`
		)
		warnedCues[cueName] = true
	end
end

-- Plays a cue: at a point in the world when a position is given, otherwise everywhere.
function AudioController.play(name: string, position: Vector3?)
	-- Handle stop-loop messages from the server.
	if name:sub(1, 9) == "StopLoop_" then
		local cueName = name:sub(10)
		local key = cueName .. (position and ("_" .. positionKey(position)) or "")
		local sound = loopingSounds[key]
		if sound then
			sound:Stop()
			sound:Destroy()
			loopingSounds[key] = nil
		end
		return
	end

	local cue = AudioConfig.Cues[name]
	if not cue or cue.id == "" then
		if cue then
			warnOnce(name, cue.id)
		end
		return
	end

	-- Debounce: prevent duplicate rapid playback (e.g., door open/close spam)
	if not checkDebounce(name, position) then
		return
	end

	local function playWithErrorHandling(sound: Sound, isLooped: boolean, holder: Instance?)
		local success, err = pcall(function()
			sound:Play()
		end)
		if not success then
			warn(`[AudioController] Failed to play cue "{name}": {err}`)
			sound:Destroy()
			if holder then
				holder:Destroy()
			end
			return false
		end
		if not isLooped then
			sound.Ended:Once(function()
				sound:Destroy()
			end)
			if holder then
				Debris:AddItem(holder, 20)
			end
		end
		return true
	end

	if position then
		-- A sound needs a part to be positional; the holder removes itself afterwards.
		local holder = Instance.new("Attachment")
		holder.WorldPosition = position
		holder.Parent = Workspace.Terrain
		local sound = newSound(cue, holder)
		if not sound then
			holder:Destroy()
			return
		end
		if cue.looped then
			local key = name .. "_" .. positionKey(position)
			loopingSounds[key] = sound
		end
		playWithErrorHandling(sound, cue.looped == true, holder)
	else
		local sound = newSound(cue, SoundService)
		if not sound then
			return
		end
		playWithErrorHandling(sound, false, nil)
	end
end

local function setAmbient(playing: boolean)
	if playing and #ambient == 0 then
		for _, cue in AudioConfig.Ambient do
			if cue.id ~= "" then
				local sound = newSound(cue, SoundService)
				if sound then
					local success, err = pcall(function()
						sound:Play()
					end)
					if success then
						table.insert(ambient, sound)
					else
						warn(`[AudioController] Failed to play ambient cue: {err}`)
						sound:Destroy()
					end
				end
			end
		end
	elseif not playing then
		for _, sound in ambient do
			sound:Destroy()
		end
		table.clear(ambient)
	end
end

function AudioController.Start(_self: any)
	Net.waitForServerEvent("RadioNoise").OnClientEvent:Connect(function(amount: number)
		local snd = newSound(AudioConfig.Cues.RadioStatic, SoundService)
		if not snd then
			return
		end
		snd.Volume *= amount * 0.48
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain = -15 * amount
		eq.LowGain = -12
		eq.Parent = snd
		local d = Instance.new("DistortionSoundEffect")
		d.Level = amount * 0.23
		d.Parent = snd
		local echo = Instance.new("EchoSoundEffect")
		echo.Delay = 0.18
		echo.Feedback = 0.22
		echo.Parent = snd
		local reverb = Instance.new("ReverbSoundEffect")
		reverb.DecayTime = 1.5
		reverb.Parent = snd
		snd:Play()
		Debris:AddItem(snd, 3.3)
	end)
	Net.waitForServerEvent("Sound").OnClientEvent:Connect(function(name: any, position: any)
		if type(name) == "string" then
			AudioController.play(name, if typeof(position) == "Vector3" then position else nil)
		end
	end)

	local function onPhase(phase: GameState.Phase)
		setAmbient(phase == GameState.Phase.Playing or phase == GameState.Phase.Finale)
	end
	SessionController.phaseChanged:Connect(onPhase)
	onPhase(SessionController.getPhase())
end

return AudioController
