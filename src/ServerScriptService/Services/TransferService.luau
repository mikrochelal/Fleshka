--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Teleport = game:GetService("TeleportService")
local Memory = game:GetService("MemoryStoreService")
local Profile = require(script.Parent.ProfileService)
local Transfer = {}
local flights: { [Player]: any } = {}

local function retry(call: () -> any): any
	for n = 1, C.Retries do
		local ok, value = pcall(call)
		if ok then
			return value or true
		end
		warn("[TLS:Transfer]", value)
		task.wait(n * C.RetryDelay)
	end
	return false
end
local function tickets(): MemoryStoreHashMap
	return Memory:GetHashMap("TLS_Tickets_v1")
end
function Transfer.fetch(key: string): any
	local value = retry(function()
		return tickets():GetAsync(key)
	end)
	return if type(value) == "table" then value else nil
end
function Transfer.bind(key: string): any
	local value = retry(function()
		return tickets():UpdateAsync(key, function(old)
			if not old or (old.server and old.server ~= game.PrivateServerId) then
				return nil
			end
			old.server = game.PrivateServerId
			return old
		end, C.TicketLifetime)
	end)
	return if type(value) == "table" then value else nil
end
local function failed(p: Player, flight: any)
	if flights[p] ~= flight then
		return
	end
	flights[p] = nil
	if flight.key then
		local ok = retry(function()
			return tickets():UpdateAsync(flight.key, function(old)
				if not old then
					return nil
				end
				old.failed[tostring(p.UserId)] = true
				return old
			end, C.TicketLifetime)
		end)
		if not ok then
			warn("[TLS:Transfer] Failed to report absent player", p.UserId)
		end
	end
	if p.Parent == Players then
		flight.cancel(p, "Failed")
	end
end
function Transfer.listen()
	Teleport.TeleportInitFailed:Connect(function(p, result, _message, place, options)
		local f = flights[p]
		if not f or f.place ~= place or f.pending then
			return
		end
		f.pending = true
		if result == Enum.TeleportResult.Unauthorized or f.count >= C.Retries then
			failed(p, f)
			return
		end
		f.count += 1
		task.delay(C.RetryDelay * f.count, function()
			if flights[p] ~= f then
				return
			end
			if p.Parent ~= Players then
				failed(p, f)
				return
			end
			f.pending = false
			-- The retry options point back to the same reserved server.
			if
				not retry(function()
					return Teleport:TeleportAsync(place, { p }, options)
				end)
			then
				failed(p, f)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(p)
		local f = flights[p]
		if f and f.pending then
			task.spawn(failed, p, f)
		else
			flights[p] = nil
		end
	end)
end
function Transfer.launch(group: { Player }, difficulty: string, cancel: (Player, string) -> ())
	local function abort(code: string)
		for _, p in group do
			flights[p] = nil
			cancel(p, code)
		end
	end
	if Run:IsStudio() or C.TODO_PLACE_RUN <= 0 or C.TODO_PLACE_LOBBY <= 0 then
		abort("Local")
		return
	end
	local key = Http:GenerateGUID(false)
	local prefs = Http:JSONDecode(group[1]:GetAttribute(A.Profile))
	local list: any = {
		roster = {},
		seed = Random.new():NextInteger(1, 1000000000),
		difficulty = difficulty,
		language = prefs.Language,
		failed = {},
	}
	local data: any = {
		key = key,
		roster = {},
		size = #group,
		difficulty = difficulty,
		language = list.language,
		seed = list.seed,
	}
	for _, p in group do
		if p.Parent ~= Players or not Profile.save(p) then
			abort("Save")
			return
		end
		table.insert(list.roster, { id = p.UserId, name = p.DisplayName })
		table.insert(data.roster, p.UserId)
	end
	if
		not retry(function()
			tickets():SetAsync(key, list, C.TicketLifetime)
			return true
		end)
	then
		abort("Failed")
		return
	end
	for _, p in group do
		if p.Parent ~= Players then
			abort("Failed")
			return
		end
		flights[p] = { place = C.TODO_PLACE_RUN, key = key, cancel = cancel, count = 0 }
	end
	local opt: any = Instance.new("TeleportOptions")
	opt.ShouldReserveServer = true
	opt:SetTeleportData(data)
	if not retry(function()
		return Teleport:TeleportAsync(C.TODO_PLACE_RUN, group, opt)
	end) then
		abort("Failed")
	end
end
function Transfer.back(p: Player)
	if flights[p] or p.Parent ~= Players then
		return
	end
	if Run:IsStudio() or C.TODO_PLACE_LOBBY <= 0 then
		p:SetAttribute(A.Notice, "Local")
		return
	end
	local f = {
		place = C.TODO_PLACE_LOBBY,
		count = 0,
		cancel = function(who: Player, code: string)
			who:SetAttribute(A.Notice, code)
		end,
	}
	flights[p] = f
	if not retry(function()
		return Teleport:TeleportAsync(C.TODO_PLACE_LOBBY, { p })
	end) then
		failed(p, f)
	end
end
return Transfer
