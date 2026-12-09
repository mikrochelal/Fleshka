--!strict
-- Studio-only X-ray: shows each monster's state, target, last seen player, last noise and
-- the last MonsterDirector order. F7 toggles it. Markers: yellow = target, red = last seen
-- player, blue = last noise. Everything is created on this client under the camera, so it
-- is never replicated or saved. Does nothing outside Studio.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Format = require(ReplicatedStorage.Shared.MonsterDebugFormat)

local TAG = "TLS_DebugMonster"
local TOGGLE = Enum.KeyCode.F7

local MonsterDebugController = {}

type Visual = { gui: BillboardGui, label: TextLabel, markers: { [string]: Part } }

local visible = false
local visuals: { [Model]: Visual } = {}
local folder: Folder? = nil

local MARKERS: { [string]: Color3 } = {
	TLS_Dbg_Target = Color3.fromRGB(255, 220, 60),
	TLS_Dbg_LastKnown = Color3.fromRGB(255, 60, 60),
	TLS_Dbg_LastNoise = Color3.fromRGB(70, 150, 255),
}

local function vec(v: Vector3?): Format.Vec?
	return if v then { x = v.X, y = v.Y, z = v.Z } else nil
end

local function attr(model: Model, key: string): any
	return model:GetAttribute(key)
end

local function ensureFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "TLS_XRay"
	f.Parent = Workspace.CurrentCamera
	folder = f
	return f
end

local function makeMarker(color: Color3): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.2, 1.2, 1.2)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Parent = ensureFolder()
	return p
end

local function visualFor(model: Model): Visual
	local existing = visuals[model]
	if existing then
		return existing
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TLS_XRayLabel"
	gui.Size = UDim2.fromOffset(280, 110)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local adornee: Instance = model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)
		or model
	gui.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.35
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local markers: { [string]: Part } = {}
	for key, color in MARKERS do
		markers[key] = makeMarker(color)
	end
	local v: Visual = { gui = gui, label = label, markers = markers }
	visuals[model] = v
	return v
end

local function drop(model: Model)
	local v = visuals[model]
	if v then
		v.gui:Destroy()
		for _, m in v.markers do
			m:Destroy()
		end
		visuals[model] = nil
	end
end

local function update()
	for model in visuals do
		if not visible or not model.Parent or not CollectionService:HasTag(model, TAG) then
			drop(model)
		end
	end
	if not visible then
		return
	end
	for _, inst in CollectionService:GetTagged(TAG) do
		if inst:IsA("Model") and inst:IsDescendantOf(Workspace) then
			local v = visualFor(inst)
			local pivot = inst:GetPivot().Position
			v.label.Text = Format.text({
				name = attr(inst, "TLS_Dbg_Name"),
				state = attr(inst, "TLS_Dbg_State"),
				stage = attr(inst, "TLS_Dbg_Stage"),
				order = attr(inst, "TLS_Dbg_Order"),
				why = attr(inst, "TLS_Dbg_Why"),
				target = vec(attr(inst, "TLS_Dbg_Target")),
				lastKnown = vec(attr(inst, "TLS_Dbg_LastKnown")),
				lastNoise = vec(attr(inst, "TLS_Dbg_LastNoise")),
				self = { x = pivot.X, y = pivot.Y, z = pivot.Z },
			})
			for key, marker in v.markers do
				local pos = attr(inst, key)
				if typeof(pos) == "Vector3" then
					marker.Transparency = 0.2
					marker.Position = pos
				else
					marker.Transparency = 1
				end
			end
		end
	end
end

function MonsterDebugController.Init() end

function MonsterDebugController.Start()
	if not RunService:IsStudio() then
		return
	end
	print("[TLS:XRay] Studio only. Press F7 to show monster AI.")
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.KeyCode == TOGGLE then
			visible = not visible
			print(`[TLS:XRay] {if visible then "on" else "off"}`)
			update()
		end
	end)
	task.spawn(function()
		while true do
			update()
			task.wait(0.2)
		end
	end)
end

return MonsterDebugController
