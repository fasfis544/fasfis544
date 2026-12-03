--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local boosts = require(script.Parent.BoostService)
local rewards = require(script.Parent.RewardService)
local odds = require(ReplicatedStorage:WaitForChild("RewardOdds"))
local catalog = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local function remote(name: string, className: string): any
	local existing = network:FindFirstChild(name)
	if existing then assert(existing.ClassName == className) return existing end
	local object = Instance.new(className)
	object.Name, object.Parent = name, network
	return object
end
local snapshot = remote("BoostShopSnapshot", "RemoteFunction") :: RemoteFunction
local purchase = remote("BoostPurchase", "RemoteEvent") :: RemoteEvent
local sprint = remote("SprintIntent", "RemoteEvent") :: RemoteEvent
local feedback = remote("BoostFeedback", "RemoteEvent") :: RemoteEvent
local requests: { [Player]: { [string]: number } } = {}
local connections: { RBXScriptConnection } = {}
local function allowed(player: Player, key: string, interval: number): boolean
	if player.Parent ~= Players then return false end
	local times = requests[player] or {}
	requests[player] = times
	if os.clock() - (times[key] or -math.huge) < interval then return false end
	times[key] = os.clock()
	return true
end
local function offer(player: Player, id: string)
	local item = catalog.items[id]
	local result = { available = false, owned = boosts.owns(player, id), price = 0, reason = "PRÓXIMAMENTE", freeTrial = catalog.trialActive(id) }
	if result.owned then result.reason = if result.freeTrial then "ACTIVO · PRUEBA" else "ADQUIRIDO" return result end
	if id == "FortuneCharm" and not boosts.canUseLuck(player) then
		result.reason = "NO DISPONIBLE PARA ESTA CUENTA" return result
	end
	if result.freeTrial then
		result.available, result.reason = true, "ACTIVAR GRATIS"
		return result
	end
	if item.passId <= 0 then return result end
	local ok, info = pcall(function() return MarketplaceService:GetProductInfoAsync(item.passId, Enum.InfoType.GamePass) end)
	if ok and info.IsForSale and typeof(info.PriceInRobux) == "number" then
		result.available, result.price, result.reason = true, info.PriceInRobux, ""
	end
	return result
end
snapshot.OnServerInvoke = function(player: Player)
	if not allowed(player, "snapshot", 0.8) then return nil end
	local offers = {}
	for _, id in catalog.order do offers[id] = offer(player, id) end
	local ownedIds = rewards.getOwned(player)
	return { offers = offers, base = odds.details(ownedIds, false), boosted = odds.details(ownedIds, true), lucky = boosts.hasLuck(player), freeTrial = catalog.anyTrial() }
end
table.insert(connections, purchase.OnServerEvent:Connect(function(player: Player, id: unknown)
	if typeof(id) ~= "string" or not catalog.items[id] or not allowed(player, "purchase", 3) then return end
	if player:GetAttribute("SeatLocked") then feedback:FireClient(player, "Terminá la partida para comprar.") return end
	local info = offer(player, id)
	if not info.available then feedback:FireClient(player, info.reason) return end
	if info.freeTrial then
		local activated = boosts.activateTrial(player, id)
		feedback:FireClient(player, if activated then catalog.items[id].name .. " · GRATIS Y ACTIVO EN ESTA SESIÓN" else "No se pudo activar la prueba.", activated)
		return
	end
	local ok = pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, catalog.items[id].passId)
	if not ok then feedback:FireClient(player, "No se pudo abrir la compra. Intentá de nuevo.") end
end))
table.insert(connections, sprint.OnServerEvent:Connect(function(player: Player, active: unknown)
	if typeof(active) ~= "boolean" then return end
	-- Releases are always accepted, so rapid key-up never leaves sprint stuck on.
	if active and not allowed(player, "sprint", 0.08) then return end
	boosts.setSprint(player, active)
end))
table.insert(connections, Players.PlayerRemoving:Connect(function(player) requests[player] = nil end))
table.insert(connections, MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	for _, id in catalog.order do
		if passId > 0 and catalog.items[id].passId == passId then
			feedback:FireClient(player,"Compra confirmada: " .. catalog.items[id].name,true)
			return
		end
	end
end))
script.Destroying:Connect(function()
	snapshot.OnServerInvoke = nil
	for _, connection in connections do connection:Disconnect() end
end)
