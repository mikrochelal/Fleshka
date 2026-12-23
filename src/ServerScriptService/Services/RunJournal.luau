--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local A = require(RS.Shared.GameState).Station
local World = require(script.Parent.WorldService)
local PS = require(script.Parent.PlayerService)
local Rules = require(RS.Shared.RunRules)
local Profile = require(script.Parent.ProfileService)
local Transfer = require(script.Parent.TransferService)
local C = require(RS.Config.StationConfig)
local Journal = {}
local records: { [number]: any } = {}
local log: { any } = {}
local started = 0
local finished = false
local saved: { [Player]: boolean } = {}
local last: { [number]: any } = {}
function Journal.begin()
	if started > 0 then
		return
	end
	started = workspace:GetServerTimeNow()
	for _, p in Players:GetPlayers() do
		records[p.UserId] = { id = p.UserId, name = p.DisplayName, alive = true, revived = false }
	end
end
function Journal.line(p: Player, words: any)
	last[p.UserId] = words
end
function Journal.record(p: Player, kind: string, reason: string?)
	if finished or not records[p.UserId] then
		return
	end
	local entry = records[p.UserId]
	local location = World.getPlayerZone(p) or entry.room or "09"
	local e = {
		id = p.UserId,
		name = p.DisplayName,
		kind = kind,
		cause = reason or "",
		room = location,
		at = math.floor(workspace:GetServerTimeNow() - started),
		words = last[p.UserId] or { "Приём?..", "Do you copy?" },
	}
	if kind == "Death" or kind == "Left" then
		if not entry.alive then
			return
		end
		entry.alive = false
		entry.cause = e.cause
		entry.room = location
		entry.words = e.words
		entry.at = e.at
	elseif kind == "Revive" then
		entry.alive = true
		entry.revived = true
	end
	table.insert(log, e)
	if kind == "Death" or kind == "Revive" or kind == "Left" then
		local voices = {}
		for _, row in log do
			if row.kind == "Death" or row.kind == "Left" then
				table.insert(voices, row)
			end
		end
		RS:SetAttribute(A.Journal, Http:JSONEncode(voices))
	end
	print("[TLS:Journal]", kind, p.Name, location, e.cause)
end
function Journal.count(): (number, number)
	local living, total = 0, 0
	for id, row in records do
		total += 1
		local p = Players:GetPlayerByUserId(id)
		if p and row.alive and PS.getAliveRoot(p) then
			living += 1
		end
	end
	return living, total
end
function Journal.arrived(room: string): boolean
	local living = 0
	for _, p in Players:GetPlayers() do
		local root = PS.getAliveRoot(p)
		if root then
			if World.zoneAt(root.Position) ~= room then
				return false
			end
			living += 1
		end
	end
	return living > 0
end
function Journal.ending(): string
	local living, total = Journal.count()
	return Rules.ending(total, living, C.SecretEnabled and RS:GetAttribute(A.Truth) == true)
end
function Journal.back(p: Player)
	if finished and saved[p] then
		Transfer.back(p)
	end
end
function Journal.finish(id: string)
	if finished then
		return
	end
	finished = true
	local rows = {}
	local duration = math.floor(workspace:GetServerTimeNow() - started)
	for _, r in records do
		table.insert(rows, r)
	end
	table.sort(rows, function(a, b)
		return (a.at or math.huge) < (b.at or math.huge)
	end)
	RS:SetAttribute(
		A.Results,
		Http:JSONEncode({
			ending = id,
			rows = rows,
			seconds = duration,
			objectives = math.max(0, (RS:GetAttribute("TLS_Objective") or 1) - 1),
		})
	)
	for _, p in Players:GetPlayers() do
		task.spawn(function()
			local row = records[p.UserId]
			while
				p.Parent == Players
				and not Profile.save(
					p,
					if row and row.alive and id ~= "Lost" then duration else nil
				)
			do
				p:SetAttribute(A.Notice, "Save")
				task.wait(C.RetryDelay)
			end
			saved[p] = true
			if C.TODO_PLACE_LOBBY > 0 and not game:GetService("RunService"):IsStudio() then
				task.delay(C.ReturnAfter, Journal.back, p)
			end
		end)
	end
end
return Journal
