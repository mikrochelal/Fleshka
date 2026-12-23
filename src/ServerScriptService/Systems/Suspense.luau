--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local A = require(RS.Shared.GameState).Station
local GameState = require(RS.Shared.GameState)
local H = require(RS.Config.HuntConfig)
local Rules = require(RS.Shared.TrialRules)
local V = script.Parent.Parent.Services
local World = require(V.WorldService)
local Session = require(V.SessionService)
local Journal = require(V.RunJournal)
local Net = require(V.NetService)
local PS = require(V.PlayerService)
local Scene = require(V.SceneService)
local Radio = require(V.SignalQueue)
local Lights = require(script.Parent.FacilityLights)
local Power = require(script.Parent.PowerSystem)
local AI = require(script.Parent.CopyAI)
local Suspense = {}
local seen: { [string]: boolean } = {}
local rooms = 0
local areas: { [string]: boolean } = { A = true }
local elapsed = 0
local lastRoom = 0
local nextEvent = H.Fear.First
local event = 0
local function arrival(p: Player, room: string)
	if not Session.isPlaying() or not PS.getAliveRoot(p) or RS:GetAttribute(A.Escape) then
		return
	end
	local area = string.sub(room, 1, 1)
	if not seen[room] then
		rooms += 1
		seen[room] = true
	end
	if not areas[area] and elapsed >= H.PracticeSeconds and AI.getState() == "Dormant" then
		areas[area] = true
		Scene.play("Sector", nil, nil)
	end
	if AI.getState() == "Dormant" and World.getZone(room) then
		p:SetAttribute(A.Checkpoint, room)
	end
end
local function emergency()
	local events = { "Blackout", "Leak", "Fire" }
	event = event % #events + 1
	local id = events[event]
	local list = {}
	for _, p in Players:GetPlayers() do
		local zone = World.getPlayerZone(p)
		if zone and PS.getAliveRoot(p) then
			table.insert(list, zone)
		end
	end
	Radio.push(id, 2, nil)
	task.delay(3, function()
		if not Session.isPlaying() or RS:GetAttribute(A.Escape) or AI.getState() == "Pursuing" then
			return
		end
		if Scene.play(id, nil, nil) then
			if id == "Blackout" then
				Lights.flickerRooms(list, 3)
			end
			Net.fireAll("Sound", if id == "Fire" then "Alert" else "RadioStatic", nil)
		end
	end)
end
function Suspense.Start(_self: any)
	if not Session.getDescentState() then
		return
	end
	World.zoneEntered:Connect(arrival)
	local previous = ""
	local shown = false
	local chase = false
	local prevAlive = 0
	local multiplier = H.Threat[tostring(RS:GetAttribute(A.Difficulty))] or 1
	local lastVoice = 0
	while task.wait(H.Fear.Step) do
		if not Session.isPlaying() or RS:GetAttribute(A.Escape) then
			continue
		end
		elapsed += H.Fear.Step
		local state: string = tostring(AI.getState())
		local living, total = Journal.count()
		if living == 0 then
			continue
		end
		if prevAlive > 0 and living ~= prevAlive then
			nextEvent = elapsed + H.Fear.Respite
			Radio.push("Rest", 2, nil)
		end
		prevAlive = living
		if previous ~= state then
			if state ~= "Dormant" and elapsed - lastVoice > 8 then
				Radio.push(state, 1, nil)
				lastVoice = elapsed
			end
			if state == "Pursuing" and not chase then
				chase = Scene.play("Chase", nil, nil)
			elseif not shown and state ~= "Dormant" then
				shown = Scene.play("Sighting", nil, nil)
			end
			previous = state
		end
		local unique: { [string]: boolean } = {}
		local groups = 0
		for _, p in Players:GetPlayers() do
			if not PS.getAliveRoot(p) then
				continue
			end
			local zone = World.getPlayerZone(p)
			if zone and not unique[zone] then
				unique[zone] = true
				groups += 1
			end
			local dread = p:GetAttribute(GameState.PlayerAttribute.Dread) or 0
			local calm = Power.isOn() and dread < 0.1
			local sanity = math.clamp(
				(p:GetAttribute(A.Sanity) or 100)
					+ (if calm then 1 else -(0.3 + dread * 2) * multiplier),
				0,
				100
			)
			p:SetAttribute(A.Sanity, sanity)
			if sanity < H.SanityThreshold and math.floor(elapsed) % 26 == 0 then
				Net.fire("Effect", p, "Interference", 0.8)
			end
		end
		local progress = RS:GetAttribute(GameState.OBJECTIVE_ATTRIBUTE) or 0
		local tension =
			Rules.tension(elapsed, progress, total - living, math.max(0, groups - 1), multiplier)
		if elapsed < nextEvent then
			tension = math.max(0, tension - 26)
		end
		RS:SetAttribute(A.Tension, tension)
		if
			tension >= H.Fear.Alert
			and rooms - lastRoom >= H.Fear.RoomGap
			and elapsed >= nextEvent
			and state == "Dormant"
		then
			emergency()
			lastRoom = rooms
			nextEvent = elapsed + H.Fear.Gap
		end
	end
end
return Suspense
