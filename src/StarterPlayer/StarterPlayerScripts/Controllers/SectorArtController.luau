--!strict
-- The client bootstrap starts these controllers after the camera handoff.
local RS = game:GetService("ReplicatedStorage")
local Collection = game:GetService("CollectionService")
local C = require(RS.Config.SectorConfig)
local Theme = require(RS.Config.ThemeConfig)
local Attr = require(RS.Shared.GameState).Decor
local Sketch = require(RS.Shared.SectorSketch)
local builders: { [string]: (any) -> () } = {}
local function register(group: { [string]: (any) -> () })
	for kind, draw in group do
		builders[kind] = draw
	end
end
register(require(RS.Config.StationInstruments))
register(require(RS.Config.StationMachinery))
register(require(RS.Config.StationWards))
register(require(RS.Config.StationStores))
local materials: { [string]: Enum.Material } = {
	Metal = Enum.Material.Metal,
	Neon = Enum.Material.Neon,
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Fabric = Enum.Material.Fabric,
	Wood = Enum.Material.Wood,
	Concrete = Enum.Material.Concrete,
}
local palette: { [string]: Color3 } = {}
local colors: { [string]: { number } } = C.Palette
for key, rgb in colors do
	palette[key] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end
local sectors: { [string]: Color3 } = Theme.Sectors
local Art = {}
local started = false
local marks: { [Instance]: boolean } = {}
local live: { [Instance]: Model } = {}

local function label(part: Part, text: string)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 45
	face.MaxDistance = C.TextRange
	face.LightInfluence = 0.43
	local plate = Instance.new("TextLabel")
	plate.BackgroundTransparency = 1
	plate.Size = UDim2.fromScale(0.94, 0.82)
	plate.Position = UDim2.fromScale(0.03, 0.09)
	plate.TextScaled = true
	plate.Font = Enum.Font.Code
	plate.AutoLocalize = false
	plate.TextColor3 = if part.Color == palette.Paper then palette.Dark else palette.Chalk
	plate.Text = text
	plate.Parent = face
	face.Parent = part
end

local function build(marker: Instance, frame: CFrame)
	if marker:FindFirstChild(C.Model) then
		return
	end
	local kind = marker:GetAttribute(Attr.Kind)
	local plate = marker:GetAttribute(Attr.Plate)
	local scale = marker:GetAttribute(Attr.Scale)
	if
		typeof(kind) ~= "string"
		or typeof(plate) ~= "string"
		or typeof(scale) ~= "number"
		or not builders[kind]
	then
		return
	end
	local tint = sectors[string.sub(marker.Name, 1, 1)] or palette.Steel
	local p = Sketch.new(plate)
	builders[kind](p)
	local model = Instance.new("Model")
	model.Name = C.Model
	for _, e in p.pieces do
		local part = Instance.new("Part")
		part.Name = e.name
		part.Anchored = true
		part.CastShadow = false
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = materials[e.material]
		part.Color = if e.color == "Sector" then tint else palette[e.color]
		local at = frame
			* CFrame.new(-e.x * scale, e.y * scale, -e.z * scale)
			* CFrame.Angles(0, 0, -e.angle)
		if e.shape == "Dial" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(e.d, e.h, e.w) * scale
			at *= CFrame.Angles(0, math.pi / 2, 0)
		elseif e.shape == "Upright" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(e.h, e.w, e.d) * scale
			at *= CFrame.Angles(0, 0, math.pi / 2)
		else
			part.Size = Vector3.new(e.w, e.h, e.d) * scale
		end
		part.CFrame = at
		if e.text then
			label(part, e.text)
		end
		part.Parent = model
	end
	model.Parent = marker
	live[marker] = model
end

local function release(marker: Instance)
	local current = live[marker]
	if current then
		current:Destroy()
		live[marker] = nil
	end
end

type Entry = { marker: Instance, frame: CFrame, distance: number }
local function refresh(eye: Vector3)
	local near: { Entry } = {}
	for marker in marks do
		if not marker:IsDescendantOf(workspace) then
			continue
		end
		local frame = marker:GetAttribute(Attr.Frame)
		if typeof(frame) ~= "CFrame" then
			continue
		end
		local distance = (frame.Position - eye).Magnitude
		if distance <= (if live[marker] then C.KeepDistance else C.LoadDistance) then
			table.insert(near, { marker = marker, frame = frame, distance = distance })
		end
	end
	table.sort(near, function(a: Entry, b: Entry): boolean
		return a.distance < b.distance
	end)
	local keep: { [Instance]: boolean } = {}
	local count = math.min(C.MaxLive, #near)
	for i = 1, count do
		keep[near[i].marker] = true
	end
	for marker in live do
		if not keep[marker] then
			release(marker)
		end
	end
	local added = 0
	for i = 1, count do
		local entry = near[i]
		if live[entry.marker] then
			continue
		end
		build(entry.marker, entry.frame)
		added += 1
		if added == C.MaxNew then
			break
		end
	end
end
local function remember(v: Instance)
	if v:IsA("Folder") and v:IsDescendantOf(workspace) then
		marks[v] = true
	end
end
function Art.Start(_self: any)
	if started then
		return
	end
	started = true
	Collection:GetInstanceAddedSignal(C.Tag):Connect(remember)
	Collection:GetInstanceRemovedSignal(C.Tag):Connect(function(marker)
		marks[marker] = nil
		release(marker)
	end)
	for _, marker in Collection:GetTagged(C.Tag) do
		remember(marker)
	end
	task.spawn(function()
		while started do
			local camera = workspace.CurrentCamera
			if camera then
				refresh(camera.CFrame.Position)
			end
			task.wait(C.UpdateInterval)
		end
	end)
end
return Art
