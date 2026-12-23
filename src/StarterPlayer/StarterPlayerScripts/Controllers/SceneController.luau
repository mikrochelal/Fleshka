--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Net = require(RS.Shared.Net)
local Scenes = require(RS.Config.SceneTimeline)
local UI = require(script.Parent.StationUI)
local Stage = require(script.Parent.SceneStage)
local T = require(RS.Config.ThemeConfig)
local Audio = require(RS.Config.AudioConfig)
local Scene = {}
local p = Players.LocalPlayer
local active: any = nil
local function release()
	local old = active
	if not old then
		return
	end
	active = nil
	if old.render then
		old.render:Disconnect()
	end
	old.gui:Destroy()
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = old.mode
		cam.FieldOfView = old.fov
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
	p.CameraMode = old.lock
	game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default
end
local function show(data: any, remote: RemoteEvent)
	local def = Scenes[data.id]
	local cam = workspace.CurrentCamera
	if not def or not cam then
		return
	end
	if active and active.data.serial == data.serial then
		active.data = data
		return
	end
	release()
	local gui = UI.gui("Station09Scene", 92)
	gui.IgnoreGuiInset = true
	local shot: any = {
		data = data,
		gui = gui,
		fov = cam.FieldOfView,
		mode = cam.CameraType,
		lock = p.CameraMode,
	}
	active = shot
	local original = cam.CFrame
	local slot = math.clamp(string.byte(tostring(p:GetAttribute("TLS_Mark") or "A")) - 64, 1, 4)
	local stage = if table.find(
			{ "Echo", "Deeper", "Seal", "Breach", "Sighting", "Recording" },
			data.id
		)
		then Stage.build(gui, data.id, slot)
		else nil
	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundTransparency = 1
	tint.BackgroundColor3 = if data.id == "Fire" or data.id == "Chase"
		then T.Error
		elseif data.id == "Leak" or data.id == "Revive" then T.Letter
		else T.Ink
	tint.Parent = gui
	local text = UI.row(gui, "", nil, T.Letter)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.86)
	text.BackgroundTransparency = 0.24
	local label = UI.row(gui, "", nil, T.Wait)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.085)
	label.BackgroundTransparency = 0.2
	local seen = tostring(p:GetAttribute(A.Seen) or "")
	if def.optional or data.preview or string.find(seen, "|" .. data.id .. "|", 1, true) then
		local b = UI.row(gui, UI.word("Skip"), nil, T.Ready)
		b.Active = true
		b.Selectable = true
		b.Size = UDim2.fromOffset(260, 42)
		b.Position = UDim2.new(1, -273, 1, -53)
		b.InputBegan:Connect(function(i)
			if
				i.UserInputType == Enum.UserInputType.Touch
				or i.UserInputType == Enum.UserInputType.MouseButton1
				or i.KeyCode == Enum.KeyCode.ButtonA
			then
				remote:FireServer("Press", data.serial)
			end
		end)
		b.InputEnded:Connect(function()
			remote:FireServer("Release", data.serial)
		end)
	end
	local cue = if def.cue then Audio.Cues[def.cue] else nil
	if cue and cue.id ~= "" then
		local snd = Instance.new("Sound")
		snd.SoundId = cue.id
		snd.Volume = cue.volume * UI.scale("Effects")
		snd.Parent = gui
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain = -14
		eq.LowGain = -12
		eq.Parent = snd
		local echo = Instance.new("EchoSoundEffect")
		echo.Delay = 0.26
		echo.Feedback = 0.21
		echo.Parent = snd
		local distortion = Instance.new("DistortionSoundEffect")
		distortion.Level = 0.09
		distortion.Parent = snd
		local room = Instance.new("ReverbSoundEffect")
		room.DecayTime = 2.3
		room.Parent = snd
		snd:Play()
	end
	local voices = Http:JSONDecode(RS:GetAttribute(A.Journal) or "[]")
	p.CameraMode = Enum.CameraMode.Classic
	cam.CameraType = Enum.CameraType.Scriptable
	local function render()
		local t = (shot.data.stop or workspace:GetServerTimeNow()) - shot.data.at
		if t > def.duration + 1 then
			release()
			return
		end
		t = math.clamp(t, 0, def.duration)
		local row = def.shots[1]
		for _, item in def.shots do
			if (item[1] :: number) <= t then
				row = item
			end
		end
		local name = tostring(row[2])
		local caption = tostring(row[2 + UI.lang()] or "")
		if stage then
			stage.step(t, name)
		end
		if name == "Voices" and #voices > 0 then
			local v = voices[math.clamp(1 + math.floor((t - 24) * #voices / 19), 1, #voices)]
			caption = v.name .. "  /  " .. v.room .. "     " .. v.words[UI.lang()]
		end
		if name == "Counter" then
			caption = "↑   " .. math.floor(t * 2.6) .. "      /      S – 09"
		end
		local fade = math.clamp(math.min(t, def.duration - t) * 2, 0, 1)
		if not stage then
			local a = math.sin(math.pi * t / def.duration)
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and name == "Body" then
				cam.CFrame = original:Lerp(
					CFrame.lookAt(root.Position + Vector3.new(2, 5, 4), root.Position),
					a
				)
			else
				cam.CFrame = original
					* CFrame.Angles(
						0.04 * a,
						0.12 * a * (slot - 2.5),
						-0.025 * a * UI.scale("Shake")
					)
			end
			cam.FieldOfView = shot.fov - 7 * a
		end
		tint.BackgroundTransparency = if name == "Title"
			then 0
			elseif name == "Dark" then 0.15 * fade
			elseif stage then fade
			else 0.62 + 0.31 * math.cos(t * 2)
		label.Text = if name == "Title"
			then "THE LAST SIGNAL"
			else "S – 09    /    " .. string.upper(data.id)
		label.Position = UDim2.fromScale(0.5, if name == "Title" then 0.5 else 0.08)
		text.Visible = caption ~= "" and UI.pref("Subtitles") ~= "OFF"
		text.Text = caption
	end
	shot.render = Run.RenderStepped:Connect(function()
		local ok, err = pcall(function()
			render()
			return true
		end)
		if not ok then
			release()
			warn("[TLS:Scene]", err)
		end
	end)
end
function Scene.Start(_self: any)
	local remote = Net.waitForClientEvent("SceneIntent")
	local function refresh()
		local raw = RS:GetAttribute(A.Scene) or p:GetAttribute(A.Personal)
		if not raw then
			release()
			return
		end
		local ok, err = pcall(function()
			show(Http:JSONDecode(raw), remote)
			return true
		end)
		if not ok then
			release()
			warn("[TLS:Scene]", err)
		end
	end
	RS:GetAttributeChangedSignal(A.Scene):Connect(refresh)
	p:GetAttributeChangedSignal(A.Personal):Connect(refresh)
	refresh()
	if Run:IsStudio() and C.DebugInStudio then
		local gui = UI.gui("ScenePreview", 105)
		local f = UI.panel(gui)
		f.Visible = false
		local function toggle()
			f.Visible = not f.Visible
		end
		game:GetService("UserInputService").InputBegan:Connect(function(i, busy)
			if not busy and i.KeyCode == Enum.KeyCode.F7 then
				toggle()
			end
		end)
		UI.row(f, "Pause / Resume", function()
			remote:FireServer("Pause", "")
			toggle()
		end)
		for id in Scenes do
			UI.row(f, id, function()
				remote:FireServer("Preview", id)
				toggle()
			end)
		end
	end
end
return Scene
