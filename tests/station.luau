--!strict
local R = require("../src/ReplicatedStorage/Shared/RunRules")
local Q = require("../src/ReplicatedStorage/Shared/TrialRules")
local config = require("../src/ReplicatedStorage/Config/TrialConfig")
local timeline = require("../src/ReplicatedStorage/Config/SceneTimeline")
local checks = 0
local function check(pass: boolean, label: string)
	assert(pass, label)
	checks += 1
end
for n = 1, 4 do
	local roster = {}
	local flags: { [number]: boolean } = {}
	local data: any = { roster = {}, size = n, seed = 701, difficulty = "Normal", language = "RU" }
	local ticket = { roster = roster, seed = 701, difficulty = "Normal", language = "RU" }
	for i = 1, n do
		table.insert(roster, { name = tostring(i), id = i })
		table.insert(data.roster, i)
		flags[i] = true
	end
	check(R.ready(roster, flags, n), "all ready")
	for k = 1, n do
		flags[k] = nil
		check(not R.ready(roster, flags, n), "missing player prevents start")
		flags[k] = true
		check(R.ticket(data, ticket, k, 4), "reserved party")
	end
	check(not R.ticket(data, ticket, 33, 4), "reject outsider")
	data.seed = 700
	check(not R.ticket(data, ticket, 1, 4), "forged seed")
	for survivors = 0, n do
		check(
			R.ending(n, survivors, false)
				== (if survivors == 0 then "Lost" elseif survivors == n then "Deeper" else "Echo"),
			"ending"
		)
	end
	for seed = 1, 128 do
		local plan = Q.plan(seed, n, config.Rooms, config.Pool)
		local dup: { [string]: boolean } = {}
		check(#plan == 4 + n, "party scale")
		for _, item in plan do
			check(
				not dup[item.room] and table.find(config.Rooms, item.room) ~= nil,
				"one trial per route room"
			)
			dup[item.room] = true
			for _, c in item.sequence do
				check(c >= 1 and c <= 4, "input is reachable")
			end
		end
	end
end
check(not R.ready({}, {}, 0), "empty")
check(
	not R.ready({ { id = 1, name = "a" }, { id = 1, name = "b" } }, { true }, 2),
	"duplicate player"
)
check(R.ending(1, 1, true) == "Secret", "hidden ending")
check(Q.accept("Sync", 1, 1, 1, 3, 10), "solo fallback")
check(not Q.accept("Relay", 1, 1, 2, 3, 10), "two different players")
check(not Q.accept("Sync", 1, 2, 2, 13, 10), "expired")
check(Q.accept("Relay", 1, 2, 2, 4, 10), "relay")
check(Q.tension(1e6, 50, 3, 4, 2) == 100, "cap")
local profile = { tokens = 0, receipts = {} }
check(R.grant(profile, "A") and not R.grant(profile, "A") and profile.tokens == 1, "receipt replay")
check(not R.canRevive(true, true, 2, 0, 2), "ending lock")
check(not R.canRevive(true, false, 0, 0, 2), "wipe")
check(not R.canRevive(true, false, 2, 2, 2), "party cap")
check(R.canRevive(true, false, 1, 0, 2), "live ally")
for name, def in timeline do
	local previous = -1
	for _, row in def.shots do
		local t = row[1] :: number
		check(t > previous and t < def.duration, name .. " ordered cues")
		previous = t
	end
end
check(timeline.Breach.duration + timeline.Seal.duration == 23, "escape time")
check(timeline.Deeper.duration >= 60 and timeline.Echo.duration >= 60, "endings")
print(checks, "station checks passed including 512 trial plans")
