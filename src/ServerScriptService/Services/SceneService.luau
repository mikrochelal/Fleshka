--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Scenes = require(RS.Config.SceneTimeline)
local Session = require(script.Parent.SessionService)
local PS = require(script.Parent.PlayerService)
local Net = require(script.Parent.NetService)
local Service = {}
local current: any = nil
local personal: { [Player]: any } = {}
local holds: { [Player]: number } = {}
local function now(): number
	return workspace:GetServerTimeNow()
end
local function actor(p: Player, info: any)
	local root = PS.getAliveRoot(p)
	if not root then
		return
	end
	info.frozen[root] = root.Anchored
	root.Anchored = true
end
local function publish(info: any)
	local payload = Http:JSONEncode({
		id = info.id,
		at = info.at,
		stop = info.stop,
		serial = info.serial,
		preview = info.preview,
	})
	if info.player then
		info.player:SetAttribute(A.Personal, payload)
	else
		RS:SetAttribute(A.Scene, payload)
	end
end
local function finish(info: any)
	if info.closed then
		return
	end
	info.closed = true
	for root, anchored in info.frozen do
		if root.Parent then
			root.Anchored = anchored
		end
	end
	local one = info.player
	if one then
		personal[one] = nil
		one:SetAttribute(A.Personal, nil)
	else
		current = nil
		RS:SetAttribute(A.Scene, nil)
		RS:SetAttribute(A.Paused, nil)
	end
	for _, p in Players:GetPlayers() do
		if not one or one == p then
			holds[p] = nil
			local seen = p:GetAttribute(A.Seen) or "|"
			if not info.preview and not string.find(seen, "|" .. info.id .. "|", 1, true) then
				p:SetAttribute(A.Seen, seen .. info.id .. "|")
			end
		end
	end
	if info.callback then
		task.defer(info.callback)
	end
end
local function unanimous(info: any): boolean
	for _, p in Players:GetPlayers() do
		if (not info.player or p == info.player) and not info.votes[p] then
			return false
		end
	end
	return true
end
function Service.play(
	id: string,
	player: Player?,
	callback: (() -> ())?,
	preview: boolean?
): boolean
	local def = Scenes[id]
	if not def or current or (player and personal[player]) then
		return false
	end
	if not player then
		for _, info in personal do
			finish(info)
		end
	end
	local info: any = {
		id = id,
		at = now() + C.SceneLead,
		player = player,
		serial = Http:GenerateGUID(false),
		votes = {},
		frozen = {},
		callback = callback,
		preview = preview,
	}
	if player then
		personal[player] = info
		if id == "Revive" then
			actor(player, info)
		end
	else
		current = info
		RS:SetAttribute(A.Paused, true)
		for _, p in Players:GetPlayers() do
			actor(p, info)
		end
	end
	publish(info)
	print("[TLS:Scene]", id, info.at)
	task.spawn(function()
		local ok, err = pcall(function()
			while
				not info.closed
				and (info.stop or now() < info.at + def.duration)
				and not unanimous(info)
			do
				task.wait(0.1)
			end
		end)
		finish(info)
		if not ok then
			warn("[TLS:Scene]", err)
		end
	end)
	return true
end
function Service.Start(_self: any)
	PS.playerRemoving:Connect(function(p: Player)
		if personal[p] then
			finish(personal[p])
		end
		holds[p] = nil
		if current then
			current.votes[p] = nil
		end
	end)
	Net.on("SceneIntent", function(p: Player, action: string, value: string)
		local info = personal[p] or current
		if Run:IsStudio() and C.DebugInStudio then
			if action == "Preview" and Session.isPlaying() and Scenes[value] then
				Service.play(value, if Scenes[value].solo then p else nil, nil, true)
				return
			elseif action == "Pause" and info and info.preview then
				if info.stop then
					info.at += now() - info.stop
					info.stop = nil
				else
					info.stop = now()
				end
				publish(info)
				return
			end
		end
		if not info or value ~= info.serial then
			return
		end
		if
			not info.preview
			and not Scenes[info.id].optional
			and not string.find(
				tostring(p:GetAttribute(A.Seen) or ""),
				"|" .. info.id .. "|",
				1,
				true
			)
		then
			return
		end
		if action == "Press" then
			holds[p] = now()
		elseif action == "Release" then
			if holds[p] and now() - holds[p] >= C.SkipHold then
				info.votes[p] = true
			end
			holds[p] = nil
		end
	end)
end
return Service
