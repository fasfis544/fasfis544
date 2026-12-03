--!strict
-- Recompensa por ganar una partida: el servidor sortea un meme segun su rareza.
-- El cliente solo dibuja la ruleta hasta el meme que el servidor ya decidio.
-- La coleccion de memes ganados se guarda con DataStore para que persista.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local catalog = require(ReplicatedStorage:WaitForChild("CharacterCatalog"))

local RewardOdds = require(ReplicatedStorage:WaitForChild("RewardOdds"))
local BoostService = require(script.Parent.BoostService)
local wallet = require(script.Parent.WalletService)
local rewards = require(ReplicatedStorage.MatchRewards)

local STORE_NAME = "MemeDraftWiki"
local STORE_VERSION = "v1"

local RewardService = {}

local owned: { [Player]: { string } } = {}
local connections: { RBXScriptConnection } = {}
local retrying: { [Player]: boolean } = {}
local lastWikiRequest: { [Player]: number } = {}
local rng = Random.new()
local store = DataStoreService:GetDataStore(STORE_NAME, STORE_VERSION)

local function networkFolder(): Folder
	local network = ReplicatedStorage:FindFirstChild("AnimeDraftDuel")
	if not network then
		network = Instance.new("Folder")
		network.Name = "AnimeDraftDuel"
		network.Parent = ReplicatedStorage
	end
	return network :: Folder
end

local function ensureRemote(name: string): RemoteEvent
	local network = networkFolder()
	local existing = network:FindFirstChild(name)
	if existing then
		return existing :: RemoteEvent
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = network
	return remote
end

local function merge(list: { string }, extra: { string })
	local seen: { [string]: boolean } = {}
	for _, id in ipairs(list) do
		seen[id] = true
	end
	for _, id in ipairs(extra) do
		if not seen[id] then
			table.insert(list, id)
			seen[id] = true
		end
	end
end

