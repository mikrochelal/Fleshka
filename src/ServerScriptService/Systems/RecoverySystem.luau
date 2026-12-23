--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local A = require(RS.Shared.GameState).Station
local C = require(RS.Config.StationConfig)
local V = script.Parent.Parent.Services
local Market = game:GetService("MarketplaceService")
local Session = require(V.SessionService)
local PS = require(V.PlayerService)
local Profile = require(V.ProfileService)
local Net = require(V.NetService)
local Scenes = require(V.SceneService)
local World = require(V.WorldService)
local Journal = require(V.RunJournal)
local Noise = require(V.NoiseService)
local Rules = require(RS.Shared.RunRules)
local Spawn = require(script.Parent.SpawnSystem)
local Recovery = {}
local busy = false
local spent = 0
local used: { [number]: number } = {}
local pending: { [Player]: boolean } = {}
local bodies: { [Player]: BasePart } = {}
local function now(): number
	return workspace:GetServerTimeNow()
end
local function eligible(p: Player): boolean
	local living = Journal.count()
	return p.Parent == Players
		and p:GetAttribute(A.Dead) == true
		and not p:GetAttribute(A.Personal)
		and Rules.canRevive(
			Session.isPlaying(),
			RS:GetAttribute(A.Escape) == true,
			living,
			spent,
			C.Revive.RunLimit
		)
end
local function recover(p: Player, ally: Player?): boolean
	if busy or not eligible(p) or (not ally and (used[p.UserId] or 0) >= C.Revive.PaidLimit) then
		return false
	end
	busy = true
	local key = Http:GenerateGUID(false)
	local paid = false
	local ok, result = pcall(function()
		if not ally then
			if not Profile.spend(p, key) then
				return false
			end
			paid = true
		elseif not ally:GetAttribute(A.Tokens .. "Free") or not PS.getAliveRoot(ally) then
			return false
		end
		if not eligible(p) then
			return false
		end
		p:SetAttribute(A.Guard, now() + 60)
		p:LoadCharacterAsync()
		local char = p.Character
		if not char or not eligible(p) then
			return false
		end
		if not Spawn.placeInRoom(p, tostring(p:GetAttribute(A.Checkpoint) or "A_Elevator")) then
			return false
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.BreakJointsOnDeath = false
		end
		for _, obj in char:GetDescendants() do
			if obj:IsA("BasePart") then
				obj.CollisionGroup = "TLS_Characters"
			end
		end
		p:SetAttribute(A.Supplies, 0)
		p:SetAttribute(A.Sanity, C.Revive.Sanity)
		p:SetAttribute(A.Dead, false)
		p:SetAttribute(A.Cause, nil)
		p:SetAttribute(A.Guard, now() + C.Revive.Guard + C.SceneLead)
		if ally then
			ally:SetAttribute(A.Tokens .. "Free", nil)
		else
			used[p.UserId] = (used[p.UserId] or 0) + 1
		end
		spent += 1
		if bodies[p] then
			bodies[p]:Destroy()
			bodies[p] = nil
		end
		Journal.record(p, "Revive", if ally then ally.DisplayName else "Token")
		Scenes.play("Revive", p, nil)
		return true
	end)
	if not ok or not result then
		if paid then
			Profile.receipt(p.UserId, "return-" .. key)
		end
		p:SetAttribute(A.Guard, nil)
		if p:GetAttribute(A.Dead) and PS.getAliveRoot(p) and p.Character then
			p.Character:Destroy()
		end
		if not ok then
			warn("[TLS:Revive]", result)
		end
	end
	busy = false
	return ok and result == true
end
local function anchor(p: Player, pos: Vector3)
	if bodies[p] then
		bodies[p]:Destroy()
	end
	local marker = Instance.new("Part")
	marker.Size = Vector3.new(0.45, 0.7, 0.25)
	marker.Color = Color3.fromRGB(228, 174, 88)
	marker.Material = Enum.Material.Neon
	marker.CanCollide = false
	marker.Anchored = true
	marker.Position = pos
	marker.Name = "LostRadio"
	marker.Parent = World.runtimeFolder()
	bodies[p] = marker
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "SOS"
	prompt.ObjectText = p.DisplayName
	prompt.HoldDuration = C.Revive.Hold
	prompt.MaxActivationDistance = C.Revive.MaxDistance
	prompt.Parent = marker
	local began: { [Player]: number } = {}
	prompt.PromptButtonHoldBegan:Connect(function(ally)
		began[ally] = now()
	end)
	prompt.Triggered:Connect(function(ally)
		local root = PS.getAliveRoot(ally)
		if
			ally == p
			or not root
			or not began[ally]
			or now() - began[ally] < C.Revive.Hold - 0.2
			or (root.Position - pos).Magnitude > C.Revive.MaxDistance
		then
			return
		end
		began[ally] = nil
		if not ally:GetAttribute(A.Tokens .. "Free") then
			return
		end
		Noise.emit(pos, 32, "SOS", ally)
		recover(p, ally)
	end)
end
local function watch(p: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then
		return
	end
	hum.Died:Once(function()
		if p.Character ~= char or Session.getPhase() ~= "Playing" or p:GetAttribute(A.Dead) then
			return
		end
		p:SetAttribute(A.Dead, true)
		Journal.record(p, "Death", tostring(p:GetAttribute(A.Cause) or "09"))
		if Journal.count() > 0 then
			anchor(p, char:GetPivot().Position)
			Scenes.play("Death", p, nil)
		end
	end)
end
local function credit(id: number, key: string): boolean
	local ok, fresh = Profile.receipt(id, key)
	if not ok then
		return false
	end
	if not fresh then
		return true
	end
	local p = Players:GetPlayerByUserId(id)
	if p and pending[p] then
		pending[p] = nil
		recover(p, nil)
	end
	return true
end
function Recovery.Start(_self: any)
	if not Session.getDescentState() then
		return
	end
	PS.observeCharacters(watch)
	PS.playerRemoving:Connect(function(p: Player)
		if bodies[p] then
			bodies[p]:Destroy()
			bodies[p] = nil
		end
		pending[p] = nil
		Journal.record(p, "Left", "Disconnect")
	end)
	if C.TODO_PRODUCT_REVIVE > 0 and not Run:IsStudio() then
		Market.ProcessReceipt = function(info)
			if
				info.ProductId == C.TODO_PRODUCT_REVIVE
				and credit(info.PlayerId, tostring(info.PurchaseId))
			then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	Net.on("RecoveryIntent", function(p: Player, action: string)
		if action == "Return" then
			Journal.back(p)
			return
		end
		if not eligible(p) or busy or (used[p.UserId] or 0) >= C.Revive.PaidLimit then
			return
		end
		if action == "Redeem" and (p:GetAttribute(A.Tokens) or 0) > 0 then
			recover(p, nil)
		elseif action == "Test" and Run:IsStudio() and C.DebugInStudio then
			pending[p] = true
			credit(p.UserId, "studio-" .. Http:GenerateGUID(false))
		elseif
			action == "Buy"
			and C.TODO_PRODUCT_REVIVE > 0
			and not Run:IsStudio()
			and not pending[p]
		then
			pending[p] = true
			local ok = pcall(function()
				Market:PromptProductPurchase(p, C.TODO_PRODUCT_REVIVE)
			end)
			if not ok then
				pending[p] = nil
			end
		end
	end)
	Market.PromptProductPurchaseFinished:Connect(function(id, product, bought)
		if product ~= C.TODO_PRODUCT_REVIVE or bought then
			return
		end
		local p = Players:GetPlayerByUserId(id)
		if p then
			pending[p] = nil
		end
	end)
end
return Recovery
