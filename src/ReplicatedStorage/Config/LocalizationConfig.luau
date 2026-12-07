--!strict
-- Localization configuration: supported languages, default, and table asset IDs.
-- Table asset IDs are set in Roblox Creator Dashboard > Localization > Tables.
-- Each language gets its own LocalizationTable asset.

export type SupportedLocale =
	"en"
	| "es"
	| "fr"
	| "de"
	| "pt"
	| "zh"
	| "ja"
	| "ko"
	| "it"
	| "hi"
	| "ru"
	| "pl"
	| "tr"
	| "nl"
	| "vi"
	| "th"
	| "id"
	| "zh-tw"
	| "ar"

export type LocalizationConfig = {
	-- The default locale when no player locale matches or tables fail to load.
	defaultLocale: SupportedLocale,
	-- All locales enabled in Creator Dashboard. Order = priority for fallback.
	supportedLocales: { SupportedLocale },
	-- Asset IDs for LocalizationTable instances (set after publishing tables in Creator Dashboard).
	-- Keys are locale codes, values are Roblox asset IDs (e.g., "rbxassetid://1234567890").
	tableAssetIds: { [SupportedLocale]: string },
	-- Whether to use Automatic mode (player's Roblox locale) by default.
	automaticByDefault: boolean,
}

-- Roblox automatic-translation locales, with English as the source language.
local SUPPORTED_LOCALES: { SupportedLocale } = {
	"en", -- English (source)
	"es", -- Spanish
	"fr", -- French
	"de", -- German
	"pt", -- Portuguese (Brazil)
	"zh", -- Chinese (Simplified)
	"ja", -- Japanese
	"ko", -- Korean
	"it", -- Italian
	"hi", -- Hindi
	"ru", -- Russian
	"pl", -- Polish
	"tr", -- Turkish
	"vi", -- Vietnamese
	"th", -- Thai
	"id", -- Indonesian
	"zh-tw", -- Chinese (Traditional)
	"ar", -- Arabic
}

local config: LocalizationConfig = {
	defaultLocale = "en",
	supportedLocales = SUPPORTED_LOCALES,
	tableAssetIds = {
		-- Fill these in after creating LocalizationTable assets in Creator Dashboard
		-- Format: rbxassetid://<AssetId>
		["en"] = "",
		["es"] = "",
		["fr"] = "",
		["de"] = "",
		["pt"] = "",
		["zh"] = "",
		["ja"] = "",
		["ko"] = "",
		["it"] = "",
		["hi"] = "",
		["ru"] = "",
		["pl"] = "",
		["tr"] = "",
		["vi"] = "",
		["th"] = "",
		["id"] = "",
		["zh-tw"] = "",
		["ar"] = "",
	},
	automaticByDefault = true,
}

return table.freeze(config)
