--!strict
local RS = game:GetService("ReplicatedStorage")
local Bridge = require(script.Parent.FilmBridge)
local config = require(RS.Config.FilmConfig)
local words = require(RS.Config.FilmWords)
local Film = {}
local current: any = nil
function Film.timeline(): any
	if current then
		return current
	end
	local asset = RS:WaitForChild("TheDescent"):WaitForChild("Timeline")
	assert(asset:IsA("ModuleScript"), "Timeline missing from TheDescent")
	local loadModule: (ModuleScript) -> any = require
	local timeline = loadModule(asset)
	assert(type(timeline) == "table" and timeline.T and timeline.mark, "Incomplete film package")
	Bridge.prepare(timeline, config, words :: any)
	local player = game:GetService("Players").LocalPlayer
	if player then
		timeline.choose(player.LocaleId)
	end
	current = timeline
	return current
end
return Film
