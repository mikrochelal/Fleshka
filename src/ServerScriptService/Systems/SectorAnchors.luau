--!strict
-- The server owns the survey. Only a compact description crosses the network.
local RS = game:GetService("ReplicatedStorage")
local World = require(script.Parent.Parent.Services.WorldService)
local Placement = require(script.Parent.WorldProps.Placement)
local Props = require(script.Parent.Parent.Data.PropList)
local Plan = require(RS.Shared.SectorPlan)
local Inventory: { [string]: Plan.Spec } = require(script.Parent.Parent.Data.SectorInventory) :: any
local C = require(RS.Config.SectorConfig)
local Trials = require(RS.Config.TrialConfig)
local Attr = require(RS.Shared.GameState).Decor
local Anchors = {}

local function footprint(part: BasePart, base: CFrame): Plan.Rect
	local f = base:ToObjectSpace(part.CFrame)
	local r, u, b = f.RightVector, f.UpVector, f.LookVector
	local s = part.Size
	return {
		x = f.X,
		z = f.Z,
		sx = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(b.X) * s.Z,
		sz = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(b.Z) * s.Z,
	}
end

local function survey(parent: Folder, room: Instance, zone: BasePart, spec: Plan.Spec): number
	local shell = room:FindFirstChild("Walls")
	local floor = room:FindFirstChild("Floor")
	if not shell or not floor or not floor:IsA("BasePart") or parent:FindFirstChild(room.Name) then
		return 0
	end
	local base = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0)
	local walls: { Plan.Rect } = {}
	local blocked =
		Plan.reserved(C, room.Name, zone.Size.X, zone.Size.Z, Trials.Rooms, Props, Placement)
	for _, p in shell:GetChildren() do
		if p:IsA("BasePart") and p.Size.Y >= zone.Size.Y - 0.1 and not p:FindFirstChild("Sign") then
			local wall = footprint(p, base)
			if math.min(wall.sx, wall.sz) <= 1.1 then
				table.insert(walls, wall)
			end
		end
	end
	for _, p in room:GetDescendants() do
		if not p:IsA("BasePart") or p == zone or p == floor or p:IsDescendantOf(shell) then
			continue
		end
		if
			base:PointToObjectSpace(p.Position).Y - p.Size.Y * 0.5 < C.Height
			and p.Transparency < 1
		then
			table.insert(blocked, footprint(p, base))
		end
	end
	local main = Plan.pick(C, walls, blocked, spec.kind, spec.face, nil)
	if not main then
		return 0
	end
	local function mount(entry: Plan.Mount, kind: string, key: string, plate: string)
		local origin = base:PointToWorldSpace(Vector3.new(entry.x, 0, entry.z))
		local forward = base:VectorToWorldSpace(Vector3.new(entry.nx, 0, entry.nz))
		local marker = Instance.new("Folder")
		marker.Name = key
		marker:SetAttribute(Attr.Frame, CFrame.lookAt(origin, origin + forward))
		marker:SetAttribute(Attr.Scale, entry.scale)
		marker:SetAttribute(Attr.Kind, kind)
		marker:SetAttribute(Attr.Plate, plate)
		marker:AddTag(C.Tag)
		marker.Parent = parent
	end
	mount(main, spec.kind, room.Name, spec.plate)
	if spec.second then
		local other = Plan.pick(C, walls, blocked, spec.second, nil, main)
		if other then
			mount(other, spec.second, room.Name .. "_Detail", room.Name:sub(1, 1) .. "  /  09")
			return 2
		end
	end
	return 1
end

function Anchors.Start(_self: any)
	World.onReady(function()
		local runtime = World.runtimeFolder()
		if runtime:FindFirstChild(C.Root) then
			return
		end
		local home = Instance.new("Folder")
		home.Name = C.Root
		home.Parent = runtime
		local rooms, sets, letters = 0, 0, {}
		for _, zone in World.getTagged("TLS_Zone") do
			local room = zone.Parent
			local spec = room and Inventory[room.Name]
			if room and spec then
				local made = survey(home, room, zone, spec)
				if made > 0 then
					rooms += 1
					letters[room.Name:sub(1, 1)] = true
					sets += made
				else
					warn("[TLS:SectorArt] No safe wall", room.Name)
				end
			end
		end
		local n = 0
		for _ in letters do
			n += 1
		end
		print(`[TLS:SectorArt] {sets} sets across {rooms} rooms in {n} sectors`)
	end)
end
return Anchors
