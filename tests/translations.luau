--!strict
-- Every shipped translation module must only use catalog keys, keep the same {placeholders}
-- and cover the whole catalog. Run with `luau tests/translations.luau`.
local catalog = require("../src/ReplicatedStorage/Config/TranslationCatalog")

local LOCALES = { "de", "es", "fr", "ja", "ko", "pt", "ru", "zh" }
local modules: { [string]: { [string]: string } } = {
	de = require("../src/ReplicatedStorage/Config/Translations/de"),
	es = require("../src/ReplicatedStorage/Config/Translations/es"),
	fr = require("../src/ReplicatedStorage/Config/Translations/fr"),
	ja = require("../src/ReplicatedStorage/Config/Translations/ja"),
	ko = require("../src/ReplicatedStorage/Config/Translations/ko"),
	pt = require("../src/ReplicatedStorage/Config/Translations/pt"),
	ru = require("../src/ReplicatedStorage/Config/Translations/ru"),
	zh = require("../src/ReplicatedStorage/Config/Translations/zh"),
}

local failures = 0
local total = 0
local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local function placeholders(text: string): string
	local found: { string } = {}
	for name in string.gmatch(text, "{(%w+)}") do
		table.insert(found, name)
	end
	table.sort(found)
	return table.concat(found, ",")
end

for _, locale in LOCALES do
	local translations = modules[locale]
	for key, text in translations do
		check(`{locale}: {key} is a catalog key`, catalog[key] ~= nil)
		if catalog[key] then
			check(
				`{locale}: {key} keeps its placeholders`,
				placeholders(text) == placeholders(catalog[key])
			)
		end
		check(`{locale}: {key} is not empty`, #text > 0)
	end
	for key in catalog do
		check(`{locale}: {key} is translated`, translations[key] ~= nil)
	end
end

print(`translations: {total - failures}/{total} checks passed`)
if failures > 0 then
	error(`{failures} translation checks failed`)
end
