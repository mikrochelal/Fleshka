--!strict
-- Single client entry point. All client behaviour lives in ModuleScripts under Controllers/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameState = require(Shared:WaitForChild("GameState"))
local Loader = require(Shared:WaitForChild("Loader"))
local Logger = require(Shared:WaitForChild("Logger"))

local log = Logger.new("Client")
local root = script.Parent :: Instance

local folder = script.Parent:WaitForChild("Controllers")
if ReplicatedStorage:FindFirstChild("TLS_Dispatch") then
	require(folder:WaitForChild("LobbyController")).boot()
	return
end
-- Wait for the server to choose the opening. The scene has its own ready
-- handshake. Gameplay controllers must not replace its camera or show a second intro.
while ReplicatedStorage:GetAttribute(GameState.DESCENT_ATTRIBUTE) == nil do
	ReplicatedStorage:GetAttributeChangedSignal(GameState.DESCENT_ATTRIBUTE):Wait()
end
if ReplicatedStorage:GetAttribute(GameState.DESCENT_ATTRIBUTE) == true then
	local film = require(folder:WaitForChild("DescentClient"))
	film.boot()
	while GameState.waitingForStation(ReplicatedStorage:GetAttribute(GameState.PHASE_ATTRIBUTE)) do
		ReplicatedStorage:GetAttributeChangedSignal(GameState.PHASE_ATTRIBUTE):Wait()
	end
	-- The camera must release its UI mask before controls build their initially closed panels.
	while film.active do
		task.wait()
	end
end

local controllers = Loader.loadFolder(root:WaitForChild("Controllers"), "Controllers")

local total = 0
for _ in controllers do
	total += 1
end
log:info(`Client started: {total} controllers`)
