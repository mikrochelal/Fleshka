--!strict
-- Audio Asset Verification Script
-- Run in Roblox Studio Command Bar to test each asset ID for validity.
-- Outputs results showing which IDs are valid/invalid and their asset types.

local AssetService = game:GetService("AssetService")
local MarketplaceService = game:GetService("MarketplaceService")

-- All audio cues from AudioConfig.luau with their former invalid placeholder IDs
local AUDIO_CUES = {
	-- Shared/UI
	{ name = "Click", id = "1842822688" },
	{ name = "Hum", id = "1841630173" },
	{ name = "Static", id = "1841630343" },
	{ name = "Metal", id = "1841630089" },
	{ name = "PowerUp", id = "1841630456" },
	{ name = "Door", id = "1841630592" },
	{ name = "Heartbeat", id = "1841630789" },
	{ name = "Alert", id = "1841630921" },
	{ name = "Pickup", id = "1842822856" },

	-- THE_COPY specific
	{ name = "CopyFootstepWalk", id = "" },
	{ name = "CopyFootstepRun", id = "" },
	{ name = "CopyBreathing", id = "" },
	{ name = "CopyDisappear", id = "" },

	-- THE_LISTENER specific
	{ name = "ListenerIdle", id = "" },
	{ name = "ListenerHeadTurn", id = "" },
	{ name = "ListenerAlert", id = "" },
	{ name = "ListenerFootstep", id = "" },
	{ name = "ListenerDisappear", id = "" },

	-- THE_CRAWLER specific
	{ name = "CrawlerCrawl", id = "" },
	{ name = "CrawlerFastCrawl", id = "" },
	{ name = "CrawlerScrape", id = "" },
	{ name = "CrawlerAmbush", id = "" },
	{ name = "CrawlerEmerge", id = "" },
	{ name = "CrawlerDisappear", id = "" },

	-- THE_WARDEN specific
	{ name = "WardenFootstepHeavy", id = "" },
	{ name = "WardenPatrol", id = "" },
	{ name = "WardenAlert", id = "" },
	{ name = "WardenArmorClank", id = "" },
	{ name = "WardenDisappear", id = "" },

	-- Environment
	{ name = "Ventilation", id = "" },
	{ name = "ElectricalHum", id = "" },
	{ name = "Machinery", id = "" },
	{ name = "RadioVoice", id = "" },
	{ name = "LightFlicker", id = "" },
	{ name = "DistantMetal", id = "" },
	{ name = "PowerOn", id = "" },
	{ name = "PowerOff", id = "" },
	{ name = "BreakerEngage", id = "" },
	{ name = "BreakerTrip", id = "" },
	{ name = "DoorOpen", id = "" },
	{ name = "DoorClose", id = "" },
	{ name = "FlashlightClick", id = "" },
	{ name = "BatteryPickup", id = "" },
	{ name = "Interact", id = "" },
	{ name = "DocumentOpen", id = "" },
	{ name = "CopyPresence", id = "" },
	{ name = "CopyAlert", id = "" },
	{ name = "Caught", id = "" },
	{ name = "FinalSignal", id = "" },
}

local function getAssetInfo(assetId: number): (string?, string?)
	local success, result = pcall(function()
		return MarketplaceService:GetProductInfo(assetId, Enum.InfoType.Asset)
	end)
	if success and result then
		return result.Name,
			result.AssetTypeId and Enum.AssetType(result.AssetTypeId).Name or "Unknown"
	end
	return nil, "Error: " .. tostring(result)
end

local function testSoundPlayback(assetId: number): (boolean, string?)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. assetId
	sound.Volume = 0
	sound.Parent = game:GetService("SoundService")

	local success, err = pcall(function()
		sound:Play()
		task.wait(0.5)
		sound:Stop()
	end)
	sound:Destroy()

	if success then
		return true, nil
	else
		return false, tostring(err)
	end
end

