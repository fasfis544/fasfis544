--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local wallet = require(script.Parent.WalletService)
local catalog = require(ReplicatedStorage:WaitForChild("ChairCatalog"))
local appearance = require(script.Parent.ChairAppearance)
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local function remote(name: string, className: string): any
	local existing = network:FindFirstChild(name)
	if existing then assert(existing.ClassName == className) return existing end
	local obj = Instance.new(className)
	obj.Name, obj.Parent = name, network
	return obj
end
local snapshot = remote("ChairShopSnapshot", "RemoteFunction") :: RemoteFunction
local command = remote("ChairShopCommand", "RemoteEvent") :: RemoteEvent
local update = remote("ChairShopUpdate", "RemoteEvent") :: RemoteEvent
local busy: { [Player]: boolean } = {}
local times: { [Player]: number } = {}
local snapshots: { [Player]: number } = {}
local promptOpen: { [Player]: number } = {}

local function claimPass(player: Player, chairId: string): (boolean?, string?)
	local passId = catalog.items[chairId].passId
	if passId <= 0 then return false end
	local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	if not ok then return nil, "No pudimos verificar el pase. Reintentá en un momento." end
	if not owned then return false end
	if wallet.getChairState(player).owned[chairId] then return true end
	local granted, message = wallet.chairAction(player, "GrantPass", chairId)
	return true, if granted then "Silla agregada a tu colección." else message
end

local restoring: { [Player]: boolean } = {}
snapshot.OnServerInvoke = function(player: Player)
	if os.clock() - (snapshots[player] or -math.huge) < 0.4 then return nil end
	snapshots[player] = os.clock()
	local state = wallet.getChairState(player)
	if state.ready and not restoring[player] then
		restoring[player] = true
		task.spawn(function()
			local changed = false
			for _, id in catalog.order do
				if player.Parent ~= Players then break end
				if not state.owned[id] then
					local owned = claimPass(player, id)
					changed = changed or owned == true
				end
			end
			if changed and player.Parent == Players then update:FireClient(player, wallet.getChairState(player)) end
			restoring[player] = nil
		end)
	end
	return state
end
local actionConnection = command.OnServerEvent:Connect(function(player: Player, action: unknown, chairId: unknown)
	if typeof(action) ~= "string" or typeof(chairId) ~= "string" then return end
	if action ~= "Buy" and action ~= "BuyRobux" and action ~= "Equip" and action ~= "Unequip" then return end
	if action ~= "Unequip" and not catalog.items[chairId] then return end
	if action == "Unequip" and chairId ~= "" then return end
	if busy[player] or promptOpen[player] or os.clock() - (times[player] or -math.huge) < 0.5 then
		update:FireClient(player, wallet.getChairState(player), "Esperá a que termine la operación anterior.", "Error") return
	end
	times[player] = os.clock()
	if player:GetAttribute("SeatLocked") then update:FireClient(player, wallet.getChairState(player), "Terminá la partida para cambiar tu silla.", "Error") return end
	busy[player] = true
	local ok, success, message = pcall(function()
		if action == "Buy" or action == "BuyRobux" then
			local state = wallet.getChairState(player)
			if not state.ready then return false, "Esperá a que cargue tu colección." end
			if state.owned[chairId] then return false, "Ya tenés esta silla." end
			local owned, claimMessage = claimPass(player, chairId)
			if owned == nil then return false, claimMessage end
			if owned then return true, claimMessage or "Ya tenés esta silla." end
			if player.Parent ~= Players or player:GetAttribute("SeatLocked") then return false, "Terminá la partida para comprar." end
			if action == "BuyRobux" then
				local passId = catalog.items[chairId].passId
				if passId <= 0 then return false, "La silla todavía no está a la venta en Robux." end
				local info = MarketplaceService:GetProductInfoAsync(passId, Enum.InfoType.GamePass)
				if info.IsForSale ~= true then return false, "La silla todavía no está a la venta en Robux." end
				if player.Parent ~= Players or player:GetAttribute("SeatLocked") or wallet.getChairState(player).owned[chairId] then
					return false, "La compra ya no está disponible."
				end
				promptOpen[player] = passId
				task.delay(120, function()
					if promptOpen[player] == passId then promptOpen[player] = nil end
				end)
				local prompted = pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, passId)
				if not prompted then promptOpen[player] = nil end
				return prompted, if prompted then "Confirmá la compra en Roblox." else "No se pudo abrir la compra."
			end
		end
		return wallet.chairAction(player, action, chairId)
	end)
	busy[player] = nil
	if player.Parent == Players then
		local cue = if not ok or not success then "Error" elseif action == "Buy" then "Purchase" else nil
		update:FireClient(player, wallet.getChairState(player), if ok then message else "No se pudo completar la operación. Reintentá.", cue)
	end
end)
local passFinished = MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if promptOpen[player] == passId then promptOpen[player] = nil end
	if not purchased or player.Parent ~= Players or passId <= 0 then return end
	for _, id in catalog.order do
		if catalog.items[id].passId == passId then
			local owned, message = claimPass(player, id)
			if player.Parent == Players then update:FireClient(player, wallet.getChairState(player), message, if owned then "Purchase" else nil) end
			break
		end
	end
end)
local leaving = Players.PlayerRemoving:Connect(function(player)
	busy[player], times[player], snapshots[player], restoring[player], promptOpen[player] = nil, nil, nil, nil, nil
end)
appearance.init()
game:BindToClose(function() appearance.shutdown() end)
script.Destroying:Connect(function()
	snapshot.OnServerInvoke = nil
	actionConnection:Disconnect()
	passFinished:Disconnect()
	leaving:Disconnect()
end)
