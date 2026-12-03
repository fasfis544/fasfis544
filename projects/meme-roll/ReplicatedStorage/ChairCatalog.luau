--!strict
local ChairCatalog = {
	order = { "AngelTungThrone", "SdlgPacmanThrone", "TrollfaceThrone" },
	items = {
		AngelTungThrone = { name = "ANGELICAL TUNG TUNG", price = 6000, passId = 2099264060, color = Color3.fromRGB(255, 218, 119) },
		SdlgPacmanThrone = { name = "SDLG / PACMAN", price = 6000, passId = 2098951985, color = Color3.fromRGB(255, 86, 110) },
		TrollfaceThrone = { name = "TROLLFACE", price = 6000, passId = 2098795971, color = Color3.fromRGB(186, 137, 255) },
	},
}
for _, item in ChairCatalog.items do table.freeze(item) end
table.freeze(ChairCatalog.items)
table.freeze(ChairCatalog.order)
return table.freeze(ChairCatalog)
