--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Rules = require(RS.Shared.RunRules)
local Profile = {}
local memory: { [number]: any } = {}
local function update(id: number, change: (any) -> ()): any
	for attempt = 1, C.Retries do
		local ok, result = pcall(function()
			local function transform(old: any): any
				local v = old
					or {
						version = 1,
						tokens = 0,
						receipts = {},
						settings = {},
						wins = 0,
						best = 0,
						seen = "|",
					}
				if v.version ~= 1 then
					return nil
				end
				change(v)
				return v
			end
			if Run:IsStudio() then
				memory[id] = transform(memory[id])
				return memory[id]
			end
			return game:GetService("DataStoreService")
				:GetDataStore("Station09_v1")
				:UpdateAsync(tostring(id), transform)
		end)
		if ok and result then
			return result
		end
		warn("[TLS:Profile]", id, result)
		task.wait(C.RetryDelay * attempt)
	end
	return nil
end
local function expose(p: Player, v: any)
	p:SetAttribute(A.Tokens, v.tokens)
	p:SetAttribute(A.Truth, Http:JSONEncode({ wins = v.wins, best = v.best }))
end
function Profile.load(p: Player): boolean
	local v = update(p.UserId, function() end)
	if not v or p.Parent ~= Players then
		return false
	end
	for k, options in C.Settings do
		if not table.find(options, v.settings[k]) then
			v.settings[k] = options[1]
		end
	end
	expose(p, v)
	p:SetAttribute(A.Seen, v.seen)
	p:SetAttribute(A.Badge, v.settings.Badge)
	p:SetAttribute(A.Profile, Http:JSONEncode(v.settings))
	return true
end
function Profile.save(p: Player, score: number?): boolean
	local prefs = p:GetAttribute(A.Profile)
	if type(prefs) ~= "string" then
		return false
	end
	local seen = p:GetAttribute(A.Seen)
	local run = RS:GetAttribute(A.Started)
	local v = update(p.UserId, function(old)
		old.settings = Http:JSONDecode(prefs)
		old.seen = seen
		if score and score > 0 and old.last ~= run then
			old.last = run
			old.wins += 1
			if old.best == 0 or old.best > score then
				old.best = score
			end
		end
	end)
	if v then
		expose(p, v)
	end
	return v ~= nil
end
function Profile.receipt(id: number, key: string): (boolean, boolean)
	local fresh = false
	local v = update(id, function(old)
		fresh = Rules.grant(old, key)
	end)
	local p = Players:GetPlayerByUserId(id)
	if v and p then
		expose(p, v)
	end
	return v ~= nil, fresh
end
function Profile.spend(p: Player, key: string): boolean
	local v = update(p.UserId, function(old)
		if old.lastSpend ~= key and old.tokens > 0 then
			old.tokens -= 1
			old.lastSpend = key
		end
	end)
	if v then
		expose(p, v)
	end
	return v ~= nil and v.lastSpend == key
end
return Profile
