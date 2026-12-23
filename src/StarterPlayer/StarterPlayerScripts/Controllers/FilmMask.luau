--!strict
-- The camera may see the set, its performers and authored captions only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Collection = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local Config = require(RS.Config.ApproachConfig)
local UI = require(script.Parent.StationUI)
local player = Players.LocalPlayer
local Mask = {}
local connections: { RBXScriptConnection } = {}
local restore: { [Instance]: boolean } = {}
local hidden: { [BasePart]: number } = {}
local names: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}
local actors: { [Model]: { [BasePart]: number } } = {}
local playerGui: Instance
local overlay: Frame? = nil
local captions: TextLabel? = nil
local mouse, prompts, shifted, started = true, true, false, false

local function mute(item: Instance)
	if restore[item] ~= nil then
		return
	end
	if
		item:IsA("LayerCollector")
		or item:IsA("Light")
		or item:IsA("ParticleEmitter")
		or item:IsA("Highlight")
		or item:IsA("Beam")
		or item:IsA("Trail")
		or item:IsA("PostEffect")
	then
		local effect = item :: any
		restore[item] = effect.Enabled
		effect.Enabled = false
	end
end

local function hide(item: Instance)
	if item:IsA("BasePart") then
		if hidden[item] == nil and item.Transparency < 1 then
			hidden[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		end
	else
		mute(item)
	end
end

local function backstage(root: Instance)
	if not root:IsDescendantOf(workspace) then
		return
	end
	hide(root)
	table.insert(connections, root.DescendantAdded:Connect(hide))
	for _, v in root:GetDescendants() do
		hide(v)
	end
end

local function gui(obj: Instance)
	if
		obj:IsA("ScreenGui")
		and obj.Name ~= "TLS_Cinematic"
		and obj.Name ~= "TLS_CinematicText"
		and obj.Name ~= "Station09Loading"
		and obj.Name ~= "TLS_Fade"
	then
		mute(obj)
	end
end
local function actor(model: Model)
	if actors[model] then
		return
	end
	local pieces: { [BasePart]: number } = {}
	actors[model] = pieces
	local function add(v: Instance)
		if v:IsA("Humanoid") then
			names[v] = v.DisplayDistanceType
			v.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif
			v:IsA("BillboardGui")
			or v:IsA("Highlight")
			or v:IsA("ParticleEmitter")
			or v:IsA("Trail")
			or v:IsA("Light")
		then
			mute(v)
		elseif v:IsA("BasePart") then
			if
				v:FindFirstAncestorOfClass("Tool")
				or (v:FindFirstAncestorOfClass("Accessory") and v.Size.Magnitude > 6)
			then
				hide(v)
			else
				pieces[v] = v.LocalTransparencyModifier
			end
		end
	end
	for _, v in model:GetDescendants() do
		add(v)
	end
	table.insert(connections, model.DescendantAdded:Connect(add))
end
local function watch(p: Player)
	table.insert(connections, p.CharacterAdded:Connect(actor))
	if p.Character then
		actor(p.Character)
	end
end
function Mask.begin(timeline: any)
	if started then
		return
	end
	started, shifted = true, false
	mouse, prompts = Input.MouseIconEnabled, Prompts.Enabled
	Input.MouseIconEnabled = false
	Prompts.Enabled = false
	for _, v in game:GetService("TextChatService"):GetChildren() do
		if
			v:IsA("ChatInputBarConfiguration")
			or v:IsA("ChatWindowConfiguration")
			or v:IsA("BubbleChatConfiguration")
			or v:IsA("ChannelTabsConfiguration")
		then
			local control = v :: any
			restore[v] = control.Enabled
			control.Enabled = false
		end
	end
	playerGui = player:WaitForChild("PlayerGui")
	for _, v in playerGui:GetChildren() do
		gui(v)
	end
	table.insert(connections, playerGui.ChildAdded:Connect(gui))
	table.insert(
		connections,
		Collection:GetInstanceAddedSignal(Config.OffstageTag):Connect(backstage)
	)
	for _, v in Collection:GetTagged(Config.OffstageTag) do
		backstage(v)
	end
	table.insert(connections, Players.PlayerAdded:Connect(watch))
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	local function grade(v: Instance)
		if v:IsA("PostEffect") and v.Name ~= "TLS_Grade" and v.Name ~= "TLS_Bloom" then
			mute(v)
		end
	end
	for _, v in Lighting:GetChildren() do
		grade(v)
	end
	table.insert(connections, Lighting.ChildAdded:Connect(grade))
	local L = timeline.Lighting
	L.Exterior.ExposureCompensation = Config.Exterior.Exposure
	L.Exterior.Ambient = Color3.fromRGB(table.unpack(Config.Exterior.Ambient))
	L.Exterior.OutdoorAmbient = Color3.fromRGB(table.unpack(Config.Exterior.Outdoor))
	L.Exterior.ClockTime = 6.08
	L.Interior.Ambient = Color3.fromRGB(66, 67, 68)
	L.Interior.OutdoorAmbient = Color3.fromRGB(68, 73, 81)
	L.Interior.CCContrast = 0.07
	L.Interior.BloomIntensity = 0.16
	L.Gameplay = table.clone(L.Interior)
	L.Gameplay.ExposureCompensation = 0.27
	L.Gameplay.CCSaturation = -0.21
	L.Gameplay.Ambient = Color3.fromRGB(62, 64, 63)
	L.Gameplay.CCTint = Color3.fromRGB(249, 248, 241)
end
function Mask.bindGui()
	local frame = playerGui:FindFirstChild("TLS_Cinematic")
	local text = playerGui:FindFirstChild("TLS_CinematicText")
	if frame and frame:IsA("ScreenGui") then
		frame.ScreenInsets = Enum.ScreenInsets.None
		overlay = frame:FindFirstChild("Overlay") :: Frame?
	end
	if text and text:IsA("ScreenGui") then
		text.AutoLocalize = false
		captions = text:FindFirstChild("Caption") :: TextLabel?
		if captions then
			captions.AnchorPoint = Vector2.new(0.5, 1)
			captions.Position = UDim2.fromScale(0.5, 0.953)
		end
		-- The native menu stays in the upper left even with the core HUD off.
		local header = text:FindFirstChild("Header")
		if header and header:IsA("TextLabel") then
			header.AnchorPoint = Vector2.new(1, 0.5)
			header.Position = UDim2.new(1, -16, header.Position.Y.Scale, header.Position.Y.Offset)
			header.TextXAlignment = Enum.TextXAlignment.Right
		end
		for _, v in text:GetChildren() do
			if v:IsA("GuiButton") then
				v.Visible = false
			end
		end
	end
end

-- Two legacy effects were authored in world space. Keep them aligned with the moved set.
local function alignEffects(delta: Vector3, surface: any)
	local folder = workspace:FindFirstChild("TLS_ClientSets")
	if not folder then
		return
	end
	local shadow = folder:FindFirstChild("Unlisted")
	if shadow and shadow:IsA("Model") then
		shadow:PivotTo(shadow:GetPivot() + delta)
	end
	local weather = folder:FindFirstChild("SnowVolume")
	if weather and weather:IsA("Model") and typeof(surface) == "Vector3" then
		weather:PivotTo(weather:GetPivot() + surface)
	end
	for _, v in folder:GetChildren() do
		if v:IsA("BasePart") and v:FindFirstChildOfClass("PointLight") and v.Position.Y < -200 then
			v.CFrame += delta
		end
	end
	shifted = true
end
function Mask.frame(t: number, state: Instance, camera: Camera, showSelf: boolean)
	if Input.MouseIconEnabled then
		Input.MouseIconEnabled = false
	end
	local offset = state:GetAttribute("StationSetOffset")
	if typeof(offset) == "Vector3" then
		if not shifted then
			alignEffects(offset, state:GetAttribute("SurfaceOffset"))
		end
		if overlay and t >= Config.Cutover then
			overlay.BackgroundTransparency = 1
		end
	end
	if captions and UI.pref("Subtitles") == "OFF" then
		captions.Visible = false
	end
	for model, parts in actors do
		local head = model:FindFirstChild("Head")
		local close = head
			and head:IsA("BasePart")
			and (head.Position - camera.CFrame.Position).Magnitude < Config.ConcealDistance
		local invisible = close or (model == player.Character and not showSelf)
		for part, original in parts do
			if part.Parent then
				local value = if invisible then 1 else original
				if part.LocalTransparencyModifier ~= value then
					part.LocalTransparencyModifier = value
				end
			end
		end
	end
end
function Mask.finish()
	if not started then
		return
	end
	started = false
	for _, c in connections do
		c:Disconnect()
	end
	for v, a in restore do
		if v.Parent and v.Name ~= "TLS_ColorCorrection" then
			(v :: any).Enabled = a
		end
	end
	for v, a in hidden do
		if v.Parent then
			v.LocalTransparencyModifier = a
		end
	end
	for v, a in names do
		if v.Parent then
			v.DisplayDistanceType = a
		end
	end
	for model, parts in actors do
		for part, value in parts do
			if part.Parent then
				part.LocalTransparencyModifier = if model == player.Character then 1 else value
			end
		end
	end
	table.clear(restore)
	table.clear(names)
	table.clear(actors)
	table.clear(connections)
	table.clear(hidden)
	overlay, captions = nil, nil
	Input.MouseIconEnabled = mouse
	Prompts.Enabled = prompts
end
return Mask
