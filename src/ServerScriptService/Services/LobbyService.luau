--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Net = require(script.Parent.NetService)
local PS = require(script.Parent.PlayerService)
local Profile = require(script.Parent.ProfileService)
local Transfer = require(script.Parent.TransferService)
local World = require(script.Parent.LobbyWorld)
local Lobby = {}
type Party = { members: { Player }, level: number, at: number?, busy: boolean }
local parties: { [Player]: Party } = {}
local slots: { [Player]: number } = {}
local function publish()
	local rows = {}
	for p, t in parties do
		if t.members[1] ~= p then
			continue
		end
		local row: any =
			{ leader = p.UserId, level = t.level, at = t.at, busy = t.busy, members = {} }
		for _, q in t.members do
			table.insert(
				row.members,
				{ id = q.UserId, name = q.DisplayName, ready = q:GetAttribute(A.Ready) == true }
			)
		end
		table.insert(rows, row)
	end
	RS:SetAttribute(A.Board, Http:JSONEncode(rows))
end
local function remove(p: Player)
	local t = parties[p]
	if not t then
		return
	end
	t.at = nil
	parties[p] = nil
	p:SetAttribute(A.Ready, false)
	local i = table.find(t.members, p)
	if i then
		table.remove(t.members, i)
	end
	publish()
end
local function everyone(t: Party): boolean
	for _, p in t.members do
		if p.Parent ~= Players or not p:GetAttribute(A.Ready) then
			return false
		end
	end
	return #t.members > 0
end
local function launch(t: Party)
	local at = workspace:GetServerTimeNow() + C.Countdown
	t.at = at
	task.delay(C.Countdown, function()
		if t.at ~= at or not everyone(t) then
			return
		end
		t.at = nil
		t.busy = true
		publish()
		Transfer.launch(
			table.clone(t.members),
			C.Difficulties[t.level],
			function(p: Player, code: string)
				if p.Parent == Players then
					p:SetAttribute(A.Notice, code)
					if code == "Failed" then
						remove(p)
					else
						t.busy = false
						publish()
					end
				end
			end
		)
	end)
end
local function intent(p: Player, action: string, value: string)
	if not p:GetAttribute(A.Profile) or not PS.getAliveRoot(p) then
		return
	end
	local t = parties[p]
	if t and t.busy then
		return
	end
	p:SetAttribute(A.Notice, nil)
	if action == "Setting" and C.Settings[value] then
		local opts = C.Settings[value]
		local data = Http:JSONDecode(p:GetAttribute(A.Profile))
		data[value] = opts[(table.find(opts, data[value]) or 0) % #opts + 1]
		p:SetAttribute(A.Profile, Http:JSONEncode(data))
		p:SetAttribute(A.Badge, data.Badge)
		World.badge(p)
		if t then
			t.at = nil
			p:SetAttribute(A.Ready, false)
		end
	elseif not t then
		if action == "Create" then
			parties[p] = { members = { p }, level = 1, busy = false }
		elseif action == "Join" then
			local other = Players:GetPlayerByUserId(tonumber(value) or 0)
			local group = other and parties[other]
			if
				group
				and group.members[1] == other
				and not group.busy
				and #group.members < C.MaxParty
			then
				group.at = nil
				table.insert(group.members, p)
				parties[p] = group
			end
		end
	elseif action == "Leave" then
		remove(p)
	elseif action == "Ready" then
		t.at = nil
		p:SetAttribute(A.Ready, not p:GetAttribute(A.Ready))
	elseif p == t.members[1] then
		if action == "Level" then
			t.level = t.level % #C.Difficulties + 1
			t.at = nil
			for _, q in t.members do
				q:SetAttribute(A.Ready, false)
			end
		elseif action == "Cancel" then
			t.at = nil
		elseif action == "Start" and not t.at and everyone(t) then
			launch(t)
		end
	end
	publish()
end
function Lobby.boot()
	Players.CharacterAutoLoads = false
	World.build()
	Transfer.listen()
	PS.Start(PS)
	PS.observePlayers(function(p)
		local occupied: { [number]: boolean } = {}
		for _, i in slots do
			occupied[i] = true
		end
		local slot = 0
		while occupied[slot] do
			slot += 1
		end
		if slot >= C.MaxLobbyPlayers then
			p:Kick("Dispatch full")
			return
		end
		slots[p] = slot
		while p.Parent == Players and not Profile.load(p) do
			p:SetAttribute(A.Notice, "Save")
			task.wait(C.RetryDelay)
		end
		if slots[p] then
			World.spawn(p, slot)
			p:SetAttribute(A.Ready, false)
		end
	end)
	PS.playerRemoving:Connect(function(p: Player)
		slots[p] = nil
		local flying = parties[p] and parties[p].busy
		remove(p)
		if not flying then
			Profile.save(p, nil)
		end
	end)
	Net.on("PartyIntent", intent)
	publish()
	while task.wait(1) do
		for p, slot in slots do
			local root = PS.getAliveRoot(p)
			if
				(root and root.Position.Y < -4)
				or (p.Character and not root and p:GetAttribute(A.Ready) ~= nil)
			then
				p:SetAttribute(A.Ready, false)
				if parties[p] then
					parties[p].at = nil
					publish()
				end
				World.spawn(p, slot)
			end
		end
	end
end
return Lobby
