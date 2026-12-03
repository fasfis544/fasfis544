--!strict
-- Muro de memes por jugador: las tarjetas sin desbloquear se ven oscurecidas
-- con un "?" y sin nombre. Al ganarlas en la ruleta se revelan a full color.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local arena = Workspace:WaitForChild("AnimeDraftGrassArena", 30)
local muralModel = arena and arena:WaitForChild("MuralMemes", 30)
local wall = muralModel and muralModel:WaitForChild("Wall", 30) :: BasePart?
local foundGui = wall and wall:WaitForChild("Mural", 30) :: SurfaceGui?
if not (wall and foundGui) then
	warn("[Mural] No se encontró el muro de memes en el mapa.")
	return
end
if playerGui:FindFirstChild("MuralLocal") then
	return
end

local worldGui = foundGui :: SurfaceGui
local LOCK_TRANSPARENCY = 0.1 -- 90% oscurecido
local connections: { RBXScriptConnection } = {}

-- Copia local del SurfaceGui: cada jugador ve su propio estado. El original
-- del mapa se apaga sólo en este cliente.
local localGui = worldGui:Clone()
localGui.Name = "MuralLocal"
localGui.Adornee = wall
localGui.ResetOnSpawn = false
localGui.Enabled = true
localGui.Parent = playerGui
worldGui.Enabled = false

local cards: { [string]: Frame } = {}
local root = localGui:FindFirstChild("Root")
local grid = root and root:FindFirstChild("Grid")
if grid then
	for _, child in ipairs(grid:GetChildren()) do
		if child:IsA("Frame") then
			cards[child.Name] = child
		end
	end
end

-- Velo negro sobre la imagen + "?" encima, igual que la wiki de la tienda.
local function addLock(card: Frame)
	local image = card:FindFirstChild("Image") :: ImageLabel?
	if not image then
		return
	end
	local shade = image:FindFirstChild("LockedShade") :: Frame?
	if not shade then
		shade = Instance.new("Frame")
		shade.Name = "LockedShade"
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = Color3.new(0, 0, 0)
		shade.BackgroundTransparency = LOCK_TRANSPARENCY
		shade.BorderSizePixel = 0
		shade.ZIndex = image.ZIndex + 1
		shade.Parent = image
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = shade
	end
	local glyph = card:FindFirstChild("Glyph") :: TextLabel?
	if not glyph then
		glyph = Instance.new("TextLabel")
		glyph.Name = "Glyph"
		glyph.Position = image.Position
		glyph.Size = image.Size
		glyph.BackgroundTransparency = 1
		glyph.Font = Enum.Font.GothamBlack
		glyph.Text = "?"
		glyph.TextSize = 110
		glyph.TextColor3 = Color3.fromRGB(240, 246, 255)
		glyph.TextStrokeTransparency = 0.35
		glyph.TextXAlignment = Enum.TextXAlignment.Center
		glyph.TextYAlignment = Enum.TextYAlignment.Center
		glyph.ZIndex = image.ZIndex + 2
		glyph.Parent = card
	end
end

for _, card in pairs(cards) do
	addLock(card)
end

local function applyOwned(ownedIds: { string })
	local owned: { [string]: boolean } = {}
	for _, id in ipairs(ownedIds) do
		if typeof(id) == "string" then
			owned[id] = true
		end
	end
	for id, card in pairs(cards) do
		local unlocked = owned[id] == true
		local image = card:FindFirstChild("Image") :: ImageLabel?
		local shade = image and image:FindFirstChild("LockedShade") :: Frame?
		local glyph = card:FindFirstChild("Glyph") :: TextLabel?
		local nameLabel = card:FindFirstChild("Name") :: TextLabel?
		if shade then
			shade.Visible = not unlocked
		end
		if glyph then
			glyph.Visible = not unlocked
		end
		if nameLabel then
			nameLabel.Visible = unlocked
		end
	end
end

-- Arranca todo bloqueado hasta que llegue la lista del servidor.
applyOwned({})

local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel", 30)
if network then
	local wikiUpdate = network:WaitForChild("WikiUpdate", 30) :: RemoteEvent?
	local wikiRequest = network:WaitForChild("WikiRequest", 30) :: RemoteEvent?

	if wikiUpdate then
		table.insert(connections, wikiUpdate.OnClientEvent:Connect(function(payload: unknown)
			if typeof(payload) ~= "table" then
				return
			end
			local ids = (payload :: any).ownedIds
			if typeof(ids) ~= "table" then
				return
			end
			applyOwned(ids :: { string })
		end))
	end

	if wikiRequest then
		-- El servidor ignora pedidos con menos de 2 s de diferencia.
		task.spawn(function()
			wikiRequest:FireServer()
			task.wait(2.5)
			wikiRequest:FireServer()
		end)
	end
end

local function cleanup()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
end

table.insert(connections, localGui.Destroying:Connect(function()
	-- Si el clon se pierde, devolvemos el muro original en este cliente.
	if worldGui.Parent then
		worldGui.Enabled = true
	end
	cleanup()
end))
