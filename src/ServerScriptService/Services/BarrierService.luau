--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Rules = require(RS.Shared.RunRules)
local Profile = require(script.Parent.ProfileService)
local PS = require(script.Parent.PlayerService)
local Transfer = require(script.Parent.TransferService)
local Barrier = {}
local roster: { Rules.Member } = {}
local departed: { [number]: number } = {}
local admitted: { [number]: Player } = {}
local sealed = false
local key: string? = nil
local minimum = if Run:IsStudio() then math.clamp(C.StudioPartySize, 1, C.MaxParty) else 1
local function index(id: number): number?
	for i, m in roster do
		if m.id == id then
			return i
		end
	end
	return nil
end
local function drop(id: number)
	local slot = index(id)
	if not slot or admitted[id] then
		return
	end
	local m = assert(table.remove(roster, slot))
	departed[id] = nil
	minimum = math.max(1, minimum - 1)
	RS:SetAttribute(A.Notice, m.name)
end
local function reject(p: Player)
	if not Run:IsStudio() and C.TODO_PLACE_LOBBY > 0 then
		Transfer.back(p)
	end
	task.delay(C.RetryDelay * C.Retries, function()
		if p.Parent == Players then
			p:Kick("Station 09 / reservation required")
		end
	end)
end
local function reserve(p: Player): boolean
	if Run:IsStudio() then
		if not index(p.UserId) then
			if #roster >= C.MaxParty then
				return false
			end
			table.insert(roster, { id = p.UserId, name = p.DisplayName })
		end
		if not RS:GetAttribute(A.Seed) then
			RS:SetAttribute(A.Seed, Random.new():NextInteger(1, 1000000000))
			RS:SetAttribute(A.Difficulty, C.Difficulties[1])
		end
		return true
	end
	local join = p:GetJoinData()
	local data: any = join.TeleportData
	if
		C.TODO_PLACE_LOBBY <= 0
		or game.PlaceId ~= C.TODO_PLACE_RUN
		or game.PrivateServerId == ""
		or game.PrivateServerOwnerId ~= 0
	then
		return false
	end
	if
		join.SourcePlaceId ~= C.TODO_PLACE_LOBBY
		or type(data) ~= "table"
		or type(data.key) ~= "string"
		or #data.key ~= 36
	then
		return false
	end
	local t = Transfer.bind(data.key)
	if
		not Rules.ticket(data, t, p.UserId, C.MaxParty)
		or t.server ~= game.PrivateServerId
		or t.failed[tostring(p.UserId)]
	then
		return false
	end
	if not key then
		key = data.key
		roster = t.roster
		RS:SetAttribute(A.Difficulty, t.difficulty)
		RS:SetAttribute(A.Seed, t.seed)
	end
	return key == data.key and index(p.UserId) ~= nil
end
function Barrier.watch(add: (Player) -> ())
	Transfer.listen()
	PS.playerRemoving:Connect(function(p: Player)
		if sealed or admitted[p.UserId] ~= p then
			return
		end
		admitted[p.UserId] = nil
		departed[p.UserId] = os.clock() + C.RejoinGrace
	end)
	PS.observePlayers(function(p: Player)
		if sealed then
			reject(p)
			return
		end
		local accepted = reserve(p)
		if not accepted or sealed then
			reject(p)
			return
		end
		if p.Parent ~= Players then
			departed[p.UserId] = os.clock() + C.RejoinGrace
			return
		end
		admitted[p.UserId] = p
		departed[p.UserId] = nil
		while p.Parent == Players and not Profile.load(p) do
			p:SetAttribute(A.Notice, "Save")
			task.wait(C.RetryDelay)
		end
		if p.Parent == Players and not sealed then
			add(p)
		end
	end)
	task.spawn(function()
		while not sealed do
			task.wait(C.PollSeconds)
			if key and not sealed then
				local t = Transfer.fetch(key)
				if t and not sealed then
					for id in t.failed do
						local n = tonumber(id)
						if n then
							drop(n)
						end
					end
				end
			end
		end
	end)
end
function Barrier.check(members: { [Player]: any }): boolean
	if sealed then
		return false
	end
	for id, deadline in departed do
		if os.clock() >= deadline and not Players:GetPlayerByUserId(id) then
			drop(id)
		end
	end
	local flags: { [number]: boolean } = {}
	local rows = {}
	for _, m in roster do
		local p: Player? = admitted[m.id]
		local ready = p ~= nil
			and p.Parent == Players
			and members[p] ~= nil
			and members[p].ready == true
			and p:GetAttribute(A.Profile) ~= nil
			and p:GetAttribute(A.Loaded) == true
			and PS.getAliveRoot(p) ~= nil
		flags[m.id] = ready
		table.insert(rows, { name = m.name, status = if ready then 2 elseif p then 1 else 0 })
	end
	while #rows < minimum do
		table.insert(rows, { name = "…", status = 0 })
	end
	local encoded = Http:JSONEncode(rows)
	if RS:GetAttribute(A.Roster) ~= encoded then
		RS:SetAttribute(A.Roster, encoded)
	end
	if Rules.ready(roster, flags, minimum) then
		sealed = true
		RS:SetAttribute(A.Started, Http:GenerateGUID(false))
		return true
	end
	return false
end
return Barrier
