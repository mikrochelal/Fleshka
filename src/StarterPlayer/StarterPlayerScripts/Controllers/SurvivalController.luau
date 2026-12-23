--!strict
local RS = game:GetService("ReplicatedStorage")
local CAS = game:GetService("ContextActionService")
local Net = require(RS.Shared.Net)
local UI = require(script.Parent.StationUI)
local A = require(RS.Shared.GameState).Station
local Controller = {}
function Controller.Start(_self: any)
	local remote = Net.waitForClientEvent("SurvivalIntent")
	local p = game:GetService("Players").LocalPlayer
	local function bind(name: string, key: Enum.KeyCode, pad: Enum.KeyCode, x: number)
		local id = "TLS_" .. name
		CAS:BindAction(id, function(_, state)
			if state == Enum.UserInputState.Begin then
				remote:FireServer(name)
			end
			return Enum.ContextActionResult.Sink
		end, true, key, pad)
		CAS:SetTitle(id, UI.word(name))
		CAS:SetPosition(id, UDim2.fromScale(x, 0.19))
	end
	bind("Share", Enum.KeyCode.G, Enum.KeyCode.DPadLeft, 0.32)
	bind("Mask", Enum.KeyCode.V, Enum.KeyCode.DPadRight, 0.58)
	local function refresh()
		if p:GetAttribute(A.Hidden) then
			bind("Exit", Enum.KeyCode.X, Enum.KeyCode.DPadDown, 0.8)
		else
			CAS:UnbindAction("TLS_Exit")
		end
	end
	p:GetAttributeChangedSignal(A.Hidden):Connect(refresh)
	refresh()
	game:GetService("ProximityPromptService").PromptShown:Connect(function(pr)
		if pr.ActionText == "Hide" or pr.ActionText == "Seal" then
			pr.ActionText = UI.word(pr.ActionText)
		end
	end)
	local gui = UI.gui("Supplies", 30)
	local line = UI.row(gui, "", nil)
	local touch = game:GetService("UserInputService").TouchEnabled
	line.AnchorPoint = if touch then Vector2.new(0.5, 1) else Vector2.new(1, 1)
	line.Position = if touch then UDim2.new(0.5, 0, 1, -10) else UDim2.new(1, -16, 1, -18)
	line.Size = UDim2.fromOffset(168, 34)
	line.BackgroundTransparency = 0.45
	local function stats()
		line.Visible = RS:GetAttribute("TLS_Phase") == "Playing"
			and not RS:GetAttribute(A.Scene)
			and not p:GetAttribute(A.Dead)
		line.Text = "V / G   ×"
			.. (p:GetAttribute(A.Supplies) or 0)
			.. "    ◇ "
			.. math.floor(p:GetAttribute(A.Sanity) or 100)
			.. (if p:GetAttribute(A.Tokens .. "Free") then "   + SOS" else "")
	end
	for _, k in { A.Supplies, A.Sanity, A.Dead, A.Tokens .. "Free" } do
		p:GetAttributeChangedSignal(k):Connect(stats)
	end
	RS:GetAttributeChangedSignal(A.Scene):Connect(stats)
	RS:GetAttributeChangedSignal("TLS_Phase"):Connect(stats)
	stats()
end
return Controller
