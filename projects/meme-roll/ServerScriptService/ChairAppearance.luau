--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local wallet = require(script.Parent.WalletService)
local templates = ReplicatedStorage:WaitForChild("ChairModels")
local ChairAppearance = {}
type Appearance = { visual: Model, originals: { [BasePart]: number }, seat: Seat }
local active: { [Player]: Appearance } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local characterConnections: { [Player]: { RBXScriptConnection } } = {}
local connections: { RBXScriptConnection } = {}
local runtime = Instance.new("Folder")
runtime.Name, runtime.Parent = "EquippedPlayerChairs", Workspace

local function clear(player: Player)
	local state = active[player]
	if not state then return end
	active[player] = nil
	for part, transparency in state.originals do if part.Parent then part.Transparency = transparency end end
	state.visual:Destroy()
end

local function show(player: Player, seat: Seat)
	clear(player)
	-- Showroom seats remain previews; table chairs retain their original physics.
	if seat.Name == "PreviewSeat" or not seat.Parent or not seat.Parent:IsA("Model") then return end
	if not seat:FindFirstAncestor("AnimeDraftGrassArena") or seat.Parent.Name ~= "Chair" then return end
	local state = wallet.getChairState(player)
	local template = state.ready and templates:FindFirstChild(state.equipped)
	if not template or not template:IsA("Model") then return end
	local model = template:Clone()
	model.Name = "EquippedChair_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("ChairId", state.equipped)
	model:ScaleTo(0.66)
	model:PivotTo(seat.CFrame)
	for _, obj in model:GetDescendants() do
		if obj:IsA("BasePart") then
			obj.CanCollide, obj.CanTouch, obj.CanQuery, obj.Anchored = false, false, false, true
			if obj:IsA("Seat") then obj.Disabled = true end
		end
	end
	local originals: { [BasePart]: number } = {}
	for _, part in seat.Parent:GetDescendants() do
		if part:IsA("BasePart") then originals[part], part.Transparency = part.Transparency, 1 end
	end
	model.Parent = runtime
	active[player] = { visual = model, originals = originals, seat = seat }
end

local function disconnectCharacter(player: Player)
	clear(player)
	for _, connection in characterConnections[player] or {} do connection:Disconnect() end
	characterConnections[player] = nil
end

local function bindCharacter(player: Player, character: Model)
	disconnectCharacter(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or player.Character ~= character then return end
	characterConnections[player] = {
		humanoid.Seated:Connect(function(seated, seat)
			if seated and seat and seat:IsA("Seat") then show(player, seat) else clear(player) end
		end),
		humanoid.Died:Connect(function() clear(player) end),
	}
	if humanoid.SeatPart and humanoid.SeatPart:IsA("Seat") then show(player, humanoid.SeatPart) end
end

local function setup(player: Player)
	if playerConnections[player] then return end
	playerConnections[player] = {
		player.CharacterAdded:Connect(function(character) bindCharacter(player, character) end),
		player.CharacterRemoving:Connect(function() disconnectCharacter(player) end),
		player:GetAttributeChangedSignal("EquippedChair"):Connect(function()
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and h.SeatPart and h.SeatPart:IsA("Seat") then show(player, h.SeatPart) end
		end),
	}
	if player.Character then task.spawn(bindCharacter, player, player.Character) end
end

function ChairAppearance.init()
	table.insert(connections, Players.PlayerAdded:Connect(setup))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player)
		disconnectCharacter(player)
		for _, connection in playerConnections[player] or {} do connection:Disconnect() end
		playerConnections[player] = nil
	end))
	for _, player in Players:GetPlayers() do setup(player) end
end

function ChairAppearance.shutdown()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	for player, list in playerConnections do
		disconnectCharacter(player)
		for _, connection in list do connection:Disconnect() end
		playerConnections[player] = nil
	end
	runtime:Destroy()
end

return table.freeze(ChairAppearance)
