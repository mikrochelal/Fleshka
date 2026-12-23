--!strict
-- Client-side translation wrapper with English fallback and caching.
-- Provides a simple translate(key, params) API for client controllers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("ClientTranslator")

export type TranslationParams = { [string]: string | number | boolean }

local ClientTranslator = {}

-- Cache of translations for the current session (key -> translated string)
local translationCache: { [string]: string } = {}
-- Current locale for cache invalidation
local currentLocale: string = ""

-- Initializes the client translator
function ClientTranslator.Init(_self: any)
	local player = Players.LocalPlayer
	currentLocale = LocalizationManager.getPlayerLocale(player)

	-- Invalidate cache when locale changes
	player:GetAttributeChangedSignal("TLS_Locale"):Connect(function()
		local newLocale = player:GetAttribute("TLS_Locale")
		if newLocale and newLocale ~= currentLocale then
			currentLocale = newLocale
			translationCache = {}
			log:info(`ClientTranslator cache cleared for new locale: {newLocale}`)
		end
	end)

	-- Preload default locale translations
	ClientTranslator.preloadCommonKeys()
end

-- Preloads commonly used translation keys to avoid first-frame delays
function ClientTranslator.preloadCommonKeys()
	local commonKeys = {
		-- UI
		"ui.language.automatic",
		"ui.language.select",
		"ui.settings.title",
		"ui.settings.language",
		"ui.settings.apply",
		"ui.settings.cancel",
		-- HUD
		"hud.stamina",
		"hud.battery",
		"hud.objective",
		"hud.power",
		-- Notifications
		"notify.power_restored",
		"notify.power_failed",
		"notify.breaker_engaged",
		"notify.objective_complete",
		"notify.objective_updated",
		-- Interactions
		"interact.open",
		"interact.read",
		"interact.use",
		"interact.pull",
		"interact.push",
		"interact.turn",
		"interact.calibrate",
		-- Radio
		"radio_ui.title",
		"radio_ui.signal_strength",
		"radio_ui.calibrating",
		"radio_ui.calibrate_btn",
		"radio_ui.calibrated",
		"radio_ui.no_signal",
		-- Monster warnings
		"warning.copy_detected",
		"warning.copy_pursuing",
		"warning.crawler_senses",
		"warning.crawler_pursuing",
		"warning.warden_detected",
		"warning.warden_pursuing",
		"warning.copy_player_taken",
		-- Flashlight
		"flashlight.low_battery",
		"flashlight.empty",
		-- Doors
		"door.locked",
		"door.power_required",
	}

	for _, key in commonKeys do
		ClientTranslator.translate(key)
	end
end

-- Main translation function with caching
function ClientTranslator.translate(key: string, params: TranslationParams?): string
	local values: TranslationParams = params or {}

	-- Build cache key including params
	local cacheKey = key
	if next(values) ~= nil then
		local paramStr = ""
		for k, v in values do
			paramStr ..= `_{k}={v}`
		end
		cacheKey ..= paramStr
	end

	-- Check cache
	local cached = translationCache[cacheKey]
	if cached then
		return cached
	end

	-- Translate using LocalizationManager
	local result = LocalizationManager.translate(key, values)

	-- Cache the result
	translationCache[cacheKey] = result

	return result
end

-- Translates without caching (for dynamic content)
function ClientTranslator.translateRaw(key: string, params: TranslationParams?): string
	return LocalizationManager.translate(key, params)
end

-- Gets the current locale
function ClientTranslator.getLocale(): string
	return currentLocale
end

-- Sets the locale (triggers cache clear)
function ClientTranslator.setLocale(locale: string)
	LocalizationManager.setLocalLanguage(locale)
end

-- Gets all supported locales for UI
function ClientTranslator.getSupportedLocales(): { string }
	return LocalizationManager.getSupportedLocales()
end

-- Checks if a key exists in current locale (approximate)
function ClientTranslator.hasTranslation(key: string): boolean
	local result = LocalizationManager.translate(key)
	return result ~= key -- If it returns the key, translation is missing
end

-- Clears the translation cache
function ClientTranslator.clearCache()
	translationCache = {}
end

-- Formats a number according to current locale (basic)
function ClientTranslator.formatNumber(num: number): string
	-- For now, just use default formatting
	-- Could be extended with locale-specific formatting
	return tostring(num)
end

return ClientTranslator
