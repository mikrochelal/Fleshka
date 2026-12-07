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
	Click = "rbxassetid://88954888472237", -- NEEDS ASSET: UI click/button press
	Pickup = "rbxassetid://133728832256491", -- NEEDS ASSET: Item pickup
	Alert = "rbxassetid://131323311985064", -- NEEDS ASSET: General alert/warning
	RadioStatic = "rbxassetid://113890431381662", -- NEEDS ASSET: Radio static/noise
	Hum = "rbxassetid://122383848326541", -- NEEDS ASSET: Ambient hum
	Metal = "rbxassetid://79948163901186", -- NEEDS ASSET: Metal impact/scrape
	Door = "", -- NEEDS ASSET: Door open/close
	PowerUp = "rbxassetid://118850674658267", -- NEEDS ASSET: Power up/machinery
	Heartbeat = "rbxassetid://83355026329386", -- NEEDS ASSET: Heartbeat/thump

	-- THE_COPY specific
	CopyFootstepWalk = "rbxassetid://133776864202971", -- NEEDS ASSET: Walking footsteps
	CopyFootstepRun = "rbxassetid://126061790840382", -- NEEDS ASSET: Running footsteps
	CopyBreathing = "rbxassetid://101064782873067", -- NEEDS ASSET: Subtle breathing
	CopyDisappear = "rbxassetid://116508568057329", -- NEEDS ASSET: Disappearance sound

	-- THE_LISTENER specific
	ListenerIdle = "rbxassetid://1270303894854888", -- NEEDS ASSET: Listening ambient
	ListenerHeadTurn = "rbxassetid://96505788935739", -- NEEDS ASSET: Head/ear movement
	ListenerAlert = "rbxassetid://131647189502997", -- NEEDS ASSET: Sound detection alert
	ListenerFootstep = "rbxassetid://135734658202070", -- NEEDS ASSET: Movement sound
	ListenerDisappear = "rbxassetid://138911412405533", -- NEEDS ASSET: Disappearance sound

	-- THE_CRAWLER specific
	CrawlerCrawl = "rbxassetid://84554809988664", -- NEEDS ASSET: Crawling movement
	CrawlerFastCrawl = "rbxassetid://106280498726950", -- NEEDS ASSET: Fast crawling
	CrawlerScrape = "rbxassetid://139573822600946", -- NEEDS ASSET: Scraping against surfaces
	CrawlerAmbush = "rbxassetid://136120543033469", -- NEEDS ASSET: Ambush preparation
	CrawlerEmerge = "rbxassetid://104005509670229", -- NEEDS ASSET: Sudden emergence
	CrawlerDisappear = "rbxassetid://126537548567936", -- NEEDS ASSET: Disappearance sound

	-- THE_WARDEN specific
	WardenFootstepHeavy = "rbxassetid://84632108804613", -- NEEDS ASSET: Heavy footsteps
	WardenPatrol = "rbxassetid://100342407594367", -- NEEDS ASSET: Patrol movement
	WardenAlert = "rbxassetid://125395812988091", -- NEEDS ASSET: Territorial warning
	WardenArmorClank = "rbxassetid://97697091859262", -- NEEDS ASSET: Armor movement
	WardenDisappear = "rbxassetid://134868118948723", -- NEEDS ASSET: Disappearance sound

	-- Environment
	Ventilation = "rbxassetid://71110982779627", -- NEEDS ASSET: Ventilation ambience
	ElectricalHum = "rbxassetid://130936655214476", -- NEEDS ASSET: Electrical hum
	Machinery = "rbxassetid://131339897239847", -- NEEDS ASSET: Machinery startup
	RadioVoice = "rbxassetid://88907844622474", -- NEEDS ASSET: Radio transmission
	LightFlicker = "rbxassetid://128744619044414", -- NEEDS ASSET: Light flickering
	DistantMetal = "rbxassetid://132447222219039", -- NEEDS ASSET: Distant metal impact
	PowerOn = "rbxassetid://83187810467036", -- NEEDS ASSET: Power restoration
	PowerOff = "rbxassetid://77055840526150", -- NEEDS ASSET: Power failure
	BreakerEngage = "rbxassetid://137083442588466", -- NEEDS ASSET: Breaker engage
	BreakerTrip = "rbxassetid://102238102451332", -- NEEDS ASSET: Breaker trip
	DoorOpen = "rbxassetid://135641712646165", -- NEEDS ASSET: Door open
	DoorClose = "rbxassetid://103712209515654", -- NEEDS ASSET: Door close
	FlashlightClick = "rbxassetid://113750279389889", -- NEEDS ASSET: Flashlight toggle
	BatteryPickup = "rbxassetid://126387757514096", -- NEEDS ASSET: Battery pickup
	Interact = "rbxassetid://79422382819952", -- NEEDS ASSET: Generic interaction
	DocumentOpen = "rbxassetid://88395600940822", -- NEEDS ASSET: Document open
	CopyPresence = "rbxassetid://113314940115947", -- NEEDS ASSET: Copy presence
	CopyAlert = "rbxassetid://75932592509250", -- NEEDS ASSET: Copy alert
	Caught = "rbxassetid://114831182647084", -- NEEDS ASSET: Player caught
	FinalSignal = "rbxassetid://85107325365748", -- NEEDS ASSET: Ending signal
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
