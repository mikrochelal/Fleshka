--!strict
-- "X-ray" for monster AI, Studio only. Each AI calls MonsterDebug.publish(model, info) from
-- its think loop; the values go onto the model as attributes and the client draws them with
-- Controllers/MonsterDebugController (F7 toggles). In live servers this does nothing, so
-- players never see it.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local MonsterDebug = {}

MonsterDebug.Tag = "TLS_DebugMonster"

export type Info = {
	name: string,
	state: string,
	stage: string?,
	target: Vector3?, -- where it is walking to
	lastKnown: Vector3?, -- last known player position
	lastNoise: Vector3?, -- last noise it reacted to
	order: string?, -- last MonsterDirector order
	why: string?, -- one line: why it is doing this, or why it did NOT appear
}

local enabled = RunService:IsStudio()

function MonsterDebug.enabled(): boolean
	return enabled
end

local function setVec(model: Model, key: string, v: Vector3?)
	model:SetAttribute(key, v)
end

function MonsterDebug.publish(model: Model, info: Info)
	if not enabled then
		return
	end
	if not CollectionService:HasTag(model, MonsterDebug.Tag) then
		CollectionService:AddTag(model, MonsterDebug.Tag)
	end
	model:SetAttribute("TLS_Dbg_Name", info.name)
	model:SetAttribute("TLS_Dbg_State", info.state)
	model:SetAttribute("TLS_Dbg_Stage", info.stage)
	model:SetAttribute("TLS_Dbg_Order", info.order)
	model:SetAttribute("TLS_Dbg_Why", info.why)
	setVec(model, "TLS_Dbg_Target", info.target)
	setVec(model, "TLS_Dbg_LastKnown", info.lastKnown)
	setVec(model, "TLS_Dbg_LastNoise", info.lastNoise)
end

-- For monsters that are not in the world: logs the reason once per change, so
-- "THE COPY stopped appearing" shows its cause in the Output window.
local lastAbsence: { [string]: string } = {}
function MonsterDebug.absent(name: string, why: string)
	if lastAbsence[name] ~= why then
		lastAbsence[name] = why
		print(`[TLS:XRay] {name} not spawned: {why}`)
	end
end

return MonsterDebug
