--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Lines = require(RS.Config.MonsterVoice)
local PS = require(script.Parent.PlayerService)
local Session = require(script.Parent.SessionService)
local Net = require(script.Parent.NetService)
local A = require(RS.Shared.GameState).Station
local Queue = {}
local items: { any } = {}
local story = 0
local last: { [string]: number } = {}
local nextAt = 0
function Queue.story(active: boolean)
	story = math.max(0, story + (if active then 1 else -1))
end
function Queue.push(kind: string, priority: number, pos: Vector3?)
	if not Lines[kind] then
		return
	end
	for _, item in items do
		if item.kind == kind then
			return
		end
	end
	table.insert(items, { kind = kind, priority = priority, pos = pos, expires = os.clock() + 9 })
	table.sort(items, function(a, b)
		return a.priority > b.priority
	end)
	if #items > 5 then
		table.remove(items)
	end
end
function Queue.Start(_self: any)
	while task.wait(0.3) do
		if #items == 0 or story > 0 or os.clock() < nextAt or not Session.isPlaying() then
			continue
		end
		local item = table.remove(items, 1)
		if not item or item.expires < os.clock() then
			continue
		end
		local lines = Lines[item.kind]
		last[item.kind] = (last[item.kind] or 0) % #lines + 1
		nextAt = os.clock() + 4
		for _, p in Players:GetPlayers() do
			local root = PS.getAliveRoot(p)
			if not root then
				continue
			end
			local prefs = Http:JSONDecode(p:GetAttribute(A.Profile) or "{}")
			if prefs.Subtitles ~= "OFF" then
				Net.fire(
					"Subtitle",
					p,
					"09",
					lines[last[item.kind]][if prefs.Language == "EN" then 2 else 1],
					3.4
				)
			end
			local delta = if item.pos then item.pos - root.Position else Vector3.zero
			local params = RaycastParams.new()
			params.RespectCanCollide = true
			if p.Character then
				params.FilterDescendantsInstances = { p.Character }
			end
			local blocked = delta.Magnitude > 1 and workspace:Raycast(root.Position, delta, params)
			Net.fire(
				"RadioNoise",
				p,
				math.clamp(delta.Magnitude / 100 + (if blocked then 0.38 else 0), 0.08, 1)
			)
		end
	end
end
return Queue
