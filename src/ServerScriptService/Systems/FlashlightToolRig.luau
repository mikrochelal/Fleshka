--!strict
-- Tool-specific creation, binding and grip animation for the existing flashlight model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local FlashlightConfig = require(ReplicatedStorage.Config.FlashlightConfig)

export type State = {
	battery: number,
	on: boolean,
	equipped: boolean,
	transitioning: boolean,
	actionToken: number,
	character: Model?,
	tool: Tool?,
	spot: SpotLight?,
	nearFill: SurfaceLight?,
	led: PointLight?,
	shownBattery: number,
}

export type Handlers = {
	applyLight: (State) -> (),
	publish: (Player, State) -> (),
	setOn: (Player, State, boolean) -> (),
	clearTool: (Player, State, Tool) -> (),
	onEquipmentChanged: (Player, boolean) -> (),
	onActivated: (Player, State) -> (),
}

local TOOL_NAME = "Tactical Flashlight"
local boundTools: { [Tool]: Player } = {}
local FlashlightToolRig = {}

local function ensureLight(parent: Instance, name: string, className: string): Instance
	local light = parent:FindFirstChild(name)
	if light and light.ClassName ~= className then
		light:Destroy()
		light = nil
	end
	if not light then
		local created = Instance.new(className)
		created.Name = name
		created.Parent = parent
		light = created
	end
	return light :: Instance
end

function FlashlightToolRig.createLights(tool: Tool): (SpotLight?, SurfaceLight?, PointLight?)
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return nil, nil, nil
	end
	local spot = ensureLight(handle, "FlashlightBeam", "SpotLight") :: SpotLight
	-- The existing Tool grip makes the mesh's Left face point out from the character.
	spot.Face = Enum.NormalId.Left
	-- Keep the source clear of self-shadowing by the large existing MeshPart handle.
	spot.Shadows = false
	spot.Enabled = false

	local nearFill = ensureLight(handle, "FlashlightNearFill", "SurfaceLight") :: SurfaceLight
	nearFill.Face = Enum.NormalId.Left
	nearFill.Shadows = false
	nearFill.Enabled = false

	local oldHalo = handle:FindFirstChild("FlashlightGlow")
	if oldHalo and oldHalo:IsA("Light") then
		oldHalo:Destroy()
	end

	local statusPart = tool:FindFirstChild("TLS_Flashlight_Status")
	local led: PointLight? = nil
	if statusPart and statusPart:IsA("BasePart") then
		local createdLed =
			ensureLight(statusPart, "FlashlightStatusLED", "PointLight") :: PointLight
		createdLed.Color = Color3.fromRGB(177, 201, 154)
		createdLed.Shadows = false
		createdLed.Enabled = false
		led = createdLed
	end
	return spot, nearFill, led
end

function FlashlightToolRig.findTool(player: Player, character: Model, backpack: Backpack): Tool?
	local candidate = backpack:FindFirstChild(TOOL_NAME) or character:FindFirstChild(TOOL_NAME)
	if candidate and not candidate:IsA("Tool") then
		candidate = nil
	end
	local containers: { Instance } = { backpack, character }
	for _, container in containers do
		for _, child in container:GetChildren() do
			if child.Name == TOOL_NAME and child:IsA("Tool") and child ~= candidate then
				child:Destroy()
				warn(
					"[TLS:Flashlight] Removed a duplicate Tactical Flashlight from " .. player.Name
				)
			end
		end
	end
	return candidate :: Tool?
end

local function findRightGrip(character: Model, handle: BasePart): JointInstance?
	for _, descendant in character:GetDescendants() do
		if
			descendant:IsA("JointInstance")
			and descendant.Name == "RightGrip"
			and descendant.Part1 == handle
		then
			return descendant
		end
	end
	return nil
end

