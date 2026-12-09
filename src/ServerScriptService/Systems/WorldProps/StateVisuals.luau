--!strict
-- Applies state changes to the task-specific visual assemblies.
local StateVisuals = {}

local function findDisplay(target: Instance): BasePart?
	for _, descendant in target:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:GetAttribute("TaskDisplay") == true then
			return descendant
		end
	end
	local screen = target:FindFirstChild("Screen", true)
	return if screen and screen:IsA("BasePart") then screen else nil
end

function StateVisuals.apply(target: Instance, primary: BasePart, state: string, color: Color3?)
	-- Kind-specific state updates
	local kind = (target:GetAttribute("Kind") :: string?) or ""

	if kind:find("Terminal") or kind:find("Console") or kind:find("Analyzer") then
		local screen = findDisplay(target)
		if screen then
			screen.Color = color or Color3.fromRGB(70, 170, 120)
			local pl = screen:FindFirstChild("PointLight") :: PointLight?
			if pl then
				pl.Color = screen.Color
			end
		end
		target:SetAttribute("ScreenState", state)
	elseif kind == "Keypad" then
		target:SetAttribute("KeypadState", state)
		for _, child in target:GetDescendants() do
			if child.Name:find("KeyBtn") then
				(child :: BasePart).Color = color
					or (
						state == "Unlocked" and Color3.fromRGB(70, 170, 120)
						or Color3.fromRGB(170, 50, 40)
					)
			end
		end
	elseif kind:find("Breaker") then
		target:SetAttribute("BreakerState", state)
		local lever = target:FindFirstChild("Lever", true) :: BasePart?
		if lever then
			if state == "Engaged" then
				lever.CFrame = primary.CFrame
					* CFrame.new(primary.Size.X / 2 + 0.2, 0, 0)
					* CFrame.Angles(0, 0, math.rad(-30))
				lever.Color = Color3.fromRGB(70, 170, 120)
				local pl = lever:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			else
				lever.CFrame = primary.CFrame
					* CFrame.new(primary.Size.X / 2 + 0.2, 0, 0)
					* CFrame.Angles(0, 0, math.rad(30))
				lever.Color = Color3.fromRGB(170, 50, 40)
				local pl = lever:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(170, 50, 40)
				end
			end
		end
	elseif kind == "Radio" or kind == "RadioDesk" then
		target:SetAttribute("RadioState", state)
		local display = target:FindFirstChild("FrequencyDisplay", true) :: BasePart?
		if display then
			if state == "Calibrated" then
				display.Color = Color3.fromRGB(70, 170, 120)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			elseif state == "Active" then
				display.Color = Color3.fromRGB(52, 180, 200)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(52, 180, 200)
				end
			else
				display.Color = Color3.fromRGB(220, 160, 30)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(220, 160, 30)
				end
			end
		end
	elseif
		kind:find("Generator")
		or kind:find("SwitchGear")
		or kind:find("Transformer")
		or kind:find("Fuel")
	then
		target:SetAttribute("IndustrialState", state)
		for _, child in target:GetDescendants() do
			if child:GetAttribute("IndustrialLight") then
				if state == "Online" then
					(child :: BasePart).Color = Color3.fromRGB(70, 170, 120)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(70, 170, 120)
						pl.Enabled = true
					end
				elseif state == "Warning" then
					(child :: BasePart).Color = Color3.fromRGB(220, 160, 30)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(220, 160, 30)
						pl.Enabled = true
					end
				else
					(child :: BasePart).Color = Color3.fromRGB(170, 50, 40)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(170, 50, 40)
						pl.Enabled = false
					end
				end
			end
		end
	elseif kind:find("Fan") or kind:find("Ventilation") then
		target:SetAttribute("FanState", state)
		local blade = target:FindFirstChild("FanBlade", true) :: BasePart?
		if blade then
			blade:SetAttribute("FanSpinning", state == "Running")
		end
	elseif kind:find("Locker") or kind:find("Cache") or kind:find("BodyLocker") then
		target:SetAttribute("LockerState", state)
	elseif kind:find("Valve") or kind:find("Gauge") then
		target:SetAttribute("ValveState", state)
		local needle = target:FindFirstChild("Needle", true) :: BasePart?
		if needle and state == "Open" then
			needle.CFrame = primary.CFrame
				* CFrame.new(0, 0, primary.Size.Z / 2 + 0.1)
				* CFrame.Angles(0, math.rad(90), 0)
			needle.Color = Color3.fromRGB(70, 170, 120)
		elseif needle then
			needle.CFrame = primary.CFrame * CFrame.new(0, 0, primary.Size.Z / 2 + 0.1)
			needle.Color = Color3.fromRGB(220, 160, 30)
		end
	elseif kind:find("Antenna") or kind:find("SignalMeter") or kind:find("Mast") then
		target:SetAttribute("SignalStrength", state)
		if type(state) == "number" then
			for _, child in target:GetDescendants() do
				if child:GetAttribute("SignalBar") then
					local level = child:GetAttribute("BarLevel")
					if level <= state then
						(child :: BasePart).Transparency = 0.1
						(child :: BasePart).Color = Color3.fromRGB(70, 170, 120)
					else
						(child :: BasePart).Transparency = 0.7
						(child :: BasePart).Color = Color3.fromRGB(220, 160, 30)
					end
				end
			end
		end
	elseif kind:find("Cooling") or kind:find("Server") or kind:find("DataRecovery") then
		target:SetAttribute("SystemState", state)
		local display = target:FindFirstChild("StatusDisplay", true) :: BasePart?
		if display then
			if state == "Active" then
				display.Color = Color3.fromRGB(70, 170, 120)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			elseif state == "Warning" then
				display.Color = Color3.fromRGB(220, 160, 30)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(220, 160, 30)
				end
			else
				display.Color = Color3.fromRGB(100, 100, 100)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(100, 100, 100)
				end
			end
		end
	end
end

return StateVisuals
