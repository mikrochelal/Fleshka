--!strict
-- The cinematic and regular spawns share a single station entrance. The authored
-- SpawnLocation in the film stays intact, including after stopping a playtest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlayerConfig = require(ReplicatedStorage.Config.PlayerConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PlayerLifecycle = require(ReplicatedStorage.Shared.PlayerLifecycle)
local Logger = require(ReplicatedStorage.Shared.Logger)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)

local log = Logger.new("Spawn")
local SpawnSystem = {}
local slots: { [Player]: number } = {}
local stationSpawn: SpawnLocation? = nil

local function slotOffset(player: Player): Vector3
	local slot: number? = slots[player]
	if not slot then
		local occupied: { [number]: boolean } = {}
		for owner, index in slots do
			if owner.Parent == Players then
				occupied[index] = true
			end
		end
		slot = PlayerLifecycle.pickSlot(
			player:GetAttribute(GameState.MARK_ATTRIBUTE),
			occupied,
			#PlayerConfig.SpawnSlots
		)
		if not slot then
			return Vector3.zero
		end
		slots[player] = slot
	end
	return PlayerConfig.SpawnSlots[slot]
end

local function entrance(): BasePart?
	if not WorldService.isReady() then
		return nil
	end
	for _, marker in WorldService.getTagged("TLS_Spawn") do
		if
			marker:GetAttribute("Checkpoint") == "Start"
			and WorldService.zoneAt(marker.Position) == PlayerConfig.SpawnRoom
		then
			return marker
		end
	end
	return nil
end

-- Prefer the actual tagged checkpoint. A missing marker can be recovered from
-- the live elevator zone without ever choosing a film set or a backup model.
local function entryPoint(): Vector3?
	local marker = entrance()
	if marker then
		return marker.Position
	end
	return WorldService.floorPoint(
		PlayerConfig.SpawnRoom,
		Vector3.yAxis * PlayerConfig.SpawnR6Height
	)
end

-- Use a temporary, invisible spawn at the entrance for engine spawn placement.
-- LoadCharacterAsync may perform that placement AFTER CharacterAdded handlers.
local function bindRespawn(player: Player, point: Vector3)
	if not stationSpawn then
		local folder = WorldService.runtimeFolder()
		if folder:FindFirstChild("StationRespawn") then
			log:warn("StationRespawn already exists. Leaving it untouched.")
			return
		end
		local floor = WorldService.floorPoint(PlayerConfig.SpawnRoom)
		if not floor then
			return
		end
		local pad = Instance.new("SpawnLocation")
		pad.Name = "StationRespawn"
		pad.Size = Vector3.one
		pad.Anchored = true
		pad.Transparency = 1
		pad.CanTouch = false
		pad.CanQuery = false
		pad.CanCollide = false
		pad.Neutral = true
		pad.Enabled = true
		pad.Duration = 0
		pad.CFrame = CFrame.new(point.X, floor.Y - pad.Size.Y / 2, point.Z)
		pad.Parent = folder
		stationSpawn = pad
	end
	if stationSpawn then
		player.RespawnLocation = stationSpawn
	end
end

-- Never yield in a timed film cue. Stream ahead of the actual transfer.
function SpawnSystem.prepareArrival(player: Player)
	local point = entryPoint()
	if not point or player.Parent ~= Players then
		return
	end
	bindRespawn(player, point)
	if Workspace.StreamingEnabled then
		task.spawn(function()
			local ok, err = pcall(function()
				player:RequestStreamAroundAsync(point, PlayerConfig.SpawnStreamSeconds)
			end)
			if not ok and player.Parent == Players then
				log:warn(`Entrance stream request failed for {player.Name}: {err}`)
			end
		end)
	end
end

