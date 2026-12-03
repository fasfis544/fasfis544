--!strict

-- Server-authoritative 10-round auction draft.
-- Ascending auction: turns alternate per round (odd rounds PlayerOne opens), each player
-- may raise or pass, 10 seconds per decision. Powers stay secret until all rounds end.
-- Room state from MatchmakingService is consumed by reference (budgets) or by id.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage.Types)
local MatchData = require(script.Parent.MatchData)
local SeatLock = require(script.Parent.SeatLock)
local RewardService = require(script.Parent.RewardService)
local wallet = require(script.Parent.WalletService)
local rewards = require(ReplicatedStorage.MatchRewards)

type PlayerSlot = Types.PlayerSlot
type MatchPhase = Types.MatchPhase
type CharacterDefinition = Types.CharacterDefinition
type PublicCharacter = Types.PublicCharacter
type TeamEntry = Types.TeamEntry
type AuctionWinner = Types.AuctionWinner

type RoomLike = {
	id: string,
	playerOne: Player,
	playerTwo: Player,
	budgets: { [PlayerSlot]: number },
	phase: MatchPhase,
}

type MatchState = {
	id: string,
	room: RoomLike,
	playerOne: Player,
	playerTwo: Player,
	-- Same table reference as room.budgets so lobby snapshots stay consistent.
	budgets: { [PlayerSlot]: number },
	characters: { CharacterDefinition },
	powers: { number },
	round: number,
	phase: MatchPhase,
	deadline: number,
	highBid: number,
	highBidder: PlayerSlot?,
	turnSlot: PlayerSlot?,
	zeroPasses: number,
	teams: { [PlayerSlot]: { TeamEntry } },
	timer: thread?,
	roundToken: number,
}

local TOTAL_ROUNDS = 10
local DECISION_SECONDS = 10
local REVEAL_DURATION_SECONDS = 3

local AuctionService = {}
local matches: { [string]: MatchState } = {}
local matchByPlayer: { [Player]: string } = {}
local lastCommands: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local commandRemote: RemoteEvent? = nil
local routingRemote: RemoteEvent? = nil
local stateRemote: RemoteEvent? = nil
local bidResponseRemote: RemoteEvent? = nil
local revealRemote: RemoteEvent? = nil
local finishedRemote: RemoteEvent? = nil
local onFinished: ((string) -> ())? = nil

local function otherSlot(slot: PlayerSlot): PlayerSlot
	return if slot == "PlayerOne" then "PlayerTwo" else "PlayerOne"
end

local function slotOf(match: MatchState, player: Player): PlayerSlot?
	if match.playerOne == player then
		return "PlayerOne"
	end
	if match.playerTwo == player then
		return "PlayerTwo"
	end
	return nil
end

local function playerInSlot(match: MatchState, slot: PlayerSlot): Player?
	return if slot == "PlayerOne" then match.playerOne else match.playerTwo
end

local function fire(remote: RemoteEvent?, player: Player, payload: unknown)
	if remote and player.Parent == Players then
		remote:FireClient(player, payload)
	end
end

local function eachHuman(match: MatchState, callback: (Player, PlayerSlot) -> ())
	callback(match.playerOne, "PlayerOne")
	if match.playerTwo then
		callback(match.playerTwo, "PlayerTwo")
	end
end

local function publicCharacter(character: CharacterDefinition): PublicCharacter
	return {
		id = character.id,
		name = character.name,
		rarity = character.rarity,
		portrait = character.portrait,
	}
end

local function buildSnapshot(match: MatchState, slot: PlayerSlot): Types.AuctionSnapshot
	local character = match.characters[match.round]
	local snapshot: Types.AuctionSnapshot = {
		matchId = match.id,
		phase = match.phase,
		round = match.round,
		totalRounds = TOTAL_ROUNDS,
		deadline = match.deadline,
		localSlot = slot,
		opponentBudget = match.budgets[otherSlot(slot)],
		localBudget = match.budgets[slot],
		character = if character then publicCharacter(character) else nil,
		highBid = match.highBid,
		highBidder = match.highBidder,
		turnSlot = match.turnSlot,
	}
	return snapshot
end

local function broadcastState(match: MatchState)
	eachHuman(match, function(player: Player, slot: PlayerSlot)
		fire(stateRemote, player, buildSnapshot(match, slot))
	end)
end

