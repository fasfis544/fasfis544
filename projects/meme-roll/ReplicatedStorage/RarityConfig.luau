--!strict

local Types = require(script.Parent.Types)

type Rarity = Types.Rarity
type RarityDefinition = Types.RarityDefinition

local function defineRarity(
	displayName: string,
	order: number,
	color: Color3,
	minimum: number,
	maximum: number
): RarityDefinition
	local powerRange = table.freeze({ min = minimum, max = maximum })
	return table.freeze({
		displayName = displayName,
		order = order,
		color = color,
		powerRange = powerRange,
	})
end

-- Inclusive integer ranges overlap so rarity never predicts an exact power.
-- These are public bounds, NOT rolled character powers.
local rarities: { [Rarity]: RarityDefinition } = {
	Common = defineRarity("Común", 1, Color3.fromRGB(173, 188, 205), 15, 55),
	Rare = defineRarity("Raro", 2, Color3.fromRGB(82, 170, 255), 30, 80),
	Epic = defineRarity("Épico", 3, Color3.fromRGB(185, 112, 255), 45, 110),
	Legendary = defineRarity("Legendario", 4, Color3.fromRGB(255, 193, 78), 65, 140),
	Mythic = defineRarity("Mítico", 5, Color3.fromRGB(255, 100, 151), 85, 170),
}

return table.freeze(rarities)
