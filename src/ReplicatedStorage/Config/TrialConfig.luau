--!strict
-- Optional field operations use reachable campaign rooms. No random gate can block a story door.
return {
	Rooms = {
		"A_Lobby",
		"B_PowerRoom",
		"B_Records104",
		"C_MainLab",
		"D_CommCenter",
		"E_MedReception",
		"F_TapeStorage",
		"G_ElectricalControl",
		"H_CargoCorridor",
	},
	Pool = { "Sync", "Relay", "Frequency", "Wires", "Code", "Generator", "Hold", "Delivery" },
	Choices = {
		Frequency = { "91.4", "94.5", "95.6", "98.1" },
		Wires = { "◇", "△", "○", "□" },
		Code = { "1", "2", "3", "4" },
		Generator = { "I", "II", "III", "IV" },
	} :: { [string]: { string } },
	Prompts = {
		Sync = {
			"Одновременно активируйте две панели",
			"Activate both panels together",
		},
		Relay = { "Передайте сигнал с A на B", "Relay the signal from A to B" },
		Delivery = {
			"Перенесите кассету из A в B",
			"Carry the tape from A to B",
		},
		Hold = { "Удерживайте контакт", "Hold the contact" },
		Frequency = { "Настройте приёмник", "Tune the receiver" },
		Wires = { "Соедините контакты по схеме", "Match the circuit order" },
		Generator = {
			"Запустите цилиндры по порядку",
			"Start cylinders in order",
		},
		Code = { "Введите код", "Enter code" },
	} :: { [string]: { string } },
	Phrases = {
		{ "Здесь кто-то уже был.", "Someone has been here." },
		{
			"Второй сигнал идёт из стены.",
			"The second signal is inside the wall.",
		},
		{
			"На записи мой голос. Откуда?",
			"That's my voice on the tape. How?",
		},
		{ "Лифт не поднимается.", "The lift won't go up." },
	},
}
