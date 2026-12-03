--!strict

local Types = require(script.Parent.Types)
local RarityConfig = require(script.Parent.RarityConfig)

type CharacterDefinition = Types.CharacterDefinition
type Rarity = Types.Rarity
type PortraitShape = Types.PortraitShape

local function defineCharacter(
	id: string,
	name: string,
	rarity: Rarity,
	glyph: string,
	shape: PortraitShape
): CharacterDefinition
	local rarityDefinition = RarityConfig[rarity]
	return table.freeze({
		id = id,
		name = name,
		rarity = rarity,
		powerRange = rarityDefinition.powerRange,
		portrait = table.freeze({
			glyph = glyph,
			shape = shape,
			color = rarityDefinition.color,
		}),
	})
end

-- Meme roster; portraits are text glyphs and simple shapes, not imported artwork.
-- Gallery additions keep stable IDs so existing collections remain valid.
-- Rarity and power ranges are game balance, not a ranking of the memes.
-- No generated power, image assets, models, or random rolls live in this module.
local characters: { CharacterDefinition } = {
	defineCharacter("meme_solg_logo", "SOLG", "Common", "SL", "Hexagon"),
	defineCharacter("meme_gucci_duo", "Gucci", "Common", "GC", "Circle"),
	defineCharacter("meme_red_shirt_dev", "Streamer", "Common", "ST", "Diamond"),
	defineCharacter("meme_sad_fox", "Zorro Triste", "Common", "ZT", "Hexagon"),
	defineCharacter("meme_overwatch_arrows", "Flechas", "Common", "FL", "Circle"),

	defineCharacter("meme_singing_bird", "Pájaro Cantor", "Rare", "PC", "Hexagon"),
	defineCharacter("meme_rainbow_lollipop", "Chupetín", "Rare", "CH", "Circle"),
	defineCharacter("meme_eagle_catch", "Águila", "Rare", "AG", "Diamond"),
	defineCharacter("meme_war_soldier", "Soldado", "Rare", "SD", "Hexagon"),

	defineCharacter("meme_flashlight_phone", "Linternas", "Epic", "LN", "Hexagon"),
	defineCharacter("meme_serious_dog", "Perro Serio", "Epic", "PS", "Circle"),
	defineCharacter("meme_smiling_angel", "Angelito", "Epic", "AN", "Diamond"),
	defineCharacter("meme_glowing_lamp", "Lámpara", "Epic", "LP", "Hexagon"),
	defineCharacter("meme_sand_scream", "Arena", "Epic", "AR", "Circle"),
	defineCharacter("meme_minion_hoverboard", "Minion", "Epic", "MN", "Diamond"),

	defineCharacter("meme_wooden_spoon", "Cuchara", "Legendary", "CU", "Diamond"),
	defineCharacter("meme_bank_tunnel", "Minero", "Legendary", "MI", "Hexagon"),
	defineCharacter("meme_moon_dunk", "Dunk Lunar", "Legendary", "DL", "Circle"),
	defineCharacter("meme_headphones_smile", "Auriculares", "Legendary", "AU", "Diamond"),

	defineCharacter("meme_homer_shovel", "Pala", "Mythic", "PA", "Hexagon"),
	defineCharacter("meme_angry_patrick", "Patricio", "Mythic", "PT", "Circle"),
	defineCharacter("meme_einstein_tesla", "Ciencia", "Mythic", "CI", "Diamond"),
	defineCharacter("meme_trollface", "Trollface", "Mythic", "TR", "Hexagon"),

	defineCharacter("meme_brain_battery", "Batería Mental", "Common", "BM", "Circle"),
	defineCharacter("meme_truth_meter", "Detector de Mentiras", "Common", "DM", "Diamond"),
	defineCharacter("meme_peter_cry", "Peter Triste", "Common", "PT", "Hexagon"),
	defineCharacter("meme_trash_duel", "Duelo de Basura", "Common", "DB", "Circle"),
	defineCharacter("meme_japan_lights", "Luces de Japón", "Common", "LJ", "Diamond"),
	defineCharacter("meme_gato_enojado", "Gato Enojado", "Common", "GE", "Circle"),
	defineCharacter("meme_cafe", "Café", "Common", "CF", "Circle"),
	defineCharacter("meme_bart_mouse", "Bart Ratón", "Rare", "BR", "Circle"),
	defineCharacter("meme_camera_smile", "Sonrisa a Cámara", "Rare", "SC", "Diamond"),
	defineCharacter("meme_distracted_boyfriend", "Novio Distraído", "Rare", "ND", "Hexagon"),
	defineCharacter("meme_loot_dorado", "Loot Dorado", "Rare", "LD", "Hexagon"),
	defineCharacter("meme_manzana", "Manzana", "Rare", "MZ", "Circle"),
	defineCharacter("meme_shadow_dunk", "Dunk de Sombra", "Epic", "DS", "Circle"),
	defineCharacter("meme_john_pork", "John Pork", "Epic", "JP", "Diamond"),
	defineCharacter("meme_sunset_duo", "Dúo al Atardecer", "Epic", "DA", "Hexagon"),
	defineCharacter("meme_bus_views", "Dos Perspectivas", "Epic", "DP", "Circle"),
	defineCharacter("meme_squirrel_scream", "Ardilla Gritona", "Epic", "AG", "Diamond"),
	defineCharacter("meme_messi_humilde", "Messi Humilde", "Epic", "MH", "Diamond"),
	defineCharacter("meme_admin", "Admin", "Epic", "AD", "Hexagon"),
	defineCharacter("meme_los_papus", "Los Papus", "Epic", "LP", "Diamond"),
	defineCharacter("meme_spiderman_point", "Spiderman Point", "Legendary", "SP", "Hexagon"),
	defineCharacter("meme_stonks", "Stonks", "Legendary", "ST", "Circle"),
	defineCharacter("meme_city_boy", "City Boy", "Legendary", "CB", "Diamond"),
	defineCharacter("meme_chill_guy", "Chill Guy", "Legendary", "CG", "Hexagon"),
	defineCharacter("meme_cheems", "Cheems", "Legendary", "CH", "Circle"),
	defineCharacter("meme_nasa", "NASA", "Legendary", "NA", "Diamond"),
	defineCharacter("meme_tyson", "Tyson", "Legendary", "TY", "Circle"),
	defineCharacter("meme_dino_toilet", "Dino al Baño", "Mythic", "DN", "Diamond"),
	defineCharacter("meme_gigachad_classic", "Gigachad Clásico", "Mythic", "GC", "Hexagon"),
	defineCharacter("meme_hooded_throne", "El Trono", "Mythic", "ET", "Circle"),
	defineCharacter("meme_fire_creature", "Criatura de Fuego", "Mythic", "CF", "Diamond"),
	defineCharacter("meme_crocodile_dunk", "Cocodrilo Dunk", "Mythic", "CD", "Hexagon"),
	defineCharacter("meme_puffed_cheeks", "Mejillas Infladas", "Mythic", "MI", "Circle"),
}

local charactersById: { [string]: CharacterDefinition } = {}
for _,character in ipairs(characters) do
	assert(charactersById[character.id] == nil, "Duplicate character id: " .. character.id)
	charactersById[character.id] = character
end

local function getById(characterId: string): CharacterDefinition?
	return charactersById[characterId]
end

return table.freeze({
	all = table.freeze(characters),
	byId = table.freeze(charactersById),
	getById = getById,
})
