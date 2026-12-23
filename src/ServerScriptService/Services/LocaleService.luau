--!strict
-- The station profile takes precedence over automatic account detection.
-- Replicates the choice as the TLS_Locale attribute,
-- which the HUD and ObjectiveService already listen to. Detection uses the player's Roblox
-- account language (LocalizationService translator, then Player.LocaleId); unsupported
-- languages fall back to English.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Http = game:GetService("HttpService")
local profileKey = require(ReplicatedStorage.Shared.GameState).Station.Profile
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local Logger = require(ReplicatedStorage.Shared.Logger)
local PlayerService = require(script.Parent.PlayerService)

local log = Logger.new("Locale")

local LocaleService = {}

local function useProfile(player: Player): boolean
	local data = player:GetAttribute(profileKey)
	if type(data) ~= "string" then
		return false
	end
	local ok, settings = pcall(function()
		return Http:JSONDecode(data)
	end)
	if
		ok
		and type(settings) == "table"
		and (settings.Language == "RU" or settings.Language == "EN")
	then
		LocalizationManager.setPlayerLocale(player, string.lower(settings.Language))
		return true
	end
	return false
end

local function assign(player: Player)
	if useProfile(player) then
		return
	end
	local ok, locale = pcall(LocalizationManager.detectPlayerLocale, player)
	if not ok then
		log:warn(`Locale detection failed for {player.Name}: {locale}`)
		return
	end
	if player.Parent and not useProfile(player) then
		LocalizationManager.setPlayerLocale(player, locale)
	end
end

function LocaleService.Start(_self: any)
	PlayerService.observePlayers(function(player: Player)
		player:GetAttributeChangedSignal(profileKey):Connect(function()
			useProfile(player)
		end)
		-- detectPlayerLocale may yield (GetTranslatorForPlayerAsync).
		task.spawn(assign, player)
	end)
end

return LocaleService
