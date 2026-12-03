--!strict
-- Manual Play-only check, not installed in Edit and never uses the real wallet key.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local server = script.Parent
local player = Players:GetPlayers()[1]
local wallet = require(server:WaitForChild("WalletPlayFixture"))
local appearance = require(server:WaitForChild("AppearancePlayFixture"))
local transactions = require(server.WalletTransactions)
local liveWallet = require(server.WalletService)
local catalog = require(ReplicatedStorage.ChairCatalog)
local price = catalog.items.AngelTungThrone.price
local function countVisuals(): number
	local count = 0
	for _, obj in Workspace:GetDescendants() do
		if obj:IsA("Model") and obj.Name == "EquippedChair_" .. player.UserId then count += 1 end
	end
	return count
end
local ok, err = pcall(function()
	local packet = { session = "unit", sequence = 1, delta = 3, action = "Buy", chairId = "AngelTungThrone" }
	local data = transactions.apply({ coins = price + 50, futureField = "preserved" }, packet)
	assert(data.coins == 53 and data.chairs.AngelTungThrone and data.equippedChair == "AngelTungThrone", "Atomic buy")
	assert(transactions.apply(data, packet).coins == 53, "Retry double charged")
	assert(data.futureField == "preserved", "Unknown fields lost")
	local rejected = transactions.apply({ coins = price - 1 }, { session = "unit", sequence = 2, delta = 0, action = "Buy", chairId = "TrollfaceThrone" })
	assert(rejected.coins == price - 1 and not rejected.chairs.TrollfaceThrone, "Insufficient funds")
	local purchased = transactions.apply({ coins = 99 }, { session = "packs", sequence = 1, delta = 0, receipt = "mock-receipt", purchasedCoins = 10000 })
	purchased = transactions.apply(purchased, { session = "packs", sequence = 2, delta = 0, receipt = "mock-receipt", purchasedCoins = 10000 })
	assert(purchased.coins == 99 and purchased.purchasedCoins == 10000, "Receipt must not credit the earned balance or grant twice")
	local afterRoll, _, charged = transactions.apply(purchased, { session = "packs", sequence = 3, delta = 0, charge = 100 })
	assert(not charged and afterRoll.coins == 99 and afterRoll.purchasedCoins == 10000, "Shop coins must not pay for the roulette")
	assert(not wallet.chairAction(player, "Buy", "AngelTungThrone"), "Purchase before load")
	wallet.init()
	task.wait(0.2)
	assert(wallet.getChairState(player).ready and wallet.get(player) == 100, "Fixture load")
	assert(wallet.setExact(player, price * 2), "Fund test wallet")
	assert(wallet.chairAction(player, "Buy", "AngelTungThrone"), "Buy angel")
	assert(wallet.get(player) == price, "Exact price")
	assert(not wallet.chairAction(player, "Buy", "AngelTungThrone"), "Duplicate purchase")
	assert(wallet.get(player) == price, "Duplicate debit")
	server.WalletPlayFixture:SetAttribute("AmbiguousWrite", true)
	assert(wallet.chairAction(player, "Buy", "SdlgPacmanThrone"), "Ambiguous commit recovery")
	assert(wallet.get(player) == 0 and wallet.getChairState(player).owned.SdlgPacmanThrone, "Retry charged twice")
	assert(not wallet.chairAction(player, "Buy", "TrollfaceThrone"), "Insufficient balance allowed")
	-- A pickup while UpdateAsync yields must remain pending, not get reset to zero.
	wallet.add(player, price + 10)
	task.delay(0.01, function() wallet.add(player, 7) end)
	assert(wallet.chairAction(player, "Buy", "TrollfaceThrone"), "Buy with concurrent pickup")
	task.wait(0.3)
	assert(wallet.get(player) == 17, "Lost concurrent pickup")
	local owned = wallet.getChairState(player).owned
	assert(owned.AngelTungThrone and owned.SdlgPacmanThrone and owned.TrollfaceThrone, "Inventory")
	appearance.init()
	local seat: Seat? = nil
	for _, obj in Workspace.AnimeDraftGrassArena:GetDescendants() do
		if obj:IsA("Seat") and obj.Parent.Name == "Chair" then seat = obj break end
	end
	assert(seat, "Match seat missing")
	local character = player.Character :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local original = seat.Transparency
	for _, id in catalog.order do
		assert(wallet.chairAction(player, "Equip", id), "Equip owned")
		root.CFrame = seat.CFrame * CFrame.new(0, 2, 0)
		seat:Sit(humanoid)
		task.wait(0.3)
		assert(humanoid.SeatPart == seat and countVisuals() == 1, "Exactly one seated cosmetic")
		assert(seat.Transparency == 1, "Default chair not hidden")
		local visual: Model? = nil
		for _, obj in Workspace:GetDescendants() do
			if obj:IsA("Model") and obj.Name == "EquippedChair_" .. player.UserId then visual = obj break end
		end
		assert(visual and visual:GetAttribute("ChairId") == id, "Wrong chair rendered")
		for _, obj in visual:GetDescendants() do
			if obj:IsA("BasePart") then assert(not obj.CanCollide and not obj.CanTouch, "Cosmetic collides") end
			if obj:IsA("Seat") then assert(obj.Disabled, "Nested seat active") end
		end
		humanoid.Sit = false
		root.CFrame = seat.CFrame * CFrame.new(0, 4, 4)
		task.wait(0.3)
		assert(countVisuals() == 0 and seat.Transparency == original, "Standing cleanup")
	end
	assert(wallet.chairAction(player, "Unequip", ""), "Default chair")
	assert(wallet.getChairState(player).equipped == "", "Unequip state")
	script:SetAttribute("Result", "PASS: shop balance, chair price, ownership, idempotent retry, concurrent coins, single equip, 3 seated visuals, cleanup")
end)
appearance.shutdown()
wallet.shutdown()
liveWallet.add(player, 0) -- Restore attributes only; no real currency is granted.
if not ok then script:SetAttribute("Result", tostring(err)) end
