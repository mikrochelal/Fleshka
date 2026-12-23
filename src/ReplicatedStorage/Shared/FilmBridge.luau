--!strict
-- The Studio package and its Presentation module share the same timeline
-- instance. Extend it for this play session only, before either starts playback.
local Bridge = {}
function Bridge.prepare(tl: any, config: any, words: { [string]: { [string]: string } })
	if tl.word and tl.choose and tl.resolve and tl.T.Transfer then
		return
	end
	tl.T.Transfer, tl.T.Handoff, tl.T.HandoffTimeout =
		config.Transfer, config.Handoff, config.Timeout
	for _, shot in tl.Shots do
		if shot.id == "T1" then
			shot.dof = config.FirstFocus
			for k, value in config.Receiver do
				shot[k] = value
			end
		end
		if shot.id == "H2" then
			shot.t1 = config.Handoff
		end
	end
	for k, preset in config.Grade do
		tl.Lighting[k] = table.clone(preset)
	end
	for i, line in config.LastLines do
		tl.Captions[5 + i] = table.clone(line)
	end
	tl.Subtitles = words
	for k, pack in words do
		tl.Text[k] = {
			Header = pack.Header .. "   14.11.98 · 03:12",
			Title = "THE LAST SIGNAL",
			Card = pack.Card,
			Held = pack.Held,
			ObjectiveHeader = pack.ObjectiveHeader,
		}
		tl.Objectives.ReachRadioRoom[k] = { pack.First, pack.Hint }
		for i, line in tl.Captions do
			line[k] = pack[tostring(i)]
		end
		for i, line in tl.SoundCaptionList do
			line[k] = "[" .. pack["s" .. i] .. "]"
		end
	end
	tl.choose = function(id: string)
		local locale = string.lower(string.sub(id, 1, 2))
		tl.Language = if words[locale] then locale else "en"
	end
	tl.word = function(id: string): string
		local current = words[tl.Language] or words.en
		return current[id] or words.en[id] or id
	end
	tl.resolve = function(choice: string, count: number): number
		if choice == "TX" then
			return 3
		end
		if choice == "CUT" then
			return if count >= 3 then 4 else 2
		end
		return 1
	end
end
return Bridge
