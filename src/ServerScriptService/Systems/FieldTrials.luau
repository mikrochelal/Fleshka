--!strict
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Rules = require(RS.Shared.TrialRules)
local Config = require(RS.Config.TrialConfig)
local Hunt = require(RS.Config.HuntConfig)
local A = require(RS.Shared.GameState).Station
local Services = script.Parent.Parent.Services
local World = require(Services.WorldService)
local PS = require(Services.PlayerService)
local Session = require(Services.SessionService)
local Journal = require(Services.RunJournal)
local Net = require(Services.NetService)
local Noise = require(Services.NoiseService)
local T = require(RS.Config.ThemeConfig)
local Trials = {}
local sessions: { [Player]: any } = {}
local rewarded = false
local function clock(): number
	return workspace:GetServerTimeNow()
end
local function valid(p: Player, part: BasePart): boolean
	local root = PS.getAliveRoot(p)
	if not Session.isPlaying() or not root or p:GetAttribute(A.Hidden) or not part.Parent then
		return false
	end
	local delta = part.Position - root.Position
	if delta.Magnitude > Hunt.Trial.Distance then
		return false
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	if p.Character then
		params.FilterDescendantsInstances = { p.Character }
	end
	return not workspace:Raycast(root.Position, delta, params)
end
local function stop(p: Player)
	sessions[p] = nil
	p:SetAttribute(A.Challenge, nil)
end
local function complete(p: Player, trial: any)
	if trial.done then
		return
	end
	trial.done = true
	for _, part in trial.parts do
		part.Color = T.Ready
		local prompt = part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = false
		end
	end
	for who, play in sessions do
		if play.trial == trial then
			stop(who)
		end
	end
	if not rewarded then
		p:SetAttribute(A.Tokens .. "Free", true)
		rewarded = true
	end
	p:SetAttribute(
		A.Supplies,
		math.min(Hunt.Storage, (tonumber(p:GetAttribute(A.Supplies)) or 0) + 1)
	)
	Journal.record(p, "Task", trial.kind)
	Journal.line(p, Config.Phrases[1 + trial.index % #Config.Phrases])
	Net.fireAll("Sound", "Pickup", trial.parts[1].Position)
	print("[TLS:Trial]", trial.kind, trial.room, p.Name)
end
local function display(p: Player, data: any)
	p:SetAttribute(
		A.Challenge,
		Http:JSONEncode({
			kind = data.trial.kind,
			sequence = data.trial.sequence,
			index = data.index,
			deadline = data.deadline,
		})
	)
end
local function operate(p: Player, t: any, part: Part, i: number)
	if t.done or not valid(p, part) then
		return
	end
	if t.kind == "Hold" then
		complete(p, t)
		return
	end
	if Config.Choices[t.kind] then
		local x = { index = 1, deadline = clock() + Hunt.Trial.Duration, trial = t, part = part }
		sessions[p] = x
		display(p, x)
		return
	end
	local living = Journal.count()
	if i == 1 or (t.kind == "Sync" and t.first == nil) then
		t.first = p.UserId
		t.firstPanel = i
		t.since = clock()
		part.Color = T.Wait
		for _, q in t.parts do
			if q ~= part then
				q.Color = T.Ready
			end
		end
	elseif
		t.firstPanel ~= i
		and Rules.accept(
			t.kind,
			t.first,
			p.UserId,
			living,
			clock() - t.since,
			Hunt.Trial.CoopWindow
		)
	then
		complete(p, t)
	else
		Noise.emit(part.Position, Hunt.Trial.PenaltyRadius, "Trial", p)
		Net.fire("Sound", p, "Alert", part.Position)
	end
end
local function build()
	local folder = World.runtimeFolder()
	if folder:FindFirstChild("FieldTrials") then
		return
	end
	local home = Instance.new("Folder")
	home.Name = "FieldTrials"
	home.Parent = folder
	local plans =
		Rules.plan(RS:GetAttribute(A.Seed) or 1, #Players:GetPlayers(), Config.Rooms, Config.Pool)
	for index, plan in plans do
		local zone = World.getZone(plan.room)
		if not zone then
			continue
		end
		local t: any = {
			index = index,
			kind = plan.kind,
			room = plan.room,
			sequence = plan.sequence,
			parts = {},
			since = 0,
		}
		local count = if Config.Choices[t.kind] or t.kind == "Hold" then 1 else 2
		for i = 1, count do
			local x = math.min(5, zone.Size.X * 0.28) * (if i == 1 then -1 else 1)
			local pos = World.floorPoint(plan.room, Vector3.new(x, 2.4, zone.Size.Z * 0.28))
			if not pos then
				continue
			end
			local part = Instance.new("Part")
			part.Name = t.kind .. i
			part.Size = Vector3.new(1.55, 1.04, 0.26)
			part.CFrame = CFrame.lookAt(pos, Vector3.new(zone.Position.X, pos.Y, zone.Position.Z))
			part.Color = T.Wait
			part.Material = Enum.Material.Metal
			part.Anchored = true
			part.CanCollide = false
			part.Parent = home
			table.insert(t.parts, part)
			local base = part:Clone()
			base.Color = T.Ink
			base.Size = Vector3.new(0.42, 2, 0.43)
			base.Position = pos - Vector3.new(0, 1.44, 0)
			base.Parent = part
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = t.kind
			prompt.ObjectText = "S – 09  /  " .. (if i == 1 then "A" else "B")
			prompt.MaxActivationDistance = Hunt.Trial.Distance
			prompt.HoldDuration = if t.kind == "Hold" then 4 else 0.48
			prompt.Parent = part
			local began: { [Player]: number } = {}
			prompt.PromptButtonHoldBegan:Connect(function(p)
				if valid(p, part) then
					began[p] = clock()
				end
			end)
			prompt.Triggered:Connect(function(p)
				if not began[p] or clock() - began[p] < prompt.HoldDuration - 0.2 then
					return
				end
				began[p] = nil
				operate(p, t, part, i)
			end)
		end
	end
end
function Trials.Start(_self: any)
	if not Session.getDescentState() then
		return
	end
	World.onReady(build)
	PS.playerRemoving:Connect(stop)
	Net.on("FieldIntent", function(p: Player, action: string, value: string)
		local data = sessions[p]
		if not data then
			return
		end
		if action == "Close" or not valid(p, data.part) or data.deadline < clock() then
			stop(p)
			return
		end
		if action ~= "Choose" or not string.match(value, "^[1-4]$") then
			return
		end
		local t = data.trial
		if t.sequence[data.index] ~= tonumber(value) then
			Noise.emit(data.part.Position, Hunt.Trial.PenaltyRadius, "Trial", p)
			Net.fire("Sound", p, "Alert", data.part.Position)
			return
		end
		data.index += 1
		if data.index > #t.sequence then
			complete(p, t)
		else
			display(p, data)
		end
	end)
	while task.wait(1) do
		for p, data in sessions do
			if not valid(p, data.part) or data.deadline < clock() then
				stop(p)
			end
		end
	end
end
return Trials
