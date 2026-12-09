--!strict
-- Power Restoration puzzle.
--
-- The station's breaker panels (map parts tagged `TLS_BreakerPanel` with a numeric
-- `PanelId`) can be engaged in any order; the main lever works after all four are engaged.
--
-- Progress is never taken away. Engaged breakers stay engaged; the lever refuses until all
-- of them are in, and once they are it always works. Every action is logged.
--
-- Consequences of restoring power: the dead lighting circuits come on, the red emergency
-- lamps go out, and `restored` fires so the rest of the mission can continue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PowerConfig = require(ReplicatedStorage.Config.PowerConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local PowerRules = require(ReplicatedStorage.Shared.PowerRules)
local Signal = require(ReplicatedStorage.Shared.Signal)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local FacilityLights = require(script.Parent.FacilityLights)
local InteractionSystem = require(script.Parent.InteractionSystem)
local WorldProps = require(script.Parent.WorldProps)
local PowerArtController = require(script.Parent.PowerArtController)
local BreakerPlacement = require(script.Parent.BreakerPlacement)
local BreakerArt = require(script.Parent.BreakerArt)
local AudioService = require(script.Parent.AudioService)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

type Panel = { id: number, part: BasePart, name: string, location: string }

local PANEL_TAG = "TLS_BreakerPanel"
local INTERACTABLE_TAG = "TLS_Interactable"
local BREAKER_COUNT = 4

local COLOR_OFF = Color3.fromRGB(120, 40, 38)
local COLOR_ENGAGED = Color3.fromRGB(204, 150, 56)
local COLOR_LIVE = Color3.fromRGB(70, 170, 120)

local log = Logger.new("Power")

local PowerSystem = {}

-- Fired once when power comes back.
PowerSystem.restored = Signal.new()
-- Fired every time a player operates a breaker or the lever.
PowerSystem.controlsUsed = Signal.new()

local panels: { Panel } = {}
local engaged: { number } = {}
local powerOn = false
-- True while the start-up surge is playing; the lever cannot be thrown twice.
local starting = false
local lever: Instance? = nil

local function notify(player: Player, key: string, kind: string, params: { [string]: string }?)
	NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
end

local function notifyAll(key: string, kind: string, params: { [string]: string }?)
	for _, player in game:GetService("Players"):GetPlayers() do
		notify(player, key, kind, params)
	end
end

local function panelById(id: number): Panel?
	for _, panel in panels do
		if panel.id == id then
			return panel
		end
	end
	return nil
end

local function publish()
	ReplicatedStorage:SetAttribute(GameState.BREAKERS_ENGAGED_ATTRIBUTE, #engaged)
	ReplicatedStorage:SetAttribute(GameState.BREAKERS_TOTAL_ATTRIBUTE, #panels)
end

type BreakerSite = { room: string, face: string, along: number, location: string }

local function siteCFrame(site: BreakerSite, anchorSize: Vector3): CFrame?
	local zone = WorldService.getZone(site.room)
	if not zone then
		return nil
	end
	-- Include wall thickness so both the art and prompt anchor stay on the room side of the wall.
	local offset = BreakerPlacement.localTransform(
		site.face,
		site.along,
		{ x = zone.Size.X, y = zone.Size.Y, z = zone.Size.Z },
		anchorSize.Z,
		PowerConfig.BreakerWallThickness,
		PowerConfig.BreakerWallClearance,
		PowerConfig.BreakerCenterAboveFloor
	)
	if not offset then
		return nil
	end
	return zone.CFrame * CFrame.new(offset.x, offset.y, offset.z) * CFrame.Angles(0, offset.yaw, 0)
end

local function buildRuntimeBreaker(id: number, site: BreakerSite, name: string): BasePart?
	local size = Vector3.new(3, 4, 0.6)
	local cframe = siteCFrame(site, size)
	if not cframe then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = `BreakerPanel_{id}`
	local anchor = Instance.new("Part")
	anchor.Name = "InteractionAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = true
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = size
	anchor.CFrame = cframe
	anchor:SetAttribute("PanelId", id)
	anchor:SetAttribute("Kind", "BreakerPanel")
	anchor:SetAttribute("Id", tostring(id))
	anchor:SetAttribute("ActionText", "Switch breaker")
	anchor:SetAttribute("ObjectText", name)
	anchor:SetAttribute("InteractEnabled", true)
	-- The player's own head/accessories can occlude wall controls in first person.
	-- The server still enforces objective state and interaction distance.
	anchor:SetAttribute("RequireLineOfSight", false)
	anchor.Parent = model
	model.PrimaryPart = anchor

	local art = Instance.new("Model")
	art.Name = "TLS_ArtPreview"
	art.Parent = model
	BreakerArt.build(art, anchor, id, name, size)
	model.Parent = WorldService.runtimeFolder()
	anchor:AddTag(PANEL_TAG)
	anchor:AddTag(INTERACTABLE_TAG)
	return anchor
end

local function hideAuthoredBreaker(part: BasePart)
	part:RemoveTag(PANEL_TAG)
	part:RemoveTag(INTERACTABLE_TAG)
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local art = part:FindFirstChild("TLS_ArtPreview", true)
	if art then
		for _, child in art:GetDescendants() do
			if child:IsA("BasePart") then
				child.Transparency = 1
				child.CanCollide = false
				child.CanQuery = false
				child.CanTouch = false
			end
		end
	end
end

local function refresh()
	for _, panel in panels do
		local position = table.find(engaged, panel.id)
		local color, status, artState
		if powerOn then
			color, status, artState = COLOR_LIVE, "LIVE", "Online"
		elseif position then
			color, status, artState =
				COLOR_ENGAGED,
				"ENGAGED " .. tostring(position) .. "/" .. tostring(#panels),
				"Engaged"
		else
			color, status, artState = COLOR_OFF, "OFF", "Off"
		end
		panel.part:SetAttribute(
			"BreakerState",
			if powerOn then "Online" elseif position then "Engaged" else "Default"
		)
		panel.part.Color = color
		panel.part.Material = if color == COLOR_OFF
			then Enum.Material.SmoothPlastic
			else Enum.Material.Neon
		PowerArtController.setIndicators(panel.part, color, artState)
		PowerArtController.setHandle(panel.part, false, position ~= nil or powerOn)
		BreakerArt.setStatus(panel.part, status, color)
	end

	local leverPart = lever and WorldProps.partOf(lever)
	if lever and leverPart then
		local ready = #engaged == #panels
		lever:SetAttribute(
			"LeverState",
			if powerOn
				then "On"
				elseif starting then "Restoring"
				elseif ready then "Ready"
				else "NotReady"
		)
		local color = if powerOn then COLOR_LIVE elseif ready then COLOR_ENGAGED else COLOR_OFF
		local status = if powerOn
			then "ON"
			elseif ready then "READY"
			else tostring(#engaged) .. "/" .. tostring(#panels) .. " BREAKERS"
		leverPart.Color = color
		leverPart.Material = if color == COLOR_OFF
			then Enum.Material.SmoothPlastic
			else Enum.Material.Neon
		PowerArtController.setIndicators(
			leverPart,
			color,
			if powerOn then "Online" elseif ready then "Ready" else "Off"
		)
		PowerArtController.setHandle(leverPart, true, powerOn)
		WorldProps.setLabel(lever, "EMERGENCY POWER\n" .. status, color)
	end
	publish()
end
local function restore(player: Player)
	starting = true
	log:info(`Lever thrown by {player.Name}: start-up sequence begins`)
	if lever then
		lever:SetAttribute("InteractEnabled", false)
		lever:SetAttribute("LeverState", "Restoring")
	end

	local leverPart = lever and WorldProps.partOf(lever)
	local origin = if leverPart then leverPart.Position else nil
	notifyAll("notify.power.starting", "info")
	if origin then
		AudioService.onBreakerEngaged(origin) -- PowerOn sound
	end
	local circuits = table.clone(PowerConfig.UnpoweredCircuits)
	table.insert(circuits, PowerConfig.EmergencyCircuit)
	FacilityLights.flickerCircuits(circuits, PowerConfig.SurgeSeconds)
	task.wait(PowerConfig.SurgeSeconds)

	powerOn = true
	for _, circuit in PowerConfig.UnpoweredCircuits do
		FacilityLights.setCircuit(circuit, true)
	end
	FacilityLights.setCircuit(PowerConfig.EmergencyCircuit, false)
	ReplicatedStorage:SetAttribute(GameState.POWER_ATTRIBUTE, true)
	refresh()

	log:info("Power state: OFF -> ON")
	notifyAll("notify.power.restored", "info")
	if origin then
		AudioService.onBreakerEngaged(origin) -- Machinery sound
		NoiseService.emit(origin, PowerConfig.SuccessNoiseRadius, "PowerRestored", player)
	end
	starting = false
	PowerSystem.restored:Fire(player)
end

local function onPanel(player: Player, _target: Instance, id: string)
	local panel = panelById(tonumber(id) or -1)
	if not panel or not SessionService.isPlaying() or starting then
		return
	end
	PowerSystem.controlsUsed:Fire(player)

	if powerOn then
		notify(player, "notify.power.breaker_live", "info", { breakerName = panel.name })
	elseif table.find(engaged, panel.id) then
		notify(player, "notify.power.breaker_already_engaged", "info", { breakerName = panel.name })
	else
		local result = PowerRules.engage(engaged, panel.id, #panels)
		if not result.changed then
			notify(
				player,
				"notify.power.breaker_already_engaged",
				"info",
				{ breakerName = panel.name }
			)
			return
		end
		PowerArtController.setHandle(panel.part, false, true)
		engaged = result.engaged
		log:info(`{player.Name} engaged {panel.name} ({#engaged}/{#panels})`)
		AudioService.onBreakerEngaged(panel.part.Position)
		refresh()
		if PowerRules.isComplete(engaged, #panels) then
			notifyAll("notify.power.all_breakers_engaged", "info")
		else
			notify(player, "notify.power.breaker_engaged", "info", {
				breakerName = panel.name,
				current = tostring(#engaged),
				total = tostring(#panels),
			})
		end
	end
end

local function onLever(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() or starting then
		return
	end
	PowerSystem.controlsUsed:Fire(player)
	local leverPart = lever and WorldProps.partOf(lever)

	if powerOn then
		notify(player, "notify.power.already_on", "info")
	elseif not PowerRules.isComplete(engaged, #panels) then
		PowerArtController.setHandle(leverPart, true, true)
		task.delay(0.28, function()
			PowerArtController.setHandle(leverPart, true, false)
		end)
		log:info(`{player.Name} tried the lever with {#engaged}/{#panels} breakers engaged`)
		notify(
			player,
			"notify.power.lever_not_ready",
			"warning",
			{ current = tostring(#engaged), total = tostring(#panels) }
		)
	else
		PowerArtController.setHandle(leverPart, true, true)
		restore(player)
	end
end

local function collectPanels()
	local authored = WorldService.getTagged(PANEL_TAG)
	for _, part in authored do
		hideAuthoredBreaker(part)
	end

	local size = Vector3.new(3, 4, 0.6)
	local sites: { BreakerSite } = {}
	for _, site in PowerConfig.BreakerSites do
		if siteCFrame(site, size) then
			table.insert(sites, site)
		end
	end
	local random = Random.new()
	for index = #sites, 2, -1 do
		local swap = random:NextInteger(1, index)
		sites[index], sites[swap] = sites[swap], sites[index]
	end

	local selected: { BreakerSite } = {}
	local selectedRooms: { [string]: boolean } = {}
	for _, site in sites do
		if not selectedRooms[site.room] and #selected < BREAKER_COUNT then
			selectedRooms[site.room] = true
			table.insert(selected, site)
		end
	end
	-- Legacy maps may have fewer than four eligible rooms. Use another safe wall station
	-- (including a second wall in the Power Room) so the required four controls still exist.
	if #selected < BREAKER_COUNT then
		for _, site in sites do
			if not table.find(selected, site) and #selected < BREAKER_COUNT then
				table.insert(selected, site)
			end
		end
	end

	for _, site in selected do
		local id = #panels + 1
		local name = PowerConfig.BreakerNames[id] or `BREAKER {id}`
		local part = buildRuntimeBreaker(id, site, name)
		if part then
			table.insert(panels, { id = id, part = part, name = name, location = site.location })
			log:info(`Breaker {id} placed in {site.location}`)
		else
			log:warn(`Could not create breaker {id} in {site.room}`)
		end
	end
	if #panels < BREAKER_COUNT then
		log:warn(`Only {#panels}/{BREAKER_COUNT} breaker sites exist in this map`)
	end
end

function PowerSystem.isOn(): boolean
	return powerOn
end

-- Breaker locations for the optional maintenance memo. The order is not a puzzle rule.
function PowerSystem.breakerLocations(): { string }
	local locations: { string } = {}
	for _, panel in panels do
		table.insert(locations, `{panel.name}  ({panel.location})`)
	end
	return locations
end

function PowerSystem.Start(_self: any)
	ReplicatedStorage:SetAttribute(GameState.POWER_ATTRIBUTE, false)
	publish()
	InteractionSystem.registerKind("BreakerPanel", onPanel)
	InteractionSystem.registerKind("MainLever", onLever)

	WorldService.onReady(function()
		WorldProps.ensure()
		lever = WorldProps.get("MainLever")
		collectPanels()
		if #panels == 0 then
			log:warn(`No {PANEL_TAG} parts in the map: the lever alone will restore power`)
		end
		if not lever then
			log:warn("Main lever was not placed: power cannot be restored")
		end

		-- The station starts on emergency power only.
		for _, circuit in PowerConfig.UnpoweredCircuits do
			FacilityLights.setCircuit(circuit, false)
		end
		refresh()
		log:info(`{#panels} breaker panel(s); any-order operation enabled`)
	end)
end

return PowerSystem
