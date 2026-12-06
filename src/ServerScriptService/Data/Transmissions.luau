--!strict
-- Scripted radio transmissions: a list of timed steps played to every player.
--
--   text          subtitle shown for `hold` seconds (omit for silence)
--   hold          seconds this step lasts
--   flicker       flicker the lights of the room the radio is in
--   interference  distort every player's screen
--   cue           key of Config/AudioConfig.Cues to play at the radio

export type Step = {
	speaker: string?,
	text: string?,
	hold: number,
	flicker: boolean?,
	interference: boolean?,
	cue: string?,
}

local FIRST_CONTACT: { Step } = {
	{ speaker = "RADIO", text = "radio.static", hold = 2.5, cue = "RadioStatic" },
	{
		speaker = "RADIO",
		text = "radio.first_contact.1",
		hold = 4,
		cue = "RadioVoice",
	},
	{ hold = 2.5 },
	{ speaker = "RADIO", text = "radio.first_contact.2", hold = 3.5, cue = "RadioVoice" },
	{ hold = 3, flicker = true },
	{
		speaker = "RADIO",
		text = "radio.first_contact.3",
		hold = 4.5,
		interference = true,
		cue = "RadioVoice",
	},
	{ hold = 2, flicker = true },
}

-- Shown on the analysis console while it traces the signal.
local TRACE: { Step } = {
	{ speaker = "CONSOLE", text = "radio.trace.1", hold = 3, cue = "RadioStatic" },
	{ speaker = "CONSOLE", text = "radio.trace.2", hold = 3.5, flicker = true },
	{ speaker = "CONSOLE", text = "radio.trace.3", hold = 4 },
	{ hold = 2 },
	{
		speaker = "CONSOLE",
		text = "radio.trace.4",
		hold = 4,
		interference = true,
		flicker = true,
	},
	{ hold = 1.5 },
}

-- The ending. The elevator rises; the signal follows, rising into a distorted, voice-like
-- shriek, and stops dead before the last line.
local FINAL_WORDS: { Step } = {
	{ hold = 3 },
	{ speaker = "RADIO", text = "radio.static", hold = 2.5, cue = "RadioStatic" },
	{
		speaker = "RADIO",
		text = "radio.final.1",
		hold = 4,
		interference = true,
		cue = "FinalSignal",
	},
	{
		speaker = "RADIO",
		text = "radio.final.2",
		hold = 3.5,
		interference = true,
	},
	{ hold = 2.5 },
	{
		speaker = "UNKNOWN VOICE",
		text = "radio.final.3",
		hold = 5,
		cue = "RadioVoice",
	},
	{ hold = 2 },
}

return { FirstContact = FIRST_CONTACT, Trace = TRACE, FinalWords = FINAL_WORDS }
