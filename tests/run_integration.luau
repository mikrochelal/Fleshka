--!strict
-- Test runner that sets up mocks before running integration tests
-- Usage: luau tests/run_integration.luau

local Mocks = require("./mocks")
local mockGame = Mocks.setupGlobals()

-- Set up the game global properly
game = mockGame
Instance = Mocks.Instance
Vector3 = Mocks.Vector3
CFrame = Mocks.CFrame
Color3 = Mocks.Color3
Enum = Mocks.Enum
task = {
	wait = function(seconds) end,
	spawn = function(func)
		coroutine.wrap(func)()
	end,
	delay = function(seconds, func)
		coroutine.wrap(func)()
	end,
}
math = math
string = string
table = table
coroutine = coroutine
os = {
	clock = function()
		return os.clock()
	end,
}
typeof = function(x)
	if type(x) == "table" and x.ClassName then
		return x.ClassName
	end
	return type(x)
end

-- Now run the actual tests
require("./animation")
require("./audio")
require("./integration")

print("\n=== ALL INTEGRATION TESTS PASSED ===")
