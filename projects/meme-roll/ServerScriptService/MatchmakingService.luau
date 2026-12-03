--!strict

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Types)
local reservations = require(script.Parent.TableReservations)

export type MatchRoom = {
	id: string,
	playerOne: Player,
	playerTwo: Player,
	budgets: { [Types.PlayerSlot]: number },
	phase: Types.MatchPhase,
}

export type ClosingConnection = { Disconnect: (ClosingConnection) -> () }

local MatchmakingService = {}
local queue: { Player } = {}
local preferredTables: { [Player]: string } = {}
local rooms: { [string]: MatchRoom } = {}
local roomByPlayer: { [Player]: string } = {}
local lastRequests: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local lastMatches: { [string]: { players: { Player }, at: number, accepted: { [Player]: boolean } } } = {}
local REMATCH_SECONDS = 60
local stateRemote: RemoteEvent? = nil
local matchReady = Instance.new("BindableEvent")
local matchClosed = Instance.new("BindableEvent")
local closingCallbacks: { [ClosingConnection]: (MatchRoom, Player?) -> () } = {}
local closingRooms: { [string]: boolean } = {}

function MatchmakingService.getRoom(player: Player): MatchRoom?
	local id = roomByPlayer[player]
	return if id then rooms[id] else nil
end

function MatchmakingService.getQueueCount(): number
	return #queue
end

function MatchmakingService.sendStatus(player: Player, message: string?)
	local remote = stateRemote
	if not remote or player.Parent ~= Players then return end
	local room = MatchmakingService.getRoom(player)
	local position = table.find(queue, player) or 0
	local opponent: Player? = nil
	if room then opponent = if room.playerOne == player then room.playerTwo else room.playerOne end
	local snapshot: Types.LobbySnapshot = {
		status = if room then "Matched" else if position > 0 then "Queued" else "Idle",
		waitingPlayers = #queue,
		queuePosition = position,
		matchId = if room then room.id else nil,
		opponentName = if opponent then opponent.DisplayName else nil,
		budget = if room then room.budgets[if room.playerOne == player then "PlayerOne" else "PlayerTwo"] else 20,
		message = message,
	}
	remote:FireClient(player, snapshot)
end

local function publishQueue()
	for _,player in ipairs(Players:GetPlayers()) do MatchmakingService.sendStatus(player) end
end

local function removeFromQueue(player: Player)
	preferredTables[player] = nil
	local index = table.find(queue, player)
	if index then table.remove(queue, index) end
end

local function createRoom(first: Player, second: Player, preferred: string?): boolean
	local id = HttpService:GenerateGUID(false)
	if not reservations.reserve(id, first, second, preferred) then return false end
	removeFromQueue(first)
	removeFromQueue(second)
	local room: MatchRoom = {
		id = id, playerOne = first, playerTwo = second,
		budgets = { PlayerOne = 20, PlayerTwo = 20 }, phase = "Waiting",
	}
	rooms[room.id] = room
	roomByPlayer[first] = room.id
	roomByPlayer[second] = room.id
	matchReady:Fire(room)
	return true
end

local function pairWaitingPlayers()
	for index = #queue, 1, -1 do
		local player = queue[index]
		if player.Parent ~= Players or roomByPlayer[player] then table.remove(queue, index) end
	end
	for _, first in table.clone(queue) do
		if roomByPlayer[first] then continue end
		for _, second in queue do
			local a, b = preferredTables[first], preferredTables[second]
			if first ~= second and (not a or not b or a == b) and createRoom(first, second, a or b) then break end
		end
	end
end

local function closeRoom(room: MatchRoom, leaver: Player?)
	if rooms[room.id] ~= room or closingRooms[room.id] then return end
	closingRooms[room.id] = true
	if room.phase ~= "Finished" then room.phase = "Cancelled" end
	-- Synchronous hooks: deferred BindableEvents cannot guarantee this ordering.
	for _, callback in pairs(closingCallbacks) do
		local ok, message = pcall(callback, room, leaver)
		if not ok then warn("Match closing failed: " .. tostring(message)) end
	end
	if room.phase == "Finished" and room.playerTwo then
		lastMatches[room.id] = { players = { room.playerOne, room.playerTwo }, at = os.clock(), accepted = {} }
	end
	rooms[room.id] = nil
	if roomByPlayer[room.playerOne] == room.id then roomByPlayer[room.playerOne] = nil end
	if room.playerTwo and roomByPlayer[room.playerTwo] == room.id then roomByPlayer[room.playerTwo] = nil end
	closingRooms[room.id] = nil
	matchClosed:Fire(room, leaver)
	reservations.release(room.id)
end

function MatchmakingService.leave(player: Player)
	removeFromQueue(player)
	local room = MatchmakingService.getRoom(player)
	if room then closeRoom(room, player) end
	publishQueue()
end

function MatchmakingService.finishMatch(matchId: string)
	local room = rooms[matchId]
	if not room or room.phase ~= "Finished" then return end
	closeRoom(room, nil)
	publishQueue()
