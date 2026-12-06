--!strict
-- Puts characters into the station. The spawn point is the map's `TLS_Spawn` marker; the
-- height comes from the real floor under it (found by raycast, with the room's Floor part
-- as a fallback), so nothing here depends on fixed coordinates or folder types.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlayerConfig = require(ReplicatedStorage.Config.PlayerConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local WorldService = require(script.Parent.Parent.Services.WorldService)

local SPAWN_TAG = "TLS_Spawn"
local ROOT_TIMEOUT = 15
-- How long to wait for the map to be ready before warning.
local MAP_READY_TIMEOUT = 10

local log = Logger.new("Spawn")

local SpawnSystem = {}

local slots: { [Player]: number } = setmetatable({} :: any, { __mode = "k" })
local nextSlot = 0

local function slotOffset(player: Player): Vector3
	local slot = slots[player]
	if not slot then
		slot = nextSlot % #PlayerConfig.SpawnSlots + 1
		nextSlot += 1
		slots[player] = slot
	end
	return PlayerConfig.SpawnSlots[slot]
end

-- Height of the walkable surface under a point inside a room.
local function floorHeight(position: Vector3): number?
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters

	local hit = Workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
	if hit then
		return hit.Position.Y
	end

	-- Fallback: the Floor part of the room the point is in.
	local roomName = WorldService.zoneAt(position)
	local folder = roomName and WorldService.getRoomFolder(roomName)
	local floor = folder and folder:FindFirstChild("Floor")
	if floor and floor:IsA("BasePart") then
		return floor.Position.Y + floor.Size.Y / 2
	end
	return nil
end

local function startMarker(): BasePart?
	local markers = WorldService.getTagged(SPAWN_TAG)
	log:info(`startMarker: found {#markers} TLS_Spawn marker(s)`)
	for _, marker in markers do
		local cp = marker:GetAttribute("Checkpoint")
		log:info(`  marker: {marker:GetFullName()} Checkpoint={cp}`)
		if cp == "Start" then
			return marker
		end
	end
	if #markers > 0 then
		log:warn(`No marker with Checkpoint="Start", using first: {markers[1]:GetFullName()}`)
		return markers[1]
	end
	return nil
end

-- Standing position at `point`, shifted by the player's slot when the shifted spot is
-- still inside the same room (never inside a wall or outside the station).
local function standingCFrame(player: Player, point: Vector3, faceRoom: string?): CFrame?
	local room = WorldService.zoneAt(point)
	local shifted = point + slotOffset(player)
	if room == nil or WorldService.zoneAt(shifted) ~= room then
		shifted = point
	end
	local floorY = floorHeight(shifted)
	if not floorY then
		log:warn(`standingCFrame: no floor found under {shifted} (room={room})`)
		return nil
	end
	local position = Vector3.new(shifted.X, floorY + PlayerConfig.SpawnDropHeight, shifted.Z)

	local faceZone = faceRoom and WorldService.getZone(faceRoom)
	if faceZone then
		local target = Vector3.new(faceZone.Position.X, position.Y, faceZone.Position.Z)
		if (target - position).Magnitude > 1 then
			return CFrame.lookAt(position, target)
		end
	end
	return CFrame.new(position)
end

local function moveCharacter(player: Player, character: Model, cframe: CFrame): boolean
	local root = character:WaitForChild("HumanoidRootPart", ROOT_TIMEOUT)
	if not root or not root:IsA("BasePart") or player.Character ~= character then
		log:warn(`moveCharacter: root not ready or character changed for {player.Name}`)
		return false
	end
	-- With instance streaming the destination must be loaded on the client first.
	pcall(function()
		player:RequestStreamAroundAsync(cframe.Position, 5)
	end)
	if player.Character ~= character or not character:IsDescendantOf(Workspace) then
		log:warn(`moveCharacter: character no longer valid for {player.Name}`)
		return false
	end
	character:PivotTo(cframe)
	root.AssemblyLinearVelocity = Vector3.zero
	log:info(`moveCharacter: moved {player.Name} to {cframe}`)
	return true
end

-- Places the player's current character at the station entrance.
function SpawnSystem.placeAtStart(player: Player): boolean
	local character = player.Character
	local marker = startMarker()
	if not character then
		log:warn(`placeAtStart: no character for {player.Name}`)
		return false
	end
	if not marker then
		log:warn(`placeAtStart: no start marker found for {player.Name}`)
		return false
	end
	log:info(`placeAtStart: using marker {marker:GetFullName()} for {player.Name}`)
	local cframe = standingCFrame(player, marker.Position, PlayerConfig.SpawnFacingRoom)
	if not cframe then
		log:warn(`placeAtStart: no floor found under spawn marker {marker:GetFullName()}`)
		return false
	end
	return moveCharacter(player, character, cframe)
end

-- Places the player's current character in the middle of a room; falls back to the
-- entrance when the room does not exist.
function SpawnSystem.placeInRoom(player: Player, roomName: string): boolean
	local character = player.Character
	local point = WorldService.floorPoint(roomName, Vector3.new(0, 3, 0))
	if character and point then
		local cframe = standingCFrame(player, point, nil)
		if cframe then
			return moveCharacter(player, character, cframe)
		end
	end
	return SpawnSystem.placeAtStart(player)
end

function SpawnSystem.Start(_self: any)
	log:info("SpawnSystem.Start: initializing")

	-- Remove any default Roblox SpawnLocations that would interfere with our custom spawn logic.
	-- These are created by default in new places and must not be used.
	local removed = 0
	for _, obj in Workspace:GetDescendants() do
		if obj:IsA("SpawnLocation") then
			log:warn(`Removing default SpawnLocation: {obj:GetFullName()}`)
			obj:Destroy()
			removed += 1
		end
	end
	log:info(`SpawnSystem.Start: removed {removed} default SpawnLocation(s)`)

	PlayerService.observePlayers(function(player)
		-- Shift is the sprint key, so it must not toggle the mouse lock.
		player.DevEnableMouseLock = false
	end)

	PlayerService.observeCharacters(function(player, character)
		log:info(
			`observeCharacters: callback for {player.Name}, character={character and character.Name or "nil"}`
		)
		local readyFired = false
		local connection: RBXScriptConnection?
		connection = WorldService.onReady(function()
			readyFired = true
			if connection then
				connection:Disconnect()
			end
			log:info(`WorldService.onReady fired for {player.Name}`)
			if player.Character ~= character then
				log:info(`  character changed, skipping`)
				return
			end
			if SpawnSystem.placeAtStart(player) then
				log:info(`{player.Name} placed at the station entrance`)
			else
				log:warn(`Could not place {player.Name} in the station`)
			end
		end)

		-- Timeout: if the map isn't ready after MAP_READY_TIMEOUT seconds, warn and try anyway.
		task.delay(MAP_READY_TIMEOUT, function()
			if not readyFired and connection then
				connection:Disconnect()
				log:warn(
					`Map not ready after {MAP_READY_TIMEOUT}s for {player.Name}. `
						.. "No TLS_Spawn markers found. Has the map been generated? (Run MapGenerator in Studio)"
				)
				-- Try to place at start anyway - it will fail gracefully if no marker exists.
				if player.Character == character then
					SpawnSystem.placeAtStart(player)
				end
			end
		end)
	end)

	-- Also handle characters that already exist when this system starts (e.g. in Studio playtest)
	for _, player in Players:GetPlayers() do
		if player.Character then
			log:info(`SpawnSystem.Start: handling existing character for {player.Name}`)
			-- The observeCharacters callback will be called for existing characters via PlayerService
		end
	end
end

return SpawnSystem
