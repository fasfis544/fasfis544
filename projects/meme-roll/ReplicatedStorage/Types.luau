--!strict

-- Shared contracts only. Rolled power and submitted bids stay on the server.
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"
export type PortraitShape = "Circle" | "Diamond" | "Hexagon"
export type PlayerSlot = "PlayerOne" | "PlayerTwo"
export type MatchPhase =
	"Waiting"
	| "Setup"
	| "Bidding"
	| "RoundResult"
	| "Revealing"
	| "Finished"
	| "Cancelled"
export type AuctionWinner = PlayerSlot | "NoSale"
export type Outcome = "Victory" | "Defeat" | "Draw" | "Forfeit"

export type PowerRange = {
	min: number,
	max: number,
}

export type RarityDefinition = {
	displayName: string,
	order: number,
	color: Color3,
	powerRange: PowerRange,
}

export type PortraitDefinition = {
	glyph: string,
	shape: PortraitShape,
	color: Color3,
}

export type CharacterDefinition = {
	id: string,
	name: string,
	rarity: Rarity,
	powerRange: PowerRange,
	portrait: PortraitDefinition,
}

export type PublicCharacter = {
	id: string,
	name: string,
	rarity: Rarity,
	portrait: PortraitDefinition,
}

export type TeamEntry = {
	characterId: string,
	round: number,
	pricePaid: number,
}

export type RevealedTeamEntry = {
	characterId: string,
	round: number,
	pricePaid: number,
	power: number,
}

export type LobbyRequest = {
	action: "Status" | "Join" | "Leave" | "Rematch",
	matchId: string?,
}

export type LobbySnapshot = {
	status: "Idle" | "Queued" | "Matched",
	waitingPlayers: number,
	queuePosition: number,
	matchId: string?,
	opponentName: string?,
	budget: number,
	message: string?,
}

-- The server derives the sender from OnServerEvent, never from this payload.
export type BidRequest = {
	matchId: string,
	round: number,
	amount: number,
}

-- Match and auction snapshots exclude rolled powers, submitted bids, and unused random state.
export type MatchRouting = {
	action: "Start" | "Cancel",
	matchId: string?,
	localSlot: PlayerSlot?,
	opponentName: string?,
	leftByLocal: boolean?,
	forfeitCoins: number?,
}

export type MatchSnapshot = {
	matchId: string,
	phase: MatchPhase,
	round: number,
	totalRounds: number,
	deadline: number,
	localSlot: PlayerSlot,
	localBudget: number,
	opponentBudget: number,
	localTeam: { TeamEntry },
	opponentTeam: { TeamEntry },
}

export type AuctionSnapshot = {
	matchId: string,
	phase: MatchPhase,
	round: number,
	totalRounds: number,
	deadline: number,
	localSlot: PlayerSlot,
	localBudget: number,
	opponentBudget: number,
	character: PublicCharacter?,
	-- Subasta ascendente: 0 = nadie ofertó aún.
	highBid: number,
	highBidder: PlayerSlot?,
	turnSlot: PlayerSlot?,
}

export type AuctionCommand = {
	action: "PlaceBid",
	matchId: string,
	round: number,
	amount: number,
}

export type AuctionBidResponse = {
	matchId: string,
	round: number,
	accepted: boolean,
	amount: number?,
	reason: string?,
}

-- Cierre de la ronda: subasta ascendente resuelta por pase / timeout. Nunca incluye el poder.
export type AuctionRoundReveal = {
	matchId: string,
	round: number,
	winner: AuctionWinner,
	winningBid: number,
	openerSlot: PlayerSlot,
	viaTimeout: boolean,
	characterId: string,
	characterName: string,
	characterRarity: Rarity,
	playerOneBudget: number,
	playerTwoBudget: number,
}

export type BidAcknowledgement = {
	matchId: string,
	round: number,
	accepted: boolean,
	reason: string?,
}

-- Powers are revealed only here, after all ten rounds.
export type DraftFinishedSnapshot = {
	matchId: string,
	phase: "Finished",
	totalRounds: number,
	localSlot: PlayerSlot,
	localBudget: number,
	opponentBudget: number,
	-- Score = sum of the revealed powers each player acquired.
	localScore: number,
	opponentScore: number,
	localTeam: { RevealedTeamEntry },
	opponentTeam: { RevealedTeamEntry },
}

-- Phase 5 event. There are no rolled powers or opponent submissions here.
export type MatchResult = {
	matchId: string,
	outcome: Outcome,
	localPower: number,
	opponentPower: number,
	localTeam: { RevealedTeamEntry },
	opponentTeam: { RevealedTeamEntry },
	coinsAwarded: number,
}

return table.freeze({})
