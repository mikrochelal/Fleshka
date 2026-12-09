--!strict
-- Finds the visual model for a monster. If ServerStorage.TLS_MonsterModels has a valid model
-- with that name (built by DevTools/MonsterRigBuilder or imported from an artist), the game
-- uses a clone of it; otherwise the caller keeps its placeholder Body. Never edits the
-- template itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MonsterRigSpec = require(ReplicatedStorage.Shared.MonsterRigSpec)

local FOLDER = "TLS_MonsterModels"

local MonsterModels = {}

local reported: { [string]: boolean } = {}

local function report(name: string, message: string)
	if not reported[name] then
		reported[name] = true
		warn(`[TLS:Monsters] {name}: {message}`)
	end
end

local function template(name: string): Model?
	local f = ServerStorage:FindFirstChild(FOLDER)
	local m = f and f:FindFirstChild(name)
	if not m then
		return nil
	end
	if not m:IsA("Model") then
		report(name, "template is not a Model, using placeholder")
		return nil
	end
	if not m.PrimaryPart then
		report(name, "template has no PrimaryPart, using placeholder")
		return nil
	end
	local names = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(names, d.Name)
		end
	end
	local missing = MonsterRigSpec.missingParts(name, names)
	if #missing > 0 then
		report(name, `template is missing {table.concat(missing, ", ")}, using placeholder`)
		return nil
	end
	return m
end

-- True when a usable custom model exists for this monster.
function MonsterModels.has(name: string): boolean
	return template(name) ~= nil
end

-- Returns a fresh clone of the custom model (not parented), or nil to keep the placeholder.
-- The clone keeps attributes EyeHeight and RootAboveFeet when the rig builder made it.
function MonsterModels.clone(name: string): Model?
	local t = template(name)
	if not t then
		return nil
	end
	local model = t:Clone()
	model:SetAttribute("Placeholder", false)
	if not reported[name .. ":used"] then
		reported[name .. ":used"] = true
		print(`[TLS:Monsters] {name}: using custom model ({t:GetAttribute("RigKind") or "custom"})`)
	end
	return model
end

return MonsterModels