function FlashlightToolRig.animateGrip(
	state: State,
	character: Model,
	tool: Tool,
	draw: boolean,
	token: number
)
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return
	end
	local deadline = os.clock() + 0.5
	local grip = findRightGrip(character, handle)
	while not grip and os.clock() < deadline and state.actionToken == token do
		task.wait()
		grip = findRightGrip(character, handle)
	end
	if not grip or state.actionToken ~= token then
		return
	end

	local base = grip.C0
	local lowered = base
		* CFrame.new(0, -FlashlightConfig.GripDrop, 0)
		* CFrame.Angles(math.rad(FlashlightConfig.GripTiltDegrees), 0, 0)
	if draw then
		grip.C0 = lowered
		task.wait()
		if state.actionToken ~= token then
			return
		end
	end
	local duration = if draw then FlashlightConfig.DrawDuration else FlashlightConfig.StowDuration
	local tween = TweenService:Create(
		grip,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ C0 = if draw then base else lowered }
	)
	tween:Play()
	tween.Completed:Wait()
end

local function bind(player: Player, state: State, tool: Tool, handlers: Handlers)
	if boundTools[tool] == player then
		return
	end
	boundTools[tool] = player
	tool.Equipped:Connect(function()
		if state.tool ~= tool then
			return
		end
		state.equipped = true
		handlers.applyLight(state)
		handlers.publish(player, state)
		if not state.transitioning then
			handlers.onEquipmentChanged(player, true)
		end
	end)
	tool.Unequipped:Connect(function()
		if state.tool ~= tool then
			return
		end
		state.equipped = false
		handlers.setOn(player, state, false)
		if not state.transitioning then
			handlers.onEquipmentChanged(player, false)
		end
	end)
	tool.Activated:Connect(function()
		if state.tool == tool then
			handlers.onActivated(player, state)
		end
	end)
	tool.AncestryChanged:Connect(function()
		task.defer(function()
			if state.tool ~= tool then
				return
			end
			local backpack = player:FindFirstChildOfClass("Backpack")
			if tool.Parent ~= player.Character and (not backpack or tool.Parent ~= backpack) then
				handlers.clearTool(player, state, tool)
			end
		end)
	end)
end

function FlashlightToolRig.unbind(tool: Tool)
	boundTools[tool] = nil
end

function FlashlightToolRig.attach(
	player: Player,
	character: Model,
	state: State,
	handlers: Handlers
)
	state.actionToken += 1
	state.transitioning = false
	state.character = character
	state.equipped = false
	handlers.setOn(player, state, false)

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		humanoid = character:WaitForChild("Humanoid", 15) :: Humanoid?
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		backpack = player:WaitForChild("Backpack", 15) :: Backpack?
	end
	if not humanoid or not backpack or player.Character ~= character then
		return
	end

	humanoid.Died:Once(function()
		if state.character ~= character then
			return
		end
		state.actionToken += 1
		state.transitioning = false
		handlers.setOn(player, state, false)
		state.equipped = false
		if state.tool and state.tool.Parent == character then
			state.tool.Parent = backpack
		end
		handlers.publish(player, state)
		print("[TLS:Flashlight] Stowed on death for " .. player.Name)
	end)

	local tool = FlashlightToolRig.findTool(player, character, backpack)
	if not tool then
		if state.tool then
			FlashlightToolRig.unbind(state.tool)
		end
		state.tool = nil
		state.spot = nil
		state.nearFill = nil
		state.led = nil
		handlers.publish(player, state)
		warn("[TLS:Flashlight] Tactical Flashlight was not found in StarterPack/Backpack")
		return
	end
	if state.tool and state.tool ~= tool then
		FlashlightToolRig.unbind(state.tool)
	end
	local spot, nearFill, led = FlashlightToolRig.createLights(tool)
	if not spot then
		state.tool = nil
		state.spot = nil
		state.nearFill = nil
		state.led = nil
		handlers.publish(player, state)
		warn("[TLS:Flashlight] Tactical Flashlight has no BasePart Handle")
		return
	end
	state.tool = tool
	state.spot = spot
	state.nearFill = nearFill
	state.led = led
	state.on = false
	state.equipped = false
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ManualActivationOnly = false
	local legacyScript = tool:FindFirstChild("FlashlightServer")
	if legacyScript and legacyScript:IsA("BaseScript") then
		legacyScript.Enabled = false
	end
	if tool.Parent ~= backpack then
		tool.Parent = backpack
	end
	bind(player, state, tool, handlers)
	handlers.applyLight(state)
	handlers.publish(player, state)
	print("[TLS:Flashlight] Ready in Backpack; F draws the Tool for " .. player.Name)
end

return FlashlightToolRig
