--!strict
-- Join the existing set to the lower deck once, before the first shot.
-- All edits are in the running DataModel. Neither film nor station is cloned.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Config.ApproachConfig)
local PC = require(RS.Config.PlayerConfig)
local State = require(RS.Shared.GameState)
local Plan = require(RS.Shared.ApproachPlan)
local World = require(script.Parent.WorldService)
local Stairs = require(script.Parent.ApproachStairs)
local WalkIn = {}
local installed = false
local function part(parent: Instance, key: string): BasePart?
	local p = parent:FindFirstChild(key)
	return if p and p:IsA("BasePart") then p else nil
end

local function mask(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	for _, v in p:GetDescendants() do
		if v:IsA("SurfaceGui") then
			v.Enabled = false
		end
	end
end
local function build(state: Instance): boolean
	if installed then
		return true
	end
	local collider = World.getTagged("TLS_StationDoorCollider")[1]
	local landing = collider and collider.Parent
	local room = World.getRoomFolder(PC.SpawnRoom)
	if not landing or not landing:IsA("Model") or not landing.Parent or not room then
		return false
	end
	World.markOffstage(landing.Parent, C.OffstageTag)
	local car: Model? = nil
	for _, panel in World.getTagged("TLS_StationDoorPanel") do
		local m = panel.Parent
		if m and m:IsA("Model") and m ~= landing and m.Parent == landing.Parent then
			car = m
		end
	end
	local deck = part(room, "Floor")
	local endWall = part(landing, "J_End")
	local branch = part(landing, "J_Floor")
	local door = part(landing, "J_DoorLeaf")
	local plaque = part(landing, "J_DoorNumber")
	local floor = part(landing, "Floor")
	if
		not car
		or not deck
		or not endWall
		or not branch
		or not door
		or not plaque
		or not floor
		or not Plan.valid(C)
		or math.abs(deck.Size.X - C.RoomWidth) > 0.01
		or math.abs(deck.Size.Z - C.RoomDepth) > 0.01
		or math.abs(deck.Size.Y - 1) > 0.01
		or math.abs(branch.Size.Z - 8.5) > 0.05
		or math.abs(deck.CFrame.RightVector.X - 1) > 0.001
	then
		return false
	end
	local home = World.runtimeFolder()
	home:AddTag(require(RS.Config.FilmConfig).RootTag)
	if home:FindFirstChild("StationApproach") then
		return false
	end
	local base = deck.CFrame * CFrame.new(0, deck.Size.Y / 2, 0)
	local p = Plan.make(C)
	local old =
		Vector3.new(endWall.Position.X, branch.Position.Y + branch.Size.Y / 2, endWall.Position.Z)
	local delta = base:PointToWorldSpace(Vector3.new(p.portal, -C.Drop, C.Side)) - old
	local geometry = Instance.new("Model")
	geometry.Name = "StationApproach"
	geometry.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	Stairs.build(geometry, base)
	Stairs.route(geometry, base)
	geometry.Parent = home
	landing:PivotTo(landing:GetPivot() + delta)
	car:PivotTo(car:GetPivot() + delta)
	-- The scripted time stop freezes these particles next to the lens.
	for _, v in landing.Parent:GetDescendants() do
		if v:IsA("ParticleEmitter") and v.Name == "DustEmitter" then
			v.Size = NumberSequence.new(C.CabinDustSize)
			v.Rate = C.CabinDustRate
		end
	end
	for _, v in { deck, endWall, door, plaque } do
		mask(v)
	end
	-- Bounds are attached to the original graph entrance. Nothing here completes a mission.
	for _, f in { floor, branch } do
		World.extendRoom(
			PC.SpawnRoom,
			f.CFrame * CFrame.new(0, 5, 0),
			Vector3.new(f.Size.X, 11, f.Size.Z)
		)
	end
	World.extendRoom(
		PC.SpawnRoom,
		base * CFrame.new((p.portal + C.Top) / 2, -C.Drop / 2 + 2, C.Side),
		Vector3.new(C.Top - p.portal + 0.6, C.Drop + 6, C.Width + 0.4)
	)
	local bound = part(car, "Bounds")
	if bound then
		World.extendRoom(PC.SpawnRoom, bound.CFrame, bound.Size)
	end
	landing:AddTag(C.LandingTag)
	state:SetAttribute("StationSetOffset", delta)
	installed = true
	print("[TLS:Approach] Film landing attached to A_Elevator. Stair headroom", p.clearance)
	return true
end
function WalkIn.prepare(state: Instance)
	World.onReady(function()
		local ok, result = pcall(build, state)
		local ready, reason = pcall(function()
			require(script.Parent.FilmExterior).prepare(state)
			return true
		end)
		if not ready then
			warn("[TLS:Approach] Exterior preparation failed", reason)
		end
		if not ok or not result then
			warn("[TLS:Approach] Incompatible set. Keeping the original station spawn.", result)
		end
	end)
end

-- Preserve the actual last frame. Only a missing or displaced actor needs recovery.
function WalkIn.confirm(player: Player, character: Model, mark: CFrame): boolean
	if not installed or player.Character ~= character then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local d = root.Position - mark.Position
	if
		Vector3.new(d.X, 0, d.Z).Magnitude > C.ExitTolerance
		or World.zoneAt(root.Position) ~= PC.SpawnRoom
	then
		return false
	end
	if character:GetAttribute(State.ARRIVED_ATTRIBUTE) ~= true then
		character:SetAttribute(
			State.ARRIVAL_TARGET_ATTRIBUTE,
			CFrame.lookAt(root.Position, root.Position + mark.LookVector)
		)
		character:SetAttribute(State.FILM_EXIT_ATTRIBUTE, true)
		character:SetAttribute(State.ARRIVED_ATTRIBUTE, true)
		print("[TLS:Approach] Released at film exit without moving the character", root.Position)
	end
	return true
end
return WalkIn
