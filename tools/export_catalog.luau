--!strict
-- Prints TranslationCatalog as JSON (one object, sorted keys). Run from the repo root:
--   luau tools/export_catalog.luau > build/catalog.json
local catalog = require("../src/ReplicatedStorage/Config/TranslationCatalog")

local function escape(text: string): string
	text = string.gsub(text, "\\", "\\\\")
	text = string.gsub(text, '"', '\\"')
	text = string.gsub(text, "\n", "\\n")
	text = string.gsub(text, "\r", "\\r")
	text = string.gsub(text, "\t", "\\t")
	return text
end

local keys: { string } = {}
for key in catalog do
	table.insert(keys, key)
end
table.sort(keys)

local parts: { string } = {}
for _, key in keys do
	table.insert(parts, `"{escape(key)}": "{escape(catalog[key])}"`)
end
print("{" .. table.concat(parts, ",\n") .. "}")
