--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Types = require(ReplicatedStorage:WaitForChild("Types"))
local catalog = require(ReplicatedStorage:WaitForChild("CharacterCatalog"))
local player = Players.LocalPlayer
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local request = network:WaitForChild("LobbyRequest") :: RemoteEvent
local state = network:WaitForChild("LobbyState") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")
if playerGui:FindFirstChild("AnimeDraftLobbyUI") then return end

local colors = { background = Color3.fromRGB(11, 16, 30), panel = Color3.fromRGB(23, 31, 51), text = Color3.fromRGB(239, 244, 255), muted = Color3.fromRGB(160, 177, 205), cyan = Color3.fromRGB(78, 222, 248), purple = Color3.fromRGB(178, 121, 255), gold = Color3.fromRGB(255, 214, 64) }
local gui = Instance.new("ScreenGui")
gui.Name = "AnimeDraftLobbyUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = playerGui
local connections: { RBXScriptConnection } = {}
local dock = require(ReplicatedStorage:WaitForChild("LobbyDock"))
local MemeImages = require(ReplicatedStorage:WaitForChild("MemeImages"))

local function roundCorners(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end
local function label(parent: Instance, value: string, y: number, size: number, color: Color3): TextLabel
	local object = Instance.new("TextLabel")
	object.BackgroundTransparency = 1
	object.Position = UDim2.fromOffset(28, y)
	object.Size = UDim2.new(1, -56, 0, size + 12)
	object.Font = Enum.Font.GothamBold
	object.Text = value
	object.TextSize = size
	object.TextColor3 = color
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.Parent = parent
	return object
end
local shade = Instance.new("Frame")
shade.Name, shade.Visible, shade.Active = "PlayMenu", false, true
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = colors.background
shade.BackgroundTransparency = 0.42
shade.BorderSizePixel = 0
shade.Parent = gui
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(660, 470)
panel.BackgroundColor3 = Color3.fromRGB(37, 32, 65)
panel.BorderSizePixel = 0
panel.Parent = shade
roundCorners(panel, 18)
local outline = Instance.new("UIStroke")
outline.Color, outline.Thickness = Color3.fromRGB(19, 14, 35), 5
outline.Parent = panel
local scale = Instance.new("UIScale")
scale.Parent = panel
local header = Instance.new("Frame")
header.Size, header.BackgroundColor3, header.BorderSizePixel = UDim2.new(1,0,0,118), Color3.new(1,1,1), 0
header.Parent = panel
roundCorners(header,16)
dock.tint(header, Color3.fromRGB(135,81,224), Color3.fromRGB(54,42,130))
label(header, "SALA DE JUEGO   /   SUBASTA 1 VS 1", 10, 12, Color3.fromRGB(205,249,255))
local title = label(header, "MEME DRAFT", 31, 36, Color3.new(1,1,1))
title.Font, title.TextStrokeTransparency = Enum.Font.GothamBlack, .35
label(header, "$20 iniciales   ·   10 rondas   ·   Un solo ganador", 84, 14, colors.text)
local dismiss = Instance.new("TextButton")
dismiss.Name, dismiss.Text = "Close", "×"
dismiss.Position, dismiss.Size = UDim2.new(1,-58,0,16), UDim2.fromOffset(42,42)
dismiss.Font, dismiss.TextSize = Enum.Font.GothamBlack, 29
dismiss.TextColor3, dismiss.BackgroundColor3 = colors.text, Color3.fromRGB(231,63,91)
dismiss.Parent = header
roundCorners(dismiss,10)
dock.line(dismiss,Color3.fromRGB(36,19,49),3)
dismiss.Activated:Connect(function() shade.Visible = false end)

for index,id in ipairs({ "meme_trollface", "meme_cheems", "meme_homer_shovel" }) do
	local character = catalog.getById(id)
	assert(character, "Missing lobby preview")
	local tile = Instance.new("Frame")
	tile.Position = UDim2.fromOffset(28 + (index - 1) * 206, 137)
	tile.Size = UDim2.fromOffset(192, 101)
	tile.BackgroundColor3 = Color3.fromRGB(48, 41, 78)
	tile.BorderSizePixel = 0
	tile.Parent = panel
	roundCorners(tile, 10)
	dock.line(tile,character.portrait.color,2)
	local info = MemeImages.get(id)
	local portrait = Instance.new("ImageLabel")
	portrait.Position,portrait.Size = UDim2.fromOffset(4,4),UDim2.fromOffset(184,66)
	portrait.BackgroundTransparency,portrait.ScaleType = 1,Enum.ScaleType.Fit
	portrait.Image,portrait.Parent = if info then info.image else "",tile
	local name = label(tile, character.name, 56, 12, colors.text)
	name.Position = UDim2.fromOffset(6, 71)
	name.Size = UDim2.fromOffset(180, 25)
	name.TextXAlignment = Enum.TextXAlignment.Center
end
local statusLabel = label(panel, "DUELO 1 VS 1", 249, 17, colors.cyan)
local detailLabel = label(panel, "Buscá rival para jugar contra otra persona.", 278, 13, colors.muted)
detailLabel.TextWrapped = true
detailLabel.Size = UDim2.new(1, -56, 0, 42)

local function actionButton(value: string, x: number, y: number, width: number, color: Color3): TextButton
	local object = Instance.new("TextButton")
	object.Position = UDim2.fromOffset(x, y)
	object.Size = UDim2.fromOffset(width, 46)
	object.BackgroundColor3 = color
	object.TextColor3 = Color3.new(1,1,1)
	object.TextStrokeTransparency = .18
	object.Font = Enum.Font.GothamBlack
	object.TextSize = 17
	object.Text = value
	object.BorderSizePixel = 0
	object.Parent = panel
	roundCorners(object, 9)
	dock.line(object,Color3.fromRGB(20,16,37),3)
	return object
end
local joinButton = actionButton("BUSCAR RIVAL", 28, 333, 604, colors.cyan)
local leaveButton = actionButton("SALIR DE LA COLA", 28, 392, 604, colors.panel)
joinButton.Name = "Join"
leaveButton.Name = "Leave"
leaveButton.TextColor3 = colors.muted
leaveButton.Visible = false
local footer = label(panel, tostring(#catalog.all) .. " memes  ·  Colección y mejoras permanentes", 442, 10, colors.muted)
footer.TextXAlignment = Enum.TextXAlignment.Center
local toggle, wikiOpen, leftRail, rightRail = dock.build(gui)

-- ===================== wiki (memes ganados) =====================
-- Cada meme conserva su casilla; los pendientes muestran su imagen oscurecida.
local wikiBackdrop = Instance.new("Frame")
wikiBackdrop.Name = "WikiModal"
wikiBackdrop.Size = UDim2.fromScale(1, 1)
wikiBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
wikiBackdrop.BackgroundTransparency = 0.15
wikiBackdrop.BorderSizePixel = 0
wikiBackdrop.Active = true
wikiBackdrop.Visible = false
wikiBackdrop.ZIndex = 40
wikiBackdrop.Parent = gui
local wiki = Instance.new("Frame")
wiki.Name = "Wiki"
wiki.Position = UDim2.fromOffset(0, 0)
wiki.Size = UDim2.fromScale(1, 1)
wiki.BackgroundColor3 = Color3.fromRGB(16, 21, 38)
wiki.BackgroundTransparency = 0
wiki.BorderSizePixel = 0
wiki.Parent = wikiBackdrop
roundCorners(wiki, 0)
local wikiOutline = Instance.new("UIStroke")
wikiOutline.Color = colors.purple
wikiOutline.Transparency = 0.45
wikiOutline.Thickness = 2
wikiOutline.Parent = wiki
local wikiTitle = Instance.new("TextLabel")
wikiTitle.Name = "Title"
wikiTitle.Position = UDim2.fromOffset(14, 52)
wikiTitle.Size = UDim2.fromOffset(180, 26)
wikiTitle.BackgroundTransparency = 1
wikiTitle.Font = Enum.Font.GothamBlack
wikiTitle.Text = "WIKI"
wikiTitle.TextSize = 18
wikiTitle.TextColor3 = colors.cyan
wikiTitle.TextXAlignment = Enum.TextXAlignment.Left
wikiTitle.Parent = wiki
local wikiCount = Instance.new("TextLabel")
wikiCount.Name = "Count"
wikiCount.Position = UDim2.new(1, -360, 0, 58)
wikiCount.Size = UDim2.fromOffset(160, 22)
wikiCount.BackgroundTransparency = 1
wikiCount.Font = Enum.Font.GothamBold
wikiCount.Text = "0 / " .. tostring(#catalog.all)
wikiCount.TextSize = 12
wikiCount.TextColor3 = colors.muted
wikiCount.TextXAlignment = Enum.TextXAlignment.Right
wikiCount.Parent = wiki
-- Cierre del panel de coleccion: fondo con gradiente aparte para que el texto no se tiña.
local wikiToggle = Instance.new("TextButton")
wikiToggle.Name = "Toggle"
wikiToggle.AnchorPoint = Vector2.new(1, 0)
wikiToggle.Position = UDim2.new(1, -18, 0, 48)
wikiToggle.Size = UDim2.fromOffset(150, 46)
wikiToggle.BackgroundTransparency = 1
wikiToggle.Text = ""
wikiToggle.AutoButtonColor = false
wikiToggle.Parent = wiki
roundCorners(wikiToggle, 12)
local toggleBackground = Instance.new("Frame")
toggleBackground.Name = "Background"
toggleBackground.Size = UDim2.fromScale(1, 1)
toggleBackground.BackgroundColor3 = Color3.fromRGB(40, 26, 72)
toggleBackground.BorderSizePixel = 0
toggleBackground.Parent = wikiToggle
roundCorners(toggleBackground, 12)
local toggleGradient = Instance.new("UIGradient")
toggleGradient.Color = ColorSequence.new(Color3.fromRGB(78, 46, 138), Color3.fromRGB(30, 22, 58))
toggleGradient.Rotation = 35
toggleGradient.Parent = toggleBackground
local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = colors.purple
toggleStroke.Transparency = 0.2
toggleStroke.Thickness = 2
toggleStroke.Parent = toggleBackground
local toggleGlow = Instance.new("UIStroke")
toggleGlow.Color = colors.cyan
toggleGlow.Transparency = 1
toggleGlow.Thickness = 1.5
toggleGlow.Parent = toggleBackground
local toggleLabel = Instance.new("TextLabel")
toggleLabel.Name = "Label"
toggleLabel.Size = UDim2.fromScale(1, 1)
toggleLabel.BackgroundTransparency = 1
toggleLabel.Font = Enum.Font.GothamBlack
toggleLabel.Text = "SALIR  ×"
toggleLabel.TextSize = 16
toggleLabel.TextColor3 = colors.text
toggleLabel.Parent = wikiToggle
local toggleScale = Instance.new("UIScale")
toggleScale.Parent = wikiToggle

-- Pulso constante + hover + golpe al click. Solo late con la wiki abierta.
local toggleHover = 0
local toggleHoverTarget = 0
local togglePress = 0
table.insert(connections, wikiToggle.MouseEnter:Connect(function() toggleHoverTarget = 1 end))
table.insert(connections, wikiToggle.MouseLeave:Connect(function() toggleHoverTarget = 0 end))
table.insert(connections, RunService.Heartbeat:Connect(function(deltaTime: number)
	if not wikiBackdrop.Visible then return end
	local elapsed = os.clock()
	toggleHover += (toggleHoverTarget - toggleHover) * math.min(1, deltaTime * 12)
	togglePress = math.max(0, togglePress - deltaTime * 2.6)
	local pulse = 1 + math.sin(elapsed * 3.1) * 0.022
	toggleScale.Scale = pulse + toggleHover * 0.06 - togglePress
	toggleStroke.Transparency = 0.2 - toggleHover * 0.2
	toggleStroke.Thickness = 2 + toggleHover * 1.5
	toggleGlow.Transparency = 0.55 + math.sin(elapsed * 3.1) * 0.3 - toggleHover * 0.25
	toggleGradient.Rotation = 35 + math.sin(elapsed * 1.4) * 18
	toggleLabel.TextColor3 = if toggleHover > 0.5 then colors.cyan else colors.text
end))
table.insert(connections, wikiToggle.Activated:Connect(function() togglePress = 0.14 end))

local wikiGrid = Instance.new("ScrollingFrame")
wikiGrid.Name = "Grid"
wikiGrid.Position = UDim2.fromOffset(14, 98)
wikiGrid.Size = UDim2.new(1, -28, 1, -152)
wikiGrid.BackgroundTransparency = 1
wikiGrid.BorderSizePixel = 0
wikiGrid.ScrollBarThickness = 6
wikiGrid.ScrollBarImageColor3 = colors.purple
wikiGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
wikiGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
wikiGrid.ScrollingDirection = Enum.ScrollingDirection.Y
wikiGrid.Parent = wiki
local wikiLayout = Instance.new("UIListLayout")
wikiLayout.Padding = UDim.new(0, 24)
wikiLayout.SortOrder = Enum.SortOrder.LayoutOrder
wikiLayout.Parent = wikiGrid
local rarityConfig = require(ReplicatedStorage:WaitForChild("RarityConfig"))
local rarityOrder: { Types.Rarity } = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
-- Probabilidad base por rareza: la misma que usa la ruleta (BoostCatalog.baseWeights).
local boostCatalog = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local baseWeights = boostCatalog.baseWeights
local weightTotal = 0
for _, weight in baseWeights do
	weightTotal += weight
end
local wikiSections: { [string]: { frame: Frame, cards: Frame, layout: UIGridLayout, count: number } } = {}
for _, rarity in ipairs(rarityOrder) do
	local definition = rarityConfig[rarity]
	local section = Instance.new("Frame")
	section.Name = rarity
	section.LayoutOrder = definition.order
	section.Size = UDim2.new(1, -10, 0, 36)
	section.BackgroundTransparency = 1
	section.Parent = wikiGrid
	local heading = Instance.new("TextLabel")
	heading.Name = "RarityTitle"
	heading.Size = UDim2.new(1, 0, 0, 28)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBlack
	heading.Text = definition.displayName
	heading.TextSize = 20
	heading.TextColor3 = definition.color
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Parent = section
	local weight = baseWeights[rarity] or 0
	local percent = if weightTotal > 0 then weight / weightTotal * 100 else 0
	local chance = Instance.new("TextLabel")
	chance.Name = "Chance"
	chance.AnchorPoint = Vector2.new(1, 0)
	chance.Position = UDim2.new(1, 0, 0, 3)
	chance.Size = UDim2.fromOffset(170, 24)
	chance.BackgroundTransparency = 1
	chance.Font = Enum.Font.GothamBlack
	chance.Text = string.format("%.0f%% DE CHANCE", percent)
	chance.TextSize = 12
	chance.TextColor3 = definition.color
	chance.TextTransparency = 0.15
	chance.TextXAlignment = Enum.TextXAlignment.Right
	chance.Parent = section
	local cards = Instance.new("Frame")
	cards.Name = "Cards"
	cards.Position = UDim2.fromOffset(0, 36)
	cards.Size = UDim2.new(1, 0, 0, 0)
	cards.BackgroundTransparency = 1
	cards.Parent = section
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = cards
	wikiSections[rarity] = { frame = section, cards = cards, layout = layout, count = 0 }
end
local wikiSlots: { Frame } = {}
for index, character in ipairs(catalog.all) do
	local slot = Instance.new("Frame")
	slot.Name = character.id
	slot:SetAttribute("CharacterId", character.id)
	slot.LayoutOrder = index
	slot.Size = UDim2.fromOffset(62, 62)
	slot.BackgroundColor3 = colors.panel
	slot.BackgroundTransparency = 0.25
	slot.BorderSizePixel = 0
	local section = wikiSections[character.rarity]
	slot.Parent = section.cards
	section.count += 1
	roundCorners(slot, 10)
	local slotImage = Instance.new("ImageLabel")
	slotImage.Name = "Image"
	slotImage.Position = UDim2.fromOffset(5, 5)
	slotImage.Size = UDim2.new(1, -10, 1, -10)
	slotImage.BackgroundTransparency = 1
	local info = MemeImages.get(character.id)
	slotImage.Image = if info then info.image else ""
	slotImage.ScaleType = Enum.ScaleType.Fit
	slotImage.Visible = true
	slotImage.Parent = slot
	roundCorners(slotImage, 8)
	local shade = Instance.new("ImageLabel")
	shade.Name = "LockedShade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 1
	shade.Image = slotImage.Image
	shade.ScaleType = Enum.ScaleType.Fit
	shade.ImageColor3 = Color3.new(0, 0, 0)
	shade.ImageTransparency = 0.03
	shade.BorderSizePixel = 0
	shade.Parent = slotImage
	roundCorners(shade, 8)
	local slotGlyph = Instance.new("TextLabel")
	slotGlyph.Name = "Glyph"
	slotGlyph.Size = UDim2.fromScale(1, 1)
	slotGlyph.BackgroundTransparency = 1
	slotGlyph.Font = Enum.Font.GothamBlack
	slotGlyph.Text = "?"
	slotGlyph.TextSize = 42
	slotGlyph.TextColor3 = colors.text
	slotGlyph.TextStrokeTransparency = 0.35
	slotGlyph.Parent = slot
	table.insert(wikiSlots, slot)
end
local wikiHint = Instance.new("TextLabel")
wikiHint.Name = "Hint"
wikiHint.Position = UDim2.new(0, 14, 1, -48)
wikiHint.Size = UDim2.new(1, -28, 0, 40)
wikiHint.BackgroundTransparency = 1
wikiHint.Font = Enum.Font.GothamBold
local rewards = require(ReplicatedStorage.MatchRewards)
local function refreshGoals()
	local day = math.floor(workspace:GetServerTimeNow() / 86400)
	local daily = if player:GetAttribute("LastDailyDuelDay") == day then "✓" else "+" .. rewards.daily
	local complete = if player:GetAttribute("WikiRewardClaimed") then "✓" else "+" .. rewards.completeWiki
	wikiHint.Text = string.format("DIARIA: terminá 1 duelo PvP (%s) · Completá la wiki (%s monedas).\nLos porcentajes por rareza son los de base, sin Amuleto.", daily, complete)
end
table.insert(connections, player:GetAttributeChangedSignal("LastDailyDuelDay"):Connect(refreshGoals))
table.insert(connections, player:GetAttributeChangedSignal("WikiRewardClaimed"):Connect(refreshGoals))
refreshGoals()
wikiHint.TextSize = 12
wikiHint.TextColor3 = colors.muted
wikiHint.TextWrapped = true
wikiHint.Parent = wiki

-- Actualiza la wiki con la lista de memes ganados (ids del catalogo).
local function setWikiExpanded(expanded: boolean)
	wikiBackdrop.Visible = expanded
	if expanded then
		refreshGoals()
		local shopModal = gui:FindFirstChild("BoostShopModal") :: GuiObject?
		if shopModal then shopModal.Visible = false end
		local coinModal = gui:FindFirstChild("CoinShopModal") :: GuiObject?
		if coinModal then coinModal.Visible = false end
	end
end
table.insert(connections, wikiToggle.Activated:Connect(function() setWikiExpanded(false) end))
table.insert(connections, wikiOpen.Activated:Connect(function() setWikiExpanded(true) end))
-- Estado publicado a los demas HUD: se calcula desde la visibilidad real del modal,
-- asi tambien se apaga cuando la tienda o la ayuda lo cierran.
player:SetAttribute("WikiOpen", wikiBackdrop.Visible)
table.insert(connections, wikiBackdrop:GetPropertyChangedSignal("Visible"):Connect(function()
	player:SetAttribute("WikiOpen", wikiBackdrop.Visible)
end))

-- Si se abre otra ventana (mejoras o monedas), la wiki se cierra para no quedar
-- abierta por debajo con los HUD apagados.
local function watchModal(modal: Instance)
	table.insert(connections, modal:GetPropertyChangedSignal("Visible"):Connect(function()
		if (modal :: GuiObject).Visible then
			setWikiExpanded(false)
		end
	end))
end
for _, name in ipairs({ "BoostShopModal", "CoinShopModal" }) do
	local modal = gui:FindFirstChild(name)
	if modal then watchModal(modal) end
end
table.insert(connections, gui.ChildAdded:Connect(function(child)
	if child.Name == "BoostShopModal" or child.Name == "CoinShopModal" then
		watchModal(child)
	end
end))
local function resizeWikiGrid()
	local width = math.max(1, wikiGrid.AbsoluteSize.X - 10)
	local columns = math.max(2, math.floor((width + 10) / 150))
	local cellSize = math.max(1, math.floor((width - (columns - 1) * 10) / columns))
	for _, section in pairs(wikiSections) do
		local rows = math.ceil(section.count / columns)
		local height = rows * cellSize + math.max(0, rows - 1) * 10
		section.layout.CellSize = UDim2.fromOffset(cellSize, cellSize)
		section.cards.Size = UDim2.new(1, 0, 0, height)
		section.frame.Size = UDim2.new(1, -10, 0, 36 + height)
	end
end
table.insert(connections, wikiGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeWikiGrid))
wiki.ZIndex = 41
for _, descendant in ipairs(wiki:GetDescendants()) do
	if descendant:IsA("GuiObject") then
		descendant.ZIndex = if descendant.Name == "Glyph" then 45 elseif descendant.Name == "LockedShade" then 44 elseif descendant:IsA("ImageLabel") then 43 else 42
	end
end
resizeWikiGrid()

local function setWiki(ownedIds: { string })
	local owned: { [string]: boolean } = {}
	for _, id in ipairs(ownedIds) do
		if typeof(id) == "string" then owned[id] = true end
	end
	local shown = 0
	for index, slot in ipairs(wikiSlots) do
		local character = catalog.all[index]
		local unlocked = owned[character.id] == true
		local image = slot:FindFirstChild("Image") :: ImageLabel?
		local glyph = slot:FindFirstChild("Glyph") :: TextLabel?
		local shade = image and image:FindFirstChild("LockedShade") :: ImageLabel?
		if unlocked then shown += 1 end
		if shade then shade.Visible = not unlocked end
		if glyph then glyph.Visible = not unlocked end
		slot:SetAttribute("Unlocked", unlocked)
		slot.BackgroundColor3 = if unlocked then character.portrait.color else colors.panel
		slot.BackgroundTransparency = if unlocked then 0.65 else 0.25
	end
	wikiCount.Text = tostring(shown) .. " / " .. tostring(#catalog.all)
end
setWiki({})

-- Pide al servidor los memes ganados (vienen guardados en un DataStore).
local function requestWiki()
	local wikiRequest = network:FindFirstChild("WikiRequest") :: RemoteEvent?
	if wikiRequest then
		wikiRequest:FireServer()
	end
end
requestWiki()

-- El servidor puede tardar un poco en crear el remote: se reintenta un rato.
task.spawn(function()
	for _ = 1, 10 do
		if network:FindFirstChild("WikiRequest") then
			requestWiki()
			return
		end
		task.wait(1)
	end
end)

-- Cuando exista la ruleta, el servidor manda los memes ganados del jugador.
local wikiRemote = network:FindFirstChild("WikiUpdate") :: RemoteEvent?
if wikiRemote then
	table.insert(connections, wikiRemote.OnClientEvent:Connect(function(payload: unknown)
		if typeof(payload) ~= "table" then return end
		local owned = payload :: { ownedIds: { string } }
		if typeof(owned.ownedIds) ~= "table" then return end
		setWiki(owned.ownedIds)
	end))
end

local currentStatus = "Idle"
-- Cooldown por acción: entrar no debe bloquear la salida de la cola.
local lastActions: { [string]: number } = {}
local function send(action: string)
	local now = os.clock()
	if now - (lastActions[action] or -math.huge) < 0.4 then return end
	lastActions[action] = now
	request:FireServer({ action = action })
end
table.insert(connections, joinButton.Activated:Connect(function() if currentStatus == "Idle" then send("Join") end end))
table.insert(connections, leaveButton.Activated:Connect(function() send("Leave") end))
table.insert(connections, toggle.Activated:Connect(function()
	shade.Visible = not shade.Visible
end))
table.insert(connections, state.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local snapshot = payload :: Types.LobbySnapshot
	if snapshot.status ~= "Idle" and snapshot.status ~= "Queued" and snapshot.status ~= "Matched" then return end
	currentStatus = snapshot.status
	joinButton.Active = currentStatus == "Idle"
	joinButton.BackgroundColor3 = if currentStatus == "Idle" then colors.cyan else colors.panel
	leaveButton.Visible = currentStatus ~= "Idle"
	leaveButton.Text = if currentStatus == "Matched" then "VOLVER AL LOBBY" else "SALIR DE LA COLA"
	if currentStatus == "Queued" then
		statusLabel.Text = "BUSCANDO RIVAL..."
		detailLabel.Text = "Posición " .. tostring(snapshot.queuePosition) .. " · Esperando a otro jugador. Podés salir de la cola."
	elseif currentStatus == "Matched" then
		statusLabel.Text = "MESA LISTA · 1 VS 1"
		detailLabel.Text = "Rival: " .. (snapshot.opponentName or "Jugador") .. " · $20 por jugador.\nLa subasta comienza sola al emparejar."
		shade.Visible = true
	else
		statusLabel.Text = "DUELO 1 VS 1"
		detailLabel.Text = "Buscá rival para jugar contra otra persona."
	end
	if snapshot.message then detailLabel.Text = snapshot.message end
end))
-- ===================== cómo jugar =====================
-- Explicación corta de la subasta, el premio y las monedas.
-- Botón chico con signo de pregunta: la fila de abajo a la derecha es para iconos.
local helpButton = Instance.new("TextButton")
helpButton.Name = "OpenHelp"
helpButton.AnchorPoint = Vector2.new(1, 1)
helpButton.Position = UDim2.new(1, -64, 1, if UserInputService.TouchEnabled then -102 else -18)
helpButton.Size = UDim2.fromOffset(38, 38)
helpButton.BackgroundColor3 = colors.panel
helpButton.TextColor3 = colors.cyan
helpButton.Font = Enum.Font.GothamBlack
helpButton.TextSize = 22
helpButton.Text = "?"
helpButton.BorderSizePixel = 0
helpButton.AutoButtonColor = false
helpButton.Parent = gui
roundCorners(helpButton, 10)
local helpRing = Instance.new("UIStroke")
helpRing.Color, helpRing.Transparency, helpRing.Thickness = colors.cyan, 0.82, 1.5
helpRing.Parent = helpButton
table.insert(connections, helpButton.MouseEnter:Connect(function()
	helpButton.BackgroundColor3 = Color3.fromRGB(32, 44, 72)
	helpRing.Transparency = 0.25
end))
table.insert(connections, helpButton.MouseLeave:Connect(function()
	helpButton.BackgroundColor3 = colors.panel
	helpRing.Transparency = 0.82
end))
local helpBackdrop = Instance.new("Frame")
helpBackdrop.Name = "HelpModal"
helpBackdrop.Size = UDim2.fromScale(1, 1)
helpBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
helpBackdrop.BackgroundTransparency = 0.2
helpBackdrop.BorderSizePixel = 0
helpBackdrop.Active = true
helpBackdrop.Visible = false
helpBackdrop.ZIndex = 46
helpBackdrop.Parent = gui
local helpPanel = Instance.new("Frame")
helpPanel.Name, helpPanel.AnchorPoint = "Panel", Vector2.new(0.5, 0.5)
helpPanel.Position, helpPanel.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(760, 600)
helpPanel.BackgroundColor3, helpPanel.BorderSizePixel = Color3.fromRGB(13, 19, 30), 0
helpPanel.ZIndex, helpPanel.Parent = 47, helpBackdrop
roundCorners(helpPanel, 20)
local helpOutline = Instance.new("UIStroke")
helpOutline.Color, helpOutline.Transparency, helpOutline.Parent = colors.cyan, 0.45, helpPanel
local helpScale = Instance.new("UIScale")
helpScale.Parent = helpPanel
local helpTitle = Instance.new("TextLabel")
helpTitle.Position, helpTitle.Size = UDim2.fromOffset(28, 20), UDim2.fromOffset(560, 26)
helpTitle.BackgroundTransparency = 1
helpTitle.Font, helpTitle.TextSize, helpTitle.TextColor3 = Enum.Font.GothamBlack, 12, colors.muted
helpTitle.Text, helpTitle.TextXAlignment = "MEME DRAFT  /  REGLAS", Enum.TextXAlignment.Left
helpTitle.Parent = helpPanel
local helpHeading = Instance.new("TextLabel")
helpHeading.Position, helpHeading.Size = UDim2.fromOffset(28, 44), UDim2.fromOffset(660, 40)
helpHeading.BackgroundTransparency = 1
helpHeading.Font, helpHeading.TextSize, helpHeading.TextColor3 = Enum.Font.GothamBlack, 30, colors.text
helpHeading.Text, helpHeading.TextXAlignment = "CÓMO JUGAR", Enum.TextXAlignment.Left
helpHeading.Parent = helpPanel
local helpClose = Instance.new("TextButton")
helpClose.Name, helpClose.Text = "Close", "X"
helpClose.Position, helpClose.Size = UDim2.fromOffset(712, 18), UDim2.fromOffset(32, 32)
helpClose.BackgroundColor3, helpClose.BorderSizePixel = colors.panel, 0
helpClose.TextColor3, helpClose.Font, helpClose.TextSize = colors.muted, Enum.Font.GothamBold, 14
helpClose.Parent = helpPanel
roundCorners(helpClose, 8)
local helpRules = {
	{ "BUSCÁ RIVAL", "Tocá BUSCAR RIVAL o acercate a una mesa. La partida empieza cuando hay dos jugadores." },
	{ "10 RONDAS, $20", "Cada ronda sale un meme a subasta. Los dos arrancan con el mismo presupuesto." },
	{ "PUJÁ AL ALZA", "El que ofrece más se lleva el meme y paga su oferta. El rival puede superarte hasta que se acaba el tiempo." },
	{ "SIN OFERTAS", "Si nadie puja, el meme se descarta. Las ofertas perdedoras no gastan presupuesto." },
	{ "PODER OCULTO", "Cada meme suma su poder, que se revela al final. Gana el que termina con más puntos." },
	{ "PREMIOS", "Victoria: meme o monedas por repetido. Derrota o empate: +15. Mirá la misión diaria en la wiki." },
	{ "MONEDAS", "Juntá las monedas doradas del mapa. Sirven para sillas y para la ruleta de memes." },
	{ "MOVIMIENTO", "Shift para correr en PC. En el celular usá el botón táctil." },
}
for index, rule in ipairs(helpRules) do
	local row = Instance.new("TextLabel")
	row.Name = "Rule" .. tostring(index)
	row.Position = UDim2.fromOffset(28, 96 + (index - 1) * 56)
	row.Size = UDim2.fromOffset(704, 52)
	row.BackgroundTransparency = 1
	row.Font, row.TextSize, row.TextColor3 = Enum.Font.GothamBold, 14, colors.text
	row.TextXAlignment, row.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	row.TextWrapped, row.RichText = true, true
	row.Text = '<font color="#4EDEF8">' .. tostring(index) .. " · " .. rule[1] .. "</font>\n"
		.. '<font color="#A0B1CD">' .. rule[2] .. "</font>"
	row.Parent = helpPanel
end
local helpOk = Instance.new("TextButton")
helpOk.Name, helpOk.Text = "Ok", "ENTENDIDO"
helpOk.Position, helpOk.Size = UDim2.fromOffset(28, 548), UDim2.fromOffset(704, 40)
helpOk.BackgroundColor3, helpOk.BorderSizePixel = colors.cyan, 0
helpOk.TextColor3, helpOk.Font, helpOk.TextSize = colors.background, Enum.Font.GothamBlack, 16
helpOk.Parent = helpPanel
roundCorners(helpOk, 10)
-- El ScreenGui usa ZIndex global: sube el panel y todos sus hijos para que se vean.
for _, descendant in ipairs(helpPanel:GetDescendants()) do
	if descendant:IsA("GuiObject") then descendant.ZIndex = 48 end
end
local function setHelp(open: boolean)
	helpBackdrop.Visible = open
	if open then
		wikiBackdrop.Visible = false
		local shopModal = gui:FindFirstChild("BoostShopModal") :: GuiObject?
		if shopModal then shopModal.Visible = false end
		local coinModal = gui:FindFirstChild("CoinShopModal") :: GuiObject?
		if coinModal then coinModal.Visible = false end
	end
end
table.insert(connections, helpButton.Activated:Connect(function() setHelp(true) end))
table.insert(connections, helpClose.Activated:Connect(function() setHelp(false) end))
table.insert(connections, helpOk.Activated:Connect(function() setHelp(false) end))
local function resizeHelp()
	local cameraViewport = Workspace.CurrentCamera
	if cameraViewport then
		helpScale.Scale = math.min(1, (cameraViewport.ViewportSize.X - 24) / 784, (cameraViewport.ViewportSize.Y - 24) / 624)
	end
end
local cameraNow = Workspace.CurrentCamera
if cameraNow then
	table.insert(connections, cameraNow:GetPropertyChangedSignal("ViewportSize"):Connect(resizeHelp))
end
resizeHelp()
-- Oculta el dock mientras hay un panel encima, también si lo abre otro script.
local modalNames: {[string]: boolean} = {PlayMenu=true, WikiModal=true, HelpModal=true, CoinShopModal=true, BoostShopModal=true, PaidRoulette=true}
local function syncDock()
	local covered = false
	for _, child in gui:GetChildren() do
		if modalNames[child.Name] and child:IsA("GuiObject") and child.Visible then covered = true; break end
	end
	leftRail.Visible, rightRail.Visible, helpButton.Visible = not covered, not covered, not covered
	gui:SetAttribute("DockCovered",covered)
end
local function trackDockModal(child: Instance)
	if modalNames[child.Name] and child:IsA("GuiObject") then
		table.insert(connections,child:GetPropertyChangedSignal("Visible"):Connect(syncDock))
		syncDock()
	end
end
table.insert(connections,gui.ChildAdded:Connect(trackDockModal))
for _, child in gui:GetChildren() do trackDockModal(child) end
local function resize()
	local camera = Workspace.CurrentCamera
	if camera then scale.Scale = math.clamp(math.min(camera.ViewportSize.X / 710, camera.ViewportSize.Y / 550), 0.45, 1) end
end
local camera = Workspace.CurrentCamera
if camera then table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)) end
resize()
local borderTween = TweenService:Create(outline, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.8 })
borderTween:Play()
table.insert(connections, gui.Destroying:Connect(function()
	borderTween:Cancel()
	for _,connection in ipairs(connections) do connection:Disconnect() end
end))

local function watchDraft(child: Instance)
	if child.Name ~= "AnimeDraftDuelDraftUI" or not child:IsA("ScreenGui") then return end
	local function refresh()
		gui.Enabled = not child.Enabled
		if child.Enabled then setWikiExpanded(false) end
	end
	table.insert(connections, child:GetPropertyChangedSignal("Enabled"):Connect(refresh))
	refresh()
end
table.insert(connections, playerGui.ChildAdded:Connect(watchDraft))
local draftGui = playerGui:FindFirstChild("AnimeDraftDuelDraftUI")
if draftGui then watchDraft(draftGui) end
request:FireServer({ action = "Status" })
