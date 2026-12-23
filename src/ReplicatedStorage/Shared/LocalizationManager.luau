--!strict
-- Central localization API for both server and client.
-- Provides translate(key, params) with placeholder support and per-player locale detection.

local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalizationConfig = require(ReplicatedStorage.Config.LocalizationConfig)
local TranslationCatalog = require(ReplicatedStorage.Config.TranslationCatalog)
local TranslationLoader = require(ReplicatedStorage.Shared.TranslationLoader)
local Logger = require(ReplicatedStorage.Shared.Logger)
local GameState = require(ReplicatedStorage.Shared.GameState)

local log = Logger.new("LocalizationManager")

export type TranslationParams = { [string]: string | number | boolean }
export type Locale = string

local LocalizationManager = {}

-- Current locale per player (server-side) or local player (client-side)
local playerLocales: { [Player]: Locale } = {}
-- Fallback locale when translation fails
local fallbackLocale: Locale = LocalizationConfig.defaultLocale
-- Whether we're on the server
local isServer = RunService:IsServer()

-- Translations shipped inside the place (Config/Translations/<locale>.luau, generated from
-- the LocalizationTable_*.csv files by tools/build_translations.py). They work without
-- publishing LocalizationTable assets; `false` caches "no module for this locale".
local embeddedCache: { [string]: { [string]: string } | false } = {}

local function embeddedTable(locale: Locale): { [string]: string }?
	local cached = embeddedCache[locale]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local result: { [string]: string }? = nil
	local folder = ReplicatedStorage.Config:FindFirstChild("Translations")
	local module = folder and folder:FindFirstChild(locale)
	if module and module:IsA("ModuleScript") then
		local ok, value = pcall(require :: any, module)
		if ok and type(value) == "table" then
			result = value :: { [string]: string }
		else
			log:warn(`Translation module for "{locale}" failed to load: {value}`)
		end
	end
	embeddedCache[locale] = result or false
	return result
end

-- Maps a Roblox locale id ("ru-ru", "zh-cn", "pt-br") to a supported locale, or nil.
local function toSupportedLocale(localeId: string?): Locale?
	if type(localeId) ~= "string" or localeId == "" then
		return nil
	end
	local lower = string.lower(localeId)
	if lower == "zh-cn" or lower == "zh-hans" then
		return "zh"
	elseif lower == "zh-tw" or lower == "zh-hant" then
		return "zh-tw"
	end
	if TranslationLoader.isSupported(lower) then
		return lower
	end
	local base = string.split(lower, "-")[1]
	if TranslationLoader.isSupported(base) then
		return base
	end
	return nil
end

-- Initializes the localization system
function LocalizationManager.Init(_self: any)
	-- Preload default locale at minimum
	TranslationLoader.loadLocale(fallbackLocale)

	if isServer then
		-- Server: detect player locale on join
		Players.PlayerAdded:Connect(function(player: Player)
			local locale = LocalizationManager.detectPlayerLocale(player)
			LocalizationManager.setPlayerLocale(player, locale)
			TranslationLoader.loadLocale(locale)
		end)

		-- NOTE: the old SetLanguage handler required ReplicatedStorage.Services.NetService,
		-- which does not exist (NetService lives in ServerScriptService), and "SetLanguage"
		-- is not declared in Shared/Net. Per-player detection now runs from
		-- Services/LocaleService; an in-game language picker still needs a declared remote.
	else
		-- Client: set up automatic locale detection for local player
		local localPlayer = Players.LocalPlayer
		local detected = LocalizationManager.detectPlayerLocale(localPlayer)
		TranslationLoader.loadLocale(detected)
		LocalizationManager.setPlayerLocale(localPlayer, detected)
	end
end