local function standingFrame(
	player: Player,
	character: Model,
	point: Vector3,
	room: string,
	facing: string?
): CFrame?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local zone = WorldService.getZone(room)
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 or not zone then
		return nil
	end
	local offset = zone.CFrame:VectorToWorldSpace(slotOffset(player))
	local shifted = point + offset
	if WorldService.zoneAt(shifted) ~= room then
		shifted = point
	end
	local floor = WorldService.floorPoint(room)
	if not floor then
		return nil
	end
	local height = if humanoid.RigType == Enum.HumanoidRigType.R6
		then PlayerConfig.SpawnR6Height
		else humanoid.HipHeight + root.Size.Y / 2
	local position =
		Vector3.new(shifted.X, floor.Y + height + PlayerConfig.SpawnClearance, shifted.Z)
	if WorldService.zoneAt(position) ~= room then
		return nil
	end
	local target = if facing then WorldService.getZone(facing) else nil
	if target then
		local direction = (target.Position - position) * Vector3.new(1, 0, 1)
		if direction.Magnitude > 0 then
			return CFrame.lookAt(position, position + direction)
		end
	end
	return CFrame.new(position)
end

local function moveCharacter(player: Player, character: Model, frame: CFrame, room: string): boolean
	local root = character:FindFirstChild("HumanoidRootPart")
	if
		not root
		or not root:IsA("BasePart")
		or player.Character ~= character
		or not character:IsDescendantOf(Workspace)
	then
		return false
	end
	-- A model's pivot is not always its root, especially on custom characters.
	character:PivotTo(frame * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	return WorldService.zoneAt(root.Position) == room
end

-- Called at the blackout and checked again at handoff. An already landed
-- character stays exactly where it is. Never trust a stale flag on the film set.
function SpawnSystem.arrive(player: Player, character: Model): boolean
	if player.Character ~= character or player.Parent ~= Players then
		return false
	end
	local root = PlayerService.getAliveRoot(player)
	if not root or not character:IsDescendantOf(Workspace) then
		return false
	end
	local room = PlayerConfig.SpawnRoom
	if
		character:GetAttribute(GameState.ARRIVED_ATTRIBUTE) == true
		and WorldService.zoneAt(root.Position) == room
	then
		return true
	end
	local point = entryPoint()
	if not point then
		return false
	end
	local frame = standingFrame(player, character, point, room, PlayerConfig.SpawnFacingRoom)
	if not frame or not moveCharacter(player, character, frame, room) then
		return false
	end
	character:SetAttribute(GameState.ARRIVAL_TARGET_ATTRIBUTE, frame)
	character:SetAttribute(GameState.ARRIVED_ATTRIBUTE, true)
	log:info(`{player.Name} arrived in {room} facing {PlayerConfig.SpawnFacingRoom}`)
	return true
end

function SpawnSystem.placeAtStart(player: Player): boolean
	local character = player.Character
	return character ~= nil and SpawnSystem.arrive(player, character)
end

function SpawnSystem.placeInRoom(player: Player, roomName: string): boolean
	local character = player.Character
	local zone = WorldService.getZone(roomName)
	if character and zone then
		local frame = standingFrame(player, character, zone.Position, roomName, nil)
		if frame then
			return moveCharacter(player, character, frame, roomName)
		end
	end
	return SpawnSystem.placeAtStart(player)
end

function SpawnSystem.Start(_self: any)
	PlayerService.playerRemoving:Connect(function(player: Player)
		slots[player] = nil
	end)
	WorldService.onReady(function()
		if not entrance() then
			log:warn(
				"Missing TLS_Spawn Start in the live elevator. Trying the tagged elevator zone."
			)
		end
		PlayerService.observePlayers(function(player)
			SpawnSystem.prepareArrival(player)
		end)
		-- The director owns all loads in film places, including late joins and
		-- deaths. It calls arrive after LoadCharacterAsync, never from two timers.
		if SessionService.getDescentState() then
			return
		end
		PlayerService.observeCharacters(function(player, character)
			local root = character:WaitForChild("HumanoidRootPart", PlayerConfig.SpawnRootTimeout)
			if root and player.Character == character then
				if not character:IsDescendantOf(Workspace) then
					character.AncestryChanged:Wait()
				end
				if player.Character == character and not SpawnSystem.arrive(player, character) then
					log:warn(`Failed to place {player.Name} at the station entrance`)
				end
			end
		end)
	end)
end

return SpawnSystem
