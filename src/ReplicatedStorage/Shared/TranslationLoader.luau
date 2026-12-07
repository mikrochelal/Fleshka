--!strict
-- Async loader for Roblox LocalizationTable assets with error handling and caching.
-- Works on both server and client. Tables are loaded once per locale and cached.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local RunService = game:GetService("RunService")

local LocalizationConfig = require(ReplicatedStorage.Config.LocalizationConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("TranslationLoader")

export type Translator = LocalizationService.Translator
export type LoadResult = { success: boolean, translator: Translator?, error: string? }

local TranslationLoader = {}

-- Cache of loaded translators per locale
local translatorCache: { [string]: Translator } = {}
-- In-flight loading promises per locale
local loadingPromises: { [string]: thread } = {}

-- Normalizes locale code (lowercase, handles zh-CN -> zh, zh-TW -> zh-tw)
local function normalizeLocale(locale: string): string
	local lower = string.lower(locale)
	if lower == "zh-cn" or lower == "zh-hans" then
		return "zh"
	elseif lower == "zh-tw" or lower == "zh-hant" then
		return "zh-tw"
	end
	return lower
end

-- Checks if a locale is supported
function TranslationLoader.isSupported(locale: string): boolean
	local norm = normalizeLocale(locale)
	for _, supported in LocalizationConfig.supportedLocales do
		if supported == norm then
			return true
		end
	end
	return false
end

-- Gets the asset ID for a locale's LocalizationTable
local function getTableAssetId(locale: string): string?
	local norm = normalizeLocale(locale)
	return LocalizationConfig.tableAssetIds[norm :: LocalizationConfig.SupportedLocale]
end

-- Creates a Translator from a LocalizationTable asset ID
local function createTranslatorFromAsset(assetId: string): Translator?
	local success, result = pcall(function()
		return LocalizationService:GetTranslatorForAsset(assetId)
	end)
	if success and result then
		return result :: Translator
	end
	return nil
end

-- Loads a translator for the given locale asynchronously
function TranslationLoader.loadLocale(locale: string): LoadResult
	local norm = normalizeLocale(locale)

	-- Return cached if available
	if translatorCache[norm] then
		return { success = true, translator = translatorCache[norm] }
	end

	-- Return in-flight promise if already loading
	if loadingPromises[norm] then
		local co = loadingPromises[norm]
		local ok, result = coroutine.resume(co)
		if ok and result then
			return result :: LoadResult
		end
	end

	-- Check if locale is supported
	if not TranslationLoader.isSupported(norm) then
		return { success = false, error = `Locale "{norm}" is not supported` }
	end

	-- Prefer a project-specific table when configured. Otherwise use the experience's
	-- published localization table, including its automatic translations.
	local assetId = getTableAssetId(norm)

	-- Load asynchronously
	local co = coroutine.running()
	loadingPromises[norm] = co

	task.spawn(function()
		local translator: Translator?
		if assetId and assetId ~= "" then
			translator = createTranslatorFromAsset(assetId)
		else
			local success, result = pcall(function()
				return LocalizationService:GetTranslatorForLocaleAsync(norm)
			end)
			if success then
				translator = result
			end
		end
		local result: LoadResult
		if translator then
			translatorCache[norm] = translator
			result = { success = true, translator = translator }
		else
			result =
				{ success = false, error = `Failed to create translator from asset "{assetId}"` }
		end
		loadingPromises[norm] = nil
		coroutine.resume(co, result)
	end)

	-- Yield until loaded
	return coroutine.yield() :: LoadResult
end

-- Preloads all supported locales (call at startup)
function TranslationLoader.preloadAll(): { [string]: LoadResult }
	local results: { [string]: LoadResult } = {}
	for _, locale in LocalizationConfig.supportedLocales do
		results[locale] = TranslationLoader.loadLocale(locale)
	end
	return results
end

-- Gets a cached translator (must be loaded first)
function TranslationLoader.getTranslator(locale: string): Translator?
	return translatorCache[normalizeLocale(locale)]
end

-- Gets the default locale's translator
function TranslationLoader.getDefaultTranslator(): Translator?
	return translatorCache[LocalizationConfig.defaultLocale]
end

-- Clears cache (for testing or language change)
function TranslationLoader.clearCache()
	translatorCache = {}
	loadingPromises = {}
end

-- Waits for a locale to be loaded (with timeout)
function TranslationLoader.waitForLocale(locale: string, timeout: number?): LoadResult
	local norm = normalizeLocale(locale)
	local start = os.clock()
	timeout = timeout or 10

	while os.clock() - start < timeout do
		local translator = translatorCache[norm]
		if translator then
			return { success = true, translator = translator }
		end
		if not loadingPromises[norm] then
			-- Not loading and not cached - try to load
			return TranslationLoader.loadLocale(norm)
		end
		task.wait(0.1)
	end

	return { success = false, error = `Timeout waiting for locale "{norm}"` }
end

return TranslationLoader