-- Detects a player's Roblox locale
function LocalizationManager.detectPlayerLocale(player: Player): Locale
	-- Try GetTranslatorForPlayerAsync first (most accurate)
	local success, translator = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(player)
	end)

	if success and translator then
		-- The translator's LocaleId property gives the actual locale
		local localeId = translator.LocaleId
		if localeId and localeId ~= "" then
			local normalized = string.lower(localeId)
			-- Map Roblox locale codes to our supported ones
			if LocalizationManager.isValidLocale(normalized) then
				return normalized
			end
			-- Try base language (e.g., "es-ES" -> "es")
			local baseLang = string.split(normalized, "-")[1]
			if LocalizationManager.isValidLocale(baseLang) then
				return baseLang
			end
		end
	end

	-- Fallback to player.LocaleId (deprecated but still works)
	local playerLocale = player.LocaleId
	if playerLocale and playerLocale ~= "" then
		local normalized = string.lower(playerLocale)
		if LocalizationManager.isValidLocale(normalized) then
			return normalized
		end
		local baseLang = string.split(normalized, "-")[1]
		if LocalizationManager.isValidLocale(baseLang) then
			return baseLang
		end
	end

	return fallbackLocale
end

-- Checks if a locale is valid/supported
function LocalizationManager.isValidLocale(locale: string): boolean
	return TranslationLoader.isSupported(locale)
end

-- Sets a player's locale (persists for session)
function LocalizationManager.setPlayerLocale(player: Player, locale: Locale)
	local normalized = string.lower(locale)
	if not LocalizationManager.isValidLocale(normalized) then
		log:warn(`Invalid locale "{locale}" for player {player.Name}, using fallback`)
		normalized = fallbackLocale
	end
	playerLocales[player] = normalized
	log:info(`Player {player.Name} locale set to {normalized}`)

	-- Replicate to client via attribute for late joiners
	if isServer then
		player:SetAttribute("TLS_Locale", normalized)
	end
end

-- Gets a player's current locale: explicit choice, then the replicated TLS_Locale
-- attribute, then the player's Roblox account language, then the default.
function LocalizationManager.getPlayerLocale(player: Player): Locale
	local explicit = playerLocales[player]
	if explicit then
		return explicit
	end
	local attribute = player:GetAttribute("TLS_Locale")
	return toSupportedLocale(if type(attribute) == "string" then attribute else nil)
		or toSupportedLocale(player.LocaleId)
		or fallbackLocale
end

-- Gets the translator for a specific player
function LocalizationManager.getTranslator(player: Player): LocalizationService.Translator?
	local locale = LocalizationManager.getPlayerLocale(player)
	return TranslationLoader.getTranslator(locale)
end

-- Gets the default/fallback translator
function LocalizationManager.getDefaultTranslator(): LocalizationService.Translator?
	return TranslationLoader.getDefaultTranslator()
end

-- Core translation function: translates a key with optional parameters
-- key: stable translation key (e.g., "objective.enter_station")
-- params: table of placeholder values (e.g., {player = "John", count = 5})
-- player: optional player for per-player locale (server) or nil for default (client)
function LocalizationManager.translate(
	key: string,
	params: TranslationParams?,
	player: Player?
): string
	params = params or {}
	if not player and not isServer then
		player = Players.LocalPlayer
	end

	-- Shipped translations first: they are the only ones available until LocalizationTable
	-- assets are published and their ids filled in Config/LocalizationConfig.
	if player then
		local locale = LocalizationManager.getPlayerLocale(player)
		if locale ~= fallbackLocale then
			local shipped = embeddedTable(locale)
			local text = shipped and shipped[key]
			if text then
				return LocalizationManager.applyParams(text, params :: TranslationParams)
			end
		end
	end

	-- Try player-specific translator next
	local translator: LocalizationService.Translator?
	if player then
		translator = LocalizationManager.getTranslator(player)
	end

	-- Fallback to default translator
	if not translator then
		translator = LocalizationManager.getDefaultTranslator()
	end

	if translator then
		local success, result = pcall(function()
			return translator:FormatByKey(key, params)
		end)
		if success and result and result ~= key then
			return result
		end
	end

	-- Fallback: try default locale if player locale failed
	if player and translator ~= LocalizationManager.getDefaultTranslator() then
		local defaultTranslator = LocalizationManager.getDefaultTranslator()
		if defaultTranslator then
			local ok, fallbackResult = pcall(function()
				return defaultTranslator:FormatByKey(key, params)
			end)
			if ok and fallbackResult and fallbackResult ~= key then
				return fallbackResult
			end
		end
	end

	local sourceText = TranslationCatalog[key]
	if sourceText then
		if translator then
			local ok, translated = pcall(function()
				return translator:Translate(game, sourceText)
			end)
			if ok and translated and translated ~= sourceText then
				return LocalizationManager.applyParams(translated, params)
			end
		end
		return LocalizationManager.applyParams(sourceText, params)
	end

	log:warn(`Translation key "{key}" is missing from the catalog`)
	return LocalizationManager.applyParams(key, params)
