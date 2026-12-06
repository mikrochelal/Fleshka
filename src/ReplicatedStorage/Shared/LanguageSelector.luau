--!strict
-- In-game language selector with persistence and Automatic mode.
-- Provides UI for players to change language; saves preference to DataStore.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalizationConfig = require(ReplicatedStorage.Config.LocalizationConfig)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("LanguageSelector")

local LanguageSelector = {}

-- Player language preferences (loaded from DataStore)
local playerPreferences: { [Player]: { locale: string, automatic: boolean } } = {}

-- DataStore for persistence (server only)
local dataStore = nil
if RunService:IsServer() then
	local DataStoreService = game:GetService("DataStoreService")
	dataStore = DataStoreService:GetDataStore("TLS_LanguagePreferences")
end

-- Automatic mode key
local AUTOMATIC_KEY = "automatic"

-- Initializes the language selector system
function LanguageSelector.Init(_self: any)
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(function(player: Player)
			LanguageSelector.loadPreference(player)
		end)
	else
		-- Client: listen for server locale updates
		Players.LocalPlayer:GetAttributeChangedSignal("TLS_Locale"):Connect(function()
			local locale = Players.LocalPlayer:GetAttribute("TLS_Locale")
			if locale then
				LocalizationManager.setPlayerLocale(Players.LocalPlayer, locale)
			end
		end)
	end
end

-- Loads a player's language preference from DataStore
function LanguageSelector.loadPreference(player: Player)
	if not RunService:IsServer() or not dataStore then
		return
	end

	local success, data = pcall(function()
		return dataStore:GetAsync(`Language_{player.UserId}`)
	end)

	if success and data then
		if data.locale and LocalizationManager.isValidLocale(data.locale) then
			playerPreferences[player] = data
			if data.automatic then
				-- Use automatic detection
				local detected = LocalizationManager.detectPlayerLocale(player)
				LocalizationManager.setPlayerLocale(player, detected)
			else
				LocalizationManager.setPlayerLocale(player, data.locale)
			end
		end
	else
		-- Default to automatic
		playerPreferences[player] = {
			locale = LocalizationConfig.defaultLocale,
			automatic = LocalizationConfig.automaticByDefault,
		}
		local detected = LocalizationManager.detectPlayerLocale(player)
		LocalizationManager.setPlayerLocale(player, detected)
	end
end

-- Saves a player's language preference to DataStore
function LanguageSelector.savePreference(player: Player)
	if not RunService:IsServer() or not dataStore then
		return
	end

	local prefs = playerPreferences[player]
	if not prefs then
		return
	end

	local success, err = pcall(function()
		dataStore:SetAsync(`Language_{player.UserId}`, prefs)
	end)

	if not success then
		log:warn(`Failed to save language preference for {player.Name}: {err}`)
	end
end

-- Gets the current preference for a player
function LanguageSelector.getPreference(player: Player): { locale: string, automatic: boolean }
	return playerPreferences[player]
		or {
			locale = LocalizationConfig.defaultLocale,
			automatic = LocalizationConfig.automaticByDefault,
		}
end

-- Sets a player's language preference
function LanguageSelector.setPreference(player: Player, locale: string, automatic: boolean?)
	if not LocalizationManager.isValidLocale(locale) and locale ~= AUTOMATIC_KEY then
		log:warn(`Invalid locale "{locale}" for player {player.Name}`)
		return false
	end

	automatic = automatic or (locale == AUTOMATIC_KEY)

	playerPreferences[player] = {
		locale = automatic and LocalizationConfig.defaultLocale or locale,
		automatic = automatic,
	}

	if automatic then
		local detected = LocalizationManager.detectPlayerLocale(player)
		LocalizationManager.setPlayerLocale(player, detected)
	else
		LocalizationManager.setPlayerLocale(player, locale)
	end

	LanguageSelector.savePreference(player)
	return true
end

-- Cycles to the next supported language (for UI buttons)
function LanguageSelector.cycleLanguage(player: Player, direction: number?): string
	direction = direction or 1
	local prefs = LanguageSelector.getPreference(player)
	local locales = LocalizationConfig.supportedLocales

	-- Find current index
	local currentIndex = 1
	for i, loc in locales do
		if loc == prefs.locale then
			currentIndex = i
			break
		end
	end

	-- Calculate next index
	local nextIndex = currentIndex + direction
	if nextIndex > #locales then
		nextIndex = 1
	elseif nextIndex < 1 then
		nextIndex = #locales
	end

	local newLocale = locales[nextIndex]
	LanguageSelector.setPreference(player, newLocale, false)
	return newLocale
end

-- Sets language to Automatic mode
function LanguageSelector.setAutomatic(player: Player)
	LanguageSelector.setPreference(player, LocalizationConfig.defaultLocale, true)
end

-- Gets display name for a locale (localized to current player's language)
function LanguageSelector.getLocaleDisplayName(locale: string, forPlayer: Player?): string
	local displayNames: { [string]: string } = {
		["en"] = "English",
		["es"] = "Español",
		["fr"] = "Français",
		["de"] = "Deutsch",
		["pt"] = "Português",
		["zh"] = "中文 (简体)",
		["ja"] = "日本語",
		["ko"] = "한국어",
		["it"] = "Italiano",
		["ru"] = "Русский",
		["pl"] = "Polski",
		["tr"] = "Türkçe",
		["nl"] = "Nederlands",
		["vi"] = "Tiếng Việt",
		["th"] = "ไทย",
		["id"] = "Bahasa Indonesia",
		["zh-tw"] = "中文 (繁體)",
		["ar"] = "العربية",
		[AUTOMATIC_KEY] = LocalizationManager.translate("ui.language.automatic", nil, forPlayer),
	}

	return displayNames[locale] or locale
end

-- Gets all locale options for UI dropdown
function LanguageSelector.getLocaleOptions(
	forPlayer: Player?
): { { value: string, label: string, isAutomatic: boolean } }
	local options = {}
	for _, locale in LocalizationConfig.supportedLocales do
		table.insert(options, {
			value = locale,
			label = LanguageSelector.getLocaleDisplayName(locale, forPlayer),
			isAutomatic = false,
		})
	end
	-- Add Automatic option at the top
	table.insert(options, 1, {
		value = AUTOMATIC_KEY,
		label = LanguageSelector.getLocaleDisplayName(AUTOMATIC_KEY, forPlayer),
		isAutomatic = true,
	})
	return options
end

-- Client-only: opens the language selector UI
function LanguageSelector.openUI()
	if RunService:IsServer() then
		return
	end
	-- This will be implemented in a client controller
	local LanguageSelectorController =
		require(ReplicatedStorage.Controllers.LanguageSelectorController)
	LanguageSelectorController.open()
end

return LanguageSelector
