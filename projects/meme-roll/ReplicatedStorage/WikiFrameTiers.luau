--!strict
-- Escalones del marco de la wiki. Los limites usan >= y se leen de menor a mayor.
-- Todo es editable: colores, grosor, brillo, particulas y tiempos.

export type Pulse = { speed: number, from: number, to: number }
export type Sweep = { color: Color3, speed: number, transparency: number }
export type Glint = { color: Color3, speed: number }
export type Sparks = { color: Color3, every: number, size: number }
export type Stars = { color: Color3, every: number }
export type Flames = { bottom: Color3, top: Color3, rate: number, texture: string }
export type Embers = { color: Color3, every: number }

export type Tier = {
	id: string,
	label: string,
	min: number,
	border: { Color3 },
	angle: number?,
	shimmer: number?,
	thickness: number,
	corner: number,
	plate: Color3,
	text: Color3,
	glow: Color3,
	glowTransparency: number,
	glowSpread: number,
	pulse: Pulse?,
	sweep: Sweep?,
	glint: Glint?,
	sparks: Sparks?,
	stars: Stars?,
	ornaments: boolean?,
	flames: Flames?,
	embers: Embers?,
}

local Tiers: { Tier } = {
	{
		id = "gray",
		label = "Comun",
		min = 0,
		border = { Color3.fromRGB(102, 108, 120), Color3.fromRGB(158, 164, 178) },
		thickness = 1,
		corner = 8,
		plate = Color3.fromRGB(16, 18, 30),
		text = Color3.fromRGB(178, 184, 198),
		glow = Color3.fromRGB(120, 126, 140),
		glowTransparency = 1,
		glowSpread = 0,
	},
	{
		id = "green",
		label = "Raro",
		min = 50,
		border = { Color3.fromRGB(38, 163, 89), Color3.fromRGB(123, 255, 156) },
		thickness = 2,
		corner = 9,
		plate = Color3.fromRGB(14, 26, 20),
		text = Color3.fromRGB(151, 255, 174),
		glow = Color3.fromRGB(70, 190, 120),
		glowTransparency = 0.95,
		glowSpread = 2,
		pulse = { speed = 2.8, from = 0.96, to = 0.9 },
		sparks = { color = Color3.fromRGB(133, 255, 157), every = 0.65, size = 4 },
	},
	{
		id = "violet",
		label = "Epico",
		min = 70,
		border = { Color3.fromRGB(113, 57, 226), Color3.fromRGB(255, 91, 226), Color3.fromRGB(143, 81, 255) },
		angle = 12,
		thickness = 2,
		corner = 10,
		plate = Color3.fromRGB(31, 16, 44),
		text = Color3.fromRGB(242, 204, 255),
		glow = Color3.fromRGB(207, 95, 255),
		glowTransparency = 0.86,
		glowSpread = 2,
		pulse = { speed = 3.2, from = 0.9, to = 0.8 },
		sweep = { color = Color3.fromRGB(255, 222, 255), speed = 5, transparency = 0.4 },
		sparks = { color = Color3.fromRGB(235, 140, 255), every = 0.28, size = 5 },
	},
	{
		id = "gold",
		label = "Legendario",
		min = 90,
		border = {
			Color3.fromRGB(244, 203, 65),
			Color3.fromRGB(255, 179, 0),
			Color3.fromRGB(255, 215, 0),
			Color3.fromRGB(255, 255, 250),
		},
		angle = 120,
		shimmer = 10,
		thickness = 3,
		corner = 10,
		plate = Color3.fromRGB(30, 24, 12),
		text = Color3.fromRGB(255, 232, 165),
		glow = Color3.fromRGB(255, 190, 60),
		glowTransparency = 0.78,
		glowSpread = 3,
		pulse = { speed = 2.6, from = 0.8, to = 0.6 },
		sweep = { color = Color3.fromRGB(255, 255, 235), speed = 3.4, transparency = 0.14 },
		glint = { color = Color3.fromRGB(255, 246, 200), speed = 3.2 },
		stars = { color = Color3.fromRGB(255, 246, 200), every = 0.45 },
		ornaments = true,
	},
	{
		id = "mythic",
		label = "Mitico",
		min = 100,
		border = {
			Color3.fromRGB(122, 12, 12),
			Color3.fromRGB(183, 28, 28),
			Color3.fromRGB(255, 23, 68),
			Color3.fromRGB(255, 109, 0),
		},
		angle = 120,
		shimmer = 6,
		thickness = 3,
		corner = 11,
		plate = Color3.fromRGB(34, 8, 8),
		text = Color3.fromRGB(255, 204, 166),
		glow = Color3.fromRGB(255, 60, 30),
		glowTransparency = 0.54,
		glowSpread = 2,
		pulse = { speed = 1.4, from = 0.56, to = 0.32 },
		sweep = { color = Color3.fromRGB(255, 215, 170), speed = 2.2, transparency = 0.12 },
		glint = { color = Color3.fromRGB(255, 190, 120), speed = 2.4 },
		flames = {
			bottom = Color3.fromRGB(255, 109, 0),
			top = Color3.fromRGB(255, 23, 68),
			rate = 5,
			texture = "rbxasset://textures/particles/fire_main.dds",
		},
		embers = { color = Color3.fromRGB(255, 196, 110), every = 0.12 },
	},
}

local TiersModule: {
	list: { Tier },
	find: (percent: number) -> Tier,
} = {
	list = Tiers,
	find = function(percent: number): Tier
		local chosen = Tiers[1]
		for _, tier in ipairs(Tiers) do
			if percent >= tier.min then
				chosen = tier
			end
		end
		return chosen
	end,
}

return TiersModule
