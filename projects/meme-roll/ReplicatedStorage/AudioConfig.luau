--!strict
-- Los nombres coinciden con los WAV originales de MemeDraft.
-- Un ID 0 desactiva esa pista sin intentar descargarla.
export type Clip = { id: number, name: string, volume: number }
local function clip(name: string, id: number, volume: number): Clip
	return { id = id, name = name, volume = volume }
end
return {
	eventAttribute = "CoinRushActive",
	fadeSeconds = 1.4,
	defaultMusic = 0.55,
	defaultEffects = 0.75,
	pitchSpread = 0.045,
	impactBoost = 1.16,
	boostSeconds = 0.4,
	normal = { clip("PatioNeon", 135221990902899, 0.66), clip("BrumaPixel", 125959918944238, 0.62) },
	event = { clip("FiebreX5", 135525253073145, 0.73) },
	-- La clave izquierda es estable: podés cambiar nombre, ID y volumen a la derecha.
	effects = {
		Click = clip("Click", 105666079931630, 0.36), Hover = clip("Hover", 107574243404105, 0.22),
		Open = clip("Open", 72709197919469, 0.42), Close = clip("Close", 122583901410394, 0.38),
		Purchase = clip("Purchase", 129997821616927, 0.64), Error = clip("Error", 106242125519771, 0.48),
		Tick = clip("Tick", 119029873959494, 0.36), Impact = clip("Impact", 84887324892642, 0.57),
		Common = clip("Common", 86484642158885, 0.45), Rare = clip("Rare", 131094868734575, 0.53),
		Epic = clip("Epic", 78714223325726, 0.62), Legendary = clip("Legendary", 137390366055303, 0.72),
		Mythic = clip("Mythic", 112580063780780, 0.83),
	} :: { [string]: Clip },
}
