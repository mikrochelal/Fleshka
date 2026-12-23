--!strict
-- Every sound in the game is named here. The owner supplied the current IDs from uploaded
-- audio assets; they remain provisional until Studio permission and playback checks pass.
-- Record each ID in ASSET_MANIFEST.md. Never restore rejected placeholder IDs.
--
-- Format: "rbxassetid://<number>" for Roblox assets. Use "" (empty string) for cues that
-- have no asset assigned yet — they will be skipped silently without breaking gameplay.
-- Real placeholders must be verified in Studio using scripts/verify_audio_assets.luau.
--
-- Footsteps are the default Roblox character sounds and need no entry.

export type Cue = { id: string, volume: number, looped: boolean?, rollOff: number? }

-- IDs supplied from the owner's uploaded audio pack. The earlier Creator Store placeholder
-- set failed verification; these newer IDs still need a fresh Studio verification pass.
local PLACEHOLDER = {
	-- Shared/UI
	Click = "rbxassetid://88954888472237", -- Owner-uploaded ID; unverified.
	Pickup = "rbxassetid://133728832256491", -- Owner-uploaded ID; unverified.
	Alert = "rbxassetid://131323311985064", -- Owner-uploaded ID; unverified.
	RadioStatic = "rbxassetid://113890431381662", -- Owner-uploaded ID; unverified.
	Hum = "rbxassetid://122383848326541", -- Owner-uploaded ID; unverified.
	Metal = "rbxassetid://79948163901186", -- Owner-uploaded ID; unverified.
	Door = "", -- NEEDS ASSET: Door open/close
	PowerUp = "rbxassetid://118850674658267", -- Owner-uploaded ID; unverified.
	Heartbeat = "rbxassetid://83355026329386", -- Owner-uploaded ID; unverified.

	-- THE_COPY specific
	CopyFootstepWalk = "rbxassetid://133776864202971", -- Owner-uploaded ID; unverified.
	CopyFootstepRun = "rbxassetid://126061790840382", -- Owner-uploaded ID; unverified.
	CopyBreathing = "rbxassetid://101064782873067", -- Owner-uploaded ID; unverified.
	CopyDisappear = "rbxassetid://116508568057329", -- Owner-uploaded ID; unverified.

	-- THE_LISTENER specific
	ListenerIdle = "", -- TODO_ASSET_AUDIO_LISTENER_IDLE. Studio could not load the ID recorded in the manifest.
	ListenerHeadTurn = "rbxassetid://96505788935739", -- Owner-uploaded ID; unverified.
	ListenerAlert = "rbxassetid://131647189502997", -- Owner-uploaded ID; unverified.
	ListenerFootstep = "rbxassetid://135734658202070", -- Owner-uploaded ID; unverified.
	ListenerDisappear = "rbxassetid://138911412405533", -- Owner-uploaded ID; unverified.

	-- THE_CRAWLER specific
	CrawlerCrawl = "rbxassetid://84554809988664", -- Owner-uploaded ID; unverified.
	CrawlerFastCrawl = "rbxassetid://106280498726950", -- Owner-uploaded ID; unverified.
	CrawlerScrape = "rbxassetid://139573822600946", -- Owner-uploaded ID; unverified.
	CrawlerAmbush = "rbxassetid://136120543033469", -- Owner-uploaded ID; unverified.
	CrawlerEmerge = "rbxassetid://104005509670229", -- Owner-uploaded ID; unverified.
	CrawlerDisappear = "rbxassetid://126537548567936", -- Owner-uploaded ID; unverified.

	-- THE_WARDEN specific
	WardenFootstepHeavy = "rbxassetid://84632108804613", -- Owner-uploaded ID; unverified.
	WardenPatrol = "rbxassetid://100342407594367", -- Owner-uploaded ID; unverified.
	WardenAlert = "rbxassetid://125395812988091", -- Owner-uploaded ID; unverified.
	WardenArmorClank = "rbxassetid://97697091859262", -- Owner-uploaded ID; unverified.
	WardenDisappear = "rbxassetid://134868118948723", -- Owner-uploaded ID; unverified.

	-- Environment
	Ventilation = "rbxassetid://71110982779627", -- Owner-uploaded ID; unverified.
	ElectricalHum = "rbxassetid://130936655214476", -- Owner-uploaded ID; unverified.
	Machinery = "rbxassetid://131339897239847", -- Owner-uploaded ID; unverified.
	RadioVoice = "rbxassetid://88907844622474", -- Owner-uploaded ID; unverified.
	LightFlicker = "rbxassetid://128744619044414", -- Owner-uploaded ID; unverified.
	DistantMetal = "rbxassetid://132447222219039", -- Owner-uploaded ID; unverified.
	PowerOn = "rbxassetid://83187810467036", -- Owner-uploaded ID; unverified.
	PowerOff = "rbxassetid://77055840526150", -- Owner-uploaded ID; unverified.
	BreakerEngage = "rbxassetid://137083442588466", -- Owner-uploaded ID; unverified.
	BreakerTrip = "rbxassetid://102238102451332", -- Owner-uploaded ID; unverified.
	DoorOpen = "rbxassetid://135641712646165", -- Owner-uploaded ID; unverified.
	DoorClose = "rbxassetid://103712209515654", -- Owner-uploaded ID; unverified.
	FlashlightClick = "rbxassetid://113750279389889", -- Owner-uploaded ID; unverified.
	BatteryPickup = "rbxassetid://126387757514096", -- Owner-uploaded ID; unverified.
	Interact = "rbxassetid://79422382819952", -- Owner-uploaded ID; unverified.
	DocumentOpen = "rbxassetid://88395600940822", -- Owner-uploaded ID; unverified.
	CopyPresence = "rbxassetid://113314940115947", -- Owner-uploaded ID; unverified.
	CopyAlert = "rbxassetid://75932592509250", -- Owner-uploaded ID; unverified.
	Caught = "rbxassetid://114831182647084", -- Owner-uploaded ID; unverified.
	FinalSignal = "rbxassetid://85107325365748", -- Owner-uploaded ID; unverified.
}

