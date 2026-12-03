--!strict
-- Venta de monedas con Robux (Developer Products).
-- El cliente solo pide el prompt; el saldo lo acredita ProcessReceipt en el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local WalletService = require(script.Parent.WalletService)
local CoinPacks = require(ReplicatedStorage:WaitForChild("CoinPacks"))

local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local function remote(name: string, className: string): any
	local existing = network:FindFirstChild(name)
	if existing then assert(existing.ClassName == className) return existing end
	local object = Instance.new(className)
	object.Name, object.Parent = name, network
	return object
end
local snapshot = remote("CoinShopSnapshot", "RemoteFunction") :: RemoteFunction
local purchase = remote("CoinPackPurchase", "RemoteEvent") :: RemoteEvent
local feedback = remote("CoinShopFeedback", "RemoteEvent") :: RemoteEvent

local PRICE_TTL = 300
local priceCache: { [number]: { price: number?, at: number } } = {}
-- Cooldowns separados: abrir la tienda no debe bloquear la primera compra.
local lastSnapshot: { [Player]: number } = {}
local lastPurchase: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}

local function offer(id: string): any
	local pack = CoinPacks.get(id)
	if not pack then return nil end
	local result = { id = id, coins = pack.coins, label = pack.label, note = pack.note, price = 0, available = false }
	if pack.productId <= 0 then return result end
	local cached = priceCache[pack.productId]
	if cached and os.clock() - cached.at < PRICE_TTL then
		if cached.price then result.price, result.available = cached.price, true end
		return result
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(pack.productId, Enum.InfoType.Product)
	end)
	if ok and info and info.IsForSale and typeof(info.PriceInRobux) == "number" then
		result.price, result.available = info.PriceInRobux, true
		priceCache[pack.productId] = { price = info.PriceInRobux, at = os.clock() }
	else
		priceCache[pack.productId] = { at = os.clock() }
	end
	return result
end

snapshot.OnServerInvoke = function(player: Player)
	-- Se usa una sola vez por apertura de la tienda: sin spam de peticiones.
	local now = os.clock()
	if now - (lastSnapshot[player] or -math.huge) < 0.8 then return nil end
	lastSnapshot[player] = now
	local list = {}
	for _, id in CoinPacks.order do
		local pack = offer(id)
		if pack then table.insert(list, pack) end
	end
	return { packs = list, configured = CoinPacks.configured() }
end

table.insert(connections, purchase.OnServerEvent:Connect(function(player: Player, id: unknown)
	if typeof(id) ~= "string" then return end
	local now = os.clock()
	if now - (lastPurchase[player] or -math.huge) < 1.5 then
		feedback:FireClient(player, "Esperá un momento antes de comprar otra vez.")
		return
	end
	lastPurchase[player] = now
	local pack = CoinPacks.get(id)
	if not pack then return end
	if not offer(id).available then
		feedback:FireClient(player, "Los packs todavía no están a la venta.")
		return
	end
	if player:GetAttribute("SeatLocked") then
		feedback:FireClient(player, "Terminá la partida para comprar.")
		return
	end
	local ok = pcall(function()
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end)
	if not ok then feedback:FireClient(player, "No se pudo abrir la compra. Intentá de nuevo.") end
end))

-- Roblox reintenta el recibo si devolvemos NotProcessedYet, así que la
-- acreditación es idempotente por PurchaseId dentro del registro del saldo.
MarketplaceService.ProcessReceipt = function(receipt: any): Enum.ProductPurchaseDecision
	local _, pack = CoinPacks.byProduct(receipt.ProductId)
	if not pack then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not player:IsDescendantOf(Players) then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local ok, message = WalletService.grantPurchase(player, pack.coins, receipt.PurchaseId)
	if not ok then
		warn("Compra " .. tostring(receipt.PurchaseId) .. " sin acreditar: " .. tostring(message))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	feedback:FireClient(player, "+" .. tostring(pack.coins) .. " MONEDAS DE TIENDA ACREDITADAS", true)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
	lastSnapshot[player], lastPurchase[player] = nil, nil
end))

script.Destroying:Connect(function()
	snapshot.OnServerInvoke = nil
	MarketplaceService.ProcessReceipt = nil
	for _, connection in connections do connection:Disconnect() end
end)
