--!strict
-- Single server entry point. No other Script should exist: everything else is a
-- ModuleScript in Services/ (game-wide systems) or Systems/ (gameplay features),
-- loaded here in a controlled order.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Loader = require(ReplicatedStorage.Shared.Loader)
local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("Server")
local root = script.Parent :: Instance

local function count(modules: { [string]: any }): number
	local total = 0
	for _ in modules do
		total += 1
	end
	return total
end

if ReplicatedStorage:FindFirstChild("TLS_Dispatch") then
	require(script.Parent.Services.LobbyService).boot()
	return
end
if ReplicatedStorage:FindFirstChild("TheDescent") then
	game:GetService("Players").CharacterAutoLoads = false
end
local services = Loader.loadFolder(root:WaitForChild("Services"), "Services")
-- A place without the film still boots immediately. During the film, warm up
-- doors and interactions before the blackout without taking over movement.
local scene = services.SessionService.getDescentState()
if scene then
	while true do
		local state = scene:GetAttribute("State")
		local start = scene:GetAttribute("StartServerTime")
		if state == "Complete" or state == "Cancelled" or state == "Handoff" then
			break
		end
		if
			type(start) == "number"
			and workspace:GetServerTimeNow() - start >= GameConfig.DescentWarmupAt
		then
			break
		end
		task.wait(GameConfig.DescentPollSeconds)
	end
end
local systems = Loader.loadFolder(root:WaitForChild("Systems"), "Systems")

log:info(
	`{GameConfig.GameName} v{GameConfig.Version} started: `
		.. `{count(services)} services, {count(systems)} systems`
)
