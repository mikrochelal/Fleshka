--!strict
-- THE WARDEN's navigator: uses PathfindingService with agent parameters matching
-- the Warden's physical dimensions (tall, heavy, cannot jump).

local NavigatorModule = require(script.Parent.Parent.CopyAI.Navigator)

-- Warden is ~7.2 studs tall (EYE_HEIGHT = 6.8 + head), ~2.2 wide at shoulders
-- Agent height must be >= actual height to avoid ceiling penetration
-- Agent radius must cover the widest point
local WARDEN_AGENT = {
	AgentRadius = 1.5,
	AgentHeight = 7.5,
	AgentCanJump = false,
	WaypointSpacing = 6,
}
-- Sensor/eye height for ground detection and line-of-sight checks
local WARDEN_SENSOR_HEIGHT = 7

local WardenNavigator = {}

function WardenNavigator.new(position: Vector3)
	return NavigatorModule.new(position, WARDEN_AGENT, WARDEN_SENSOR_HEIGHT)
end

-- Re-export the Navigator functions we need
WardenNavigator.goTo = NavigatorModule.goTo
WardenNavigator.stop = NavigatorModule.stop
WardenNavigator.hasArrived = NavigatorModule.hasArrived
WardenNavigator.face = NavigatorModule.face
WardenNavigator.step = NavigatorModule.step

return WardenNavigator
