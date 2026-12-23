--!strict
local Tape = {}
function Tape.Start(_self: any)
	if not game:GetService("ReplicatedStorage"):FindFirstChild("TheDescent") then
		return
	end
	-- Signal / Side B. A local display for the shared, server-owned tape route.
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	local RS = game:GetService("ReplicatedStorage")
	local Pkg = RS:WaitForChild("TheDescent")
	local state = Pkg:WaitForChild("State")
	local TL = require(RS.Shared.FilmPackage).timeline()
	local Tween = game:GetService("TweenService")
	local pg = me:WaitForChild("PlayerGui")
	local v = Vector3.new
	local rgb = Color3.fromRGB
	local function make(cls: string, parent: Instance, props: { [string]: any }): any
		local obj: any = Instance.new(cls)
		for k, a in props do
			obj[k] = a
		end
		obj.Parent = parent
		return obj
	end
	local gui = make(
		"ScreenGui",
		pg,
		{ Name = "Signal09", ResetOnSpawn = false, DisplayOrder = 62, AutoLocalize = false }
	)
	local function text(parent, p, size, color)
		local x = make("TextLabel", parent, {
			Size = size,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = p,
			BackgroundColor3 = rgb(10, 16, 19),
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			TextScaled = true,
			TextWrapped = true,
			Font = Enum.Font.GothamMedium,
			TextColor3 = color,
			Text = "",
		})
		make("UITextSizeConstraint", x, { MinTextSize = 10, MaxTextSize = 19 })
		make("UIPadding", x, {
			PaddingLeft = UDim.new(0, 9),
			PaddingRight = UDim.new(0, 9),
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
		})
		return x
	end
	local msg =
		text(gui, UDim2.fromScale(0.5, 0.74), UDim2.fromScale(0.76, 0.115), rgb(242, 222, 173))
	msg.Visible = false
	local badge =
		text(gui, UDim2.fromScale(0.5, 0.07), UDim2.fromScale(0.38, 0.054), rgb(153, 219, 218))
	badge.Visible = false
	local token = 0
	local function beep(id, pitch, vol)
		local snd = make(
			"Sound",
			game:GetService("SoundService"),
			{ SoundId = TL.Audio[id], PlaybackSpeed = pitch, Volume = vol }
		)
		snd:Play()
		game:GetService("Debris"):AddItem(snd, 4)
	end
	local function note(key, d)
		token += 1
		local k = token
		msg.Text = TL.word(key)
		msg.Visible = true
		task.delay(d, function()
			if token == k then
				msg.Visible = false
			end
		end)
	end
	local gameState = require(RS.Shared.GameState)
	local pendingRoute = false
	local function signals()
		local key = state:GetAttribute("Note")
		if not key then
			return
		end
		-- Keep the optional tape directions out of the walk from the film to the lobby.
		pendingRoute = key == "Route" and (RS:GetAttribute(gameState.OBJECTIVE_ATTRIBUTE) or 1) <= 1
		if pendingRoute then
			return
		end
		local n = state:GetAttribute("TapeCount") or 0
		badge.Text = TL.word("Tape")
			.. "  "
			.. n
			.. " / 3   ·   "
			.. (state:GetAttribute("Choice") or "09")
		badge.Visible = n > 0 or state:GetAttribute("Choice") ~= nil
		note(key, if key == "Route" then 9 else 5)
		beep(if key == "Lie" then "SFX_RadioStatic" else "SFX_Relay", 0.86, 0.22)
		if key == "Lie" then
			-- A single local brown-out, restoring each fixture's previous modifier.
			task.spawn(function()
				local room = workspace
				local cam = workspace.CurrentCamera
				if not room or not cam then
					return
				end
				local group = {}
				for _, p in game:GetService("CollectionService"):GetTagged("TLS_Light") do
					if
						p:IsA("BasePart")
						and p:IsDescendantOf(room)
						and (p.Position - cam.CFrame.Position).Magnitude < 47
					then
						table.insert(group, p)
					end
				end
				local origin = cam.CFrame.Position
				table.sort(group, function(a, b)
					return (a.Position - origin).Magnitude > (b.Position - origin).Magnitude
				end)
				for i, p in group do
					if i > 6 then
						break
					end
					local l = p:FindFirstChildWhichIsA("Light")
					if l and l.Enabled then
						local prev = l.Brightness
						l.Brightness = prev * 0.16
						task.delay(0.85, function()
							if l.Parent and l.Brightness < prev * 0.2 then
								Tween:Create(l, TweenInfo.new(0.64), { Brightness = prev }):Play()
							end
						end)
					end
					task.wait(0.21)
				end
			end)
		end
	end
	local function prompt(a)
		if a:IsA("ProximityPrompt") and a.Name == "Signal09" and a:GetAttribute("Lex") then
			a.ActionText = TL.word(a:GetAttribute("Lex"))
		end
	end
	-- Isolated, short live security view of the lobby. No player camera takeover.
	local function monitor()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local frame = make("ViewportFrame", gui, {
			Size = UDim2.fromScale(0.63, 0.49),
			Position = UDim2.fromScale(0.5, 0.43),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = rgb(5, 12, 12),
			Ambient = rgb(106, 152, 131),
			LightColor = rgb(102, 143, 124),
			BorderSizePixel = 2,
			BorderColor3 = rgb(126, 180, 163),
		})
		local eye = make(
			"Camera",
			frame,
			{ CFrame = CFrame.lookAt(v(20, -49, -6), v(36, -56, 12)), FieldOfView = 72 }
		)
		frame.CurrentCamera = eye
		local world = make("WorldModel", frame, {})
		local function block(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?)
			return make("Part", world, {
				Anchored = true,
				Size = size,
				CFrame = cf,
				Color = color,
				Material = mat or Enum.Material.SmoothPlastic,
			})
		end
		local hall: any = nil
		for _, zone in game:GetService("CollectionService"):GetTagged("TLS_Zone") do
			if zone:IsDescendantOf(workspace) and zone:GetAttribute("ZoneId") == "A_Lobby" then
				hall = zone.Parent
				break
			end
		end
		if not hall then
			frame:Destroy()
			return
		end
		for _, q in hall:GetDescendants() do
			if q:IsA("Part") and q.Transparency < 0.68 then
				block(q.Size, q.CFrame, q.Color, q.Material)
			end
		end
		local cap =
			text(gui, UDim2.fromScale(0.5, 0.215), UDim2.fromScale(0.48, 0.05), rgb(169, 221, 180))
		cap.Text = "●  CAM 09    /    03:12:61"
		local bodies = {}
		for _, p in Players:GetPlayers() do
			local h = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if h then
				bodies[h] = block(v(2, 5, 1.25), h.CFrame, rgb(104, 122, 119))
			end
		end
		local watcher = {}
		local function fig(size, cf)
			table.insert(watcher, block(size, cf, rgb(4, 9, 12)))
		end
		fig(v(1.8, 3, 0.85), CFrame.new(35, -56, 10))
		fig(v(1, 1.2, 1), CFrame.new(35, -53.95, 10) * CFrame.Angles(0, 0, -0.3))
		for _, s in { -1, 1 } do
			fig(v(0.5, 3, 0.58), CFrame.new(35 + 0.52 * s, -58.5, 10))
			fig(v(0.4, 3.7, 0.48), CFrame.new(35 + 1.1 * s, -56.8, 10))
		end
		for i = 1, 36 do
			if i == 23 then
				for _, p in watcher do
					p:Destroy()
				end
				beep("SFX_RadioClickOff", 0.63, 0.27)
			end
			for h, p in bodies do
				if h.Parent then
					p.CFrame = h.CFrame
				end
			end
			if RS:GetAttribute("TLS_Phase") ~= "Playing" then
				break
			end
			task.wait(0.1)
		end
		frame:Destroy()
		cap:Destroy()
	end
	me:GetAttributeChangedSignal("MonitorAt"):Connect(function()
		task.spawn(monitor)
	end)
	RS:GetAttributeChangedSignal(gameState.OBJECTIVE_ATTRIBUTE):Connect(function()
		if
			pendingRoute
			and RS:GetAttribute(gameState.PHASE_ATTRIBUTE) == gameState.Phase.Playing
		then
			signals()
		end
	end)
	state:GetAttributeChangedSignal("NoteTime"):Connect(function()
		task.defer(signals)
	end)
	local function update()
		local phase = RS:GetAttribute("TLS_Phase")
		if phase == "Finale" or phase == "Ending" then
			badge.Visible = false
			msg.Visible = false
			if phase == "Finale" then
				beep("SFX_CabinLock", 0.56, 0.42)
			end
		end
	end
	RS:GetAttributeChangedSignal("TLS_Phase"):Connect(update)
	workspace.DescendantAdded:Connect(prompt)
	local root = workspace:WaitForChild("TLS_Runtime")
	for _, q in root:GetDescendants() do
		prompt(q)
	end
	if RS:GetAttribute("TLS_Phase") == "Playing" then
		signals()
	end

	-- One brief imitation on the return to the lobby. Copy only individual visual
	-- parts; no character scripts, humanoid, tool or copied gameplay state.
	local function echo()
		local room = workspace
		if not room then
			return
		end
		local t0 = os.clock()
		local h
		repeat
			task.wait(0.25)
			h = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		until (h and math.abs(h.Position.X - 34) < 17 and math.abs(h.Position.Z - 10) < 19)
			or os.clock() - t0 > 70
		if not h or os.clock() - t0 > 70 or RS:GetAttribute("TLS_Phase") ~= "Playing" then
			return
		end
		local source = me.Character
		for _, p in Players:GetPlayers() do
			if p ~= me and p.Character and p.Character:FindFirstChild("Head") then
				source = p.Character
				break
			end
		end
		local pivot = source and source:FindFirstChild("HumanoidRootPart")
		if not pivot then
			return
		end
		local group = Instance.new("Model")
		group.Name = "Residual09"
		local lift = if pivot.Parent:FindFirstChildOfClass("Humanoid")
				and pivot.Parent:FindFirstChildOfClass("Humanoid").RigType
					== Enum.HumanoidRigType.R6
			then 3
			else (
				pivot.Parent:FindFirstChildOfClass("Humanoid")
					and pivot.Parent:FindFirstChildOfClass("Humanoid").HipHeight
				or 2
			) + pivot.Size.Y / 2
		local start = Vector3.new(if h.Position.X > 34 then 24 else 44, -60 + lift, 10)
		local pose = CFrame.lookAt(start, Vector3.new(h.Position.X, start.Y, h.Position.Z))
		local bits = {}
		for _, obj in source:GetDescendants() do
			if #bits > 42 then
				break
			end
			if
				obj:IsA("BasePart")
				and obj ~= pivot
				and obj.Transparency < 0.9
				and obj.Archivable
				and not obj:FindFirstAncestorOfClass("Tool")
			then
				local part = obj:Clone()
				if part then
					for _, child in part:GetChildren() do
						if
							not child:IsA("SpecialMesh")
							and not child:IsA("Decal")
							and not child:IsA("SurfaceAppearance")
						then
							child:Destroy()
						end
					end
					for _, q in part:GetDescendants() do
						if q:IsA("LuaSourceContainer") then
							q:Destroy()
						end
					end
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false
					part.CanTouch = false
					part.CastShadow = false
					part.LocalTransparencyModifier = 0
					part.Color = part.Color:Lerp(rgb(44, 60, 62), 0.39)
					part.CFrame = pose * pivot.CFrame:ToObjectSpace(obj.CFrame)
					part.Parent = group
					table.insert(bits, part)
				end
			end
		end
		if #bits == 0 then
			group:Destroy()
			return
		end
		group.Parent = root
		game:GetService("Debris"):AddItem(group, 4)
		local cf = group:GetPivot()
		local t = os.clock()
		beep("SFX_FootExit", 0.75, 0.17)
		while os.clock() - t < 2.15 and group.Parent do
			local a = (os.clock() - t) / 2.15
			group:PivotTo(cf + pose.LookVector * 3.5 * a + v(0, 0.068 * math.sin(18 * a), 0))
			if a > 0.76 then
				for _, p in bits do
					p.LocalTransparencyModifier = math.clamp((a - 0.76) / 0.24, 0, 1)
				end
			end
			task.wait(0.04)
		end
		group:Destroy()
	end
	local fired = false
	local function startEcho()
		if not fired and (state:GetAttribute("TapeCount") or 0) > 0 then
			fired = true
			task.delay(6.1, echo)
		end
	end
	state:GetAttributeChangedSignal("TapeCount"):Connect(startEcho)
	startEcho()
	-- The exit sign and low guide change on return; no changes to actual routes.
	local function rewrite()
		if state:GetAttribute("TapeCount") ~= 2 then
			return
		end
		local bank = root:FindFirstChild("Static09")
		local art = bank and bank:FindFirstChild("A_Lobby")
		if not art then
			return
		end
		for _, p in art:GetDescendants() do
			if p.Name == "Readout" and p:IsA("TextLabel") then
				p.Text = "61"
				p.TextColor3 = rgb(222, 84, 62)
			end
			if p.Name == "Chevron" and p:IsA("BasePart") then
				p.CFrame = CFrame.new(34, -60, 10)
					* CFrame.Angles(0, math.pi, 0)
					* CFrame.new(-34, 60, -10)
					* p.CFrame
				p.Color = rgb(199, 83, 54)
			end
		end
		beep("SFX_CableGroan", 0.69, 0.23)
	end
	state:GetAttributeChangedSignal("TapeCount"):Connect(rewrite)
	local function livingStation()
		while gui.Parent do
			task.wait(math.random(23, 41))
			if RS:GetAttribute("TLS_Phase") ~= "Playing" then
				continue
			end
			local cam = workspace.CurrentCamera
			if not cam then
				continue
			end
			local emitter = make("Part", root, {
				Size = v(0.1, 0.1, 0.1),
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Transparency = 1,
				CFrame = cam.CFrame * CFrame.new(if math.random() > 0.5 then 10 else -10, 5, 6),
			})
			game:GetService("Debris"):AddItem(emitter, 6)
			local snd = make("Sound", emitter, {
				RollOffMinDistance = 7,
				RollOffMaxDistance = 28,
				SoundId = TL.Audio[if math.random() > 0.4
					then "SFX_FootSteel"
					else "SFX_SheaveCreak"],
				Volume = 0.22,
				PlaybackSpeed = 0.68,
			})
			snd:Play()
			task.wait(0.72)
			snd:Play()
		end
	end
	task.spawn(livingStation)
end
return Tape
