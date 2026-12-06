--!strict
-- Mock Roblox services for standalone Luau testing
-- This file provides minimal mocks for services used by modules under test.

local Mocks = {}

-- Mock Instance
local Instance = {}
function Instance.new(className: string)
	local obj = {
		ClassName = className,
		Name = "",
		Parent = nil,
		Children = {},
		Properties = {},
	}
	setmetatable(obj, {
		__index = function(self, key)
			if key == "ClassName" then
				return className
			end
			if key == "Name" then
				return self.Name
			end
			if key == "Parent" then
				return self.Parent
			end
			if key == "Children" then
				return self.Children
			end
			return self.Properties[key]
		end,
		__newindex = function(self, key, value)
			if key == "Name" then
				self.Name = value
			elseif key == "Parent" then
				if self.Parent then
					for i, child in self.Parent.Children do
						if child == self then
							table.remove(self.Parent.Children, i)
							break
						end
					end
				end
				self.Parent = value
				if value and value.Children then
					table.insert(value.Children, self)
				end
			else
				self.Properties[key] = value
			end
		end,
	})
	return obj
end

function Instance:FindFirstChild(name: string)
	for _, child in self.Children do
		if child.Name == name then
			return child
		end
	end
	return nil
end

function Instance:GetChildren()
	return self.Children
end

function Instance:IsA(className: string)
	return self.ClassName == className
end

function Instance:Destroy()
	if self.Parent then
		for i, child in self.Parent.Children do
			if child == self then
				table.remove(self.Parent.Children, i)
				break
			end
		end
	end
	self.Parent = nil
end

Mocks.Instance = Instance

-- Mock Vector3
local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number, y: number, z: number)
	return setmetatable({ X = x, Y = y, Z = z }, Vector3)
end
function Vector3.zero()
	return Vector3.new(0, 0, 0)
