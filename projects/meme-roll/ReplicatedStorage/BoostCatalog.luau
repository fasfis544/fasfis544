--!strict
local BoostCatalog = {
	-- Prueba gratis desactivada: las mejoras se compran con Robux.
	-- Mientras un pase no tenga ID, se puede probar en la sesión para no bloquear el testeo.
	freeTrialEnabled = false,
	trialWhenUnconfigured = true,
	order = { "TurboBoots", "FortuneCharm" },
	speedMultiplier = 1.5,
	-- Comunes al 40 %: los 12 puntos que sobran se reparten entre las demás
	-- rarezas en la misma proporción que tenían, para que ninguna se acerque.
	baseWeights = { Common = 40, Rare = 34, Epic = 15, Legendary = 7, Mythic = 4 },
	-- Con suerte, épico+legendario+mítico sigue siendo el doble exacto (52 %).
	luckWeights = { Common = 26, Rare = 22, Epic = 30, Legendary = 14, Mythic = 8 },
	items = {
		TurboBoots = {
			name = "BOTAS TURBO", passId = 2102281073, attribute = "OwnsTurboBoots",
			accent = Color3.fromRGB(54, 224, 255), badge = "+50 % VELOCIDAD",
			description = "Caminá a 24 y corré a 42 studs/s.\nMejora permanente · se equipa automáticamente.",
			trialDescription = "Caminá a 24 y corré a 42 studs/s.\nGratis durante esta sesión · se equipa al activar.",
		},
		FortuneCharm = {
			name = "AMULETO FORTUNA", passId = 2099275946, attribute = "OwnsFortuneCharm",
			accent = Color3.fromRGB(106, 255, 173), badge = "ÉPICO O MEJOR: 26 % → 52 %",
			description = "Doble probabilidad de épicos, legendarios y míticos\nal ganar. Permanente · no garantiza un premio raro.",
			trialDescription = "Doble probabilidad de épicos, legendarios y míticos.\nGratis durante esta sesión · no garantiza un premio raro.",
		},
	},
}
-- Una mejora se puede probar gratis si la prueba está activa o si todavía
-- no tiene pase creado (así el juego sigue jugable antes de publicar).
function BoostCatalog.trialActive(id: string): boolean
	local item = BoostCatalog.items[id]
	if not item then return false end
	if BoostCatalog.freeTrialEnabled then return true end
	return BoostCatalog.trialWhenUnconfigured and item.passId <= 0
end
function BoostCatalog.anyTrial(): boolean
	for _, id in BoostCatalog.order do
		if BoostCatalog.trialActive(id) then return true end
	end
	return false
end
table.freeze(BoostCatalog.baseWeights)
table.freeze(BoostCatalog.luckWeights)
for _, item in BoostCatalog.items do table.freeze(item) end
table.freeze(BoostCatalog.items)
table.freeze(BoostCatalog.order)
return table.freeze(BoostCatalog)
