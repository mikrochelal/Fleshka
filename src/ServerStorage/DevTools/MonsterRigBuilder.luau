--!strict
-- Development tool: builds jointed, part-made monster rigs from Shared/MonsterRigSpec into
-- ServerStorage.TLS_MonsterModels. Run by hand from the Studio Command Bar (edit mode):
--
--   require(game.ServerStorage.TLS_DevTools.MonsterRigBuilder).buildAll()
--   require(game.ServerStorage.TLS_DevTools.MonsterRigBuilder).build("Copy")
--   require(game.ServerStorage.TLS_DevTools.MonsterRigBuilder).status()
--
-- Idempotent: it never replaces or edits a model that already exists, so hand edits and
-- artist models in TLS_MonsterModels are safe. To rebuild one, delete it yourself first.
-- Game code never requires this module.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MonsterRigSpec = require(ReplicatedStorage.Shared.MonsterRigSpec)

local FOLDER = "TLS_MonsterModels"
local RIG_VERSION = 1

local MonsterRigBuilder = {}

local function vec(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

local function angles(v: { number }?): CFrame
	if not v then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
end

local function folder(): Folder
	local f = ServerStorage:FindFirstChild(FOLDER)
	if f and f:IsA("Folder") then
		return f
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER
	created.Parent = ServerStorage
	return created
end

local function makePart(p: MonsterRigSpec.PartSpec, scale: number): Part
	local part = Instance.new("Part")
	part.Name = p.name
	if p.shape == "Ball" then
		part.Shape = Enum.PartType.Ball
	elseif p.shape == "Cylinder" then
		part.Shape = Enum.PartType.Cylinder
	end
	part.Size = vec(p.size) * scale
	local material = (Enum.Material :: any)[p.material or "SmoothPlastic"]
	part.Material = material or Enum.Material.SmoothPlastic
	local c = p.color or { 120, 120, 120 }
	part.Color = Color3.fromRGB(c[1], c[2], c[3])
	part.Transparency = p.transparency or 0
	part.CastShadow = (p.transparency or 0) < 1
	part.Anchored = p.parent == nil
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

function MonsterRigBuilder.build(name: string): Model?
	local spec = MonsterRigSpec.get(name)
	if not spec then
		warn(`[TLS:Rig] unknown monster {name}`)
		return nil
	end
	local problems = MonsterRigSpec.validate(spec)
	if #problems > 0 then
		warn(`[TLS:Rig] {name} spec is invalid: {table.concat(problems, "; ")}`)
		return nil
	end
	local target = folder()
	local existing = target:FindFirstChild(name)
	if existing then
		print(`[TLS:Rig] {name} already exists in {FOLDER}; left untouched`)
		return if existing:IsA("Model") then existing else nil
	end

	local model = Instance.new("Model")
	model.Name = name
	local built: { [string]: Part } = {}
	for _, p in spec.parts do
		local part = makePart(p, spec.scale)
		if p.parent == nil then
			part.CFrame = CFrame.new(0, spec.rootHeight * spec.scale, 0)
		else
			local parentPart = built[p.parent]
			local c0 = CFrame.new(vec(p.pivot) * spec.scale) * angles(p.rot)
			local c1 = CFrame.new(-vec(p.offset) * spec.scale)
			part.CFrame = parentPart.CFrame * c0 * c1:Inverse()
			local motor = Instance.new("Motor6D")
			motor.Name = p.name
			motor.Part0 = parentPart
			motor.Part1 = part
			motor.C0 = c0
			motor.C1 = c1
			motor.Parent = part
		end
		part.Parent = model
		built[p.name] = part
	end
	for _, l in spec.lights do
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(l.color[1], l.color[2], l.color[3])
		light.Range = l.range * spec.scale
		light.Brightness = l.brightness
		light.Shadows = true
		light.Parent = built[l.part]
	end
	local root = built.Root
	model.PrimaryPart = root
	local controller = Instance.new("AnimationController")
	controller.Parent = model
	local animator = Instance.new("Animator")
	animator.Parent = controller

	-- Measure the real feet height and put the model pivot on the floor under the root.
	local box, size = model:GetBoundingBox()
	local floorY = box.Position.Y - size.Y / 2
	model.WorldPivot = CFrame.new(root.Position.X, floorY, root.Position.Z)
	model:SetAttribute("Monster", name)
	model:SetAttribute("RigKind", "PartRig")
	model:SetAttribute("RigVersion", RIG_VERSION)
	model:SetAttribute("EyeHeight", spec.eyeHeight)
	model:SetAttribute("RootAboveFeet", root.Position.Y - floorY)
	model.Parent = target
	print(
		`[TLS:Rig] built {name}: {#spec.parts} parts, height {string.format("%.1f", size.Y)} studs`
	)
	return model
end

function MonsterRigBuilder.buildAll()
	for _, name in MonsterRigSpec.Names do
		MonsterRigBuilder.build(name)
	end
end

function MonsterRigBuilder.status()
	local f = ServerStorage:FindFirstChild(FOLDER)
	for _, name in MonsterRigSpec.Names do
		local m = f and f:FindFirstChild(name)
		if not m then
			print(`[TLS:Rig] {name}: missing (game uses the placeholder body)`)
		else
			local names = {}
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(names, d.Name)
				end
			end
			local missing = MonsterRigSpec.missingParts(name, names)
			local kind = m:GetAttribute("RigKind") or "custom"
			if #missing == 0 then
				print(`[TLS:Rig] {name}: OK ({kind}, {#names} parts)`)
			else
				warn(`[TLS:Rig] {name}: missing parts {table.concat(missing, ", ")}`)
			end
		end
	end
end

return MonsterRigBuilder
