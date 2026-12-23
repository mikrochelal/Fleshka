--!strict
-- The root is the sole anchored part. Each surface follows one animated bone.
local Rig = {}
local v = Vector3.new
local cf = CFrame.new
function Rig.mount(model: Model)
	local root = assert(model.PrimaryPart, "Copy needs its root")
	local torso = assert(model:FindFirstChild("Torso"), "Copy needs its torso") :: BasePart
	local head = assert(model:FindFirstChild("Head"), "Copy needs its head") :: BasePart
	local function attach(p: BasePart, bone: BasePart, animated: boolean)
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		if animated then
			local joint = Instance.new("Motor6D")
			joint.Name = "Joint_" .. p.Name
			joint.Part0 = bone
			joint.Part1 = p
			joint.C0 = bone.CFrame:ToObjectSpace(p.CFrame)
			joint.Parent = p
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = bone
			weld.Part1 = p
			weld.Parent = p
		end
	end
	local limbs: { [string]: boolean } = {
		Head = true,
		Torso = true,
		ArmLeft = true,
		ArmRight = true,
		LegLeft = true,
		LegRight = true,
	}
	local bones: { [string]: BasePart } = {
		EyeLeft = head,
		EyeRight = head,
		FacePlate = head,
		FingerLeft = model:FindFirstChild("ArmLeft") :: BasePart,
		FingerRight = model:FindFirstChild("ArmRight") :: BasePart,
	}
	local accent = Color3.fromRGB(193, 103, 87)
	for _, p in model:GetChildren() do
		if not p:IsA("BasePart") or p == root then
			continue
		end
		if p.Name == "ArmRight" then
			p.Size = v(0.54, 4.35, 0.61)
			p.CFrame *= cf(0.15, -0.34, 0.08) * CFrame.Angles(-0.09, 0, 0.115)
		elseif p == head then
			p.CFrame *= CFrame.Angles(0.16, 0, -0.17)
		elseif p.Name == "ChestShell" then
			p.Material = Enum.Material.CorrodedMetal
			p.Color = Color3.fromRGB(51, 48, 44)
		elseif p.Material == Enum.Material.Neon then
			p.Color = accent
		else
			p.Reflectance = 0.065
		end
		attach(p, if limbs[p.Name] then root else bones[p.Name] or torso, limbs[p.Name] == true)
	end
	for i = 1, 6 do
		local rib = Instance.new("Part")
		rib.Name = "Vertebra"
		rib.Size = v(1.35 - i * 0.11, 0.14, 0.42)
		rib.Color = Color3.fromRGB(55, 60, 58)
		rib.Material = Enum.Material.Metal
		rib.CFrame = torso.CFrame
			* cf(0.11 * math.sin(i), 1.2 - i * 0.31, 0.47)
			* CFrame.Angles(0, 0.1, 0.13)
		rib.Parent = model
		attach(rib, torso, false)
	end
	model:SetAttribute("Placeholder", false)
end
return Rig
