--!strict
-- THE CRAWLER's navigator: uses PathfindingService with agent parameters matching
-- the Crawler's physical dimensions (low, wide, cannot jump, fits in vents).

local NavigatorModule = require(script.Parent.Parent.CopyAI.Navigator)

-- Crawler is ~1.8 studs tall (EYE_HEIGHT = 1.8), ~2.2 wide at body
-- Very low agent height for vent navigation
local CRAWLER_AGENT = {
	AgentRadius = 1.2,
	AgentHeight = 2,
	AgentCanJump = false,
	WaypointSpacing = 4,
}
-- Sensor height for ground detection and vent sense checks
local CRAWLER_SENSOR_HEIGHT = 1.8

local CrawlerNavigator = {}

function CrawlerNavigator.new(position: Vector3)
	return NavigatorModule.new(position, CRAWLER_AGENT, CRAWLER_SENSOR_HEIGHT)
end

-- Re-export the Navigator functions we need
CrawlerNavigator.goTo = NavigatorModule.goTo
CrawlerNavigator.stop = NavigatorModule.stop
CrawlerNavigator.hasArrived = NavigatorModule.hasArrived
CrawlerNavigator.face = NavigatorModule.face
CrawlerNavigator.step = NavigatorModule.step

return CrawlerNavigator
