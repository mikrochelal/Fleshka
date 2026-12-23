--!strict
local Loader = {}
local player = game:GetService("Players").LocalPlayer
local ContentProvider = game:GetService("ContentProvider")
local GameState = require(game:GetService("ReplicatedStorage").Shared.GameState)
function Loader.begin(State: Instance, Presentation: any, ClientAck: RemoteEvent)
	task.spawn(function()
		local UI = require(script.Parent.StationUI)
		task.spawn(UI.waiting, State)
		while not player:GetAttribute(GameState.Station.Loaded) do
			task.wait(0.1)
		end
		local root = workspace:WaitForChild("TheDescent")
		for _, name in { "SurfaceSite", "Cabin_Surface", "Cabin_Station", "Station09" } do
			root:WaitForChild(name)
		end
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		while State:GetAttribute("State") == "Gathering" do
			local resources = Presentation.preloadList()
			local loading = player.Character
			if player.Character then
				table.insert(resources, player.Character)
			end
			local ok, err = pcall(function()
				ContentProvider:PreloadAsync(resources)
			end)
			if
				ok
				and loading
				and player.Character == loading
				and player:GetAttribute(GameState.Station.Loaded)
			then
				local char = player.Character
				repeat
					ClientAck:FireServer("Ready")
					task.wait(1.5)
				until State:GetAttribute("State") ~= "Gathering" or char ~= player.Character
			else
				warn("[TLS:Preload]", err)
				task.wait(2)
			end
		end
	end)
end
return Loader
