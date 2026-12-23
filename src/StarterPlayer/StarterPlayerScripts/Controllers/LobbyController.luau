--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Net = require(RS.Shared.Net)
local T = require(RS.Config.ThemeConfig)
local UI = require(script.Parent.StationUI)
local w = UI.word
local Lobby = {}
local me = Players.LocalPlayer
function Lobby.boot()
	local send = Net.waitForClientEvent("PartyIntent")
	local gui = UI.gui("Dispatch09", 65)
	local panel = UI.panel(gui)
	local hum = Instance.new("Sound")
	local audio = require(RS.Config.AudioConfig)
	hum.SoundId = audio.Cues.Hum.id
	hum.Looped = true
	hum.Volume = 0.09 * UI.scale("Music")
	hum.Parent = gui
	if hum.SoundId ~= "" then
		hum:Play()
	end
	local mix = game:GetService("TweenService")
	local function fadeLobbyHum(quiet: boolean)
		mix:Create(
			hum,
			TweenInfo.new(0.7),
			{ Volume = (if quiet then 0.025 else 0.09) * UI.scale("Music") }
		):Play()
	end
	panel.Position = UDim2.fromScale(0.28, 0.5)
	local function resize()
		panel.Position = UDim2.fromScale(if gui.AbsoluteSize.X < 880 then 0.5 else 0.28, 0.5)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local page = "Main"
	local ticker: TextButton? = nil
	local finish = 0
	local draw: () -> ()
	local function button(key: string, value: string?, label: string?): TextButton
		return UI.row(panel, label or w(key), function()
			send:FireServer(key, value or "")
		end, T.Ready)
	end
	local function tab(key: string, nextPage: string)
		UI.row(panel, w(key), function()
			page = nextPage
			draw()
		end, T.Wait)
	end
	draw = function()
		ticker = nil
		fadeLobbyHum(false)
		for _, b in panel:GetChildren() do
			if b:IsA("TextButton") then
				b:Destroy()
			end
		end
		UI.row(panel, "S – 09    /    " .. w("Dispatch"), nil, T.Ready)
		local notice = me:GetAttribute(A.Notice)
		if notice then
			UI.row(panel, w(notice), nil, T.Error)
		end
		if not me:GetAttribute(A.Profile) then
			UI.row(panel, w("Loading"), nil)
			return
		end
		if page == "Settings" then
			tab("Back", "Main")
			for _, k in C.Options do
				local v = UI.pref(k)
				button(
					"Setting",
					k,
					w(k)
						.. "    /    "
						.. (if v == "ON" then w("On") elseif v == "OFF" then w("Off") else v)
				)
			end
			return
		elseif page == "Stats" then
			tab("Back", "Main")
			local data = Http:JSONDecode(me:GetAttribute(A.Truth) or "{}")
			UI.row(panel, w("Wins") .. "   " .. (data.wins or 0), nil)
			UI.row(panel, w("Best") .. "   " .. (data.best or 0), nil)
			return
		end
		local list = Http:JSONDecode(RS:GetAttribute(A.Board) or "[]")
		local party: any = nil
		for _, g in list do
			for _, m in g.members do
				if m.id == me.UserId then
					party = g
				end
			end
		end
		if not party then
			button("Create")
			for _, g in list do
				if not g.busy and #g.members < C.MaxParty then
					button(
						"Join",
						tostring(g.leader),
						w("Join") .. "   /   " .. g.members[1].name .. "   " .. #g.members .. "/4"
					)
				end
			end
		else
			local all = true
			for i = 1, C.MaxParty do
				local member = party.members[i]
				if not member then
					UI.row(panel, "—   0" .. i, nil, T.Steel)
					continue
				end
				if not member.ready then
					all = false
				end
				local b = UI.row(
					panel,
					(if i == 1 then "★ " else "")
						.. member.name
						.. "   ·   "
						.. w(
							if party.busy then "Loading" elseif member.ready then "Ready" else "Wait"
						),
					nil,
					if member.ready then T.Ready else T.Wait
				)
				task.spawn(function()
					local ok, url = pcall(function()
						return Players:GetUserThumbnailAsync(
							member.id,
							Enum.ThumbnailType.HeadShot,
							Enum.ThumbnailSize.Size48x48
						)
					end)
					if ok and b.Parent then
						local face = Instance.new("ImageLabel")
						face.BackgroundTransparency = 1
						face.Size = UDim2.fromOffset(40, 40)
						face.Image = url
						face.Parent = b
					end
				end)
			end
			if party.busy then
				return
			end
			if party.at then
				fadeLobbyHum(true)
				ticker = UI.row(panel, w("Start"), nil, T.Wait)
				finish = party.at
			end
			local level = w("Level") .. "   /   " .. w(C.Difficulties[party.level])
			if party.leader == me.UserId then
				button("Level", nil, level)
				if party.at then
					button("Cancel")
				elseif all then
					button("Start")
				end
			else
				UI.row(panel, level, nil)
			end
			button("Ready", nil, w(if me:GetAttribute(A.Ready) then "Unready" else "Ready"))
			button("Leave")
		end
		UI.row(panel, w("Invite"), function()
			local social = game:GetService("SocialService")
			local ok = pcall(function()
				assert(social:CanSendGameInviteAsync(me))
				social:PromptGameInvite(me)
			end)
			if not ok then
				UI.row(panel, w("Friends"), nil, T.Wait)
			end
		end)
		tab("Settings", "Settings")
		tab("Stats", "Stats")
	end
	RS:GetAttributeChangedSignal(A.Board):Connect(draw)
	for _, k in { A.Profile, A.Notice, A.Ready } do
		me:GetAttributeChangedSignal(k):Connect(draw)
	end
	draw()
	while gui.Parent do
		local current = ticker
		if current then
			current.Text = w("Start")
				.. "   /   "
				.. math.max(0, math.ceil(finish - workspace:GetServerTimeNow()))
		end
		task.wait(0.2)
	end
end
return Lobby
