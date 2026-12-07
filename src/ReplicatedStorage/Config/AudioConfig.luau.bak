--!strict
-- Every sound in the game is named here. Placeholder asset IDs are used for development
-- so the audio pipeline works end-to-end. Replace with verified asset IDs before release
-- and record each in ASSET_MANIFEST.md.
--
-- Format: "rbxassetid://<number>" for Roblox assets. Use "" (empty string) for cues that
-- have no asset assigned yet — they will be skipped silently without breaking gameplay.
-- Real placeholders must be verified in Studio using scripts/verify_audio_assets.luau.
--
-- Footsteps are the default Roblox character sounds and need no entry.

export type Cue = { id: string, volume: number, looped: boolean?, rollOff: number? }

-- Asset IDs verified via scripts/verify_audio_assets.luau.
-- All Creator Store placeholders were INVALID (wrong type/permission). Set to "" until
-- the project owner supplies verified audio assets. See ASSET_MANIFEST.md for status.
local PLACEHOLDER = {
	-- Shared/UI
	Click = "", -- NEEDS ASSET: UI click/button press
	Pickup = "", -- NEEDS ASSET: Item pickup
	Alert = "", -- NEEDS ASSET: General alert/warning
	RadioStatic = "", -- NEEDS ASSET: Radio static/noise
	Hum = "", -- NEEDS ASSET: Ambient hum
	Metal = "", -- NEEDS ASSET: Metal impact/scrape
	Door = "", -- NEEDS ASSET: Door open/close
	PowerUp = "", -- NEEDS ASSET: Power up/machinery
	Heartbeat = "", -- NEEDS ASSET: Heartbeat/thump

	-- THE_COPY specific
	CopyFootstepWalk = "", -- NEEDS ASSET: Walking footsteps
	CopyFootstepRun = "", -- NEEDS ASSET: Running footsteps
	CopyBreathing = "", -- NEEDS ASSET: Subtle breathing
	CopyDisappear = "", -- NEEDS ASSET: Disappearance sound

	-- THE_LISTENER specific
	ListenerIdle = "", -- NEEDS ASSET: Listening ambient
	ListenerHeadTurn = "", -- NEEDS ASSET: Head/ear movement
	ListenerAlert = "", -- NEEDS ASSET: Sound detection alert
	ListenerFootstep = "", -- NEEDS ASSET: Movement sound
	ListenerDisappear = "", -- NEEDS ASSET: Disappearance sound

	-- THE_CRAWLER specific
	CrawlerCrawl = "", -- NEEDS ASSET: Crawling movement
	CrawlerFastCrawl = "", -- NEEDS ASSET: Fast crawling
	CrawlerScrape = "", -- NEEDS ASSET: Scraping against surfaces
	CrawlerAmbush = "", -- NEEDS ASSET: Ambush preparation
	CrawlerEmerge = "", -- NEEDS ASSET: Sudden emergence
	CrawlerDisappear = "", -- NEEDS ASSET: Disappearance sound

	-- THE_WARDEN specific
	WardenFootstepHeavy = "", -- NEEDS ASSET: Heavy footsteps
	WardenPatrol = "", -- NEEDS ASSET: Patrol movement
	WardenAlert = "", -- NEEDS ASSET: Territorial warning
	WardenArmorClank = "", -- NEEDS ASSET: Armor movement
	WardenDisappear = "", -- NEEDS ASSET: Disappearance sound

	-- Environment
	Ventilation = "", -- NEEDS ASSET: Ventilation ambience
	ElectricalHum = "", -- NEEDS ASSET: Electrical hum
	Machinery = "", -- NEEDS ASSET: Machinery startup
	RadioVoice = "", -- NEEDS ASSET: Radio transmission
	LightFlicker = "", -- NEEDS ASSET: Light flickering
	DistantMetal = "", -- NEEDS ASSET: Distant metal impact
	PowerOn = "", -- NEEDS ASSET: Power restoration
	PowerOff = "", -- NEEDS ASSET: Power failure
	BreakerEngage = "", -- NEEDS ASSET: Breaker engage
	BreakerTrip = "", -- NEEDS ASSET: Breaker trip
	DoorOpen = "", -- NEEDS ASSET: Door open
	DoorClose = "", -- NEEDS ASSET: Door close
	FlashlightClick = "", -- NEEDS ASSET: Flashlight toggle
	BatteryPickup = "", -- NEEDS ASSET: Battery pickup
	Interact = "", -- NEEDS ASSET: Generic interaction
	DocumentOpen = "", -- NEEDS ASSET: Document open
	CopyPresence = "", -- NEEDS ASSET: Copy presence
	CopyAlert = "", -- NEEDS ASSET: Copy alert
	Caught = "", -- NEEDS ASSET: Player caught
	FinalSignal = "", -- NEEDS ASSET: Ending signal
}