return table.freeze({
	-- Original Station09 release mix and recordings.
	Opening = {
		FilmId = "86864953041818",
		FilmGain = 0.65,
		VoiceId = {
			ru = "126699435605724",
			en = "133504113060613",
			es = "117247204582762",
			pt = "114558005690780",
			de = "99438527920512",
			fr = "137084294933477",
		},
		VoiceGain = 0.84,
		Drift = 0.35,
	},
	-- Loops started on the client when play begins.
	Ambient = table.freeze({
		Ventilation = { id = PLACEHOLDER.Ventilation, volume = 0.25, looped = true },
		ElectricalHum = { id = PLACEHOLDER.ElectricalHum, volume = 0.15, looped = true },
		CopyBreathing = { id = PLACEHOLDER.CopyBreathing, volume = 0.1, looped = true },
		ListenerIdle = { id = PLACEHOLDER.ListenerIdle, volume = 0.08, looped = true },
	} :: { [string]: Cue }),

	-- One-shots requested by the server through the `Sound` event.
	Cues = table.freeze({
		Alert = { id = PLACEHOLDER.Alert, volume = 0.39 },
		Metal = { id = PLACEHOLDER.Metal, volume = 0.42 },
		Hum = { id = PLACEHOLDER.Hum, volume = 0.14 },
		Pickup = { id = PLACEHOLDER.Pickup, volume = 0.28 },
		TODO_ASSET_AUDIO_LOBBY = { id = "", volume = 0.15, looped = true },
		TODO_ASSET_AUDIO_WIND = { id = "", volume = 0.26, looped = true },
		TODO_ASSET_AUDIO_MONSTER_VENT = { id = "", volume = 0.45 },
		TODO_ASSET_AUDIO_MONSTER_RAGE = { id = "", volume = 0.54 },
		TODO_ASSET_VOICE_FINAL_SIGNAL = { id = "", volume = 0.75 },
		TODO_ASSET_VOICE_ECHO = { id = "", volume = 0.62 },
		TODO_ASSET_VOICE_UNKNOWN = { id = "", volume = 0.52 },
		TODO_ASSET_VOICE_COPY = { id = "", volume = 0.59 },
		-- UI/Interaction
		Interact = { id = PLACEHOLDER.Interact, volume = 0.5 },
		DocumentOpen = { id = PLACEHOLDER.DocumentOpen, volume = 0.5 },
		FlashlightDraw = { id = PLACEHOLDER.Pickup, volume = 0.28 },
		FlashlightStow = { id = PLACEHOLDER.Interact, volume = 0.2 },
		FlashlightClick = { id = PLACEHOLDER.FlashlightClick, volume = 0.22 },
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
