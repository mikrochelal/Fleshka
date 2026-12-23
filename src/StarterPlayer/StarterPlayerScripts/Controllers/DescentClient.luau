--!strict
-- End the shot at the actual replicated character, including streamed arrivals.
local Client = { active = false }
function Client.boot()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local StarterGui = game:GetService("StarterGui")
	local GuiService = game:GetService("GuiService")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")

	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	local Pkg = ReplicatedStorage:WaitForChild("TheDescent")
	local TL = require(ReplicatedStorage.Shared.FilmPackage).timeline()
	local T = TL.T
	local State = Pkg:WaitForChild("State") :: Configuration
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local GameState = require(Shared:WaitForChild("GameState"))
	local Config = ReplicatedStorage:WaitForChild("Config")
	local PlayerConfig = require(Config:WaitForChild("PlayerConfig"))
	local CameraConfig = require(Config:WaitForChild("CameraConfig"))
	local ClientAck = require(Shared:WaitForChild("Net")).waitForClientEvent("DescentAck")
	local Presentation = require(
		script.Parent.Parent.Parent:WaitForChild("TheDescentClient"):WaitForChild("Presentation")
	) :: any
	Presentation = require(script.Parent.FilmFinish).wrap(Presentation, TL)
	local PlayerModule = require(
		player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript
	) :: any
	local controls = PlayerModule:GetControls()

	Presentation.setupWorld()

	local RENDER = "TLS_Cinematic"
	local HIDE = {
		Enum.CoreGuiType.Backpack,
		Enum.CoreGuiType.PlayerList,
		Enum.CoreGuiType.EmotesMenu,
		Enum.CoreGuiType.Health,
		Enum.CoreGuiType.Chat,
	}
	local savedCore: { [Enum.CoreGuiType]: boolean } = {}
	local running, restored, handedOff, calm = false, true, false, false
	local lastT, failures = -math.huge, 0
	local Mask = require(script.Parent.FilmMask)
	local lastTarget: Vector3? = nil
	local lastMoveTo = 0
	local ui = require(script.Parent.StationUI)

	local function setCore(name: string, value: any)
		task.spawn(function()
			for _ = 1, 50 do -- SetCore fails until the core scripts register it
				if restored ~= value then
					return
				end
				if pcall(StarterGui.SetCore, StarterGui, name, value) then
					return
				end
				task.wait(0.2)
			end
		end)
	end

	local function chooseLanguage()
		local language = ui.pref("Language")
		if language == "RU" or language == "EN" then
			TL.choose(string.lower(language))
		end
	end
	local function lockLocal()
		chooseLanguage()
		restored = false
		Client.active = true
		local ok, value = pcall(function()
			return (GuiService :: any).ReducedMotionEnabled
		end)
		calm = ok and value == true
		controls:Disable()
		setCore("ResetButtonCallback", false)
		setCore("TopbarEnabled", false)
		for _, c in HIDE do
			savedCore[c] = StarterGui:GetCoreGuiEnabled(c)
			StarterGui:SetCoreGuiEnabled(c, false)
		end
		Mask.begin(TL)
		camera.CameraType = Enum.CameraType.Scriptable
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		Presentation.begin(calm)
		Mask.bindGui()
	end

	local function restoreLocal() -- idempotent
		if restored then
			return
		end
		restored, running = true, false
		RunService:UnbindFromRenderStep(RENDER)
		local ok, err = pcall(Presentation.finish)
		if not ok then
			warn("[TheDescent] Presentation cleanup:", err)
		end
		camera = workspace.CurrentCamera or camera
		Mask.finish()
		Client.active = false
		setCore("TopbarEnabled", true)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = CameraConfig.FieldOfView
		for c, was in savedCore do
			StarterGui:SetCoreGuiEnabled(c, was)
		end
		setCore("ResetButtonCallback", true)
		controls:Enable()
	end

	local function eye(): Vector3?
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then
			return nil
		end
		return root.Position + Vector3.new(0, 1.5, 0) + hum.CameraOffset -- default R15 subject point
	end

	local function arrivalFrame(): CFrame?
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if
			not char
			or not root
			or not root:IsA("BasePart")
			or not char:GetAttribute(GameState.ARRIVED_ATTRIBUTE)
		then
			return nil
		end
		local target = char:GetAttribute(GameState.ARRIVAL_TARGET_ATTRIBUTE)
		if
			typeof(target) ~= "CFrame"
			or (root.Position - target.Position).Magnitude > PlayerConfig.ArrivalTolerance
		then
			return nil
		end
		return target
	end

	local function shotCFrame(
		shot: {
			t0: number,
			t1: number,
			fov0: number,
			fov1: number,
			ease: Enum.EasingStyle,
			kind: string,
			space: string,
			from: Vector3?,
			to: Vector3?,
			lookFrom: Vector3?,
			lookTo: Vector3?,
		},
		t: number
	): (CFrame, number)
		local a = math.clamp((t - shot.t0) / (shot.t1 - shot.t0), 0, 1)
		local e = TweenService:GetValue(a, shot.ease, Enum.EasingDirection.InOut)
		local fov = shot.fov0 + (shot.fov1 - shot.fov0) * e
		local letter = player:GetAttribute("TLS_Mark") or "A"
		if shot.kind == "Path" then
			local origin = Presentation.space(shot.space, t)
			local pos = origin * (shot.from :: Vector3):Lerp(shot.to :: Vector3, e)
			return CFrame.lookAt(
				pos,
				origin * (shot.lookFrom :: Vector3):Lerp(shot.lookTo :: Vector3, e)
			),
				fov
		elseif shot.kind == "POV" then
			return Presentation.pov(shot, letter, e, t), fov
		end
		local here = eye()
		if not here then
			return camera.CFrame, fov
		end
		if t >= T.Transfer then
			local target = arrivalFrame()
			if not target then
				return camera.CFrame, fov
			end
			local progress = math.clamp((t - T.Transfer) / (T.Handoff - T.Transfer), 0, 1)
			return CFrame.lookAt(here, here + target.LookVector),
				fov + (CameraConfig.FieldOfView - fov) * progress
		end
		local target = CFrame.lookAt(here, here + TL.mark("Exit", letter).LookVector)
		if shot.kind == "FirstPerson" then
			return target, fov
		end
		-- Blend: a curve through a point above and behind your own head, never through teammates.
		local from, mid = Presentation.blendStart(), target * CFrame.new(0, 1.5, 2)
		return from:Lerp(mid, e):Lerp(mid:Lerp(target, e), e), fov
	end

	local function shake(t: number, amp: number): CFrame
		amp *= ui.scale("Shake")
		if calm or amp <= 0 then
			return CFrame.identity
		end
		return CFrame.new(math.noise(t * 7, 1.3) * amp, math.noise(t * 7, 7.9) * amp, 0)
			* CFrame.Angles(
				math.rad(math.noise(t * 7, 3.1) * 0.06),
				math.rad(math.noise(t * 7, 5.7) * 0.06),
				0
			)
	end

	local function walkTarget(t: number, letter: string): Vector3?
		if t >= T.SurfaceWalk and t < T.PreBoardFreeze then
			return TL.mark("SurfaceDoor", letter).Position
		end
		if t >= T.BoardingWalk and t < T.SnapToCabin then
			return TL.mark("CabinS", letter).Position
		end
		if t >= T.Unanchor and t < T.Transfer then
			return TL.mark("Exit", letter).Position
		end
		return nil
	end

	local function step()
		local start = State:GetAttribute("StartServerTime")
		if typeof(start) ~= "number" then
			return
		end
		local t = workspace:GetServerTimeNow() - start
		camera = workspace.CurrentCamera or camera
		local ok, err = pcall(function()
			local shot = TL.shotAt(math.min(t, T.Handoff - 0.001))
			if shot then
				local cf, fov = shotCFrame(shot, t)
				camera.CameraType = Enum.CameraType.Scriptable -- re-assert after respawns
				camera.CFrame = cf * shake(t, Presentation.shakeAmp(t))
				camera.Focus = cf * CFrame.new(0, 0, -9)
				camera.FieldOfView = fov
			end
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local letter = player:GetAttribute("TLS_Mark")
			if
				char
				and hum
				and typeof(letter) == "string"
				and char:GetAttribute("TLS_Mode") == "Scripted"
			then
				local target = walkTarget(t, letter)
				if target and (target ~= lastTarget or os.clock() - lastMoveTo > 4) then -- MoveTo gives up after 8 s
					lastTarget, lastMoveTo = target, os.clock()
					hum:MoveTo(target)
				end
			end
			Presentation.update(
				if t >= T.Transfer and not arrivalFrame() then T.Transfer else t,
				lastT
			)
			Mask.frame(
				t,
				State,
				camera,
				shot ~= nil and (shot.kind == "Path" or (shot.kind == "Blend" and t < shot.t1 - 1))
			)
		end)
		if not ok then
			failures += 1
			warn("[TheDescent] frame failed:", err)
			if failures >= 10 then
				restoreLocal()
				return
			end
		end
		lastT = t
		if t >= T.Handoff and arrivalFrame() then
			if State:GetAttribute("State") == "Handoff" and not handedOff then
				handedOff = true
				ClientAck:FireServer("Handoff")
			end
			if
				not GameState.waitingForStation(
					ReplicatedStorage:GetAttribute(GameState.PHASE_ATTRIBUTE)
				)
			then
				restoreLocal()
			end
		end
	end

	local function onState()
		local s = State:GetAttribute("State")
		if (s == "Gathering" or s == "Playing") and not running and not handedOff then
			running = true
			lockLocal()
			RunService:BindToRenderStep(RENDER, Enum.RenderPriority.Camera.Value + 1, step)
		elseif s == "Cancelled" and running then
			Presentation.fadeThroughBlack(0.5, restoreLocal)
		end
	end
	State:GetAttributeChangedSignal("State"):Connect(onState)
	onState()

	player.CharacterAdded:Connect(function()
		if running and not restored then
			controls:Disable()
		end
	end)

	chooseLanguage()
	require(script.Parent.OpeningLoader).begin(State, Presentation, ClientAck)
	task.spawn(function() -- never leave a player locked if the server stalls
		while running and State:GetAttribute("State") ~= "Cancelled" do
			task.wait(1)
			if running and not restored then
				local start = State:GetAttribute("StartServerTime")
				local stuck = if typeof(start) == "number"
					then workspace:GetServerTimeNow() - start > T.HandoffTimeout + 8
					else false
				if stuck then
					restoreLocal()
				end
			end
		end
	end)
end
return Client