local function sendRouting(match: MatchState, action: "Start" | "Cancel", leaver: Player?, compensated: Player?)
	eachHuman(match, function(player: Player, slot: PlayerSlot)
		local opponentSlot = otherSlot(slot)
		local opponent = playerInSlot(match, opponentSlot)
		local payload: Types.MatchRouting = {
			action = action,
			matchId = match.id,
			localSlot = slot,
			opponentName = if opponent then opponent.DisplayName else nil,
			-- Para que quien abandona no lea "otro participante abandonó".
			leftByLocal = leaver ~= nil and player == leaver,
			forfeitCoins = if player == compensated then rewards.forfeit else nil,
		}
		fire(routingRemote, player, payload)
	end)
end

local function respond(player: Player, matchId: string, round: number, accepted: boolean, amount: number?, reason: string?)
	local payload: Types.AuctionBidResponse = {
		matchId = matchId,
		round = round,
		accepted = accepted,
		amount = amount,
		reason = reason,
	}
	fire(bidResponseRemote, player, payload)
end

local function cleanupMatch(match: MatchState)
	match.roundToken += 1
	if match.timer then
		task.cancel(match.timer)
		match.timer = nil
	end
	if matches[match.id] == match then
		matches[match.id] = nil
	end
	if matchByPlayer[match.playerOne] == match.id then
		matchByPlayer[match.playerOne] = nil
		lastCommands[match.playerOne] = nil
	end
	if match.playerTwo and matchByPlayer[match.playerTwo] == match.id then
		matchByPlayer[match.playerTwo] = nil
		lastCommands[match.playerTwo] = nil
	end
	SeatLock.unlock(match.playerOne)
	if match.playerTwo then
		SeatLock.unlock(match.playerTwo)
	end
end

local function revealedTeam(match: MatchState, slot: PlayerSlot): { Types.RevealedTeamEntry }
	local entries: { Types.RevealedTeamEntry } = {}
	for _, entry in ipairs(match.teams[slot]) do
		table.insert(entries, {
			characterId = entry.characterId, round = entry.round, pricePaid = entry.pricePaid,
			power = match.powers[entry.round],
		})
	end
	return entries
end

-- Total score = sum of the revealed powers of the characters this player won.
local function teamScore(match: MatchState, slot: PlayerSlot): number
	local total = 0
	for _, entry in ipairs(match.teams[slot]) do
		total += match.powers[entry.round]
	end
	return total
end

local function finishMatch(match: MatchState)
	if matches[match.id] ~= match or match.phase ~= "RoundResult" or match.round ~= TOTAL_ROUNDS then
		return
	end
	match.phase = "Finished"
	match.roundToken += 1
	if match.timer then
		task.cancel(match.timer)
		match.timer = nil
	end
	match.room.phase = "Finished"
	eachHuman(match, function(player: Player, slot: PlayerSlot)
		local localScore = teamScore(match, slot)
		local opponentScore = teamScore(match, otherSlot(slot))
		local payload: Types.DraftFinishedSnapshot = {
			matchId = match.id,
			phase = "Finished",
			totalRounds = TOTAL_ROUNDS,
			localSlot = slot,
			localBudget = match.budgets[slot],
			opponentBudget = match.budgets[otherSlot(slot)],
			localScore = localScore,
			opponentScore = opponentScore,
			localTeam = revealedTeam(match, slot),
			opponentTeam = revealedTeam(match, otherSlot(slot)),
		}
		fire(finishedRemote, player, payload)
		wallet.completeDailyDuel(player)
		if localScore > opponentScore then
			RewardService.grant(player)
		else
			wallet.add(player, rewards.pvpParticipation)
		end
	end)
	cleanupMatch(match)
	local callback = onFinished
	if callback then callback(match.id) end
end

local beginRound: (MatchState, number) -> ()
local armDecision: (MatchState, number, PlayerSlot) -> ()

-- Closes the round when there is a high bid. Resolves straight from the current state.
local function resolveRound(match: MatchState, winner: AuctionWinner, winningBid: number, viaTimeout: boolean)
	if matches[match.id] ~= match or match.room.phase == "Cancelled" or match.phase ~= "Bidding" then
		return
	end
	match.phase = "RoundResult"
	match.roundToken += 1
	local token = match.roundToken
	if match.timer then
		task.cancel(match.timer)
		match.timer = nil
	end
	match.room.phase = "RoundResult"

	if winner == "PlayerOne" or winner == "PlayerTwo" then
		match.budgets[winner] -= winningBid
		local character = match.characters[match.round]
		table.insert(match.teams[winner], {
			characterId = character.id,
			round = match.round,
			pricePaid = winningBid,
		})
	end

	local character = match.characters[match.round]
	local reveal: Types.AuctionRoundReveal = {
		matchId = match.id,
		round = match.round,
		winner = winner,
		winningBid = winningBid,
		openerSlot = if match.round % 2 == 1 then "PlayerOne" else "PlayerTwo",
		viaTimeout = viaTimeout,
		characterId = character.id,
		characterName = character.name,
		characterRarity = character.rarity,
		playerOneBudget = match.budgets.PlayerOne,
		playerTwoBudget = match.budgets.PlayerTwo,
	}
	eachHuman(match, function(player: Player)
		fire(revealRemote, player, reveal)
	end)
	broadcastState(match)

	match.timer = task.delay(REVEAL_DURATION_SECONDS, function()
		local current = matches[match.id]
		if current ~= match or match.roundToken ~= token or current.phase ~= "RoundResult" or current.room.phase == "Cancelled" then
			return
		end
		current.timer = nil
		if current.round >= TOTAL_ROUNDS then
			finishMatch(current)
		else
			beginRound(current, current.round + 1)
		end
	end)
