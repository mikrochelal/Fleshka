--!strict
-- THE LISTENER's navigator: uses PathfindingService with agent parameters matching
-- the Listener's physical dimensions (tall, elongated, cannot jump).

local NavigatorModule = require(script.Parent.Parent.CopyAI.Navigator)

-- Listener is ~5.8 studs tall (EYE_HEIGHT = 5.8), ~1.4 wide at torso
local LISTENER_AGENT = {
	AgentRadius = 1,
	AgentHeight = 6,
	AgentCanJump = false,
	WaypointSpacing = 6,
}
-- Sensor/ear height for ground detection and line-of-sight checks
local LISTENER_SENSOR_HEIGHT = 5.8

local ListenerNavigator = {}

function ListenerNavigator.new(position: Vector3)
	return NavigatorModule.new(position, LISTENER_AGENT, LISTENER_SENSOR_HEIGHT)
end

-- Re-export the Navigator functions we need
ListenerNavigator.goTo = NavigatorModule.goTo
ListenerNavigator.stop = NavigatorModule.stop
ListenerNavigator.hasArrived = NavigatorModule.hasArrived
ListenerNavigator.face = NavigatorModule.face
ListenerNavigator.step = NavigatorModule.step

return ListenerNavigator
