--!strict
-- Server-authoritative flashlight battery, beam and equipment state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlashlightConfig = require(ReplicatedStorage.Config.FlashlightConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local FlashlightToolRig = require(script.Parent.FlashlightToolRig)
local NetService = require(script.Parent.Parent.Services.NetService)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local InteractionSystem = require(script.Parent.InteractionSystem)
local AudioService = require(script.Parent.AudioService)

type State = FlashlightToolRig.State

local ATTRIBUTE = GameState.PlayerAttribute
local TICK = 0.25
local FlashlightSystem = {}
local states: { [Player]: State } = {}
local random = Random.new()
local accumulator = 0

local function stateFor(player: Player): State
	local state = states[player]
	if not state then
		state = {
			battery = FlashlightConfig.BatteryMax,
			on = false,
			equipped = false,
			transitioning = false,
			actionToken = 0,
			character = nil,
			tool = nil,
			spot = nil,
			nearFill = nil,
			led = nil,
			shownBattery = -1,
		}
		states[player] = state
	end
	return state
end

local function publish(player: Player, state: State)
	local shown = math.ceil(state.battery)
	if shown ~= state.shownBattery then
		state.shownBattery = shown
		player:SetAttribute(ATTRIBUTE.Battery, shown)
	end
	if player:GetAttribute(ATTRIBUTE.FlashlightOn) ~= state.on then
		player:SetAttribute(ATTRIBUTE.FlashlightOn, state.on)
	end
	if player:GetAttribute(ATTRIBUTE.FlashlightEquipped) ~= state.equipped then
		player:SetAttribute(ATTRIBUTE.FlashlightEquipped, state.equipped)
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = state.tool
	local available = tool ~= nil
		and (tool.Parent == player.Character or (backpack ~= nil and tool.Parent == backpack))
	if player:GetAttribute(ATTRIBUTE.FlashlightAvailable) ~= available then
		player:SetAttribute(ATTRIBUTE.FlashlightAvailable, available)
	end
end

local function applyLight(state: State)
	local enabled = state.on and state.equipped
	if state.spot then
		state.spot.Enabled = enabled
		state.spot.Range = FlashlightConfig.Range
		state.spot.Angle = FlashlightConfig.Angle
		state.spot.Brightness = FlashlightConfig.Brightness
		state.spot.Color = FlashlightConfig.Color
	end
	if state.nearFill then
		state.nearFill.Enabled = enabled
		state.nearFill.Range = FlashlightConfig.NearFillRange
		state.nearFill.Angle = FlashlightConfig.NearFillAngle
		state.nearFill.Brightness = FlashlightConfig.NearFillBrightness
		state.nearFill.Color = FlashlightConfig.Color
	end
	if state.led then
		state.led.Enabled = enabled
		state.led.Range = FlashlightConfig.StatusLedRange
		state.led.Brightness = FlashlightConfig.StatusLedBrightness
	end
end

local function setOn(player: Player, state: State, on: boolean)
	local nextOn = on and state.equipped and PlayerService.getAliveRoot(player) ~= nil
	local changed = state.on ~= nextOn
	state.on = nextOn
	applyLight(state)
	publish(player, state)
	if changed then
		AudioService.onFlashlightToggled(player, state.on)
	end
end

local function clearTool(player: Player, state: State, tool: Tool)
	if state.tool ~= tool then
		return
	end
	setOn(player, state, false)
	state.actionToken += 1
	state.transitioning = false
	state.equipped = false
	state.tool = nil
	state.spot = nil
	state.nearFill = nil
	state.led = nil
	FlashlightToolRig.unbind(tool)
	publish(player, state)
	warn("[TLS:Flashlight] Tactical Flashlight was lost; waiting for the next available copy")
end

local function onActivated(player: Player, state: State)
	local tool = state.tool
	if state.transitioning or not state.equipped or not tool or tool.Parent ~= player.Character then
		return
	end
	if not PlayerService.getAliveRoot(player) then
		return
	end
	if not state.on and state.battery < 1 then
		NetService.fire("Notify", player, "The flashlight is dead. It needs a battery.", "warning")
		return
	end
	setOn(player, state, not state.on)
end

local TOOL_HANDLERS: FlashlightToolRig.Handlers = {
	applyLight = applyLight,
	publish = publish,
	setOn = setOn,
	clearTool = clearTool,
	onEquipmentChanged = AudioService.onFlashlightEquipped,
	onActivated = onActivated,
}

local function toggleEquipment(player: Player, state: State)
	if state.transitioning then
		return
	end
	local character = player.Character
	local humanoidInstance = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = state.tool
	if
		not character
		or not humanoidInstance
		or humanoidInstance.Health <= 0
		or not PlayerService.getAliveRoot(player)
	then
		return
	end
	local humanoid = humanoidInstance :: Humanoid
	if not backpack or not tool then
		NetService.fire("Notify", player, "The flashlight is unavailable.", "warning")
		return
	end
	if tool.Parent ~= backpack and tool.Parent ~= character then
		clearTool(player, state, tool)
		NetService.fire("Notify", player, "The flashlight is unavailable.", "warning")
		return
	end

	state.transitioning = true
	state.actionToken += 1
	local token = state.actionToken
	local isEquipped = state.equipped or tool.Parent == character
	if isEquipped then
		setOn(player, state, false)
		FlashlightToolRig.animateGrip(state, character, tool, false, token)
		if state.actionToken ~= token then
			return
		end
		if player.Character == character and humanoid.Health > 0 and tool.Parent == character then
			tool.Parent = backpack
		end
		state.equipped = false
		applyLight(state)
		publish(player, state)
		if tool.Parent == backpack then
			AudioService.onFlashlightEquipped(player, false)
		end
	else
		humanoid:EquipTool(tool)
		if tool.Parent ~= character or state.actionToken ~= token then
			state.transitioning = false
			publish(player, state)
			return
		end
		state.equipped = true
		setOn(player, state, false)
		AudioService.onFlashlightEquipped(player, true)
		FlashlightToolRig.animateGrip(state, character, tool, true, token)
	end
	if state.actionToken == token then
		state.transitioning = false
		publish(player, state)
	end
end

local function tick(dt: number)
	for player, state in states do
		if state.on and (not state.equipped or not PlayerService.getAliveRoot(player)) then
			setOn(player, state, false)
		end
		if state.on then
			state.battery = math.max(0, state.battery - FlashlightConfig.DrainPerSecond * dt)
			if state.battery <= 0 then
				setOn(player, state, false)
				NetService.fire("Notify", player, "Flashlight battery depleted.", "warning")
			elseif state.spot and state.battery < FlashlightConfig.LowBattery then
				state.spot.Brightness = FlashlightConfig.Brightness * random:NextNumber(0.65, 1)
			end
		elseif state.battery < FlashlightConfig.RechargeCap then
			state.battery = math.min(
				FlashlightConfig.RechargeCap,
				state.battery + FlashlightConfig.RechargePerSecond * dt
			)
		end
		publish(player, state)
	end
end

function FlashlightSystem.isOn(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.on
end

function FlashlightSystem.Start(_self: any)
	PlayerService.observePlayers(function(player)
		publish(player, stateFor(player))
	end)
	PlayerService.playerRemoving:Connect(function(player: Player)
		local state = states[player]
		if state and state.tool then
			FlashlightToolRig.unbind(state.tool)
		end
		states[player] = nil
	end)
	PlayerService.observeCharacters(function(player: Player, character: Model)
		task.spawn(FlashlightToolRig.attach, player, character, stateFor(player), TOOL_HANDLERS)
	end)
	NetService.on("FlashlightToggle", function(player: Player)
		local state = states[player]
		if state then
			task.spawn(toggleEquipment, player, state)
		end
	end)
	InteractionSystem.registerKind("Battery", function(player, target, _id)
		local state = states[player]
		if not state then
			return
		end
		if state.battery >= FlashlightConfig.BatteryMax - 5 then
			NetService.fire("Notify", player, "Your flashlight battery is already full.", "info")
			return
		end
		state.battery = FlashlightConfig.BatteryMax
		applyLight(state)
		publish(player, state)
		NetService.fire("Notify", player, "Battery replaced.", "info")
		AudioService.onBatteryPickup(player)
		if target:GetAttribute("TLS_RuntimeProp") == true then
			target:Destroy()
		else
			target:SetAttribute("InteractEnabled", false)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator >= TICK then
			tick(accumulator)
			accumulator = 0
		end
	end)
end

return FlashlightSystem