end

local function canJoin(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return player.Parent == Players and root ~= nil and root:IsA("BasePart")
		and humanoid ~= nil and humanoid.Health > 0 and root.Position.Magnitude <= 150
end

-- Revancha: si los dos jugadores la aceptan dentro del plazo, se arma otra mesa.
function MatchmakingService.requestRematch(player: Player, matchId: string): (boolean, string)
	for id, offer in lastMatches do
		if os.clock() - offer.at > REMATCH_SECONDS then lastMatches[id] = nil end
	end
	local offer = lastMatches[matchId]
	if not offer then return false, "La revancha ya expiró." end
	if not table.find(offer.players, player) then return false, "No jugaste esa partida." end
	if MatchmakingService.getRoom(player) then return false, "Ya estás en una partida." end
	local other: Player? = nil
	for _, candidate in offer.players do
		if candidate ~= player then other = candidate end
	end
	if not other or other.Parent ~= Players then return false, "Tu rival ya se fue." end
	if MatchmakingService.getRoom(other) then return false, "Tu rival ya está en otra partida." end
	if not canJoin(player) or not canJoin(other) then return false, "Volvé al lobby para la revancha." end
	offer.accepted[player] = true
	if offer.accepted[other] then
		if not createRoom(offer.players[1], offer.players[2], nil) then
			return false, "No hay mesa libre para la revancha."
		end
		lastMatches[matchId] = nil
		return true, "¡Revancha!"
	end
	return true, "Esperando a tu rival..."
end

function MatchmakingService.handleRequest(player: Player, payload: unknown, preferred: string?)
	if player.Parent ~= Players then return end
	local now = os.clock()
	if now - (lastRequests[player] or -math.huge) < 0.35 then return end
	lastRequests[player] = now
	if typeof(payload) ~= "table" then return end
	local data = payload :: { [string]: unknown }
	local action = data.action
	if action == "Status" then MatchmakingService.sendStatus(player) return end
	if action == "Leave" then
		if data.matchId ~= nil then
			local room = MatchmakingService.getRoom(player)
			if typeof(data.matchId) ~= "string" or not room or data.matchId ~= room.id then return end
		end
		MatchmakingService.leave(player)
		return
	end
	if action == "Rematch" then
		if typeof(data.matchId) ~= "string" then return end
		local _, message = MatchmakingService.requestRematch(player, data.matchId)
		MatchmakingService.sendStatus(player, message)
		publishQueue()
		return
	end
	if action ~= "Join" then return end
	if MatchmakingService.getRoom(player) then MatchmakingService.sendStatus(player) return end
	if not canJoin(player) then MatchmakingService.sendStatus(player, "Volvé al lobby para buscar rival.") return end
	preferredTables[player] = preferred
	if not table.find(queue, player) then table.insert(queue, player) end
	pairWaitingPlayers()
	publishQueue()
end

function MatchmakingService.onMatchReady(callback: (MatchRoom) -> ()): RBXScriptConnection
	return matchReady.Event:Connect(callback)
end

function MatchmakingService.onMatchClosed(callback: (MatchRoom, Player?) -> ()): RBXScriptConnection
	return matchClosed.Event:Connect(callback)
end

-- Closing callbacks must not yield; rooms are still mapped during this call.
function MatchmakingService.onMatchClosing(callback: (MatchRoom, Player?) -> ()): ClosingConnection
	local connection: ClosingConnection = {
		Disconnect = function(self: ClosingConnection) closingCallbacks[self] = nil end,
	}
	closingCallbacks[connection] = callback
	return connection
end

function MatchmakingService.init(requestRemote: RemoteEvent, snapshotRemote: RemoteEvent)
	assert(stateRemote == nil, "Matchmaking already initialized")
	stateRemote = snapshotRemote
	task.spawn(function()
		while stateRemote do
			task.wait(2)
			if stateRemote and #queue >= 2 then
				local before = #queue
				pairWaitingPlayers()
				if #queue ~= before then publishQueue() end
			end
		end
	end)
	table.insert(connections, requestRemote.OnServerEvent:Connect(function(player: Player, payload: unknown, ...: unknown)
		if select("#", ...) == 0 then MatchmakingService.handleRequest(player, payload) end
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		MatchmakingService.leave(player)
		lastRequests[player] = nil
		for id, offer in lastMatches do
			if offer.players[1] == player or offer.players[2] == player then lastMatches[id] = nil end
		end
	end))
end

function MatchmakingService.shutdown()
	for id in rooms do reservations.release(id) end
	table.clear(preferredTables)
	for _,connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
	table.clear(queue)
	table.clear(rooms)
	table.clear(roomByPlayer)
	table.clear(lastRequests)
	table.clear(lastMatches)
	stateRemote = nil
	matchReady:Destroy()
	matchClosed:Destroy()
	table.clear(closingCallbacks)
	table.clear(closingRooms)
end

return table.freeze(MatchmakingService)