end

local function passSlot(match: MatchState, slot: PlayerSlot, viaTimeout: boolean)
	if matches[match.id] ~= match or match.room.phase == "Cancelled" or match.phase ~= "Bidding" then
		return
	end
	if match.turnSlot ~= slot then
		return
	end
	if match.highBidder ~= nil then
		resolveRound(match, match.highBidder, match.highBid, viaTimeout)
		return
	end
	match.zeroPasses += 1
	if match.zeroPasses >= 2 then
		resolveRound(match, "NoSale", 0, viaTimeout)
		return
	end
	match.turnSlot = otherSlot(slot)
	local now = Workspace:GetServerTimeNow()
	match.deadline = now + DECISION_SECONDS
	match.roundToken += 1
	broadcastState(match)
	armDecision(match, match.round, match.turnSlot :: PlayerSlot)
end

function armDecision(match: MatchState, round: number, slot: PlayerSlot)
	match.roundToken += 1
	local token = match.roundToken
	if match.timer then
		task.cancel(match.timer)
	end
	match.timer = task.delay(DECISION_SECONDS, function()
		local current = matches[match.id]
		if current ~= match or current.roundToken ~= token or current.round ~= round
			or current.phase ~= "Bidding" or current.room.phase == "Cancelled" then
			return
		end
		current.timer = nil
		passSlot(current, slot, true)
	end)
end

-- Starts a fresh round: reset auction state, set opening turn, broadcast, arm decision timer.
function beginRound(match: MatchState, round: number)
	if matches[match.id] ~= match or match.room.phase == "Cancelled" then return end
	match.round = round
	match.phase = "Bidding"
	match.highBid = 0
	match.highBidder = nil
	match.zeroPasses = 0
	match.turnSlot = if round % 2 == 1 then "PlayerOne" else "PlayerTwo"
	local now = Workspace:GetServerTimeNow()
	match.deadline = now + DECISION_SECONDS
	match.roundToken += 1
	match.room.phase = "Bidding"
	broadcastState(match)
	armDecision(match, round, match.turnSlot :: PlayerSlot)
end

local function handleCommand(player: Player, payload: unknown)
	if player.Parent ~= Players then return end
	local now = os.clock()
	if now - (lastCommands[player] or -math.huge) < 0.15 then return end
	lastCommands[player] = now
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { [string]: unknown }
	local action = data.action
	if action ~= "PlaceBid" and action ~= "Pass" then
		return
	end
	local matchId = data.matchId
	if typeof(matchId) ~= "string" or #matchId > 64 or matchByPlayer[player] ~= matchId then
		return
	end
	local match = matches[matchId]
	if not match then
		return
	end
	local slot = slotOf(match, player)
	if not slot then
		return
	end
	local currentRound = match.round
	local reject = function(reason: string)
		respond(player, match.id, currentRound, false, nil, reason)
	end
	if match.room.phase == "Cancelled" or match.phase ~= "Bidding" or Workspace:GetServerTimeNow() >= match.deadline then
		return reject("El turno ya cerró.")
	end
	if match.turnSlot ~= slot then
		return reject("Espera tu turno.")
	end
	local roundValue = data.round
	if typeof(roundValue) ~= "number" or roundValue % 1 ~= 0 or roundValue < 1 or roundValue > TOTAL_ROUNDS then
		return reject("Ronda inválida.")
	end
	if roundValue ~= match.round then
		return reject("La ronda ya cerró.")
	end
	if action == "Pass" then
		respond(player, match.id, match.round, true, nil, nil)
		passSlot(match, slot, false)
		return
	end
	local amountValue = data.amount
	if typeof(amountValue) ~= "number" or amountValue ~= amountValue or amountValue % 1 ~= 0 then
		return reject("La oferta debe ser un número entero.")
	end
	local amount = amountValue
	if amount < 1 then
		return reject("La oferta mínima es $1.")
	end
	local minimum = if match.highBid == 0 then 1 else match.highBid + 1
	if amount < minimum then
		return reject(if match.highBid == 0 then "La oferta mínima es $1." else "Debes superar la oferta actual ($" .. tostring(match.highBid) .. ").")
	end
	if amount > match.budgets[slot] then
		return reject("No tienes presupuesto suficiente.")
	end
	match.highBid = amount
	match.highBidder = slot
	match.zeroPasses = 0
	match.turnSlot = otherSlot(slot)
	local nowNow = Workspace:GetServerTimeNow()
	match.deadline = nowNow + DECISION_SECONDS
	match.roundToken += 1
	respond(player, match.id, match.round, true, amount, nil)
	broadcastState(match)
	armDecision(match, match.round, match.turnSlot :: PlayerSlot)