end

-- Applies parameters to a string manually (for fallback)
function LocalizationManager.applyParams(text: string, params: TranslationParams): string
	local result = text
	for k, v in params do
		local placeholder = "{" .. k .. "}"
		-- "%" is special in gsub replacements ("50%" would raise), so escape it.
		local replacement = string.gsub(tostring(v), "%%", "%%%%")
		result = string.gsub(result, placeholder, replacement)
	end
	return result
end

-- Translates for all players (server) - returns map of player -> translation
function LocalizationManager.translateForAll(
	key: string,
	params: TranslationParams?
): { [Player]: string }
	local results: { [Player]: string } = {}
	for _, player in Players:GetPlayers() do
		results[player] = LocalizationManager.translate(key, params, player)
	end
	return results
end

-- Translates a key for a specific locale (without player)
function LocalizationManager.translateForLocale(
	key: string,
	params: TranslationParams?,
	locale: Locale
): string
	params = params or {}
	local normalized = toSupportedLocale(locale)
	if normalized and normalized ~= fallbackLocale then
		local shipped = embeddedTable(normalized)
		local text = shipped and shipped[key]
		if text then
			return LocalizationManager.applyParams(text, params :: TranslationParams)
		end
	end
	local translator = TranslationLoader.getTranslator(locale)
		or TranslationLoader.loadLocale(locale).translator

	if translator then
		local success, result = pcall(function()
			return translator:FormatByKey(key, params)
		end)

		if success and result and result ~= key then
			return result
		end
	end

	local sourceText = TranslationCatalog[key]
	if sourceText and translator then
		local success, result = pcall(function()
			return translator:Translate(game, sourceText)
		end)
		if success and result and result ~= sourceText then
			return LocalizationManager.applyParams(result, params)
		end
	end
	return LocalizationManager.applyParams(sourceText or key, params)
end

-- Gets all supported locales
function LocalizationManager.getSupportedLocales(): { Locale }
	return LocalizationConfig.supportedLocales
end

-- Gets the current locale for the local player (client) or default (server)
function LocalizationManager.getCurrentLocale(player: Player?): Locale
	if player then
		return LocalizationManager.getPlayerLocale(player)
	end
	if not isServer then
		return LocalizationManager.getPlayerLocale(Players.LocalPlayer)
	end
	return fallbackLocale
end

-- Sets the local player's language preference (client only)
function LocalizationManager.setLocalLanguage(locale: Locale)
	if isServer then
		log:warn("setLocalLanguage called on server, use setPlayerLocale instead")
		return
	end
	if not LocalizationManager.isValidLocale(locale) then
		log:warn(`Invalid locale "{locale}"`)
		return
	end
	TranslationLoader.loadLocale(locale)

	local player = Players.LocalPlayer
	LocalizationManager.setPlayerLocale(player, locale)

	-- Notify server to persist
	local NetService = require(ReplicatedStorage.Shared.Net)
	local remote = NetService.waitForClientEvent("SetLanguage")
	remote:FireServer(locale)
end

return LocalizationManager
