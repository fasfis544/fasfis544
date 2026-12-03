--!strict
-- Packs de monedas que se pagan con Robux.
-- Los productId se pegan desde Creator Hub > Monetization > Developer Products.
-- Mientras valgan 0, la tienda los muestra como "PRÓXIMAMENTE".

export type Pack = { productId: number, coins: number, label: string, accent: Color3, note: string }

local CoinPacks = {
	order = { "Handful", "Bag", "Chest" },
	packs = {
		Handful = {
			productId = 3737393400, coins = 1000, label = "PUÑADO",
			accent = Color3.fromRGB(104, 214, 255),
			note = "Para compras de la tienda, no para la ruleta.",
		},
		Bag = {
			productId = 3737393398, coins = 5000, label = "BOLSA",
			accent = Color3.fromRGB(122, 255, 178),
			note = "Para compras de la tienda, no para la ruleta.",
		},
		Chest = {
			productId = 3737393399, coins = 10000, label = "COFRE",
			accent = Color3.fromRGB(255, 206, 104),
			note = "Para compras de la tienda, no para la ruleta.",
		},
	},
} :: { order: { string }, packs: { [string]: Pack } }

function CoinPacks.get(id: string): Pack?
	return CoinPacks.packs[id]
end

function CoinPacks.byProduct(productId: number): (string?, Pack?)
	for id, pack in CoinPacks.packs do
		if pack.productId > 0 and pack.productId == productId then return id, pack end
	end
	return nil, nil
end

function CoinPacks.configured(): boolean
	for _, pack in CoinPacks.packs do
		if pack.productId > 0 then return true end
	end
	return false
end

for _, pack in CoinPacks.packs do table.freeze(pack) end
return table.freeze(CoinPacks)
