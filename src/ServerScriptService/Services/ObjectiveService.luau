--!strict
-- Owns mission progress. Objectives are completed strictly in order and only by server
-- code; the current index is replicated through a ReplicatedStorage attribute, so every
-- player (including late joiners) always sees the same mission state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ObjectiveConfig = require(ReplicatedStorage.Config.ObjectiveConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local ObjectiveStory = require(script.Parent.Parent.Data.ObjectiveStory)
local PlayerService = require(script.Parent.PlayerService)
local NetService = require(script.Parent.Parent.Services.NetService)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

local log = Logger.new("ObjectiveService")

local ObjectiveService = {}

-- Fired with (completedId: string, nextId: string?) after an objective was completed.
ObjectiveService.completed = Signal.new()

local index = 1
local observedPlayers: { [Player]: boolean } = {}

local function indexOf(id: string): number?
	for position, objective in ObjectiveConfig.List do
		if objective.id == id then
			return position
		end
	end
	return nil
end

local function objectiveTranslationKey(id: string, field: string): string
	local snakeCaseId = string.gsub(id, "(%u)", "_%1")
	snakeCaseId = string.gsub(snakeCaseId, "(%d+)", "_%1")
	snakeCaseId = string.lower(string.sub(snakeCaseId, 2))
	return "objective." .. snakeCaseId .. "." .. field
end

function ObjectiveService.Init(_self: any)
	ReplicatedStorage:SetAttribute(GameState.OBJECTIVE_ATTRIBUTE, index)
end

local function updatePlayerHint(player: Player)
	local objectiveId = ObjectiveService.currentId()
	local story = objectiveId and ObjectiveStory[objectiveId]
	local hint = ""
	if story then
		hint = LocalizationManager.translate(
			objectiveTranslationKey(objectiveId :: string, "story_hint"),
			nil,
			player
		)
	end
	player:SetAttribute(GameState.OBJECTIVE_HINT_ATTRIBUTE, hint)
end

function ObjectiveService.Start(_self: any)
	PlayerService.observePlayers(function(player: Player)
		if observedPlayers[player] then
			return
		end
		observedPlayers[player] = true
		updatePlayerHint(player)
		player:GetAttributeChangedSignal("TLS_Locale"):Connect(function()
			updatePlayerHint(player)
		end)
		player.AncestryChanged:Connect(function(_, parent: Instance?)
			if parent == nil then
				observedPlayers[player] = nil
			end
		end)
	end)
end

local function updateAllPlayerHints()
	for _, player in game:GetService("Players"):GetPlayers() do
		updatePlayerHint(player)
	end
end

-- The id of the current objective, or nil when the mission is complete.
function ObjectiveService.currentId(): string?
	local objective = ObjectiveConfig.List[index]
	return if objective then objective.id else nil
end

-- Gets the localized text for the current objective
function ObjectiveService.getCurrentObjectiveText(player: Player?): string
	local objective = ObjectiveConfig.List[index]
	if not objective then
		return ""
	end
	local key = objectiveTranslationKey(objective.id, "text")
	return LocalizationManager.translate(key, nil, player)
end

-- Gets the localized hint for the current objective
function ObjectiveService.getCurrentObjectiveHint(player: Player?): string
	local objective = ObjectiveConfig.List[index]
	if not objective or not objective.hint then
		return ""
	end
	local key = objectiveTranslationKey(objective.id, "hint")
	return LocalizationManager.translate(key, nil, player)
end

-- Gets the localized text for a specific objective by id
function ObjectiveService.getObjectiveText(id: string, player: Player?): string
	local position = indexOf(id)
	if not position then
		return id
	end
	local objective = ObjectiveConfig.List[position]
	local key = objectiveTranslationKey(objective.id, "text")
	return LocalizationManager.translate(key, nil, player)
end

-- Gets the localized hint for a specific objective by id
function ObjectiveService.getObjectiveHint(id: string, player: Player?): string
	local position = indexOf(id)
	if not position then
		return ""
	end
	local objective = ObjectiveConfig.List[position]
	if not objective.hint then
		return ""
	end
	local key = objectiveTranslationKey(objective.id, "hint")
	return LocalizationManager.translate(key, nil, player)
end

function ObjectiveService.isActive(id: string): boolean
	return ObjectiveService.currentId() == id
end

-- True when the objective is behind the current one.
function ObjectiveService.isCompleted(id: string): boolean
	local position = indexOf(id)
	return position ~= nil and position < index
end

function ObjectiveService.allCompleted(): boolean
	return index > #ObjectiveConfig.List
end

-- Completes the objective only if it is the current one. Returns whether it advanced, so
-- callers can report conditions freely without tracking order themselves.
function ObjectiveService.complete(id: string): boolean
	if not indexOf(id) then
		log:warn(`Unknown objective "{id}"`)
		return false
	end
	if not ObjectiveService.isActive(id) then
		return false
	end
	index += 1
	updateAllPlayerHints()
	ReplicatedStorage:SetAttribute(GameState.OBJECTIVE_ATTRIBUTE, index)
	local nextId = ObjectiveService.currentId()
	log:info(`Objective complete: {id}; next: {nextId or "none"}`)
	ObjectiveService.completed:Fire(id, nextId)

	-- Fire localized objective completion notification for all players
	for _, player in game:GetService("Players"):GetPlayers() do
		local text = LocalizationManager.translate(
			"notify.objective_complete",
			{ objective = ObjectiveService.getObjectiveText(id, player) },
			player
		)
		NetService.fire("Notify", player, text, "objective")
	end

	return true
end

return ObjectiveService
