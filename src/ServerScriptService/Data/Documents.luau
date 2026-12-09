--!strict
-- Documents the players can read. Kept on the server and sent only when a player opens
-- one, so clues cannot be read out of the client ahead of time.
--
-- `body` is either text or a function of the session context (for clues that depend on
-- values the server generated for this session).

type TranslationParams = { [string]: string | number | boolean }

export type Context = {
	-- Locations of the breakers for this session; they can be activated in any order.
	breakerLocations: { string },
	archiveCode: string,
	player: Player,
	translate: ((key: string, params: TranslationParams?) -> string)?,
}

export type Document = {
	title: string,
	date: string,
	body: string | (context: Context) -> string,
}

local function translate(context: Context, key: string, params: TranslationParams?): string
	if context.translate then
		return context.translate(key, params)
	end
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
	return LocalizationManager.translate(key, params, context.player)
end

local documents: { [string]: Document } = {
	IncidentLog = {
		title = "document.incident_log.title",
		date = "document.incident_log.date",
		body = "document.incident_log.body",
	},

	StartupMemo = {
		title = "document.startup_memo.title",
		date = "document.startup_memo.date",
		body = function(context: Context): string
			local lines = {
				translate(context, "document.startup_memo.body.1"),
				"",
				translate(context, "document.startup_memo.body.2"),
			}
			for _, location in context.breakerLocations do
				table.insert(lines, `   •  {location}`)
			end
			table.insert(lines, "")
			table.insert(lines, translate(context, "document.startup_memo.body.3"))
			table.insert(lines, "")
			table.insert(lines, translate(context, "document.startup_memo.body.4"))
			table.insert(lines, "")
			table.insert(lines, translate(context, "document.startup_memo.body.5"))
			return table.concat(lines, "\n")
		end,
	},

	ResearchNote = {
		title = "document.research_note.title",
		date = "document.research_note.date",
		body = "document.research_note.body",
	},

	FeederNote = {
		title = "document.feeder_note.title",
		date = "document.feeder_note.date",
		body = "document.feeder_note.body",
	},

	ExaminationLog = {
		title = "document.examination_log.title",
		date = "document.examination_log.date",
		body = "document.examination_log.body",
	},

	TapeTranscript = {
		title = "document.tape_transcript.title",
		date = "document.tape_transcript.date",
		body = "document.tape_transcript.body",
	},

	AdminDocument = {
		title = "document.admin_document.title",
		date = "document.admin_document.date",
		body = "document.admin_document.body",
	},

	AutopsyReport_Morgue = {
		title = "document.autopsy_report.title",
		date = "document.autopsy_report.date",
		body = "document.autopsy_report.body",
	},

	SurgicalLog_Surgery = {
		title = "document.surgical_log.title",
		date = "document.surgical_log.date",
		body = "document.surgical_log.body",
	},

	ClassifiedDoc_DeepArchive = {
		title = "document.classified_doc.title",
		date = "document.classified_doc.date",
		body = "document.classified_doc.body",
	},

	PrisonerLog_ContainmentCells = {
		title = "document.prisoner_log.title",
		date = "document.prisoner_log.date",
		body = "document.prisoner_log.body",
	},

	FinalLog_ResearchLab = {
		title = "document.final_log.title",
		date = "document.final_log.date",
		body = "document.final_log.body",
	},

	BackupTape_ServerBackup = {
		title = "document.backup_tape.title",
		date = "document.backup_tape.date",
		body = "document.backup_tape.body",
	},

	ArchiveCodeNote = {
		title = "document.archive_code_note.title",
		date = "document.archive_code_note.date",
		body = function(context: Context): string
			return translate(
				context,
				"document.archive_code_note.body",
				{ code = context.archiveCode },
				context.player
			)
		end,
	},

	OperatorLog = {
		title = "document.operator_log.title",
		date = "document.operator_log.date",
		body = "document.operator_log.body",
	},
}

return documents
