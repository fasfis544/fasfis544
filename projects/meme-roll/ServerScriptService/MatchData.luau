--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Types)
local catalog = require(ReplicatedStorage.CharacterCatalog)

local function shuffledShuffle(items: { Types.CharacterDefinition }, rng: Random): { Types.CharacterDefinition }
	local output = table.clone(items)
	for index = #output, 2, -1 do
		local j = rng:NextInteger(1, index)
		output[index], output[j] = output[j], output[index]
	end
	return output
end

-- Preparation and random rolls remain server-only.
local MatchData = {}

function MatchData.prepareMatchData(random: Random?): { characters: { Types.CharacterDefinition }, powers: { number } }
	local rng = random or Random.new()
	local shuffled = shuffledShuffle(catalog.all, rng)
	assert(#shuffled >= 10, "The draft requires at least ten characters")
	local characters: { Types.CharacterDefinition } = {}
	local powers: { number } = {}
	for round = 1, 10 do
		characters[round] = shuffled[round]
		local range = characters[round].powerRange
		powers[round] = rng:NextInteger(range.min, range.max)
	end
	return { characters = characters, powers = powers }
end

return table.freeze(MatchData)