print("=== AUDIO ASSET VERIFICATION ===")
print("Testing " .. #AUDIO_CUES .. " audio cues...\n")

local results = {}

for _, item in AUDIO_CUES do
	local assetId = tonumber(item.id)
	if not assetId or assetId == 0 then
		table.insert(results, {
			name = item.name,
			id = item.id,
			valid = false,
			reason = "No ID provided (empty string in AudioConfig)",
		})
		print(`⚠️ {item.name}: No asset ID configured (empty string)`)
	else
		local assetName, assetType = getAssetInfo(assetId)
		if assetName then
			local playable, playErr = testSoundPlayback(assetId)
			if playable then
				table.insert(results, {
					name = item.name,
					id = item.id,
					valid = true,
					assetName = assetName,
					assetType = assetType,
				})
				print(`✅ {item.name} ({item.id}): VALID - {assetName} [{assetType}]`)
			else
				table.insert(results, {
					name = item.name,
					id = item.id,
					valid = false,
					assetName = assetName,
					assetType = assetType,
					reason = playErr,
				})
				print(
					`❌ {item.name} ({item.id}): {assetName} [{assetType}] - CANNOT PLAY: {playErr}`
				)
			end
		else
			table.insert(
				results,
				{ name = item.name, id = item.id, valid = false, reason = assetType }
			)
			print(`❌ {item.name} ({item.id}): {assetType}`)
		end
	end
	task.wait(0.15) -- Rate limit
end

print("\n=== SUMMARY ===")
local validCount = 0
local needsAssetCount = 0
for _, r in results do
	if r.valid then
		validCount += 1
	else
		needsAssetCount += 1
	end
end
print(`Valid: {validCount}/{#results}`)
print(`Needs Asset: {needsAssetCount}/{#results}`)

print("\n=== RECOMMENDED AUDIO CONFIG ENTRIES ===")
for _, r in results do
	if r.valid then
		print(`{r.name} = "rbxassetid://{r.id}", -- {r.assetName} [{r.assetType}]`)
	else
		local formerId = r.id ~= "" and r.id or "none"
		print(`{r.name} = "", -- NEEDS ASSET (was {formerId}: {r.reason or "invalid"})`)
	end
end

-- Categorized output for easy copy-paste into AudioConfig
print("\n=== CATEGORIZED FOR AUDIOCONFIG ===")
local categories = {
	Ambient = { "Ventilation", "ElectricalHum", "CopyBreathing", "ListenerIdle" },
	Shared = {
		"Click",
		"Hum",
		"Static",
		"Metal",
		"PowerUp",
		"Door",
		"Heartbeat",
		"Alert",
		"Pickup",
	},
	Copy = {
		"CopyPresence",
		"CopyAlert",
		"Caught",
		"CopyFootstepWalk",
		"CopyFootstepRun",
		"CopyBreathing",
		"CopyDisappear",
	},
	Listener = {
		"ListenerAlert",
		"ListenerFootstep",
		"ListenerHeadTurn",
		"ListenerDisappear",
		"ListenerIdle",
	},
	Crawler = {
		"CrawlerCrawl",
		"CrawlerFastCrawl",
		"CrawlerScrape",
		"CrawlerAmbush",
		"CrawlerEmerge",
		"CrawlerDisappear",
	},
	Warden = {
		"WardenFootstepHeavy",
		"WardenPatrol",
		"WardenAlert",
		"WardenArmorClank",
		"WardenDisappear",
	},
	Environment = {
		"Ventilation",
		"ElectricalHum",
		"Machinery",
		"RadioVoice",
		"LightFlicker",
		"DistantMetal",
		"PowerOn",
		"PowerOff",
		"BreakerEngage",
		"BreakerTrip",
		"DoorOpen",
		"DoorClose",
		"FlashlightClick",
		"BatteryPickup",
		"Interact",
		"DocumentOpen",
	},
	Ending = { "FinalSignal" },
}

for category, cues in categories do
	print(`\n-- {category}`)
	for _, cueName in cues do
		local result = nil
		for _, r in results do
			if r.name == cueName then
				result = r
				break
			end
		end
		if result and result.valid then
			print(
				`{cueName} = "rbxassetid://{result.id}", -- {result.assetName} [{result.assetType}]`
			)
		else
			local formerId = result and result.id ~= "" and result.id or "none"
			print(`{cueName} = "", -- NEEDS ASSET (was {formerId})`)
		end
	end
end

return results
