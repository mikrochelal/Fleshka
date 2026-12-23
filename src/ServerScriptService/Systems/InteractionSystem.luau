--!strict
-- Turns world objects into interactive ones.
--
-- World contract: an object tagged `TLS_Interactable` (a BasePart, Attachment, or a Model
-- with a PrimaryPart, inside Workspace) with string attributes `Kind` and `Id`.
-- Optional attributes: `ActionText`, `ObjectText` (prompt wording), `InteractEnabled`
-- (boolean, default true) and `RequireLineOfSight` (boolean, defaults to shared config).
-- Changing any of them at runtime updates the prompt.
--
-- The server adds a ProximityPrompt to each tagged object. Prompts give keyboard, touch and
-- gamepad input for free, but the trigger comes from the client, so every trigger is
-- re-validated here before the handler registered for the object's Kind runs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local InteractionConfig = require(ReplicatedStorage.Config.InteractionConfig)
local ObjectiveConfig = require(ReplicatedStorage.Config.ObjectiveConfig)
local MissionGateConfig = require(ReplicatedStorage.Config.MissionGateConfig)
local MissionGateRules = require(ReplicatedStorage.Shared.MissionGateRules)
local InteractionRules = require(ReplicatedStorage.Shared.InteractionRules)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local NetService = require(script.Parent.Parent.Services.NetService)

export type Handler = (player: Player, target: Instance, id: string) -> ()

type Binding = { prompt: ProximityPrompt, connections: { RBXScriptConnection } }

local TAG = "TLS_Interactable"
local PROMPT_NAME = "TLS_Prompt"
local WATCHED_ATTRIBUTES = {
	"ActionText",
	"ObjectText",
	"InteractEnabled",
	"RequireLineOfSight",
	"Kind",
	"Id",
}

local log = Logger.new("Interaction")

local InteractionSystem = {}

local handlers: { [string]: Handler } = {}
local lastUse: { [Player]: number } = setmetatable({} :: any, { __mode = "k" })
local bindings: { [Instance]: Binding } = {}

local function objectiveIdsFor(target: Instance): { string }?
	local id = target:GetAttribute("Id")
	local kind = target:GetAttribute("Kind")
	if type(id) == "string" and MissionGateConfig.ByProp[id] then
		return MissionGateConfig.ByProp[id]
	end
	if type(kind) == "string" then
		return MissionGateConfig.ByKind[kind]
	end
	return nil
end

local function isMissionAvailable(target: Instance): boolean
	local kind = target:GetAttribute("Kind")
	local readableDocument = type(kind) == "string"
		and MissionGateConfig.ReadableKinds[kind] == true
	local currentIndex = ReplicatedStorage:GetAttribute(GameState.OBJECTIVE_ATTRIBUTE)
	local currentObjective = MissionGateRules.currentObjectiveId(
		if type(currentIndex) == "number" then currentIndex else nil,
		ObjectiveConfig.List
	)
	return MissionGateRules.isAvailable(currentObjective, objectiveIdsFor(target), readableDocument)
end

-- Track player characters to clear interaction cooldown on respawn
local playerCharacters: { [Player]: Model } = setmetatable({} :: any, { __mode = "k" })

-- The instance that carries the prompt and defines the object's position.
local function anchorOf(target: Instance): Instance?
	if target:IsA("BasePart") or target:IsA("Attachment") then
		return target
	elseif target:IsA("Model") then
		return target.PrimaryPart
	end
	return nil
end

local function positionOf(target: Instance): Vector3?
	local anchor = anchorOf(target)
	if not anchor then
		return nil
	elseif anchor:IsA("BasePart") then
		return anchor.Position
	elseif anchor:IsA("Attachment") then
		return anchor.WorldPosition
	end
	return nil
end

local function isEnabled(target: Instance): boolean
	return target:GetAttribute("InteractEnabled") ~= false
end

local function requiresLineOfSight(target: Instance): boolean
	local override = target:GetAttribute("RequireLineOfSight")
	return InteractionRules.requiresLineOfSight(
		InteractionConfig.RequireLineOfSight,
		if type(override) == "boolean" then override else nil
	)
end

local function hasLineOfSight(
	character: Model,
	from: Vector3,
	to: Vector3,
	target: Instance
): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local result = Workspace:Raycast(from, to - from, params)
	if not result then
		return true
	end
	local hit = result.Instance
	if hit == target or hit:IsDescendantOf(target) then
		return true
	end
	-- An Attachment has no geometry of its own; reaching the part it sits on is enough.
	return target:IsA("Attachment") and hit == target.Parent
end

-- Returns nil when the interaction is allowed, otherwise the reason it was refused.
local function validate(player: Player, target: Instance): string?
	if not SessionService.isPlaying() or player:GetAttribute(GameState.Station.Hidden) then
		return "session paused"
	end
	if not PlayerService.getData(player) then
		return "unknown player"
	end
	local root = PlayerService.getAliveRoot(player)
	local character = player.Character
	if not root or not character then
		return "no living character"
	end
	if not target:IsDescendantOf(Workspace) or not CollectionService:HasTag(target, TAG) then
		return "target is not interactable"
	end
	if not isEnabled(target) then
		return "disabled"
	end
	if not isMissionAvailable(target) then
		return "not this objective"
	end

	local now = os.clock()
	local last = lastUse[player]
	if last and now - last < InteractionConfig.Cooldown then
		return "cooldown"
	end

	local position = positionOf(target)
	if not position then
		return "unsupported target"
	end
	local limit = InteractionConfig.MaxDistance + InteractionConfig.DistanceTolerance
	if (position - root.Position).Magnitude > limit then
		return "too far"
	end
	if
		requiresLineOfSight(target)
		and not hasLineOfSight(character, root.Position, position, target)
	then
		return "no line of sight"
	end

	lastUse[player] = now
	return nil
