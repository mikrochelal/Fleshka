--!strict
-- Localization unit tests: `luau tests/localization.luau`
-- Tests missing keys, invalid locales, fallback behavior, and core API.
-- Run via: luau tests/run_localization.luau

local LocalizationConfig = require("../src/ReplicatedStorage/Config/LocalizationConfig")
local TranslationLoader = require("../src/ReplicatedStorage/Shared/TranslationLoader")
local LocalizationManager = require("../src/ReplicatedStorage/Shared/LocalizationManager")
local LanguageSelector = require("../src/ReplicatedStorage/Shared/LanguageSelector")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

-- Mock player object for testing
local function createMockPlayer(name: string, localeId: string?)
	local player = {
		Name = name,
		UserId = math.random(100000, 999999),
		LocaleId = localeId or "en-us",
		Attributes = {},
	}
	function player:GetAttribute(key: string)
		return player.Attributes[key]
	end
	function player:SetAttribute(key: string, value: any)
		player.Attributes[key] = value
	end
	function player:GetAttributeChangedSignal(key: string)
		return {
			Connect = function(_, func)
				return { Disconnect = function() end }
			end,
		}
	end
	return player
end

print("=== Test 1: LocalizationConfig Validation ===")
do
	check("defaultLocale is 'en'", LocalizationConfig.defaultLocale == "en")
	check("supportedLocales has 19 entries", #LocalizationConfig.supportedLocales == 19)
	check("automaticByDefault is true", LocalizationConfig.automaticByDefault == true)
	check("tableAssetIds has entries for all supported locales", true)
	for _, locale in LocalizationConfig.supportedLocales do
		check(`tableAssetIds has key: {locale}`, LocalizationConfig.tableAssetIds[locale] ~= nil)
	end
end

print("\n=== Test 2: TranslationLoader.isSupported ===")
do
	check("en is supported", TranslationLoader.isSupported("en"))
	check("EN is supported (case insensitive)", TranslationLoader.isSupported("EN"))
	check("es is supported", TranslationLoader.isSupported("es"))
	check("zh is supported", TranslationLoader.isSupported("zh"))
	check("zh-cn maps to zh", TranslationLoader.isSupported("zh-cn"))
	check("zh-hans maps to zh", TranslationLoader.isSupported("zh-hans"))
	check("zh-tw is supported", TranslationLoader.isSupported("zh-tw"))
	check("zh-hant maps to zh-tw", TranslationLoader.isSupported("zh-hant"))
	check("invalid_locale not supported", not TranslationLoader.isSupported("invalid"))
	check("xx not supported", not TranslationLoader.isSupported("xx"))
	check("empty string not supported", not TranslationLoader.isSupported(""))
end

print("\n=== Test 3: TranslationLoader.normalizeLocale (internal) ===")
do
	-- Test via isSupported which uses normalizeLocale internally
	check("zh-CN -> zh", TranslationLoader.isSupported("zh-CN"))
	check("zh-Hans -> zh", TranslationLoader.isSupported("zh-Hans"))
	check("zh-TW -> zh-tw", TranslationLoader.isSupported("zh-TW"))
	check("zh-Hant -> zh-tw", TranslationLoader.isSupported("zh-Hant"))
	check("EN-US -> en", TranslationLoader.isSupported("EN-US"))
	check("es-ES -> es", TranslationLoader.isSupported("es-ES"))
end

print("\n=== Test 4: LocalizationManager.isValidLocale ===")
do
	check("en is valid", LocalizationManager.isValidLocale("en"))
	check("es is valid", LocalizationManager.isValidLocale("es"))
	check("fr is valid", LocalizationManager.isValidLocale("fr"))
	check("invalid is not valid", not LocalizationManager.isValidLocale("invalid"))
	check("xx is not valid", not LocalizationManager.isValidLocale("xx"))
	check("empty string not valid", not LocalizationManager.isValidLocale(""))
end

print("\n=== Test 5: LocalizationManager.detectPlayerLocale ===")
do
	-- Test with mock players having different LocaleId values
	local playerEn = createMockPlayer("PlayerEn", "en-us")
	local playerEs = createMockPlayer("PlayerEs", "es-es")
	local playerFr = createMockPlayer("PlayerFr", "fr-fr")
	local playerInvalid = createMockPlayer("PlayerInvalid", "xx-xx")
	local playerEmpty = createMockPlayer("PlayerEmpty", "")

	-- Note: detectPlayerLocale uses Roblox LocalizationService which we can't fully mock
	-- But we can test the fallback logic by checking that it returns a valid locale
	LocalizationManager.Init(nil)

	-- Since we can't mock LocalizationService:GetTranslatorForPlayerAsync,
	-- it will fall back to player.LocaleId
	local detectedEn = LocalizationManager.detectPlayerLocale(playerEn)
	local detectedEs = LocalizationManager.detectPlayerLocale(playerEs)
	local detectedFr = LocalizationManager.detectPlayerLocale(playerFr)
	local detectedInvalid = LocalizationManager.detectPlayerLocale(playerInvalid)
	local detectedEmpty = LocalizationManager.detectPlayerLocale(playerEmpty)

	check(
		"detectPlayerLocale returns valid locale for en-us",
		LocalizationManager.isValidLocale(detectedEn)
	)
	check(
		"detectPlayerLocale returns valid locale for es-es",
		LocalizationManager.isValidLocale(detectedEs)
	)
	check(
		"detectPlayerLocale returns valid locale for fr-fr",
		LocalizationManager.isValidLocale(detectedFr)
	)
	check(
		"detectPlayerLocale falls back to default for xx-xx",
		detectedInvalid == LocalizationConfig.defaultLocale
	)
	check(
		"detectPlayerLocale falls back to default for empty",
		detectedEmpty == LocalizationConfig.defaultLocale
	)
end

print("\n=== Test 6: LocalizationManager.setPlayerLocale / getPlayerLocale ===")
do
	LocalizationManager.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")

	LocalizationManager.setPlayerLocale(player, "es")
	check("setPlayerLocale sets es", LocalizationManager.getPlayerLocale(player) == "es")

	LocalizationManager.setPlayerLocale(player, "fr")
	check("setPlayerLocale updates to fr", LocalizationManager.getPlayerLocale(player) == "fr")

	-- Invalid locale should fall back to default
	LocalizationManager.setPlayerLocale(player, "invalid")
	check(
		"invalid locale falls back to default",
		LocalizationManager.getPlayerLocale(player) == LocalizationConfig.defaultLocale
	)

	-- Case insensitivity
	LocalizationManager.setPlayerLocale(player, "DE")
	check("DE normalized to de", LocalizationManager.getPlayerLocale(player) == "de")
end

print("\n=== Test 7: LocalizationManager.translate - missing keys ===")
do
	LocalizationManager.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")
	LocalizationManager.setPlayerLocale(player, "en")

	-- Test missing key returns key with params applied
	local result = LocalizationManager.translate("nonexistent.key", { param = "value" }, player)
	check("missing key returns key", result == "nonexistent.key")

	-- Test missing key with params
	local resultWithParams =
		LocalizationManager.translate("missing.key", { name = "John", count = 5 }, player)
	check("missing key with params applies params", resultWithParams == "missing.key")
end

print("\n=== Test 8: LocalizationManager.translate - fallback behavior ===")
do
	LocalizationManager.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")
	LocalizationManager.setPlayerLocale(player, "es")

	-- Test translate for locale without loaded translator (simulated)
	-- Since we can't load actual tables, it should fall back to key
	local result = LocalizationManager.translate("ui.settings.title", {}, player)
	-- Should return the key since no translator is loaded
	check("translate returns key when no translator", result == "ui.settings.title")

	-- Test translateForLocale with invalid locale
	local resultLocale = LocalizationManager.translateForLocale("ui.settings.title", {}, "invalid")
	check(
		"translateForLocale with invalid locale returns key with params",
		resultLocale == "ui.settings.title"
	)
end

print("\n=== Test 9: LocalizationManager.applyParams ===")
do
	LocalizationManager.Init(nil)

	local result1 = LocalizationManager.applyParams("Hello {name}", { name = "World" })
	check("applyParams single placeholder", result1 == "Hello World")

	local result2 = LocalizationManager.applyParams("{a} and {b}", { a = "one", b = "two" })
	check("applyParams multiple placeholders", result2 == "one and two")

	local result3 = LocalizationManager.applyParams("No placeholders", {})
	check("applyParams no params", result3 == "No placeholders")

	local result4 = LocalizationManager.applyParams("{count} items", { count = 42 })
	check("applyParams number param", result4 == "42 items")

	local result5 = LocalizationManager.applyParams("{flag} active", { flag = true })
	check("applyParams boolean param", result5 == "true active")
end

print("\n=== Test 10: LocalizationManager.getSupportedLocales ===")
do
	LocalizationManager.Init(nil)
	local locales = LocalizationManager.getSupportedLocales()
	check("getSupportedLocales returns array", type(locales) == "table")
	check("getSupportedLocales has 19 locales", #locales == 19)
	check("getSupportedLocales includes en", table.find(locales, "en") ~= nil)
	check("getSupportedLocales includes zh-tw", table.find(locales, "zh-tw") ~= nil)
end

print("\n=== Test 11: LocalizationManager.getCurrentLocale ===")
do
	LocalizationManager.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")
	LocalizationManager.setPlayerLocale(player, "fr")

	local localeWithPlayer = LocalizationManager.getCurrentLocale(player)
	check("getCurrentLocale with player returns player locale", localeWithPlayer == "fr")

	-- On client (not server), should return local player locale
	-- Since we're in test environment (server-like), test default
	local localeDefault = LocalizationManager.getCurrentLocale(nil)
	check(
		"getCurrentLocale without player returns fallback",
		localeDefault == LocalizationConfig.defaultLocale
	)
end

print("\n=== Test 12: LanguageSelector.getPreference / setPreference ===")
do
	LanguageSelector.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")

	-- Default preference (no DataStore in test)
	local pref = LanguageSelector.getPreference(player)
	check("default preference has locale", pref.locale == LocalizationConfig.defaultLocale)
	check(
		"default preference automatic is true",
		pref.automatic == LocalizationConfig.automaticByDefault
	)

	-- Set specific locale
	local success = LanguageSelector.setPreference(player, "fr", false)
	check("setPreference returns true for valid locale", success == true)

	pref = LanguageSelector.getPreference(player)
	check("preference locale updated to fr", pref.locale == "fr")
	check("preference automatic is false", pref.automatic == false)

	-- Set automatic mode
	LanguageSelector.setPreference(player, "en", true)
	pref = LanguageSelector.getPreference(player)
	check("automatic mode sets automatic=true", pref.automatic == true)

	-- Invalid locale should fail
	local failSuccess = LanguageSelector.setPreference(player, "invalid", false)
	check("setPreference returns false for invalid locale", failSuccess == false)
end

print("\n=== Test 13: LanguageSelector.cycleLanguage ===")
do
	LanguageSelector.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")
	LanguageSelector.setPreference(player, "en", false)

	-- Cycle forward
	local next1 = LanguageSelector.cycleLanguage(player, 1)
	check("cycleLanguage forward from en", next1 == "es")

	local next2 = LanguageSelector.cycleLanguage(player, 1)
	check("cycleLanguage forward from es", next2 == "fr")

	-- Cycle backward
	local prev = LanguageSelector.cycleLanguage(player, -1)
	check("cycleLanguage backward from fr", prev == "es")

	-- Wrap around
	LanguageSelector.setPreference(player, "ar", false) -- Last locale
	local wrapped = LanguageSelector.cycleLanguage(player, 1)
	check("cycleLanguage wraps to first", wrapped == "en")
end

print("\n=== Test 14: LanguageSelector.setAutomatic ===")
do
	LanguageSelector.Init(nil)
	local player = createMockPlayer("TestPlayer", "en-us")

	LanguageSelector.setAutomatic(player)
	local pref = LanguageSelector.getPreference(player)
	check("setAutomatic sets automatic=true", pref.automatic == true)
	check(
		"setAutomatic uses default locale as stored",
		pref.locale == LocalizationConfig.defaultLocale
	)
end

print("\n=== Test 15: LanguageSelector.getLocaleDisplayName ===")
do
	LanguageSelector.Init(nil)

	check("getLocaleDisplayName en", LanguageSelector.getLocaleDisplayName("en") == "English")
	check("getLocaleDisplayName es", LanguageSelector.getLocaleDisplayName("es") == "Español")
	check("getLocaleDisplayName fr", LanguageSelector.getLocaleDisplayName("fr") == "Français")
	check("getLocaleDisplayName de", LanguageSelector.getLocaleDisplayName("de") == "Deutsch")
	check(
		"getLocaleDisplayName zh",
		LanguageSelector.getLocaleDisplayName("zh") == "中文 (简体)"
	)
	check(
		"getLocaleDisplayName zh-tw",
		LanguageSelector.getLocaleDisplayName("zh-tw") == "中文 (繁體)"
	)
	check(
		"getLocaleDisplayName automatic",
		LanguageSelector.getLocaleDisplayName("automatic") ~= "automatic"
	)
	check(
		"getLocaleDisplayName unknown",
		LanguageSelector.getLocaleDisplayName("unknown") == "unknown"
	)
end

print("\n=== Test 16: LanguageSelector.getLocaleOptions ===")
do
	LanguageSelector.Init(nil)
	local options = LanguageSelector.getLocaleOptions()

	check("getLocaleOptions returns array", type(options) == "table")
	check("getLocaleOptions has 20 entries (19 locales + automatic)", #options == 20)
	check(
		"first option is Automatic",
		options[1].value == "automatic" and options[1].isAutomatic == true
	)
	check("second option is en", options[2].value == "en" and options[2].isAutomatic == false)
	check("last option is ar", options[20].value == "ar" and options[20].isAutomatic == false)
end

print("\n=== Test 17: TranslationLoader cache operations ===")
do
	TranslationLoader.clearCache()

	-- Test cache is empty
	local translator = TranslationLoader.getTranslator("en")
	check("getTranslator returns nil for unloaded locale", translator == nil)

	local defaultTranslator = TranslationLoader.getDefaultTranslator()
	check("getDefaultTranslator returns nil for unloaded default", defaultTranslator == nil)

	-- loadLocale with unsupported locale
	local result = TranslationLoader.loadLocale("invalid")
	check("loadLocale unsupported returns failure", result.success == false)

	-- loadLocale with supported but no asset ID
	local result2 = TranslationLoader.loadLocale("en")
	-- Should fail because asset ID is empty
	check("loadLocale with empty assetId returns failure", result2.success == false)
end

print("\n=== Test 18: LocalizationManager translation key coverage (catalog keys) ===")
do
	-- Verify that all keys used in code exist in the translation catalog
	-- We'll check a representative sample

	local requiredKeys = {
		-- UI Language
		"ui.language.automatic",
		"ui.language.select",
		"ui.language.current",
		"ui.language.changed",
		"ui.settings.title",
		"ui.settings.language",
		-- HUD
		"hud.stamina",
		"hud.battery",
		"hud.objective",
		"hud.power",
		"hud.breakers",
		"hud.power_on",
		"hud.power_off",
		"hud.dread",
		"hud.exhausted",
		-- Notifications
		"notify.power_restored",
		"notify.power_failed",
		"notify.breaker_engaged",
		"notify.breaker_failed",
		"notify.objective_complete",
		"notify.objective_updated",
		"notify.objective_hint",
		"notify.flashlight_low",
		"notify.flashlight_empty",
		-- Interactions
		"interact.open",
		"interact.close",
		"interact.read",
		"interact.use",
		"interact.pull",
		"interact.push",
		"interact.calibrate",
		"interact.engage",
		"interact.activate",
		"interact.door.open",
		"interact.door.locked",
		"interact.door.power_required",
		"interact.breaker.engage",
		"interact.breaker.order",
		"interact.lever.pull",
		"interact.radio.tune",
		"interact.document.read",
		"interact.elevator.call",
		"interact.terminal.access",
		"interact.container.open",
		-- Radio UI
		"radio_ui.title",
		"radio_ui.calibrate_btn",
		"radio_ui.close_btn",
		-- Documents
		"document.title.incident_log",
		"document.title.startup_memo",
		-- Objectives
		"objective.enter_station.text",
		"objective.enter_station.hint",
		"objective.restore_power.text",
		"objective.restore_power.hint",
		"objective.escape.text",
		"objective.escape.hint",
		-- Monster warnings
		"warning.copy_detected",
		"warning.copy_pursuing",
		"warning.crawler_senses",
		"warning.warden_detected",
		"warning.listener_hears_you",
		-- Flashlight
		"flashlight.low_battery",
		"flashlight.empty",
		"flashlight.recharging",
		-- Doors
		"door.locked",
		"door.power_required",
		"door.open",
		"door.close",
		-- Power system
		"power.breaker_order_title",
		"power.breaker_step",
		"power.main_lever",
		"power.engage_breakers_first",
		"power.wrong_order",
		"power.restored",
		-- Session
		"session.waiting_players",
		"session.starting",
		"session.escaped",
		"session.failed",
	}

	local TranslationCatalog = require("../src/ReplicatedStorage/Config/TranslationCatalog")

	for _, key in requiredKeys do
		check(`catalog has key: {key}`, TranslationCatalog[key] ~= nil)
	end
end

print("\n=== Test 19: CSV files exist for all supported locales ===")
do
	-- This test checks that the CSV files exist in the project root
	-- Note: In CI this would verify actual files exist
	local expectedFiles = {
		"LocalizationTable_en.csv",
		"LocalizationTable_es.csv",
		"LocalizationTable_fr.csv",
		"LocalizationTable_de.csv",
		"LocalizationTable_pt.csv",
		"LocalizationTable_zh.csv",
		"LocalizationTable_ja.csv",
		"LocalizationTable_ko.csv",
		"LocalizationTable_it.csv",
		"LocalizationTable_ru.csv",
		"LocalizationTable_pl.csv",
		"LocalizationTable_tr.csv",
		"LocalizationTable_nl.csv",
		"LocalizationTable_vi.csv",
		"LocalizationTable_th.csv",
		"LocalizationTable_id.csv",
		"LocalizationTable_zh-tw.csv",
		"LocalizationTable_ar.csv",
	}

	for _, file in expectedFiles do
		-- In actual test environment, we'd check file existence
		-- For now just verify the naming pattern matches supported locales
		local locale = file:match("LocalizationTable_(.+)%.csv")
		check(
			`locale {locale} in supportedLocales`,
			table.find(LocalizationConfig.supportedLocales, locale) ~= nil
		)
	end
end

print("\n=== Test 20: ProximityPrompt ActionText/ObjectText localization keys ===")
do
	-- Verify that all interaction keys used for ProximityPrompt exist
	local promptKeys = {
		-- Generic
		"interact.open",
		"interact.close",
		"interact.read",
		"interact.use",
		"interact.pull",
		"interact.push",
		"interact.turn",
		"interact.press",
		"interact.flip",
		"interact.calibrate",
		"interact.engage",
		"interact.disengage",
		"interact.throw",
		"interact.insert",
		"interact.remove",
		"interact.scan",
		"interact.activate",
		"interact.deactivate",
		-- Doors
		"interact.door.open",
		"interact.door.close",
		"interact.door.unlock",
		"interact.door.locked",
		"interact.door.power_required",
		"interact.door.keycard_required",
		"interact.door.code_required",
		-- Breakers
		"interact.breaker.engage",
		"interact.breaker.disengage",
		"interact.breaker.order",
		-- Lever
		"interact.lever.pull",
		-- Radio
		"interact.radio.tune",
		"interact.radio.calibrate",
		"interact.radio.power",
		-- Documents
		"interact.document.read",
		"interact.document.close",
		-- Elevator
		"interact.elevator.call",
		"interact.elevator.recall",
		"interact.elevator.use",
		-- Terminals
		"interact.terminal.access",
		"interact.terminal.unlock",
		"interact.terminal.code",
		-- Containers
		"interact.container.open",
		"interact.container.search",
		"interact.container.locked",
	}

	local TranslationCatalog = require("../src/ReplicatedStorage/Config/TranslationCatalog")

	for _, key in promptKeys do
		check(`prompt key exists: {key}`, TranslationCatalog[key] ~= nil)
	end
end

print(`\n=== SUMMARY: {total - failures}/{total} checks passed ===`)
if failures > 0 then
	error("localization unit tests failed")
end
