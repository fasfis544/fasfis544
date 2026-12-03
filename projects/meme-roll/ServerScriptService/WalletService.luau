--!strict
-- Saldo de monedas persistente (DataStore). El servidor es el dueno del saldo:
-- el cliente solo lee el atributo "Coins" para mostrarlo.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local transactions = require(script.Parent.WalletTransactions)

local STORE_NAME = "MemeDraftWallet"
local STORE_VERSION = "v1"

local WalletService = {}

-- Saldo guardado (de sesiones anteriores) y monedas juntadas en esta sesion.
local stored: { [Player]: number } = {}
local collected: { [Player]: number } = {}
local loaded: { [Player]: boolean } = {}
local profiles: { [Player]: any } = {}
local pendingDaily: { [Player]: number } = {}
local pendingWiki: { [Player]: boolean } = {}
local sequences: { [Player]: number } = {}
local flights: { [Player]: transactions.Packet } = {}
local saving: { [Player]: boolean } = {}
local sessions: { [Player]: string } = {}
local loading: { [Player]: boolean } = {}
local running = false
local connections: { RBXScriptConnection } = {}
local store = DataStoreService:GetDataStore(STORE_NAME, STORE_VERSION)

local function key(player: Player): string
	return "u_" .. tostring(player.UserId)
end

local function refreshAttribute(player: Player)
	local flight = flights[player]
	local total = (stored[player] or 0) + (collected[player] or 0) + (if flight then flight.delta else 0)
	player:SetAttribute("Coins", total)
	player:SetAttribute("ShopCoins", WalletService.getPurchased(player))
	player:SetAttribute("WalletReady", loaded[player] == true)
	local profile = profiles[player]
	if profile then
		player:SetAttribute("EquippedChair", profile.equippedChair)
		player:SetAttribute("LastDailyDuelDay", profile.lastDailyDay)
		player:SetAttribute("WikiRewardClaimed", profile.wikiRewardClaimed == true)
	end
	return total
end

-- Si el lease lo tiene otra sesión (o una escritura fue rechazada), se reintenta
-- en segundo plano hasta que expire en vez de dejar al jugador sin saldo.
local CLAIM_RETRY_SECONDS = 60
local retryTokens: { [Player]: number } = {}
local retryClaim: (Player, string) -> ()

local function savePlayer(player: Player, action: string?, chairId: string?, receiptId: string?, purchasedCoins: number?, charge: number?): (boolean, string)
	if not loaded[player] then return false, "El saldo todavía no está cargado. Reintentá en un momento." end
	local deadline = os.clock() + 12
	while saving[player] do
		if os.clock() > deadline then return false, "Hay otro guardado en curso. Reintentá." end
		task.wait(0.05)
	end
	if not loaded[player] then return false, "El jugador ya salió del servidor." end
	saving[player] = true
	local function commit(): (boolean, string)
		local packet = flights[player]
		if not packet then return true, "Guardado" end
		for attempt = 1, 3 do
			local allowed = true
			local success = true
			local message = "Guardado"
			local ok, data = pcall(function()
				return store:UpdateAsync(key(player), function(raw)
					local nextData, leaseAllowed, actionSuccess, actionMessage = transactions.apply(raw, packet)
					allowed, success, message = leaseAllowed, actionSuccess, actionMessage
					return nextData
				end)
			end)
			if ok and data then
				if not allowed then
					-- Otra sesion tomo el saldo: no se escribe nada para no pisarlo.
					loaded[player] = false
					player:SetAttribute("WalletReady", false)
					warn("Saldo bloqueado: otra sesion tiene el registro de " .. player.Name)
					retryClaim(player, packet.session)
					return false, "Otra sesión tiene tu saldo. Cerrá y volvé a entrar."
				end
				profiles[player], stored[player], flights[player] = data, data.coins, nil
				refreshAttribute(player)
				-- success=false es una operacion rechazada (saldo, duplicado), no una
				-- perdida de lease: el monedero sigue activo con el saldo real.
				return success, message
			end
			task.wait(attempt * 0.4)
		end
		return false, "No se pudo confirmar el guardado. Reintentá; no se duplicará el cobro."
	end
	if flights[player] then
		commit()
		if flights[player] then saving[player] = nil return false, "Guardado pendiente. Reintentá en un momento." end
	end
	if not loaded[player] then saving[player] = nil return false, "No se pudo cargar el saldo." end
	local ok, message = true, "Guardado"
	if action or receiptId or charge or pendingDaily[player] or pendingWiki[player] or (collected[player] or 0) ~= 0 then
		sequences[player] = (sequences[player] or 0) + 1
		flights[player] = {
			session = sessions[player], sequence = sequences[player], delta = collected[player] or 0,
			action = action, chairId = chairId, receipt = receiptId, purchasedCoins = purchasedCoins, charge = charge,
			dailyDay = pendingDaily[player], wikiComplete = pendingWiki[player],
		}
		pendingDaily[player], pendingWiki[player] = nil, nil
		collected[player] = 0
		ok, message = commit()
		-- Si no se confirmó el cobro, no habrá premio. Al reintentar se anula
		-- el débito incluso si el primer UpdateAsync llegó a confirmarse.
		if charge and flights[player] then
			flights[player].cancelCharge = true
		end
	end
	saving[player] = nil
	return ok, message
