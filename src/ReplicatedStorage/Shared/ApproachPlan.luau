--!strict
-- Positive X is uphill. Heights are relative to the upper landing.
local Plan = {}
export type Input = {
	Width: number,
	Side: number,
	Top: number,
	Drop: number,
	Run: number,
	Foot: number,
	Steps: number,
	Clearance: number,
	RoomWidth: number,
	RoomDepth: number,
}
function Plan.make(c: Input)
	local half = c.RoomWidth / 2
	local x0 = c.Top - c.Run
	local slope = c.Drop / c.Run
	return {
		start = x0,
		portal = x0 - c.Foot,
		center = x0 + c.Run / 2,
		length = math.sqrt(c.Run * c.Run + c.Drop * c.Drop),
		angle = math.atan(slope),
		rise = c.Drop / c.Steps,
		tread = c.Run / c.Steps,
		north = c.Side - c.Width / 2,
		south = c.Side + c.Width / 2,
		clearance = (half + c.Top) * slope - 1,
		landing = half - c.Top,
		hole = c.Top + half,
	}
end
function Plan.valid(c: Input): boolean
	if c.Run <= 0 or c.Drop <= 0 or c.Steps < 1 or c.Steps % 1 ~= 0 or c.Width < 4 then
		return false
	end
	local p = Plan.make(c)
	return p.clearance >= 6.8
		and p.angle < math.rad(40)
		and p.landing >= 4
		and p.north >= 1 - c.RoomDepth / 2
		and p.south <= -3.5
		and p.rise <= 0.65
end
return Plan
