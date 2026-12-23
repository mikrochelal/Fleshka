--!strict
local Bridge = require("../src/ReplicatedStorage/Shared/FilmBridge")
local Words = require("../src/ReplicatedStorage/Config/FilmWords")
local config = {
	Transfer = 84.49,
	Handoff = 87,
	Timeout = 90,
	Receiver = { from = "studio" },
	FirstFocus = { focus = 2.22 },
	Grade = { Interior = { Brightness = 0.88 } },
	LastLines = { { t0 = 81.35, t1 = 83.85 }, { t0 = 84.94, t1 = 86.93 } },
}
local tl: any = {
	T = { ExitHold = 81.2, Handoff = 84.8 },
	Shots = { { id = "T1" }, { id = "H2", t1 = 84.8 } },
	Lighting = {},
	Captions = { {}, {}, {}, {}, {} },
	SoundCaptionList = { {}, {}, {} },
	Text = {},
	Objectives = { ReachRadioRoom = {} },
}
Bridge.prepare(tl, config, Words)
assert(tl.Shots[1].from == "studio")
local first = tl.Captions[6]
Bridge.prepare(tl, config, Words)
assert(#tl.Captions == 7 and tl.Captions[6] == first)
assert(
	tl.Shots[2].t1 == tl.T.Handoff
		and tl.T.Transfer > tl.T.ExitHold
		and tl.T.Transfer < tl.T.Handoff
)
assert(tl.T.HandoffTimeout > tl.T.Handoff and tl.T.Handoff <= 87.8)
assert(tl.Lighting.Interior.Brightness == 0.88 and tl.Lighting.Interior ~= config.Grade.Interior)
for _, lang in { "ru", "en", "es", "pt", "fr", "de" } do
	tl.choose(string.upper(lang) .. "-Test")
	assert(tl.Language == lang and tl.word("Tape") == Words[lang].Tape)
	for _, line in tl.Captions do
		assert(line[lang] and line[lang] ~= "")
	end
	assert(tl.Objectives.ReachRadioRoom[lang][2])
end
tl.choose("unknown")
assert(
	tl.Language == "en"
		and tl.resolve("TX", 1) == 3
		and tl.resolve("CUT", 3) == 4
		and tl.resolve("CUT", 1) == 2
)
print("Film bridge: six languages, captions, endings and repeat preparation passed")
