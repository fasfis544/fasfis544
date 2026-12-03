--!strict
-- Coins, chair ownership and selection share one atomic DataStore record.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local catalog = require(ReplicatedStorage:WaitForChild("ChairCatalog"))
local rewards = require(ReplicatedStorage.MatchRewards)
local WalletTransactions = {}
export type Packet = { session: string, sequence: number, delta: number, action: string?, chairId: string?, receipt: string?, purchasedCoins: number?, charge: number?, cancelCharge: boolean?, dailyDay: number?, wikiComplete: boolean? }
-- Una sesion que dejo de responder deja de ser duena del saldo despues de esto.
local LEASE_SECONDS = 45

function WalletTransactions.normalize(raw: any): any
	assert(raw == nil or typeof(raw) == "table", "Unrecognized wallet data")
	local data = if raw then table.clone(raw) else {}
	assert(data.coins == nil or (typeof(data.coins) == "number" and data.coins == data.coins and data.coins >= 0 and data.coins < 9e12), "Invalid saved balance")
	data.coins = math.floor(data.coins or 0)
	assert(data.purchasedCoins == nil or (typeof(data.purchasedCoins) == "number" and data.purchasedCoins >= 0 and data.purchasedCoins < 9e12), "Invalid purchased balance")
	data.purchasedCoins = math.floor(data.purchasedCoins or 0)
	local chairs = {}
	if typeof(data.chairs) == "table" then
		for id, value in data.chairs do if catalog.items[id] and value == true then chairs[id] = true end end
	end
	data.chairs = chairs
	data.equippedChair = if typeof(data.equippedChair) == "string" and chairs[data.equippedChair] then data.equippedChair else ""
	data.walletSessions = if typeof(data.walletSessions) == "table" then table.clone(data.walletSessions) else {}
	-- Compras de Robux ya acreditadas: un recibo repetido no vuelve a pagar.
	data.purchases = if typeof(data.purchases) == "table" then table.clone(data.purchases) else {}
	local lease = data.lease
	if typeof(lease) ~= "table" or typeof(lease.session) ~= "string" or typeof(lease.at) ~= "number" then data.lease = nil end
	data.schema = 4
	return data
end

-- Marca la sesion como duena del saldo. Devuelve nil si otra sesion sigue activa,
-- y entonces UpdateAsync cancela la escritura en vez de pisar el saldo.
function WalletTransactions.claim(raw: any, session: string, now: number): any
	local data = WalletTransactions.normalize(raw)
	local lease = data.lease
	if lease and lease.session ~= session and now - lease.at < LEASE_SECONDS then return nil end
	data.lease = { session = session, at = now }
	return data
end

function WalletTransactions.release(raw: any, session: string): any
	local data = WalletTransactions.normalize(raw)
	if data.lease and data.lease.session == session then data.lease = nil end
	return data
end

-- Devuelve (data, allowed, success, message): allowed dice si el registro
-- seguia libre para esta sesion; success dice si la operacion en si fue valida.
function WalletTransactions.apply(raw: any, packet: Packet): (any, boolean, boolean, string)
	local data = WalletTransactions.normalize(raw)
	local now = os.time()
	local lease = data.lease
	-- Una sesion vieja no puede sobrescribir el saldo de la sesion nueva.
	if lease and lease.session ~= packet.session and now - lease.at < LEASE_SECONDS then
		return data, false, true, "Registro ocupado por otra sesión"
	end
	data.lease = { session = packet.session, at = now }
	local previous = data.walletSessions[packet.session]
	-- A retry after an ambiguous network failure must never apply the debit twice.
	if previous and previous.sequence >= packet.sequence then
		if previous.sequence == packet.sequence and previous.success and packet.charge and packet.cancelCharge then
			data.coins += packet.charge
			data.walletSessions[packet.session] = { sequence = packet.sequence, time = now, success = false, message = "Cobro cancelado" }
			return data, true, false, "Cobro cancelado"
		end
		return data, true, previous.success, previous.message
	end
	if packet.receipt and not data.purchases[packet.receipt] then
		data.purchases[packet.receipt] = now
		data.purchasedCoins += assert(packet.purchasedCoins, "Missing purchase amount")
	end
	data.coins += packet.delta
	if packet.dailyDay and packet.dailyDay > (data.lastDailyDay or -1) then
		data.lastDailyDay = packet.dailyDay
		data.coins += rewards.daily
	end
	if packet.wikiComplete and not data.wikiRewardClaimed then
		data.wikiRewardClaimed = true
		data.coins += rewards.completeWiki
	end
	local success, message = true, "Guardado"
	local id = packet.chairId or ""
	local item = catalog.items[id]
	if packet.charge then
		if packet.cancelCharge then
			success, message = false, "Cobro cancelado"
		elseif data.coins < packet.charge then
			success, message = false, "Necesitás " .. tostring(packet.charge) .. " monedas ganadas jugando."
		else
			data.coins -= packet.charge
			message = "Cobrado"
		end
	elseif packet.action == "Buy" then
		if not item then success, message = false, "Silla no válida"
		elseif data.chairs[id] then success, message = false, "Ya tenés esta silla; no se descontaron monedas."
		elseif data.coins + data.purchasedCoins < item.price then success, message = false, "Necesitás " .. tostring(item.price) .. " monedas para comprar esta silla."
		else
			local fromShop = math.min(data.purchasedCoins, item.price)
			data.purchasedCoins -= fromShop
			data.coins -= item.price - fromShop
			data.chairs[id], data.equippedChair = true, id
			message = "Silla comprada y equipada."
		end
	elseif packet.action == "GrantPass" then
		if not item then success, message = false, "Silla no válida"
		else data.chairs[id], message = true, "Silla agregada a tu colección." end
	elseif packet.action == "Equip" then
		if not item or not data.chairs[id] then success, message = false, "Primero tenés que comprar esta silla."
		else data.equippedChair, message = id, "Silla equipada. Aparecerá cuando te sientes." end
	elseif packet.action == "Unequip" then
		data.equippedChair, message = "", "Vas a usar la silla normal."
	end
	assert(data.coins >= 0, "Negative wallet balance")
	local now2 = os.time()
	for session, receipt in data.walletSessions do
		if session ~= packet.session and typeof(receipt) == "table" and now2 - (receipt.time or now2) > 604800 then data.walletSessions[session] = nil end
	end
	data.walletSessions[packet.session] = { sequence = packet.sequence, time = now2, success = success, message = message }
	return data, true, success, message
end

return table.freeze(WalletTransactions)
