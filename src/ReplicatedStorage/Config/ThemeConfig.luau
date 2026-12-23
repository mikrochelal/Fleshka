--!strict
local rgb = Color3.fromRGB
return {
	Ink = rgb(9, 17, 21),
	Steel = rgb(34, 49, 56),
	Letter = rgb(217, 230, 226),
	Ready = rgb(106, 222, 193),
	Wait = rgb(237, 174, 88),
	Error = rgb(225, 91, 64),
	Sectors = {
		A = rgb(118, 193, 201),
		B = rgb(109, 164, 188),
		C = rgb(176, 204, 199),
		D = rgb(107, 201, 187),
		E = rgb(154, 178, 129),
		F = rgb(184, 143, 98),
		G = rgb(225, 160, 79),
		H = rgb(193, 103, 87),
		I = rgb(214, 138, 84),
		J = rgb(140, 167, 174),
		K = rgb(133, 180, 158),
		L = rgb(115, 166, 200),
		M = rgb(188, 151, 108),
		N = rgb(187, 79, 63),
	} :: { [string]: Color3 },
}