end

local function applyLoaded(player: Player, dataLoaded: any)
	loading[player] = nil
	profiles[player], stored[player] = dataLoaded, dataLoaded.coins
	loaded[player] = true
	player:SetAttribute("WalletBlocked", false)
	refreshAttribute(player)
	-- Si había monedas o un cobro esperando, se escriben ahora que hay lease.
	if (collected[player] or 0) ~= 0 or flights[player] or pendingDaily[player] or pendingWiki[player] then
		task.spawn(function()
			savePlayer(player)
		end)
	end
end

retryClaim = function(player: Player, session: string)
	if loading[player] then return end
	loading[player] = true
	local token = (retryTokens[player] or 0) + 1
	retryTokens[player] = token
	task.spawn(function()
		local deadline = os.clock() + CLAIM_RETRY_SECONDS
		local pause = 1
		local record: any = nil
		while running and player.Parent == Players and os.clock() < deadline do
			task.wait(pause)
			pause = math.min(pause * 1.5, 8)
			if not running or player.Parent ~= Players or os.clock() >= deadline then
				break
			end
			local ok, data = pcall(function()
				return store:UpdateAsync(key(player), function(raw)
					return transactions.claim(raw, session, os.time())
				end)
			end)
			if retryTokens[player] ~= token then return end
			if ok and data then
				record = data
				break
			end
		end
		if retryTokens[player] ~= token then return end
		loading[player] = nil
		if record and player.Parent == Players then
			warn("Saldo recuperado de " .. player.Name .. " tras esperar el lease.")
			applyLoaded(player, record)
			return
		end
		if record then
			-- Se fue justo cuando se recuperó: se libera para la próxima sesión.
			pcall(function()
				store:UpdateAsync(key(player), function(raw) return transactions.release(raw, session) end)
			end)
			return
		end
		if player.Parent == Players then
			player:SetAttribute("WalletBlocked", true)
			warn("No se pudo recuperar el saldo de " .. player.Name .. "; se reintentará al volver a entrar.")
		end
	end)
end

local function loadPlayer(player: Player)
	if loaded[player] or loading[player] then
		return
	end
	loading[player] = true
	sessions[player] = sessions[player] or HttpService:GenerateGUID(false)
	local session = sessions[player]
	local dataLoaded: any = nil
	local blocked = false
	for attempt = 1, 3 do
		local ok, data = pcall(function()
			return store:UpdateAsync(key(player), function(raw)
				return transactions.claim(raw, session, os.time())
			end)
		end)
		if ok and data then
			dataLoaded = data
			break
		end
		if ok then blocked = true end
		task.wait(1)
	end
	if not dataLoaded then
		loading[player] = nil
		player:SetAttribute("WalletReady", false)
		if blocked then
			warn("Saldo ocupado por otra sesion de " .. player.Name .. "; se reintenta en segundo plano.")
		else
			warn("No se pudo cargar el saldo; se reintenta en segundo plano para no perder datos.")
		end
		retryClaim(player, session)
		return
	end
	if player.Parent ~= Players and (collected[player] or 0) == 0 then
		-- Se fue antes de terminar: se libera para que la proxima sesion pueda entrar.
		loading[player] = nil
		pcall(function()
			store:UpdateAsync(key(player), function(raw) return transactions.release(raw, session) end)
		end)
		return
	end
	applyLoaded(player, dataLoaded)
end

function WalletService.get(player: Player): number
	return (stored[player] or 0) + (collected[player] or 0) + (if flights[player] then flights[player].delta else 0)
end

function WalletService.getPurchased(player: Player): number
	local profile = profiles[player]
	return if profile then profile.purchasedCoins else 0
end

-- Suma monedas al saldo y lo guarda.
function WalletService.add(player: Player, amount: number): number
	assert(typeof(amount) == "number" and amount == amount and amount >= 0 and amount <= 1000000 and amount % 1 == 0, "Invalid coin award")
	collected[player] = (collected[player] or 0) + amount
	local total = refreshAttribute(player)
	if loaded[player] then
		task.spawn(function()
			savePlayer(player)
		end)
	end
	return total
end

-- Cobra monedas. El servidor decide: el cliente solo pide.
function WalletService.completeDailyDuel(player: Player)
	local day = math.floor(os.time() / 86400)
	local profile = profiles[player]
	if profile and profile.lastDailyDay == day then return end
	pendingDaily[player] = day
	if loaded[player] then task.defer(savePlayer, player) end
