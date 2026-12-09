--!strict
-- Pure placement math shared by the station map builder and standalone tests.

export type PanelBox = {
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
}

export type Position = { x: number, y: number, z: number }
export type Side = number

local PassagePlacement = {}

function PassagePlacement.statusLightPosition(panel: PanelBox, side: Side): Position
	assert(side == -1 or side == 1, "side must be -1 or 1")
	local widthIsX = panel.sx >= panel.sz
	local halfWidth = math.max(panel.sx, panel.sz) / 2
	local offset = math.max(0.55, halfWidth - 0.2)
	return {
		x = panel.x + (if widthIsX then side * offset else 0),
		y = panel.y + panel.sy / 2 + 0.25,
		z = panel.z + (if widthIsX then 0 else side * offset),
	}
end

return PassagePlacement