local function sendWiki(player: Player)
	local list = owned[player]
	if not list then
		return
	end
	-- Porcentaje para el cartel sobre la cabeza; ignora ids que ya no existen.
	local seen: { [string]: boolean } = {}
	local count = 0
	for _, id in ipairs(list) do
		if not seen[id] and catalog.getById(id) then
			seen[id] = true
			count += 1
		end
	end
	player:SetAttribute("WikiPercent", math.floor(count / #catalog.all * 100 + 0.5))
	if count == #catalog.all and count > 0 and player.Parent == Players then wallet.completeWiki(player) end
	local remote = ensureRemote("WikiUpdate")
	if player.Parent == Players then
		remote:FireClient(player, { ownedIds = list })
	end
end

local function savePlayer(player: Player)
	local list = owned[player]
	if not list then
		return
	end
	-- UpdateAsync mezcla con lo guardado: dos guardados simultáneos no se pisan.
	for attempt = 1, 3 do
		local ok = pcall(function()
			return store:UpdateAsync("u_" .. tostring(player.UserId), function(raw)
				local nextIds: { string } = {}
				local seen: { [string]: boolean } = {}
				if typeof(raw) == "table" and typeof(raw.ids) == "table" then
					for _, id in ipairs(raw.ids :: { unknown }) do
						if typeof(id) == "string" and catalog.getById(id) and not seen[id] then
							seen[id] = true
							table.insert(nextIds, id)
						end
					end
				end
				for _, id in ipairs(list) do
					if typeof(id) == "string" and catalog.getById(id) and not seen[id] then
						seen[id] = true
						table.insert(nextIds, id)
					end
				end
				return { ids = nextIds }
			end)
		end)
		if ok then
			return
		end
		task.wait(1)
	end
end

local function loadPlayer(player: Player)
	-- Se usa la lista que ya haya en memoria: si el jugador gano algo antes de
	-- terminar la carga, ese meme no se pierde.
	local list = owned[player]
	if not list then
		list = {}
		owned[player] = list
	end
	for attempt = 1, 3 do
		local ok, data = pcall(function()
			return store:GetAsync("u_" .. tostring(player.UserId))
		end)
		if ok then
			if typeof(data) == "table" and typeof(data.ids) == "table" then
				local before = #list
				merge(list, data.ids)
				if #list ~= before then
					-- Habia memes ganados que no estaban en el store: se guardan.
					task.spawn(function()
						savePlayer(player)
					end)
				end
			end
			sendWiki(player)
			-- UpdateAsync ya mezcla, pero un borrado nunca se revierte: si la
			-- lectura falló y luego se guarda, se conserva lo que había.
			return
		end
		task.wait(1)
	end
	if retrying[player] then
		return
	end
	-- No se pudo leer la wiki: se reintenta en segundo plano para no mostrarla vacía.
	retrying[player] = true
	task.spawn(function()
		for attempt = 1, 10 do
			task.wait(5)
			if player.Parent ~= Players then
				break
			end
			local ok, data = pcall(function()
				return store:GetAsync("u_" .. tostring(player.UserId))
			end)
			if ok then
				if typeof(data) == "table" and typeof(data.ids) == "table" then
					local before = #list
					merge(list, data.ids)
					if #list ~= before then
						task.spawn(function()
							savePlayer(player)
						end)
					end
				end
				sendWiki(player)
				break
			end
		end
		retrying[player] = nil
	end)
end
local function pickRarity(player: Player): string
	local weights = RewardOdds.weights(BoostService.hasLuck(player))
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = rng:NextNumber(0, total)
	local accumulated = 0
	for rarity, weight in weights do
		accumulated += weight
		if roll <= accumulated then
			return rarity
		end
	end
	return "Common"
end

-- Prefiere un meme que el jugador todavia no tiene, para que la wiki crezca.
local function pickCharacter(rarity: string, player: Player): string?
	local fresh: { string } = {}
	local repeated: { string } = {}
	local list = owned[player] or {}
	local has: { [string]: boolean } = {}
	for _, id in ipairs(list) do
		has[id] = true
	end
	for _, character in ipairs(catalog.all) do
		if character.rarity == rarity then
			if has[character.id] then
				table.insert(repeated, character.id)
			else
				table.insert(fresh, character.id)
			end
		end
	end
	local pool = if #fresh > 0 then fresh else repeated
	if #pool == 0 then
		return nil
	end
	return pool[rng:NextInteger(1, #pool)]
end

function RewardService.getOwned(player: Player): { string }
	return owned[player] or {}
end

-- Sortea el meme y se lo pasa al cliente (ruleta) + actualiza su wiki.
function RewardService.grant(player: Player): string?
	local rarity = pickRarity(player)
	local characterId = pickCharacter(rarity, player)
	if not characterId then
		return nil
	end
	local list = owned[player]
	if not list then
		list = {}
		owned[player] = list
	end
	local alreadyOwned = false
	for _, id in ipairs(list) do
		if id == characterId then
			alreadyOwned = true
			break
		end
	end
	if not alreadyOwned then
		table.insert(list, characterId)
	end
	local rewardRemote = ensureRemote("RouletteReward")
	if player.Parent == Players then
		local refund = if alreadyOwned then rewards.duplicates[rarity] else 0
		if refund > 0 then wallet.add(player, refund) end
		rewardRemote:FireClient(player, { characterId = characterId, rarity = rarity, owned = alreadyOwned, refund = refund })
		sendWiki(player)
	end
	-- Se guarda siempre: la carga puede todavia no haber terminado.
	task.spawn(function()
		savePlayer(player)
	end)
	return characterId
end

-- Ruleta paga: mismo sorteo que la victoria, sin abrir la pantalla de fin de partida.
function RewardService.grantPaid(player: Player): { characterId: string, rarity: string, owned: boolean }?
	local rarity = pickRarity(player)
	local characterId = pickCharacter(rarity, player)
	if not characterId then
		return nil
	end
	local list = owned[player]
	if not list then
		list = {}
		owned[player] = list
	end
	local alreadyOwned = false
	for _, id in ipairs(list) do
		if id == characterId then
			alreadyOwned = true
			break
		end
	end
	if not alreadyOwned then
		table.insert(list, characterId)
	end
	sendWiki(player)
	task.spawn(function()
		savePlayer(player)
	end)
	return { characterId = characterId, rarity = rarity, owned = alreadyOwned }
end

function RewardService.init()
	local wikiRequest = ensureRemote("WikiRequest")
	ensureRemote("WikiUpdate")
	ensureRemote("RouletteReward")
	table.insert(connections, wikiRequest.OnServerEvent:Connect(function(player: Player)
		if player.Parent ~= Players then return end
		local now = os.clock()
		if now - (lastWikiRequest[player] or -math.huge) < 2 then return end
		lastWikiRequest[player] = now
		sendWiki(player)
	end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(function()
			loadPlayer(player)
		end)
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		savePlayer(player)
		owned[player] = nil
		retrying[player] = nil
		lastWikiRequest[player] = nil
	end))
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			loadPlayer(player)
		end)
	end
end

function RewardService.shutdown()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayer(player)
	end
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
end

return table.freeze(RewardService)
