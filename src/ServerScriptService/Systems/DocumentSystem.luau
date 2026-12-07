--!strict
-- Readable documents. Any object with Kind = "Document" opens the document whose id is the
-- object's `Id`. The text is sent to the reading player only when they open it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Documents = require(script.Parent.Parent.Data.Documents)
local SecurityCodes = require(script.Parent.Parent.Data.SecurityCodes)
local NetService = require(script.Parent.Parent.Services.NetService)
local InteractionSystem = require(script.Parent.InteractionSystem)
local PowerSystem = require(script.Parent.PowerSystem)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

local log = Logger.new("Documents")

local DocumentSystem = {}

-- Fired with (player: Player, documentId: string) every time a document is opened.
DocumentSystem.opened = Signal.new()

function DocumentSystem.Start(_self: any)
	InteractionSystem.registerKind("Document", function(player, _target, id)
		local document = Documents[id]
		if not document then
			log:warn(`Unknown document "{id}"`)
			return
		end
		local body = document.body
		local rawText = if type(body) == "function"
			then body({
				breakerSteps = PowerSystem.orderSteps(),
				archiveCode = SecurityCodes.ArchiveAccessCode,
				player = player,
			})
			else body
		-- Translate title, date, and body for the player's locale
		local title = LocalizationManager.translate(document.title, nil, player)
		local date = LocalizationManager.translate(document.date, nil, player)
		local text = LocalizationManager.translate(rawText, nil, player)
		NetService.fire("ShowDocument", player, title, date, text)
		NetService.fire("Sound", player, "DocumentOpen")
		DocumentSystem.opened:Fire(player, id)
	end)
end

return DocumentSystem
