--!strict
local duplicates: { [string]: number } = {
	Common = 25, Rare = 50, Epic = 75, Legendary = 100, Mythic = 200,
}

return table.freeze({
	duplicates = table.freeze(duplicates),
	pvpParticipation = 15,
	forfeit = 10,
	minForfeitRound = 4,
	daily = 100,
	completeWiki = 600,
})
