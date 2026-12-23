--!strict
-- Paste the entire file into the Studio Command Bar in Edit mode.
-- Read editor text without requiring the game. Probe each asset once, without playback.
-- Success describes this Studio session only. Confirm experience access separately.

local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsEdit(), "Stop the playtest before checking audio.")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Editor = game:GetService("ScriptEditorService")
local ContentProvider = game:GetService("ContentProvider")

local labels: { [string]: { string } } = {}
local ids: { string } = {}
local issues = 0

local function issue(message: string)
	issues += 1
	warn("[TLS:AudioAudit] " .. message)
end

local function collect(label: string, value: string?)
	if value == "" then
		print("[TLS:AudioAudit] Unassigned", label)
		return
	end
	local id = value and (value:match("^rbxassetid://(%d+)$") or value:match("^(%d+)$"))
	if not id or not id:find("[1-9]") then
		issue("Missing or invalid asset field " .. label)
		return
	end
	if not labels[id] then
		labels[id] = {}
		table.insert(ids, id)
	end
	table.insert(labels[id], label)
end

local function readSource(folder: string, name: string): string?
	local parent = ReplicatedStorage:FindFirstChild(folder)
	local module = if parent then parent:FindFirstChild(name) else nil
	if not module or not module:IsA("ModuleScript") then
		issue("Expected a direct ModuleScript at ReplicatedStorage." .. folder .. "." .. name)
		return nil
	end
	local source = Editor:GetEditorSource(module)
	return (source:gsub("%-%-[^\n]*", ""))
end

-- The snapshot uses flat literal tables. Reject format drift instead of silently missing fields.
local function scan(source: string, pattern: string, group: string)
	local block = source:match(pattern)
	if not block then
		issue("Missing literal table " .. group)
		return
	end
	local parsed = 0
	for key, value in block:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
		collect(group .. "." .. key, value)
		parsed += 1
	end
	local _, assignments = block:gsub("=", "")
	if parsed == 0 or parsed ~= assignments then
		issue("Unsupported fields in " .. group .. ". Review the source.")
	end
end

local config = readSource("Config", "AudioConfig")
if config then
	scan(config, "local%s+PLACEHOLDER%s*=%s*(%b{})", "AudioConfig")
end
local timeline = readSource("TheDescent", "Timeline")
if timeline then
	collect("Timeline.FilmId", timeline:match('Timeline%.FilmId%s*=%s*"([^"]*)"'))
	scan(timeline, "Timeline%.VoiceId%s*=%s*(%b{})", "Timeline.VoiceId")
	scan(timeline, "local%s+bank%s*=%s*(%b{})", "Timeline.bank")
end

table.sort(ids)
local loaded = 0
for _, id in ids do
	local sound = Instance.new("Sound")
	local result = "NoCallback"
	local ok, err = pcall(function()
		sound.SoundId = "rbxassetid://" .. id
		ContentProvider:PreloadAsync(
			{ sound },
			function(_asset: string, status: Enum.AssetFetchStatus)
				result = status.Name
			end
		)
	end)
	sound:Destroy()
	local details = id .. " " .. table.concat(labels[id], ", ")
	if ok and result == "Success" then
		loaded += 1
		print("[TLS:AudioAudit] Loaded", details)
	else
		warn("[TLS:AudioAudit] Check", details, if ok then result else tostring(err))
	end
end
print(
	"[TLS:AudioAudit] Loaded",
	loaded,
	"of",
	#ids,
	"Review",
	#ids - loaded,
	"Source issues",
	issues
)
print("[TLS:AudioAudit] Verify experience permissions and playback separately.")
