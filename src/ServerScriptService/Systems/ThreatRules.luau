--!strict
local RS = game:GetService("ReplicatedStorage")
local A = require(RS.Shared.GameState).Station
local Session = require(script.Parent.Parent.Services.SessionService)
local PS = require(script.Parent.Parent.Services.PlayerService)
local Threat = {}
function Threat.protected(p: Player): boolean
	return not Session.isPlaying()
		or p:GetAttribute(A.Dead) == true
		or p:GetAttribute(A.Hidden) ~= nil
		or (p:GetAttribute(A.Guard) or 0) > workspace:GetServerTimeNow()
end
function Threat.canTouch(p: Player, pos: Vector3, body: Model?): boolean
	local root = PS.getAliveRoot(p)
	if not root or Threat.protected(p) or not p.Character then
		return false
	end
	local origin = pos + Vector3.new(0, 2.6, 0)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { p.Character }
	if body then
		table.insert(list, body)
	end
	params.FilterDescendantsInstances = list
	local gap = root.Position - origin
	return gap.Magnitude <= 7 and not workspace:Raycast(origin, gap, params)
end
return Threat