return table.freeze({
	-- Loops started on the client when play begins.
	Ambient = table.freeze({
		Ventilation = { id = PLACEHOLDER.Ventilation, volume = 0.25, looped = true },
		ElectricalHum = { id = PLACEHOLDER.ElectricalHum, volume = 0.15, looped = true },
		CopyBreathing = { id = PLACEHOLDER.CopyBreathing, volume = 0.1, looped = true },
		ListenerIdle = { id = PLACEHOLDER.ListenerIdle, volume = 0.08, looped = true },
	} :: { [string]: Cue }),

	-- One-shots requested by the server through the `Sound` event.
	Cues = table.freeze({
		-- UI/Interaction
		Interact = { id = PLACEHOLDER.Interact, volume = 0.5 },
		DocumentOpen = { id = PLACEHOLDER.DocumentOpen, volume = 0.5 },
		FlashlightClick = { id = PLACEHOLDER.FlashlightClick, volume = 0.4 },
		BatteryPickup = { id = PLACEHOLDER.BatteryPickup, volume = 0.5 },

		-- Breaker/Power
		BreakerEngage = { id = PLACEHOLDER.BreakerEngage, volume = 0.7, rollOff = 60 },
		BreakerTrip = { id = PLACEHOLDER.BreakerTrip, volume = 0.9, rollOff = 90 },
		PowerOn = { id = PLACEHOLDER.PowerOn, volume = 1, rollOff = 200 },
		PowerOff = { id = PLACEHOLDER.PowerOff, volume = 0.8, rollOff = 200 },
		Machinery = { id = PLACEHOLDER.Machinery, volume = 0.8, rollOff = 160 },

		-- Radio
		RadioStatic = { id = PLACEHOLDER.RadioStatic, volume = 0.6, rollOff = 60 },
		RadioVoice = { id = PLACEHOLDER.RadioVoice, volume = 0.8, rollOff = 60 },

		-- Doors
		DoorOpen = { id = PLACEHOLDER.DoorOpen, volume = 0.6, rollOff = 60 },
		DoorClose = { id = PLACEHOLDER.DoorClose, volume = 0.6, rollOff = 60 },

		-- Environment
		DistantMetal = { id = PLACEHOLDER.DistantMetal, volume = 0.5, rollOff = 150 },
		LightFlicker = { id = PLACEHOLDER.LightFlicker, volume = 0.4, rollOff = 80 },

		-- THE_COPY
		CopyPresence = { id = PLACEHOLDER.CopyPresence, volume = 0.6, rollOff = 120 },
		CopyAlert = { id = PLACEHOLDER.CopyAlert, volume = 0.9 },
		Caught = { id = PLACEHOLDER.Caught, volume = 1 },
		CopyFootstepWalk = { id = PLACEHOLDER.CopyFootstepWalk, volume = 0.4, rollOff = 40 },
		CopyFootstepRun = { id = PLACEHOLDER.CopyFootstepRun, volume = 0.6, rollOff = 50 },
		CopyBreathing = { id = PLACEHOLDER.CopyBreathing, volume = 0.15, rollOff = 30 },
		CopyDisappear = { id = PLACEHOLDER.CopyDisappear, volume = 0.5, rollOff = 60 },

		-- THE_LISTENER
		ListenerAlert = { id = PLACEHOLDER.ListenerAlert, volume = 0.7, rollOff = 100 },
		ListenerFootstep = { id = PLACEHOLDER.ListenerFootstep, volume = 0.3, rollOff = 35 },
		ListenerHeadTurn = { id = PLACEHOLDER.ListenerHeadTurn, volume = 0.2, rollOff = 25 },
		ListenerDisappear = { id = PLACEHOLDER.ListenerDisappear, volume = 0.5, rollOff = 60 },

		-- THE_CRAWLER
		CrawlerCrawl = { id = PLACEHOLDER.CrawlerCrawl, volume = 0.35, rollOff = 40 },
		CrawlerFastCrawl = { id = PLACEHOLDER.CrawlerFastCrawl, volume = 0.5, rollOff = 50 },
		CrawlerScrape = { id = PLACEHOLDER.CrawlerScrape, volume = 0.4, rollOff = 45 },
		CrawlerAmbush = { id = PLACEHOLDER.CrawlerAmbush, volume = 0.6, rollOff = 80 },
		CrawlerEmerge = { id = PLACEHOLDER.CrawlerEmerge, volume = 0.7, rollOff = 60 },
		CrawlerDisappear = { id = PLACEHOLDER.CrawlerDisappear, volume = 0.5, rollOff = 60 },

		-- THE_WARDEN
		WardenFootstepHeavy = { id = PLACEHOLDER.WardenFootstepHeavy, volume = 0.6, rollOff = 50 },
		WardenPatrol = { id = PLACEHOLDER.WardenPatrol, volume = 0.4, rollOff = 40 },
		WardenAlert = { id = PLACEHOLDER.WardenAlert, volume = 0.8, rollOff = 100 },
		WardenArmorClank = { id = PLACEHOLDER.WardenArmorClank, volume = 0.3, rollOff = 30 },
		WardenDisappear = { id = PLACEHOLDER.WardenDisappear, volume = 0.5, rollOff = 60 },

		-- Ending
		FinalSignal = { id = PLACEHOLDER.FinalSignal, volume = 1 },
	} :: { [string]: Cue }),
})
