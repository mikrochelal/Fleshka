--!strict
-- Visual-only animation and indicators for the saved power controls.
local TweenService = game:GetService("TweenService")

local PowerArtController = {}

type ArtRig = {
	pivot: BasePart,
	pieces: { BasePart },
	rest: { [BasePart]: CFrame },
	axis: Vector3,
}

local artRigs: { [BasePart]: ArtRig } = {}

local function findArt(anchor: BasePart): Instance?
	local art = anchor:FindFirstChild("TLS_ArtPreview")
	if art then
		return art
	end
	local parent = anchor.Parent
	return if parent then parent:FindFirstChild("TLS_ArtPreview") else nil
end

local function getArtRig(anchor: BasePart, isMainLever: boolean): ArtRig?
	local cached = artRigs[anchor]
	if cached then
		return cached
	end

	local art = findArt(anchor)
	if not art then
		return nil
	end

	local pivotName = if isMainLever then "Hinge" else "LeverPivot"
	local pivot = art:FindFirstChild(pivotName, true)
	if not pivot and not isMainLever then
		pivot = art:FindFirstChild("RotarySelector", true)
	end
	if not pivot or not pivot:IsA("BasePart") then
		return nil
	end

	local pieceNames = if isMainLever
		then { "LeverArm", "LeverGrip" }
		else { "SwitchHandle", "Grip", "SelectorGrip" }
	local pieces: { BasePart } = {}
	local rest: { [BasePart]: CFrame } = {}
	for _, name in pieceNames do
		local piece = art:FindFirstChild(name, true)
		if piece and piece:IsA("BasePart") then
			table.insert(pieces, piece)
			rest[piece] = piece.CFrame
		end
	end
	if #pieces == 0 then
		return nil
	end

	local rig: ArtRig = {
		pivot = pivot,
		pieces = pieces,
		rest = rest,
		-- The art pivot faces out of the panel; some saved anchors are not rotated with the visible handle.
		axis = pivot.CFrame.LookVector,
	}
	artRigs[anchor] = rig
	return rig
end

function PowerArtController.setHandle(anchor: BasePart?, isMainLever: boolean, pressed: boolean)
	if not anchor then
		return
	end
	local rig = getArtRig(anchor, isMainLever)
	if not rig then
		return
	end

	local swing = CFrame.new(rig.pivot.Position)
		* CFrame.fromAxisAngle(rig.axis, math.pi)
		* CFrame.new(-rig.pivot.Position)
	for _, piece in rig.pieces do
		local rest = rig.rest[piece]
		local goal = if pressed then swing * rest else rest
		TweenService:Create(
			piece,
			TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ CFrame = goal }
		):Play()
	end
end

function PowerArtController.setIndicators(anchor: BasePart, color: Color3, state: string)
	local art = findArt(anchor)
	if not art then
		return
	end
	art:SetAttribute("ArtState", state)
	for _, child in art:GetDescendants() do
		if child:IsA("BasePart") then
			local isIndicator = child.Name == "StatusDisplay"
				or child.Name == "MasterWarning"
				or child.Name == "WarningBar"
				or child.Name:match("^StatusLamp_") ~= nil
				or child.Name:match("^FuseLight_") ~= nil
			if isIndicator then
				child.Color = color
				child.Material = Enum.Material.Neon
				local pointLight = child:FindFirstChildOfClass("PointLight")
				if pointLight then
					pointLight.Color = color
					-- A dim center LED remains on while the breaker is unpowered so the
					-- physical control can still be found in emergency lighting.
					pointLight.Enabled = state ~= "Off" or child.Name == "FuseLight_2"
				end
			end
		end
	end
end

return PowerArtController
