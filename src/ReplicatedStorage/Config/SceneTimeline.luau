--!strict
-- Shot rows contain a local start time, composition, RU and EN captions.
export type Shot = { number | string }
export type Scene = {
	duration: number,
	shots: { Shot },
	optional: boolean?,
	solo: boolean?,
	cue: string?,
}
local scenes: { [string]: Scene } = {
	Breach = {
		duration = 4,
		cue = "Alert",
		shots = {
			{
				0,
				"Breach",
				"Сверху. Бегите к грузовому лифту!",
				"Above you. Run to the freight lift!",
			},
			{ 2.8, "Run" },
		},
	},
	Seal = {
		duration = 19,
		cue = "Metal",
		shots = {
			{ 0, "Wide", "Шлюз закрывается.", "Airlock sealing." },
			{ 5, "Seal" },
			{ 10, "Impact", "Он всё ещё здесь.", "It is still here." },
			{ 15, "Face" },
		},
	},
	Deeper = {
		duration = 68,
		cue = "FinalSignal",
		shots = {
			{ 0, "Wide", "Подъём разрешён.", "Cleared for ascent." },
			{ 9, "Counter" },
			{
				16,
				"Face",
				"Тогда почему мы падаем?",
				"Then why are we falling?",
			},
			{ 25, "Shaft" },
			{ 36, "Counter", "Уровней больше нет.", "No more floors." },
			{
				46,
				"Below",
				"Девятый, подтвердите приём.",
				"Nine, acknowledge.",
			},
			{ 56, "Shape" },
			{ 63, "Title" },
		},
	},
	Echo = {
		duration = 66,
		cue = "RadioStatic",
		shots = {
			{ 0, "Snow" },
			{ 8, "Face", "Связь восстановлена.", "Link restored." },
			{ 15, "Radio" },
			{ 24, "Voices" },
			{ 43, "Horizon" },
			{
				52,
				"Radio",
				"Неизвестный · А кто тогда вышел?",
				"Unknown · Who came out, then?",
			},
			{ 61, "Title" },
		},
	},
	Sighting = { duration = 6, cue = "Metal", shots = { { 0, "Shadow" }, { 4, "Run" } } },
	Sector = { duration = 5, optional = true, cue = "Hum", shots = { { 0, "Wide" }, { 3, "Run" } } },
	Chase = {
		duration = 4,
		cue = "Alert",
		shots = {
			{ 0, "Impact", "Не оглядывайтесь.", "Don't turn around." },
			{
				2.6,
				"Run",
			},
		},
	},
	Death = {
		duration = 4,
		solo = true,
		cue = "RadioStatic",
		shots = { { 0, "Body", "Сигнал потерян.", "Signal lost." } },
	},
	Revive = {
		duration = 2.5,
		solo = true,
		cue = "RadioStatic",
		shots = { { 0, "Recover", "Слышите меня?", "Can you hear me?" } },
	},
	Blackout = {
		duration = 4,
		cue = "Metal",
		shots = { { 0, "Dark", "Аварийное питание.", "Emergency power." } },
	},
	Fire = {
		duration = 4,
		cue = "Alert",
		shots = {
			{
				0,
				"Flare",
				"Перегрев. Держитесь подальше.",
				"Overheating. Stand clear.",
			},
		},
	},
	Leak = {
		duration = 4,
		cue = "Alert",
		shots = { { 0, "Mist", "Падение давления.", "Pressure dropping." } },
	},
	Recording = {
		duration = 4,
		optional = true,
		solo = true,
		cue = "RadioStatic",
		shots = { { 0, "Radio", "Запись найдена.", "Recording recovered." } },
	},
	Secret = { duration = 5, shots = { { 0, "Dark", "…09", "…09" } } },
}
return scenes
