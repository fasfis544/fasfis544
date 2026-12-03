--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local catalog = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local equipment = require(script.Parent.BoostEquipment)
local BoostService = {}
type State = { owned: { [string]: boolean }, trialOwned: { [string]: boolean }, luckyAllowed: boolean, sprinting: boolean, connections: { RBXScriptConnection } }
local states: { [Player]: State } = {}
local connections: { RBXScriptConnection } = {}
local retrying: { [Player]: boolean } = {}
local initialized = false

function BoostService.owns(player: Player, id: string): boolean
	local state = states[player]
	return state ~= nil and (state.owned[id] == true or (catalog.trialActive(id) and state.trialOwned[id] == true))
end

function BoostService.canUseLuck(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.luckyAllowed
end

function BoostService.hasLuck(player: Player): boolean
	return BoostService.owns(player, "FortuneCharm") and BoostService.canUseLuck(player)
end

local function apply(player: Player)
	local state = states[player]
	if not state or player.Parent ~= Players then return end
	local multiplier = if BoostService.owns(player, "TurboBoots") then catalog.speedMultiplier else 1
	player:SetAttribute("BoostWalkSpeed", 16 * multiplier)
	player:SetAttribute("BoostSprintSpeed", 28 * multiplier)
	player:SetAttribute("LuckBoostActive", BoostService.hasLuck(player))
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if player:GetAttribute("SeatLocked") then 0 else (if state.sprinting and not humanoid.Sit then 28 else 16) * multiplier
		equipment.equip(character :: Model, BoostService.owns(player, "TurboBoots"), BoostService.owns(player, "FortuneCharm"))
	end
end

function BoostService.activateTrial(player: Player, id: string): boolean
	local state = states[player]
	local item = catalog.items[id]
	if not catalog.trialActive(id) or not state or not item or player.Parent ~= Players then return false end
	if player:GetAttribute("SeatLocked") or (id == "FortuneCharm" and not BoostService.canUseLuck(player)) then return false end
	state.trialOwned[id] = true
	player:SetAttribute(item.attribute, true)
	apply(player)
	return true
end

function BoostService.setSprint(player: Player, active: boolean)
	local state = states[player]
	if not state then return end
	state.sprinting = active and player:GetAttribute("SeatLocked") ~= true
	apply(player)
end

function BoostService.refresh(player: Player)
	local state = states[player]
	if not state then return end
	local pending: { string } = {}
	for _, id in catalog.order do
		local item = catalog.items[id]
		if item.passId > 0 then
			local resolved = false
			for attempt = 1, 3 do
				local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.passId)
				if states[player] ~= state then return end
				if ok then
					state.owned[id] = owned
					resolved = true
					break
				end
				task.wait(attempt)
			end
			-- Si la API falla no se pisa lo que ya sabíamos: el comprador conserva su pase.
			if not resolved then table.insert(pending, id) end
		end
		player:SetAttribute(item.attribute, BoostService.owns(player, id))
	end
	apply(player)
	if #pending > 0 and not retrying[player] then
		retrying[player] = true
		task.delay(30, function()
			retrying[player] = nil
			if states[player] == state then
				BoostService.refresh(player)
			end
		end)
	end
end

local function setup(player: Player)
	if states[player] then return end
	local state: State = { owned = {}, trialOwned = {}, luckyAllowed = false, sprinting = false, connections = {} }
	states[player] = state
	local function onCharacter(character: Model)
		state.sprinting = false
		character:WaitForChild("Humanoid", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		if player.Character == character then apply(player) end
	end
	table.insert(state.connections, player.CharacterAdded:Connect(onCharacter))
	table.insert(state.connections, player.CharacterAppearanceLoaded:Connect(function() apply(player) end))
	table.insert(state.connections, player:GetAttributeChangedSignal("SeatLocked"):Connect(function()
		if player:GetAttribute("SeatLocked") then state.sprinting = false end
		apply(player)
	end))
	apply(player)
	if player.Character then task.spawn(onCharacter, player.Character) end
	task.spawn(function()
		for attempt = 1, 3 do
			local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
			if states[player] ~= state then return end
			if ok then state.luckyAllowed = policy.ArePaidRandomItemsRestricted == false break end
			task.wait(attempt)
		end
		player:SetAttribute("LuckPurchaseAllowed", state.luckyAllowed)
		BoostService.refresh(player)
	end)
end

local function remove(player: Player)
	local state = states[player]
	if state then for _, connection in state.connections do connection:Disconnect() end end
	states[player] = nil
	retrying[player] = nil
end

function BoostService.init()
	if initialized then return end
	initialized = true
	table.insert(connections, Players.PlayerAdded:Connect(setup))
	table.insert(connections, Players.PlayerRemoving:Connect(remove))
	table.insert(connections, MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then return end
		for _, id in catalog.order do
			if catalog.items[id].passId > 0 and catalog.items[id].passId == passId then
				task.spawn(BoostService.refresh, player)
				return
			end
		end
	end))
	for _, player in Players:GetPlayers() do setup(player) end
end

function BoostService.shutdown()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	for player in states do remove(player) end
	initialized = false
end

return table.freeze(BoostService)
