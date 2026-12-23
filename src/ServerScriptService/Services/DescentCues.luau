--!strict
-- The timeline owns all cue times. The director owns player and handoff state.
local Cues = {}
type Mode = "Frozen" | "Scripted" | "Hold" | "Free"
function Cues.bind(context: any): ({ { t: number, id: string, critical: boolean?, run: () -> () } }, (
	number
) -> ())
	local TL = context.TL
	local T = context.T
	local State = context.State
	local members = context.members
	local place = context.place
	local setStatus = context.setStatus
	local setMode = context.setMode
	local modeActive = context.modeActive
	local moveActive = context.moveActive
	local placementFor = context.placementFor
	local each = context.each
	local stationEntry = context.stationEntry
	local setCollide = context.setCollide
	local completeHandoff = context.completeHandoff
	local allAcked = context.allAcked
	local WorldService = context.WorldService
	type Cue = { t: number, id: string, critical: boolean?, run: () -> () }
	local cues: { Cue } = {
		{
			t = -TL.PREROLL,
			id = "PlaceStart",
			critical = true,
			run = function()
				setCollide("TLS_SurfaceDoorCollider", false)
				setCollide("TLS_StationDoorCollider", true)
				each(function(_, char, m)
					local setName, mode = placementFor(-TL.PREROLL, m)
					place(char, setName, m.mark)
					setMode(char, mode :: Mode)
				end)
			end,
		},
		{
			t = T.SurfaceWalk,
			id = "SurfaceWalk",
			run = function()
				modeActive("Scripted")
			end,
		},
		{
			t = T.PreBoardFreeze,
			id = "Freeze",
			run = function()
				modeActive("Frozen")
			end,
		},
		{
			t = T.PreBoard,
			id = "PreBoard",
			critical = true,
			run = function()
				for plr, m in members do
					if m.status == "Parked" then
						setStatus(plr, m, "Active")
					end
				end
				moveActive("PreBoard", "Frozen") -- screens are black from 25.0 to 25.6
			end,
		},
		{
			t = T.BoardingWalk,
			id = "BoardingWalk",
			run = function()
				modeActive("Scripted")
			end,
		},
		{
			t = T.SnapToCabin,
			id = "SnapToCabin",
			critical = true,
			run = function()
				moveActive("CabinS", "Frozen")
			end,
		},
		{
			t = T.SurfaceDoorsClose,
			id = "SurfaceDoors",
			run = function()
				setCollide("TLS_SurfaceDoorCollider", true)
			end,
		},
		{
			t = T.CabinSwapServer,
			id = "CabinSwap",
			critical = true,
			run = function()
				moveActive("CabinD", "Frozen")
			end,
		},
		{
			t = T.StationDoorsFull,
			id = "DoorsOpen",
			critical = true,
			run = function()
				setCollide("TLS_StationDoorCollider", false)
			end,
		},
		{
			t = T.Unanchor,
			id = "Unanchor",
			run = function()
				modeActive("Scripted")
			end,
		},
		{
			t = T.LateInsert,
			id = "LateInsert",
			run = function()
				each(function(plr, char, m)
					if m.status == "Held" then
						setStatus(plr, m, "Active")
						place(char, "Late", m.mark)
						setMode(char, "Scripted")
					end
				end)
			end,
		},
		{
			t = T.ExitHold,
			id = "ExitHold",
			run = function()
				each(function(_, char, m)
					local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if m.status ~= "Active" or not root then
						return
					end
					local gap = (root.Position - TL.mark("Exit", m.mark).Position)
						* Vector3.new(1, 0, 1)
					if gap.Magnitude > 2 then
						place(char, "Exit", m.mark)
					end
					setMode(char, "Hold")
				end)
			end,
		},
		{
			t = T.Transfer,
			id = "ConfirmExit",
			critical = true,
			run = function()
				each(stationEntry)
			end,
		},
		{
			t = T.Handoff,
			id = "Handoff",
			critical = true,
			run = function()
				State:SetAttribute("State", "Handoff")
				if allAcked() then
					completeHandoff("acks")
				end
			end,
		},
		{
			t = T.HandoffTimeout,
			id = "HandoffTimeout",
			run = function()
				completeHandoff("timeout")
			end,
		},
	}
	table.sort(cues, function(a, b)
		return a.t < b.t
	end)

	local function inside(zone: BasePart, pos: Vector3): boolean
		local p = zone.CFrame:PointToObjectSpace(pos)
		local h = zone.Size / 2
		return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
	end

	local function bounds(modelName: string): BasePart?
		for _, b in WorldService.getTagged("TLS_FilmBounds") do
			if b.Parent and b.Parent.Name == modelName then
				return b
			end
		end
		return nil
	end

	local function enforceBounds(t: number)
		if t >= T.Transfer then
			return
		end -- undo anything that got a character out of its space
		local zone: BasePart?, setName: string? = nil, nil
		if t >= T.SnapToCabin and t < T.CabinSwapServer then
			zone, setName = bounds("Cabin_Surface"), "CabinS"
		elseif t >= T.CabinSwapServer and t < T.Unanchor then
			zone, setName = bounds("Cabin_Station"), "CabinD"
		elseif t >= T.Unanchor and t < T.Handoff then
			zone, setName = bounds("Station09"), "Exit"
		end
		if not zone or not setName then
			return
		end
		each(function(_, char, m)
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m.status == "Active" and root and not inside(zone, root.Position) then
				place(char, setName, m.mark)
			end
		end)
	end

	return cues, enforceBounds
end
return Cues