end

function AuctionService.startMatch(room: RoomLike): boolean
	if not commandRemote or room.phase ~= "Waiting" or matches[room.id] or matchByPlayer[room.playerOne]
		or room.playerOne.Parent ~= Players then
		return false
	end
	if not room.playerTwo or room.playerTwo == room.playerOne or room.playerTwo.Parent ~= Players or matchByPlayer[room.playerTwo] then
		return false
	end
	local prepared = MatchData.prepareMatchData()
	local shuffled = prepared.characters
	local rolled = prepared.powers
	local characters: { CharacterDefinition } = {}
	local powers: { number } = {}
	for round = 1, TOTAL_ROUNDS do
		local character = shuffled[round]
		local power = rolled[round]
		if character == nil or power == nil then
			warn("AuctionService: MatchData returned fewer than 10 candidates; match cancelled.")
			room.phase = "Cancelled"
			return false
		end
		characters[round] = character
		powers[round] = power
	end

	local match: MatchState = {
		id = room.id,
		room = room,
		playerOne = room.playerOne,
		playerTwo = room.playerTwo,
		budgets = room.budgets,
		characters = characters,
		powers = powers,
		round = 0,
		phase = "Setup",
		deadline = 0,
		highBid = 0,
		highBidder = nil,
		turnSlot = nil,
		zeroPasses = 0,
		teams = { PlayerOne = {}, PlayerTwo = {} },
		timer = nil,
		roundToken = 0,
	}
	matches[match.id] = match
	matchByPlayer[match.playerOne] = match.id
	if match.playerTwo then
		matchByPlayer[match.playerTwo] = match.id
	end
	sendRouting(match, "Start")
	SeatLock.lock(match.playerOne)
	if match.playerTwo then
		SeatLock.lock(match.playerTwo)
	end
	beginRound(match, 1)
	return true
end

function AuctionService.cancelMatch(matchId: string, leaver: Player?)
	if typeof(matchId) ~= "string" then
		return
	end
	local match = matches[matchId]
	if not match then
		return
	end
	match.phase = "Cancelled"
	match.roundToken += 1
	match.room.phase = "Cancelled"
	local compensated: Player? = nil
	if match.playerTwo and leaver and match.round >= rewards.minForfeitRound then
		local remaining = if leaver == match.playerOne then match.playerTwo else match.playerOne
		if remaining.Parent == Players then
			wallet.add(remaining, rewards.forfeit)
			compensated = remaining
		end
	end
	sendRouting(match, "Cancel", leaver, compensated)
	cleanupMatch(match)
end

function AuctionService.init(
	command: RemoteEvent,
	routing: RemoteEvent,
	state: RemoteEvent,
	bidResponse: RemoteEvent,
	reveal: RemoteEvent,
	finished: RemoteEvent,
	finishedCallback: (string) -> ()
)
	assert(commandRemote == nil, "AuctionService already initialized")
	commandRemote = command
	routingRemote = routing
	stateRemote = state
	bidResponseRemote = bidResponse
	revealRemote = reveal
	finishedRemote = finished
	onFinished = finishedCallback
	table.insert(connections, command.OnServerEvent:Connect(function(player: Player, payload: unknown, ...: unknown)
		if select("#", ...) == 0 then
			handleCommand(player, payload)
		end
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		local id = matchByPlayer[player]
		if id then AuctionService.cancelMatch(id, player) end
		lastCommands[player] = nil
	end))
end

function AuctionService.shutdown()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, match in pairs(matches) do
		match.phase = "Cancelled"
		match.roundToken += 1
		if match.timer then
			task.cancel(match.timer)
			match.timer = nil
		end
	end
	table.clear(matches)
	table.clear(matchByPlayer)
	table.clear(lastCommands)
	commandRemote = nil
	routingRemote = nil
	stateRemote = nil
	bidResponseRemote = nil
	revealRemote = nil
	finishedRemote = nil
	onFinished = nil
end

return table.freeze(AuctionService)