end
function Vector3.__add(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
function Vector3.__sub(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
function Vector3.__mul(a, b)
	if type(a) == "number" then
		return Vector3.new(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return Vector3.new(a.X * b, a.Y * b, a.Z * b)
	end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
function Vector3.__div(a, b)
	return Vector3.new(a.X / b, a.Y / b, a.Z / b)
end
function Vector3.Magnitude(v)
	return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
end
function Vector3.Unit(v)
	local m = Vector3.Magnitude(v)
	if m == 0 then
		return Vector3.zero()
	end
	return v / m
end
function Vector3.Dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
function Vector3.Cross(a, b)
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

Mocks.Vector3 = Vector3

-- Mock CFrame
local CFrame = {}
CFrame.__index = CFrame
function CFrame.new(x: number?, y: number?, z: number?)
	if type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return setmetatable(
			{ Position = Vector3.new(x, y, z), LookVector = Vector3.new(0, 0, -1) },
			CFrame
		)
	elseif x and typeof(x) == "Vector3" then
		return setmetatable({ Position = x, LookVector = Vector3.new(0, 0, -1) }, CFrame)
	end
	return setmetatable({ Position = Vector3.zero(), LookVector = Vector3.new(0, 0, -1) }, CFrame)
end
function CFrame.lookAt(from: Vector3, to: Vector3)
	return setmetatable({ Position = from, LookVector = (to - from).Unit }, CFrame)
end
function CFrame.Angles(rx: number, ry: number, rz: number)
	return setmetatable({ Position = Vector3.zero(), LookVector = Vector3.new(0, 0, -1) }, CFrame)
end
function CFrame.identity()
	return CFrame.new(0, 0, 0)
end
function CFrame.__mul(a, b)
	if typeof(b) == "Vector3" then
		return b -- Simplified
	end
	return a
end
function CFrame:ToObjectSpace(other)
	return CFrame.identity()
end
function CFrame:PointToWorldSpace(point)
	return point
end

Mocks.CFrame = CFrame

-- Mock Color3
local Color3 = {}
function Color3.new(r: number, g: number, b: number)
	return { R = r, G = g, B = b }
end
Mocks.Color3 = Color3

-- Mock Enum
local Enum = {}
Enum.AssetType = { Audio = "Audio" }
Enum.InfoType = { Asset = "Asset" }
Enum.RollOffMode = {
	Linear = "Linear",
	Inverse = "Inverse",
	InverseTapered = "InverseTapered",
	LinearSquare = "LinearSquare",
}
Mocks.Enum = Enum

-- Mock game services
local Game = {}
local Services = {}

local function createService(name: string)
	local service = { Name = name }
	Services[name] = service
	return service
end

Game.GetService = function(self, name: string)
	if not Services[name] then
		createService(name)
	end
	return Services[name]
end

-- Mock TweenService
local TweenService = createService("TweenService")
local tweenId = 0
function TweenService:Create(instance, tweenInfo, properties)
	tweenId += 1
	local tween = {
		Instance = instance,
		TweenInfo = tweenInfo,
		Properties = properties,
		Id = tweenId,
		PlaybackState = "Begin",
	}
	function tween:Play()
		self.PlaybackState = "Playing"
	end
	function tween:Cancel()
		self.PlaybackState = "Cancelled"
	end
	function tween:Destroy()
		self.PlaybackState = "Destroyed"
	end
	return tween
end

-- Mock RunService
local RunService = createService("RunService")
local heartbeatCallbacks = {}
function RunService:BindToRenderStep(name, priority, func) end
function RunService:UnbindFromRenderStep(name) end
RunService.Heartbeat = {
	Connect = function(self, func)
		table.insert(heartbeatCallbacks, func)
		return {
			Disconnect = function()
				for i, f in heartbeatCallbacks do
					if f == func then
						table.remove(heartbeatCallbacks, i)
						break
					end
				end
			end,
		}
	end,
}
function RunService:_fireHeartbeat(dt)
	for _, func in heartbeatCallbacks do
		func(dt)
	end
end

-- Mock Players
local Players = createService("Players")
Players.GetPlayers = function()
	return {}
end

-- Mock ReplicatedStorage
local ReplicatedStorage = createService("ReplicatedStorage")
ReplicatedStorage.SetAttribute = function() end
ReplicatedStorage.GetAttribute = function()
	return nil
end
ReplicatedStorage.WaitForChild = function(self, name: string, timeout: number?)
	-- Return a mock folder for TLS_Remotes
	if name == "TLS_Remotes" then
		local folder = Instance.new("Folder")
		folder.Name = "TLS_Remotes"
		return folder
	end
	local obj = Instance.new("Folder")
	obj.Name = name
	return obj
end
ReplicatedStorage.FindFirstChild = function(self, name: string)
	for _, child in self.Children do
		if child.Name == name then
			return child
		end
	end
	return nil
end

-- Mock SoundService
local SoundService = createService("SoundService")

-- Mock MarketplaceService
local MarketplaceService = createService("MarketplaceService")
function MarketplaceService:GetProductInfo(assetId, infoType)
	return { Name = "MockSound", AssetTypeId = 1 }
end

-- Mock LocalizationService
local LocalizationService = createService("LocalizationService")
LocalizationService.GetTranslatorForAsset = function(assetId: string)
	-- Return a mock translator for testing
	return {
		FormatByKey = function(self, key: string, params: { [string]: any })
			-- Return the key with params applied manually for testing
			local result = key
			if params then
				for k, v in params do
					result = string.gsub(result, "{" .. k .. "}", tostring(v))
				end
			end
			return result
		end,
		LocaleId = "en",
	}
end
LocalizationService.GetTranslatorForPlayerAsync = function(player)
	return nil -- Return nil to test fallback logic
end

-- Mock NetService
local NetService = {}
NetService.fire = function(event, player, ...) end
NetService.fireAll = function(event, ...) end
NetService.on = function(event, func) end

Mocks.Game = Game
Mocks.TweenService = TweenService
Mocks.RunService = RunService
Mocks.Players = Players
Mocks.ReplicatedStorage = ReplicatedStorage
Mocks.SoundService = SoundService
Mocks.MarketplaceService = MarketplaceService
Mocks.NetService = NetService
Mocks.Instance = Instance
Mocks.Vector3 = Vector3
Mocks.CFrame = CFrame
Mocks.Color3 = Color3
Mocks.Enum = Enum

-- Global overrides for require
Mocks.setupGlobals = function()
	-- Create a mock game object with GetService
	local mockGame = {
		GetService = function(_, name)
			if name == "TweenService" then
				return TweenService
			end
			if name == "RunService" then
				return RunService
			end
			if name == "Players" then
				return Players
			end
			if name == "ReplicatedStorage" then
				return ReplicatedStorage
			end
			if name == "SoundService" then
				return SoundService
			end
			if name == "MarketplaceService" then
				return MarketplaceService
			end
			if name == "LocalizationService" then
				return LocalizationService
			end
			return createService(name)
		end,
	}

	-- Try to set globals (may fail in some environments)
	pcall(function()
		_G.game = mockGame
	end)
	pcall(function()
		_G.Instance = Instance
	end)
	pcall(function()
		_G.Vector3 = Vector3
	end)
	pcall(function()
		_G.CFrame = CFrame
	end)
	pcall(function()
		_G.Color3 = Color3
	end)
	pcall(function()
		_G.Enum = Enum
	end)
	pcall(function()
		_G.task = {
			wait = function(seconds) end,
			spawn = function(func)
				coroutine.wrap(func)()
			end,
			delay = function(seconds, func)
				coroutine.wrap(func)()
			end,
		}
	end)
	pcall(function()
		_G.math = math
	end)
	pcall(function()
		_G.string = string
	end)
	pcall(function()
		_G.table = table
	end)
	pcall(function()
		_G.coroutine = coroutine
	end)
	pcall(function()
		_G.os = {
			clock = function()
				return os.clock()
			end,
		}
	end)
	pcall(function()
		_G.typeof = function(x)
			if type(x) == "table" and x.ClassName then
				return x.ClassName
			end
			return type(x)
		end
	end)

	return mockGame
end

return Mocks