end

local function onTriggered(player: Player, target: Instance)
	local reason = validate(player, target)
	if reason then
		if reason == "not this objective" then
			NetService.fire(
				"Notify",
				player,
				LocalizationManager.translate("notify.interaction_blocked", nil, player),
				"info"
			)
		end
		return
	end

	local kind = target:GetAttribute("Kind")
	local id = target:GetAttribute("Id")
	if type(kind) ~= "string" or type(id) ~= "string" then
		return
	end
	local handler = handlers[kind]
	if not handler then
		log:warn(`No handler for Kind "{kind}" on {target:GetFullName()}`)
		return
	end

	local ok, err = pcall(handler :: any, player, target, id)
	if not ok then
		log:warn(`Handler for Kind "{kind}" failed: {err}`)
	end
end

local function refresh(target: Instance, prompt: ProximityPrompt)
	local actionText = target:GetAttribute("ActionText")
	local objectText = target:GetAttribute("ObjectText")
	prompt.ActionText = if type(actionText) == "string" then actionText else "Interact"
	prompt.ObjectText = if type(objectText) == "string" then objectText else ""
	prompt.RequiresLineOfSight = requiresLineOfSight(target)
	prompt.Enabled = isEnabled(target) and isMissionAvailable(target)
end

local function refreshAllPrompts()
	for target, binding in bindings do
		if target:IsDescendantOf(Workspace) then
			refresh(target, binding.prompt)
		end
	end
end

local function bind(target: Instance)
	if bindings[target] or not target:IsDescendantOf(Workspace) then
		return
	end
	local anchor = anchorOf(target)
	if not anchor then
		log:warn(
			`{target:GetFullName()} is tagged {TAG} but is not a Part, Attachment or Model with a PrimaryPart`
		)
		return
	end
	if
		type(target:GetAttribute("Kind")) ~= "string"
		or type(target:GetAttribute("Id")) ~= "string"
	then
		-- Decorative placeholders (named Placeholder_*) are tagged by the map generator
		-- but cleaned up by WorldProps.ensure(). Suppress warning for these known cases.
		if not target.Name:match("^Placeholder_") then
			log:warn(`{target:GetFullName()} needs string attributes "Kind" and "Id"`)
		end
		return
	end

	-- Always create a fresh ProximityPrompt to avoid stale settings from previous binds.
	-- Clean up any existing prompt first.
	local existing = anchor:FindFirstChild(PROMPT_NAME)
	if existing then
		existing:Destroy()
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.MaxActivationDistance = InteractionConfig.MaxDistance
	refresh(target, prompt)
	prompt.Parent = anchor

	local connections = {
		prompt.Triggered:Connect(function(player)
			log:info(
				`ProximityPrompt triggered by {player.Name} on {target.Name} (Kind: {target:GetAttribute(
					"Kind"
				)}, Id: {target:GetAttribute("Id")})`
			)
			onTriggered(player, target)
		end),
	}
	for _, attribute in WATCHED_ATTRIBUTES do
		table.insert(
			connections,
			target:GetAttributeChangedSignal(attribute):Connect(function()
				refresh(target, prompt)
			end)
		)
	end
	bindings[target] = { prompt = prompt, connections = connections }
	log:info(
		`Bound interaction: {target.Name} (Kind: {target:GetAttribute("Kind")}, Id: {target:GetAttribute(
			"Id"
		)}) at {anchor:GetFullName()}`
	)
end

local function unbind(target: Instance)
	local binding = bindings[target]
	if not binding then
		return
	end
	bindings[target] = nil
	for _, connection in binding.connections do
		connection:Disconnect()
	end
	binding.prompt:Destroy()
end

-- Registers the server-side behaviour for every object whose `Kind` attribute equals `kind`.
function InteractionSystem.registerKind(kind: string, handler: Handler)
	assert(not handlers[kind], `Interaction kind "{kind}" is already registered`)
	handlers[kind] = handler
end

-- Checks if a kind is already registered (for idempotent registration).
function InteractionSystem.isKindRegistered(kind: string): boolean
	return handlers[kind] ~= nil
end

function InteractionSystem.Start(_self: any)
	ObjectiveService.completed:Connect(refreshAllPrompts)
	-- The replicated mission index is the durable source of truth. Listening to its
	-- attribute also refreshes prompts when a completion is applied outside this module's
	-- signal callback (for example during reconnect or a late initialization).
	ReplicatedStorage:GetAttributeChangedSignal(GameState.OBJECTIVE_ATTRIBUTE)
		:Connect(refreshAllPrompts)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(unbind)
	local tagged = CollectionService:GetTagged(TAG)
	for _, target in tagged do
		bind(target)
	end
	log:info(`{#tagged} tagged object(s) found`)

	-- Track player characters to clear interaction cooldown on respawn
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			playerCharacters[player] = character
			-- Clear interaction cooldown on respawn so players can interact immediately
			lastUse[player] = nil
		end)
		if player.Character then
			playerCharacters[player] = player.Character
		end
	end)
	for _, player in Players:GetPlayers() do
		if player.Character then
			playerCharacters[player] = player.Character
		end
		player.CharacterAdded:Connect(function(character)
			playerCharacters[player] = character
			lastUse[player] = nil
		end)
	end
end

return InteractionSystem
