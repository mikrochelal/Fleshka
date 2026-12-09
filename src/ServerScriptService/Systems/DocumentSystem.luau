--!strict
-- Readable documents. Any object with Kind = "Document" opens the document whose id is the
-- object's `Id`. The text is sent to the reading player only when they open it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)
local Documents = require(script.Parent.Parent.Data.Documents)
local SecurityCodes = require(script.Parent.Parent.Data.SecurityCodes)
local NetService = require(script.Parent.Parent.Services.NetService)
local InteractionSystem = require(script.Parent.InteractionSystem)
local PowerSystem = require(script.Parent.PowerSystem)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

local log = Logger.new("Documents")

local DocumentSystem = {}

local function openDocument(player: Player, _target: Instance, id: string)
	local document = Documents[id]
	if not document then
		log:warn(`Unknown document "{id}"`)
		return
	end
	local body = document.body
	local rawText = if type(body) == "function"
		then body({
			breakerLocations = PowerSystem.breakerLocations(),
			archiveCode = SecurityCodes.ArchiveAccessCode,
			player = player,
		})
		else body
	-- Documents are sent on every interaction, so players can reopen and reread them.
	local title = LocalizationManager.translate(document.title, nil, player)
	local date = LocalizationManager.translate(document.date, nil, player)
	local text = LocalizationManager.translate(rawText, nil, player)
	NetService.fire("ShowDocument", player, title, date, text)
	NetService.fire("Sound", player, "DocumentOpen")
end

function DocumentSystem.Start(_self: any)
	for _, kind in { "Document", "ClassifiedDoc", "PrisonerLog", "BackupTape", "FinalLog" } do
		InteractionSystem.registerKind(kind, openDocument)
	end
end

return DocumentSystem
