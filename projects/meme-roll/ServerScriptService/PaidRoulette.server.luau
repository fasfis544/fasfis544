--!strict
-- Ruleta de memes paga: el servidor cobra las monedas y sortea el meme.
-- El cliente solo pide la tirada y dibuja la animacion.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WalletService = require(script.Parent.WalletService)
local RewardService = require(script.Parent.RewardService)

local SPIN_PRICE = 100
local SPIN_COOLDOWN = 1.5
-- Si el meme ya estaba en la wiki, la tirada devuelve monedas según su rareza.
local DUPLICATE_REFUND = require(ReplicatedStorage.MatchRewards).duplicates

local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel") :: Folder

local function remote(name: string, className: string): any
	local existing = network:FindFirstChild(name)
	if existing then
		assert(existing.ClassName == className, "Unexpected remote type: " .. name)
		return existing
	end
	local object = Instance.new(className)
	object.Name, object.Parent = name, network
	return object
end

local spin = remote("PaidRouletteRoll", "RemoteEvent") :: RemoteEvent
local rolling: {[Player]: boolean} = {}

local lastSpin: { [Player]: number } = {}

local function reject(player: Player, reason: string)
	return { ok = false, coins = WalletService.get(player), reason = reason }
end

local function roll(player: Player)
	if player.Parent ~= Players then
		return { ok = false, coins = 0, reason = "Jugador no válido." }
	end
	if player:GetAttribute("SeatLocked") then
		return reject(player, "Terminá la partida para girar.")
	end
	local now = os.clock()
	if now - (lastSpin[player] or -math.huge) < SPIN_COOLDOWN then
		return reject(player, "Esperá un momento antes de girar otra vez.")
	end
	lastSpin[player] = now
	local paid, spendMessage = WalletService.spend(player, SPIN_PRICE)
	if not paid then
		return reject(player, spendMessage)
	end
	local ok, reward = pcall(RewardService.grantPaid, player)
	if not ok or typeof(reward) ~= "table" then
		-- Si el sorteo falla, se devuelve el cobro.
		WalletService.add(player, SPIN_PRICE)
		warn("PaidRoulette: sorteo fallido, monedas devueltas.", reward)
		return reject(player, "No se pudo completar la tirada. Te devolvimos las monedas.")
	end
	-- Si el meme ya estaba en la wiki, se acredita una compensacion por rareza.
	local refund = 0
	if reward.owned then
		refund = DUPLICATE_REFUND[reward.rarity] or DUPLICATE_REFUND.Common
		WalletService.add(player, refund)
	end
	return {
		ok = true,
		characterId = reward.characterId,
		rarity = reward.rarity,
		owned = reward.owned,
		refund = refund,
		coins = WalletService.get(player),
	}
end

-- El cliente envía una solicitud vacía; solo el servidor cobra y elige el premio.
local rollConnection = spin.OnServerEvent:Connect(function(player: Player, ...: any)
	if select("#", ...) ~= 0 or rolling[player] or player.Parent ~= Players then return end
	rolling[player] = true
	local ok, result = pcall(roll,player)
	rolling[player] = nil
	if player.Parent == Players then
		spin:FireClient(player, if ok then result else reject(player,"No se pudo completar la tirada."))
	end
end)
Players.PlayerRemoving:Connect(function(player: Player)
	rolling[player] = nil
	lastSpin[player] = nil
end)

script.Destroying:Connect(function()
	rollConnection:Disconnect()
end)
