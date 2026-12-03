--!strict
-- Cartel sobre la cabeza con el % de wiki de cada jugador.
-- El porcentaje lo calcula el servidor (atributo "WikiPercent"); aca solo se dibuja.
-- El marco cambia de rareza con el porcentaje (ver WikiFrameTiers).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WikiFrame = require(ReplicatedStorage:WaitForChild("WikiFrame"))
local Tiers = require(ReplicatedStorage:WaitForChild("WikiFrameTiers"))

local CARD_SIZE = UDim2.fromOffset(108, 26)
local MAX_DISTANCE = 70

local badges: { [Player]: { billboard: BillboardGui, frame: WikiFrame.Handle } } = {}

local function applyStyle(frame: WikiFrame.Handle, percent: any)
	local value = if typeof(percent) == "number" then math.clamp(math.floor(percent), 0, 100) else nil
	frame.text.Text = if value then string.format("WIKI %d%%", value) else "WIKI --"
	frame.setTier(Tiers.find(value or 0))
end

local function build(character: Model): BillboardGui?
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return nil
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "WikiBadge"
	billboard.Size = CARD_SIZE
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.3, 0)
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.MaxDistance = MAX_DISTANCE
	billboard.ResetOnSpawn = false

	local player = Players:GetPlayerFromCharacter(character)
	if not player or player.Character ~= character then return nil end
	billboard.Parent = head
	local frame = WikiFrame.build(billboard, CARD_SIZE, Tiers.find(0), { textSize = 15 })
	badges[player] = { billboard = billboard, frame = frame }
	applyStyle(frame, player:GetAttribute("WikiPercent"))
	return billboard
end

local function bind(player: Player)
	local function onCharacter(character: Model)
		local entry = badges[player]
		if entry then
			entry.frame.destroy()
			entry.billboard:Destroy()
			badges[player] = nil
		end
		build(character)
	end

	player.CharacterAdded:Connect(onCharacter)
	player:GetAttributeChangedSignal("WikiPercent"):Connect(function()
		local entry = badges[player]
		if entry and entry.billboard.Parent then applyStyle(entry.frame, player:GetAttribute("WikiPercent")) end
	end)

	if player.Character then
		onCharacter(player.Character)
	end
end

local function forget(player: Player)
	local entry = badges[player]
	if entry then
		entry.frame.destroy()
		entry.billboard:Destroy()
		badges[player] = nil
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	bind(player)
end

Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(forget)
