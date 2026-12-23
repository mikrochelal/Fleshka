--!strict
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Http = game:GetService("HttpService")
local A = require(RS.Shared.GameState).Station
local T = require(RS.Config.ThemeConfig)
local strings = require(RS.Config.StationStrings)
local UI = {}
local settings: any = {}
local function update()
	settings = Http:JSONDecode(player:GetAttribute(A.Profile) or "{}")
end
update()
player:GetAttributeChangedSignal(A.Profile):Connect(update)
function UI.pref(name: string): string
	return settings[name] or ""
end
function UI.scale(name: string): number
	return (tonumber(settings[name]) or 100) / 100
end
function UI.lang(): number
	return if settings.Language == "EN" then 2 else 1
end
function UI.word(key: string): string
	return if strings[key] then strings[key][UI.lang()] else key
end
function UI.gui(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.AutoLocalize = false
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.Parent = player:WaitForChild("PlayerGui")
	return g
end
function UI.panel(g: Instance): ScrollingFrame
	local f = Instance.new("ScrollingFrame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(0.9, 0.86)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(470, 650)
	size.Parent = f
	f.BackgroundColor3 = T.Ink
	f.BackgroundTransparency = 0.05
	f.ScrollBarThickness = 4
	f.BorderSizePixel = 0
	f.CanvasSize = UDim2.new()
	f.AutomaticCanvasSize = Enum.AutomaticSize.Y
	f.Parent = g
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 5)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = f
	return f
end
function UI.row(parent: Instance, label: string, callback: (() -> ())?, color: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Text = label
	b.BackgroundColor3 = if callback then T.Steel else T.Ink
	b.Size = UDim2.new(0.94, 0, 0, math.ceil(45 * UI.scale("Text")))
	b.TextWrapped = true
	b.TextSize = math.floor(16 * UI.scale("Text"))
	b.Font = Enum.Font.Code
	b.BorderSizePixel = 0
	b.Selectable = callback ~= nil
	b.Active = callback ~= nil
	b.AutoButtonColor = callback ~= nil
	b.TextColor3 = if settings.Contrast == "ON" then Color3.new(1, 1, 1) else color or T.Letter
	b.LayoutOrder = #parent:GetChildren()
	b.Parent = parent
	if callback then
		b.Activated:Connect(callback)
	end
	return b
end
function UI.waiting(state: Instance)
	local gui = UI.gui("Station09Loading", 90)
	local backdrop = Instance.new("Frame")
	backdrop.ZIndex = 0
	backdrop.BackgroundColor3 = T.Ink
	backdrop.BorderSizePixel = 0
	backdrop.Size = UDim2.fromScale(2, 2)
	backdrop.Position = UDim2.fromScale(-0.5, -0.5)
	backdrop.Parent = gui
	local f = UI.panel(gui)
	local title = UI.row(f, "", nil, T.Ready)
	local rows: { TextButton } = {}
	for i = 1, 4 do
		rows[i] = UI.row(f, "", nil)
	end
	local tip = UI.row(f, "", nil, T.Wait)
	local function refresh()
		local data = Http:JSONDecode(RS:GetAttribute(A.Roster) or "[]")
		local count = 0
		for i, b in rows do
			local r = data[i]
			b.Visible = r ~= nil
			if r then
				b.Text = r.name
					.. "    /    "
					.. UI.word(({ "Connecting", "Loading", "Ready" })[r.status + 1])
				if r.status == 2 then
					count += 1
				end
			end
		end
		title.Text = "S – 09    /    " .. UI.word("Wait") .. "    " .. count .. " / " .. #data
		local gone = RS:GetAttribute(A.Notice)
		tip.Text = if gone
			then UI.word("Gone") .. "   " .. gone
			else UI.word(player:GetAttribute(A.Notice) or "Tip")
	end
	local active = {}
	for _, k in { A.Roster, A.Notice } do
		table.insert(active, RS:GetAttributeChangedSignal(k):Connect(refresh))
	end
	table.insert(active, player:GetAttributeChangedSignal(A.Profile):Connect(refresh))
	refresh()
	while state:GetAttribute("State") == "Gathering" do
		state:GetAttributeChangedSignal("State"):Wait()
	end
	for _, conn in active do
		conn:Disconnect()
	end
	gui:Destroy()
end
return UI
