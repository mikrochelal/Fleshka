--!strict
-- Pure animation scheduling math shared by runtime code and standalone tests.

local AnimationMotion = {}

function AnimationMotion.updateInterval(
	distance: number,
	farDistance: number,
	nearRate: number,
	farRate: number
): number
	local rate = if distance <= farDistance then nearRate else farRate
	return 1 / rate
end

return AnimationMotion
