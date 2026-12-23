--!strict
local RS = game:GetService("ReplicatedStorage")
local A = require(RS.Shared.GameState).Station
local Config = require(RS.Config.TrialConfig)
local UI = require(script.Parent.StationUI)
local T = require(RS.Config.ThemeConfig)
local Trials = {}
function Trials.Start(_self: any)
	local p = game:GetService("Players").LocalPlayer
	local remote = require(RS.Shared.Net).waitForClientEvent("FieldIntent")
	local gui = UI.gui("Calibration", 76)
	local f = UI.panel(gui)
	f.Visible = false
	local prev = p.CameraMode
	local function update()
		local data = p:GetAttribute(A.Challenge)
		if not data then
			if f.Visible then
				p.CameraMode = prev
			end
			f.Visible = false
			return
		end
		if not f.Visible then
			prev = p.CameraMode
		end
		p.CameraMode = Enum.CameraMode.Classic
		f.Visible = true
		for _, b in f:GetChildren() do
			if b:IsA("TextButton") then
				b:Destroy()
			end
		end
		local trial = game:GetService("HttpService"):JSONDecode(data)
		local choices = Config.Choices[trial.kind]
		local pattern = {}
		for i, j in trial.sequence do
			table.insert(pattern, if i < trial.index then "✓" else choices[j])
		end
		UI.row(f, Config.Prompts[trial.kind][UI.lang()], nil, T.Wait)
		UI.row(f, table.concat(pattern, "    "), nil, T.Ready)
		for i, label in choices do
			UI.row(f, label, function()
				remote:FireServer("Choose", tostring(i))
			end)
		end
		UI.row(f, UI.word("Close"), function()
			remote:FireServer("Close", "")
		end)
	end
	p:GetAttributeChangedSignal(A.Challenge):Connect(update)
	game:GetService("ProximityPromptService").PromptShown:Connect(function(pr)
		local text = Config.Prompts[pr.ActionText]
		if text then
			pr.ActionText = text[UI.lang()]
		end
	end)
	update()
end
return Trials
