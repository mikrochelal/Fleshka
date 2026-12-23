--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local Net = require(RS.Shared.Net)
local UI = require(script.Parent.StationUI)
local w = UI.word
local T = require(RS.Config.ThemeConfig)
local Controller = {}
local me = Players.LocalPlayer
function Controller.Start(_self: any)
	local gui = UI.gui("LastTransmission", 94)
	local panel = UI.panel(gui)
	local send = Net.waitForClientEvent("RecoveryIntent")
	local declined = false
	local function request(intent: string)
		send:FireServer(intent)
	end
	local function render()
		panel.Visible = false
		for _, item in panel:GetChildren() do
			if item:IsA("TextButton") then
				item:Destroy()
			end
		end
		local result = RS:GetAttribute(A.Results)
		if result then
			panel.Visible = true
			me.CameraMode = Enum.CameraMode.Classic
			local data = Http:JSONDecode(result)
			UI.row(panel, w("Result"), nil, T.Ready)
			UI.row(
				panel,
				w(data.ending)
					.. "   /   "
					.. string.format("%02d:%02d", math.floor(data.seconds / 60), data.seconds % 60)
					.. "   /   "
					.. w("Completed")
					.. " "
					.. data.objectives,
				nil
			)
			for _, r in data.rows do
				local outcome = if r.alive
					then w("Accepted") .. (if r.revived then " · " .. w("Returned") else "")
					else r.room .. "  /  " .. r.cause
				UI.row(
					panel,
					r.name .. "   ·   " .. outcome,
					nil,
					if r.alive then T.Ready else T.Wait
				)
				if not r.alive and r.words then
					UI.row(panel, "«" .. r.words[UI.lang()] .. "»", nil)
				end
			end
			if C.TODO_PLACE_LOBBY ~= 0 and not Run:IsStudio() then
				UI.row(panel, w("Return"), function()
					request("Return")
				end, T.Ready)
			end
			UI.row(panel, w("Close"), function()
				panel.Visible = false
			end)
			return
		end
		if not me:GetAttribute(A.Dead) then
			declined = false
			return
		end
		if RS:GetAttribute(A.Scene) or me:GetAttribute(A.Personal) then
			return
		end
		local cam = workspace.CurrentCamera
		me.CameraMode = Enum.CameraMode.Classic
		for _, p in Players:GetPlayers() do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if cam and hum and hum.Health > 0 and p ~= me then
				cam.CameraSubject = hum
				break
			end
		end
		if declined or RS:GetAttribute(A.Escape) then
			return
		end
		panel.Visible = true
		UI.row(
			panel,
			w("Lost") .. "   /   " .. tostring(me:GetAttribute(A.Cause) or "09"),
			nil,
			T.Wait
		)
		if (me:GetAttribute(A.Tokens) or 0) > 0 then
			UI.row(panel, w("Token"), function()
				request("Redeem")
			end, T.Ready)
		elseif Run:IsStudio() and C.DebugInStudio then
			UI.row(panel, "STUDIO   /   " .. w("Revive"), function()
				request("Test")
			end, T.Ready)
		elseif C.TODO_PRODUCT_REVIVE > 0 then
			UI.row(panel, w("Buy"), function()
				request("Buy")
			end, T.Ready)
		end
		UI.row(panel, w("Decline") .. "   /   " .. w("Spectate"), function()
			declined = true
			render()
		end)
	end
	for _, key in { A.Scene, A.Escape, A.Results } do
		RS:GetAttributeChangedSignal(key):Connect(function()
			task.defer(render)
		end)
	end
	for _, key in { A.Dead, A.Personal, A.Tokens } do
		me:GetAttributeChangedSignal(key):Connect(function()
			task.defer(render)
		end)
	end
	Players.PlayerRemoving:Connect(function()
		if me:GetAttribute(A.Dead) then
			task.defer(render)
		end
	end)
	render()
end
return Controller
