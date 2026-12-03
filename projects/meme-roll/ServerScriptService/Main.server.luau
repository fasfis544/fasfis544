--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local MatchmakingService = require(script.Parent.MatchmakingService)
local AuctionService = require(script.Parent.AuctionService)
local SeatLock = require(script.Parent.SeatLock)
local CoinService = require(script.Parent.CoinService)
local CoinRushService = require(script.Parent.CoinRushService)
local WalletService = require(script.Parent.WalletService)
local RewardService = require(script.Parent.RewardService)
local BoostService = require(script.Parent.BoostService)

local network = ReplicatedStorage:FindFirstChild("AnimeDraftDuel")
if not network then
	network = Instance.new("Folder")
	network.Name = "AnimeDraftDuel"
	network.Parent = ReplicatedStorage
end
assert(network:IsA("Folder"), "AnimeDraftDuel must be a Folder")

local function ensureRemote(name: string): RemoteEvent
	local existing = network:FindFirstChild(name)
	if existing then
		assert(existing:IsA("RemoteEvent"), "Unexpected remote type: " .. name)
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = network
	return remote
end

local connections: { RBXScriptConnection | MatchmakingService.ClosingConnection } = {}
SeatLock.init()
BoostService.init()
CoinRushService.init()
CoinService.init()
WalletService.init()
RewardService.init()
MatchmakingService.init(ensureRemote("LobbyRequest"), ensureRemote("LobbyState"))
ensureRemote("WikiUpdate")
ensureRemote("WikiRequest")
ensureRemote("RouletteReward")
AuctionService.init(
	ensureRemote("AuctionCommand"),
	ensureRemote("MatchRouting"),
	ensureRemote("AuctionState"),
	ensureRemote("AuctionBidResponse"),
	ensureRemote("AuctionReveal"),
	ensureRemote("DraftFinished"),
	MatchmakingService.finishMatch
)
table.insert(connections, MatchmakingService.onMatchReady(function(room)
	-- BindableEvent copies tables: retrieve the authoritative room by player/id.
	local liveRoom = MatchmakingService.getRoom(room.playerOne)
	if not liveRoom or liveRoom.id ~= room.id or liveRoom.phase ~= "Waiting" then return end
	if not AuctionService.startMatch(liveRoom) then
		MatchmakingService.leave(liveRoom.playerOne)
	end
end))
table.insert(connections, MatchmakingService.onMatchClosing(function(room, leaver)
	AuctionService.cancelMatch(room.id, leaver)
end))
table.insert(connections, MatchmakingService.onMatchClosed(function(room, leaver)
	AuctionService.cancelMatch(room.id, leaver)
end))
local lobby = Workspace:WaitForChild("AnimeDraftLobby")
local lobbySpawn = lobby:WaitForChild("LobbySpawn")
assert(lobbySpawn:IsA("SpawnLocation"), "Missing lobby spawn")

-- Si el jugador cae al vacio (fuera de la valla o de un parkour), vuelve al lobby.
local FALL_LIMIT = -15
local fallRemote = ensureRemote("FallRespawn")
local function respawnFalling(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	if root.Position.Y >= FALL_LIMIT then
		return
	end
	root.CFrame = CFrame.new(lobbySpawn.Position + Vector3.new(0, 4, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
	fallRemote:FireClient(player)
end
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			pcall(respawnFalling, player)
		end
	end
end)

local function setupPlayer(player: Player)
	player.RespawnLocation = lobbySpawn
end
table.insert(connections, Players.PlayerAdded:Connect(setupPlayer))
for _,player in ipairs(Players:GetPlayers()) do setupPlayer(player) end

local matchTables = lobby:WaitForChild("MatchTables")
for _, pad in ipairs(matchTables:GetChildren()) do
	if not pad:IsA("BasePart") then
		continue
	end
	local prompt = pad:FindFirstChild("Interact")
	local mode = pad:GetAttribute("Mode")
	assert(prompt and prompt:IsA("ProximityPrompt"), "Missing prompt in " .. pad.Name)
	assert(mode == "Join", "Invalid mode in " .. pad.Name)
	table.insert(connections, prompt.Triggered:Connect(function(player: Player)
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") and (root.Position - pad.Position).Magnitude <= prompt.MaxActivationDistance + 2 then
			local number = pad.Name:match("^Table(%d+)$")
			if number then MatchmakingService.handleRequest(player, { action = mode }, "Mesa" .. number) end
		end
	end))
end

game:BindToClose(function()
	AuctionService.shutdown()
	for _,connection in ipairs(connections) do connection:Disconnect() end
	MatchmakingService.shutdown()
	SeatLock.shutdown()
	BoostService.shutdown()
	CoinRushService.shutdown()
	CoinService.shutdown()
	WalletService.shutdown()
	RewardService.shutdown()
end)
