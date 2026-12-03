--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local catalog = require(ReplicatedStorage:WaitForChild("CharacterCatalog"))
local boosts = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local RewardOdds = {}

function RewardOdds.weights(lucky: boolean): { [string]: number }
	return if lucky then boosts.luckWeights else boosts.baseWeights
end

-- Same fresh-first pool as RewardService; used to disclose each possible prize.
function RewardOdds.details(ownedIds: { string }, lucky: boolean)
	local owned: { [string]: boolean } = {}
	for _, id in ownedIds do owned[id] = true end
	local weights = RewardOdds.weights(lucky)
	local rows = {}
	for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
		local pool, fresh = {}, {}
		for _, character in catalog.all do
			if character.rarity == rarity then
				table.insert(pool, character)
				if not owned[character.id] then table.insert(fresh, character) end
			end
		end
		local eligible = if #fresh > 0 then fresh else pool
		for _, character in pool do
			local chance = if table.find(eligible, character) then weights[rarity] / #eligible else 0
			table.insert(rows, { id = character.id, name = character.name, rarity = rarity, chance = chance })
		end
	end
	return rows
end

return table.freeze(RewardOdds)