end

function WalletService.completeWiki(player: Player)
	local profile = profiles[player]
	if pendingWiki[player] or (profile and profile.wikiRewardClaimed) then return end
	pendingWiki[player] = true
	if loaded[player] then task.defer(savePlayer, player) end
end

function WalletService.spend(player: Player, amount: number): (boolean, string)
	assert(typeof(amount) == "number" and amount == amount and amount > 0 and amount <= 1000000 and amount % 1 == 0, "Invalid coin charge")
	return savePlayer(player, nil, nil, nil, nil, amount)
end

function WalletService.getChairState(player: Player)
	local data = profiles[player]
	return { ready = loaded[player] == true, coins = WalletService.get(player), shopCoins = WalletService.getPurchased(player), owned = if data then table.clone(data.chairs) else {}, equipped = if data then data.equippedChair else "" }
end

function WalletService.chairAction(player: Player, action: string, chairId: string?): (boolean, string)
	return savePlayer(player, action, chairId)
end

-- Acredita una compra de Robux. El recibo queda guardado junto al saldo, así un
-- reintento de Roblox no paga dos veces.
function WalletService.grantPurchase(player: Player, coins: number, receiptId: string): (boolean, string)
	assert(typeof(coins) == "number" and coins == coins and coins > 0 and coins <= 1000000 and coins % 1 == 0, "Invalid purchase")
	assert(typeof(receiptId) == "string" and #receiptId > 0 and #receiptId <= 128, "Invalid receipt")
	return savePlayer(player, nil, nil, receiptId, coins)
end

-- Restauración manual del saldo (solo servidor, para soporte).
function WalletService.setExact(player: Player, amount: number): (boolean, string)
	assert(typeof(amount) == "number" and amount == amount and amount >= 0 and amount <= 1000000 and amount % 1 == 0, "Invalid balance")
	if not loaded[player] then return false, "El saldo todavía no está cargado." end
	local deadline = os.clock() + 12
	while saving[player] do
		if os.clock() > deadline then return false, "Guardado en curso. Reintentá." end
		task.wait(0.05)
	end
	local session = sessions[player]
	local ok, data = pcall(function()
		return store:UpdateAsync(key(player), function(raw)
			local record = transactions.claim(raw, session, os.time())
			if not record then return nil end
			record.coins, record.lease = amount, { session = session, at = os.time() }
			return record
		end)
	end)
	if not ok or not data then return false, "No se pudo restaurar el saldo." end
	profiles[player], stored[player], collected[player], flights[player] = data, data.coins, 0, nil
	refreshAttribute(player)
	return true, "Saldo restaurado a " .. tostring(amount) .. "."
end

local function forgetPlayer(player: Player)
	-- Cancela cualquier reintento de carga en curso para esta sesión.
	retryTokens[player] = (retryTokens[player] or 0) + 1
	loading[player] = nil
	if saving[player] then
		-- Un guardado en curso termina solo: se limpia cuando suelte el flag.
		task.delay(13, function()
			if not saving[player] then forgetPlayer(player) end
		end)
		return
	end
	if flights[player] then warn("Saldo sin guardar al salir: " .. player.Name) end
	stored[player], collected[player], loaded[player], profiles[player], sequences[player] = nil, nil, nil, nil, nil
	flights[player] = nil
	sessions[player] = nil
	pendingDaily[player], pendingWiki[player] = nil, nil
	player:SetAttribute("WalletBlocked", false)
end

function WalletService.init()
	if running then return end
	running = true
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(function()
			loadPlayer(player)
		end)
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		task.spawn(function()
			-- Si el guardado falla se reintenta: nunca se descarta lo juntado.
			local saved = savePlayer(player)
			if not saved then
				for attempt = 1, 5 do
					task.wait(attempt)
					if not flights[player] and (collected[player] or 0) == 0 then
						saved = true
						break
					end
					saved = savePlayer(player)
					if saved then break end
				end
			end
			local session = sessions[player]
			-- Solo se libera el lease si no quedó nada pendiente de escribir.
			if session and saved and not flights[player] and (collected[player] or 0) == 0 then
				pcall(function()
					store:UpdateAsync(key(player), function(raw) return transactions.release(raw, session) end)
				end)
			end
			forgetPlayer(player)
		end)
	end))
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			loadPlayer(player)
		end)
	end
	task.spawn(function()
		while running do
			task.wait(20)
			for player in loaded do
				task.spawn(function()
					savePlayer(player)
					if player.Parent ~= Players then forgetPlayer(player) end
				end)
			end
		end
	end)
end

function WalletService.shutdown()
	running = false
	local pending = 0
	for player in loaded do
		pending += 1
		task.spawn(function() savePlayer(player) pending -= 1 end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do task.wait(0.1) end
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
end

return table.freeze(WalletService)
