--!strict
-- Load actors before the opening. Use the same slot if a character reloads mid-scene.
local Cast = {}
type Mode = "Frozen" | "Scripted" | "Hold" | "Free"
type Status = "Active" | "Parked" | "Held"
type Member = { mark: string, status: Status, ready: boolean, acked: boolean }
function Cast.bind(context: any): (Player) -> ()
	local T = context.T
	local GameState = context.GameState
	local GameConfig = context.GameConfig
	local State = context.State
	local elapsed = context.elapsed
	local members = context.members
	local place = context.place
	local setMode = context.setMode
	local placementFor = context.placementFor
	local stationEntry = context.stationEntry
	local LETTERS = context.LETTERS
	local Players = context.Players
	local SpawnSystem = context.SpawnSystem
	-- Only the completion of a load may set the final pose. CharacterAdded runs
	-- before engine spawn placement, which can overwrite an earlier PivotTo.
	local function loadMember(plr: Player, m: Member)
		if members[plr] ~= m or plr.Parent ~= Players then
			return
		end
		if context.finished() or elapsed() >= T.Transfer then
			SpawnSystem.prepareArrival(plr)
		end
		local ok, err = pcall(function()
			plr:LoadCharacterAsync()
		end)
		if members[plr] ~= m or plr.Parent ~= Players then
			return
		end
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not ok or not char or not hum or hum.Health <= 0 then
			warn(`[TheDescent] Character load failed for {plr.Name}: {err}`)
			task.delay(Players.RespawnTime, loadMember, plr, m)
			return
		end
		hum.BreakJointsOnDeath = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local function group(d: Instance)
			if d:IsA("BasePart") then
				d.CollisionGroup = "TLS_Characters"
			end
		end
		for _, d in char:GetDescendants() do
			group(d)
		end
		char.DescendantAdded:Connect(group)
		plr:SetAttribute(GameState.Station.Loaded, true)
		hum.Died:Once(function()
			if context.finished() then
				return
			end
			plr:SetAttribute(GameState.Station.Loaded, false)
			m.ready = false
			-- A death just before the cut must still reload after completion.
			task.delay(
				if context.finished() then Players.RespawnTime else GameConfig.DescentReloadSeconds,
				function()
					if members[plr] == m and (plr.Character == char or plr.Character == nil) then
						loadMember(plr, m)
					end
				end
			)
		end)
		if context.finished() or elapsed() >= T.Transfer then
			stationEntry(plr, char, m)
		else
			local setName, mode = placementFor(elapsed(), m)
			place(char, setName, m.mark)
			setMode(char, mode :: Mode)
		end
	end

	local function onPlayerAdded(plr: Player)
		if members[plr] then
			return
		end
		local used: { [string]: boolean } = {}
		for _, m in members do
			used[m.mark] = true
		end
		local letter = LETTERS[1]
		for _, l in LETTERS do
			if not used[l] then
				letter = l
				break
			end
		end
		local status: Status = "Active"
		if
			not context.finished()
			and State:GetAttribute("State") == "Playing"
			and elapsed() < T.LateInsert
		then
			status = if elapsed() < T.PreBoard then "Parked" else "Held"
		end
		local m: Member = {
			mark = letter,
			status = status,
			ready = false,
			acked = context.finished() or elapsed() >= T.Handoff,
		}
		members[plr] = m
		plr:SetAttribute(GameState.MARK_ATTRIBUTE, letter)
		plr:SetAttribute("TLS_Status", status)
		task.defer(loadMember, plr, m)
	end

	return onPlayerAdded
end
return Cast
