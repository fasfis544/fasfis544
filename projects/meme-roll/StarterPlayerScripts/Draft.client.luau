--!strict

-- Draft UI (subasta ascendente). La validación real vive en el servidor; aquí sólo hay UX.
-- Turnos alternados: cada jugador supera la oferta o pasa; 10 segundos por decisión.
-- Los poderes se revelan sólo al terminar el draft.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local Types = require(ReplicatedStorage:WaitForChild("Types"))
local catalog = require(ReplicatedStorage:WaitForChild("CharacterCatalog"))
local MemeImages = require(ReplicatedStorage:WaitForChild("MemeImages"))
local presentation = require(ReplicatedStorage:WaitForChild("DraftPresentation"))
local layout = require(ReplicatedStorage:WaitForChild("DraftLayout"))
local effects = require(ReplicatedStorage:WaitForChild("DraftCardEffects"))

local player = Players.LocalPlayer
local rng = Random.new()
-- Precarga las miniaturas para que ninguna carta aparezca con el recuadro vacio.
task.spawn(function()
	for _, url in ipairs(MemeImages.urls()) do
		pcall(function()
			ContentProvider:PreloadAsync({ url })
		end)
	end
end)
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local routing = network:WaitForChild("MatchRouting") :: RemoteEvent
local state = network:WaitForChild("AuctionState") :: RemoteEvent
local command = network:WaitForChild("AuctionCommand") :: RemoteEvent
local bidResponse = network:WaitForChild("AuctionBidResponse") :: RemoteEvent
local reveal = network:WaitForChild("AuctionReveal") :: RemoteEvent
local finished = network:WaitForChild("DraftFinished") :: RemoteEvent
local lobbyRequest = network:WaitForChild("LobbyRequest") :: RemoteEvent
local lobbyState = network:WaitForChild("LobbyState") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")
if playerGui:FindFirstChild("AnimeDraftDuelDraftUI") then return end

local DESIGN_W, DESIGN_H = 1500, 840
local colors = {
	red = Color3.fromRGB(228, 76, 82),
	redBody = Color3.fromRGB(198, 57, 64),
	redDeep = Color3.fromRGB(146, 37, 45),
	blue = Color3.fromRGB(62, 142, 234),
	blueBody = Color3.fromRGB(38, 114, 209),
	blueDeep = Color3.fromRGB(23, 76, 153),
	card = Color3.fromRGB(22, 27, 48),
	gold = Color3.fromRGB(255, 214, 64),
	green = Color3.fromRGB(74, 206, 88),
	purple = Color3.fromRGB(160, 96, 246),
	cyan = Color3.fromRGB(86, 214, 230),
	redButton = Color3.fromRGB(237, 96, 96),
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(206, 212, 230),
	ink = Color3.fromRGB(13, 15, 27),
	bar = Color3.fromRGB(23, 25, 37),
	chip = Color3.fromRGB(10, 12, 22),
}

-- ===================== helpers =====================
local function roundCorners(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end
local function stroke(object: GuiObject, color: Color3, thickness: number): UIStroke
	local ui = Instance.new("UIStroke")
	ui.Thickness = thickness
	ui.Color = color
	ui.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ui.Parent = object
	return ui
end
local function label(parent: Instance, props: { [string]: any }): TextLabel
	local object = Instance.new("TextLabel")
	object.Name = props.name or "Label"
	object.BackgroundTransparency = props.backgroundTransparency or 1
	object.Position = UDim2.fromOffset(props.x or 0, props.y or 0)
	object.Size = UDim2.fromOffset(props.w or 100, props.h or 20)
	object.Font = props.font or Enum.Font.GothamBold
	object.Text = props.text or ""
	object.TextSize = props.size or 14
	object.TextColor3 = props.color or colors.text
	object.TextXAlignment = props.alignX or Enum.TextXAlignment.Left
	object.TextYAlignment = props.alignY or Enum.TextYAlignment.Center
	object.TextWrapped = props.wrapped or false
	object.Parent = parent
	return object
end
local function flatButton(parent: Instance, props: { [string]: any }): TextButton
	local object = Instance.new("TextButton")
	object.Name = props.name
	object.Position = UDim2.fromOffset(props.x or 0, props.y or 0)
	object.Size = UDim2.fromOffset(props.w or 100, props.h or 50)
	object.BackgroundColor3 = props.fill or colors.green
	object.Text = props.text or ""
	object.Font = Enum.Font.GothamBlack
	object.TextSize = props.size or 20
	object.TextColor3 = props.textColor or colors.ink
	object.AutoButtonColor = false
	object.Parent = parent
	roundCorners(object, props.radius or 14)
	stroke(object, colors.ink, props.strokeThickness or 3)
	return object
end
-- Sube el ZIndex de un objeto y todos sus descendientes para que queden
-- por encima del fondo oscuro de las pantallas finales.
local function raiseZIndex(object: Instance, base: number)
	if object:IsA("GuiObject") then
		object.ZIndex = base
	end
	for _, descendant in ipairs(object:GetDescendants()) do
		if descendant:IsA("GuiObject") then
			descendant.ZIndex = base + 10
		end
	end
end
local function teamRow(list: Instance, characterName: string, price: number, power: number?, id:string, animate:boolean)
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundColor3 = colors.chip
	row.BackgroundTransparency = 0.12
	row.Parent = list
	roundCorners(row, 8)
	label(row, { name = "Glyph", x = 8, y = 5, w = 40, h = 30, text = "??", size = 15, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
	label(row, { name = "Name", x = 52, y = 4, w = 176, h = 16, text = characterName, size = 12, color = colors.text })
	label(row, { name = "Price", x = 52, y = 19, w = 176, h = 15, text = "$" .. tostring(price), size = 13, color = colors.gold, font = Enum.Font.GothamBlack })
	label(row, { name = "Power", x = 224, y = 5, w = 88, h = 30, text = if power then "PWR\n" .. tostring(power) else "PWR\n?", size = 13, color = if power then colors.purple else colors.muted, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center, alignY = Enum.TextYAlignment.Center })
	local def=catalog.getById(id)
	presentation.thumbnail(row,id,if def then def.rarity else "Common",animate)
	return row
end

-- ===================== contenedor =====================
local gui = Instance.new("ScreenGui")
gui.Name = "AnimeDraftDuelDraftUI"
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Enabled = false
gui.Parent = playerGui
presentation.stage(gui,playerGui)

local root = Instance.new("Frame")
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(DESIGN_W, DESIGN_H)
root.BackgroundTransparency = 1
root.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = root

local connections: { RBXScriptConnection } = {}

-- Fondo oscuro para las pantallas finales
local dimBackdrop = Instance.new("Frame")
dimBackdrop.Name = "DimBackdrop"
dimBackdrop.AnchorPoint = Vector2.new(0.5, 0.5)
dimBackdrop.Position = UDim2.fromScale(0.5, 0.5)
dimBackdrop.Size = UDim2.fromScale(1, 1)
dimBackdrop.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
dimBackdrop.BackgroundTransparency = 0.08
dimBackdrop.BorderSizePixel = 0
dimBackdrop.Visible = false
dimBackdrop.ZIndex = 20
dimBackdrop.Parent = root

-- Abandonar partida
local abandonButton = flatButton(root, {
	name = "Abandon", x = DESIGN_W - 166, y = 12, w = 150, h = 34,
	text = "ABANDONAR", fill = colors.bar, size = 12, textColor = colors.muted,
	radius = 8, strokeThickness = 2,
})
abandonButton.BackgroundTransparency = 0.3
abandonButton.AutoButtonColor = true

-- ===================== panel superior =====================
local topBlock = Instance.new("Frame")
topBlock.AnchorPoint = Vector2.new(0.5, 0)
topBlock.Position = UDim2.new(0.5, 0, 0, 8)
topBlock.Size = UDim2.fromOffset(460, 84)
topBlock.BackgroundTransparency = 1
topBlock.Parent = root
local roundLabel = label(topBlock, { name = "Round", x = 0, y = 0, w = 460, h = 18, text = "RONDA 1 / 10", size = 14, color = colors.text, alignX = Enum.TextXAlignment.Center })
local timerLabel = label(topBlock, { name = "Timer", x = 0, y = 16, w = 460, h = 38, text = "10", size = 33, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local barBack = Instance.new("Frame")
barBack.Name = "BarBack"
barBack.Position = UDim2.fromOffset(10, 60)
barBack.Size = UDim2.fromOffset(440, 14)
barBack.BackgroundColor3 = colors.bar
barBack.Parent = topBlock
roundCorners(barBack, 8)
stroke(barBack, colors.purple, 2)
local barFill = Instance.new("Frame")
barFill.Name = "Fill"
barFill.Size = UDim2.fromScale(1, 1)
barFill.BackgroundColor3 = colors.green
barFill.Parent = barBack
roundCorners(barFill, 8)

-- ===================== paneles laterales =====================
local function makePlayerPanel(props: { [string]: any })
	local bodyColor = props.body
	local deepColor = props.deep
	local panel = Instance.new("Frame")
	panel.Name = props.name
	panel.Size = UDim2.fromOffset(352, 478)
	panel.BackgroundColor3 = bodyColor
	panel.BackgroundTransparency = 0.07
	panel.Parent = root
	roundCorners(panel, 18)
	stroke(panel, deepColor, 4)
	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(10, 10)
	header.Size = UDim2.fromOffset(332, 46)
	header.BackgroundColor3 = props.header
	header.Font = Enum.Font.GothamBlack
	header.Text = props.title
	header.TextSize = 19
	header.TextColor3 = colors.ink
	header.Parent = panel
	roundCorners(header, 12)
	stroke(header, colors.ink, 3)
	label(panel, { name = "Caption", x = 0, y = 66, w = 352, h = 14, text = "DINERO DISPONIBLE", size = 10, color = colors.muted, alignX = Enum.TextXAlignment.Center })
	local budgetLabel = label(panel, { name = "Budget", x = 0, y = 79, w = 352, h = 50, text = "$20", size = 42, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
	local countLabel = label(panel, { name = "Count", x = 0, y = 140, w = 352, h = 22, text = "SELECCIONADOS (0)", size = 15, color = colors.text, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(12, 170)
	list.Size = UDim2.fromOffset(328, 268)
	list.BackgroundColor3 = colors.ink
	list.BackgroundTransparency = 0.55
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = deepColor
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = panel
	roundCorners(list, 10)
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 5)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list
	local listPadding = Instance.new("UIPadding")
	listPadding.PaddingLeft = UDim.new(0, 6)
	listPadding.PaddingRight = UDim.new(0, 6)
	listPadding.PaddingTop = UDim.new(0, 6)
	listPadding.PaddingBottom = UDim.new(0, 6)
	listPadding.Parent = list
	local emptyLabel = label(panel, { name = "Empty", x = 0, y = 268, w = 352, h = 18, text = "Aún no hay personajes", size = 13, color = colors.muted, alignX = Enum.TextXAlignment.Center })
	return {
		frame = panel,
		header = header,
		budget = budgetLabel,
		count = countLabel,
		list = list,
		empty = emptyLabel,
	}
end
local rivalPanel = makePlayerPanel({ name = "RivalPanel", title = "RIVAL", header = colors.red, body = colors.redBody, deep = colors.redDeep })
rivalPanel.frame.AnchorPoint = Vector2.new(0, 0.5)
rivalPanel.frame.Position = UDim2.fromOffset(14, 430)
local youPanel = makePlayerPanel({ name = "YouPanel", title = "YOU", header = colors.blue, body = colors.blueBody, deep = colors.blueDeep })
youPanel.frame.AnchorPoint = Vector2.new(1, 0.5)
youPanel.frame.Position = UDim2.new(1, -14, 0, 430)
presentation.panel(rivalPanel,colors.red)
presentation.panel(youPanel,colors.blue)
local setPips=presentation.pips(topBlock)

-- ===================== carta central =====================
-- El recuadro se ajusta a la proporción de cada meme y el nombre va fuera del arte.
local CARD_HEIGHT = 330
local CARD_MAX_WIDTH = 520

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, 92)
card.Size = UDim2.fromOffset(CARD_HEIGHT, CARD_HEIGHT)
card.BackgroundTransparency = 1
card.Parent = root
card.ZIndex = 2
local imageFrame = Instance.new("Frame")
imageFrame.Name = "Image"
imageFrame.AnchorPoint = Vector2.new(0.5, 0)
imageFrame.Position = UDim2.new(0.5, 0, 0, 0)
imageFrame.Size = UDim2.fromOffset(CARD_HEIGHT, CARD_HEIGHT)
imageFrame.BackgroundColor3 = colors.ink
imageFrame.ClipsDescendants = true
imageFrame.Parent = card
roundCorners(imageFrame, 16)
local imageOutline = stroke(imageFrame, Color3.fromRGB(238, 242, 255), 4)
local glyphCircle = Instance.new("Frame")
glyphCircle.AnchorPoint = Vector2.new(0.5, 0.5)
glyphCircle.Position = UDim2.fromScale(0.5, 0.45)
glyphCircle.Size = UDim2.fromOffset(170, 170)
glyphCircle.BackgroundColor3 = Color3.fromRGB(40, 48, 78)
glyphCircle.Parent = imageFrame
roundCorners(glyphCircle, 999)
local glyphLabel = label(glyphCircle, { name = "Glyph", x = 0, y = 46, w = 170, h = 78, text = "??", size = 54, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local memeImage = Instance.new("ImageLabel")
memeImage.Name = "Meme"
memeImage.Size = UDim2.fromScale(1, 1)
memeImage.BackgroundTransparency = 1
memeImage.ScaleType = Enum.ScaleType.Fit
memeImage.Visible = false
memeImage.Parent = imageFrame
roundCorners(memeImage, 14)
local soonLabel = label(imageFrame, { name = "Soon", x = 0, y = 0, w = CARD_HEIGHT, h = 20, text = "imagen próximamente", size = 12, color = colors.muted, alignX = Enum.TextXAlignment.Center })

-- Global ZIndex must place every card layer above its background.
imageFrame.ZIndex = card.ZIndex + 1
glyphCircle.ZIndex = card.ZIndex + 3
glyphLabel.ZIndex = card.ZIndex + 4
memeImage.ZIndex = card.ZIndex + 2
soonLabel.ZIndex = card.ZIndex + 4

-- El recuadro sigue la proporción real del meme para que se vea entero.
local function applyCardLayout(aspect: number)
	card:SetAttribute("MemeAspect",aspect)
	local width = CARD_HEIGHT * aspect
	local height = CARD_HEIGHT
	if width > CARD_MAX_WIDTH then
		width = CARD_MAX_WIDTH
		height = width / aspect
	elseif width < 240 then
		width = 240
		height = width / aspect
	end
	imageFrame.Size = UDim2.fromOffset(width, height)
	local glyphSize = math.min(170, width * 0.45)
	glyphCircle.Size = UDim2.fromOffset(glyphSize, glyphSize)
	glyphLabel.Size = UDim2.fromOffset(glyphSize, 78)
	glyphLabel.Position = UDim2.fromOffset(0, (glyphSize - 78) / 2)
	soonLabel.Size = UDim2.fromOffset(width, 20)
	soonLabel.Position = UDim2.fromOffset(0, height - 34)
	card.Size = UDim2.fromOffset(width, height)
end
applyCardLayout(16 / 9)

-- Texto bajo la carta
local subtitle = label(root, { name = "Subtitle", x = 420, y = 458, w = 660, h = 26, text = "A LA SUBASTA", size = 21, color = colors.text, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local bigAmount = label(root, { name = "BigAmount", x = 400, y = 482, w = 700, h = 56, text = "$1", size = 44, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local secretTag = label(root, { name = "SecretTag", x = 0, y = 540, w = DESIGN_W, h = 18, text = "PUJA SECRETA", size = 12, color = Color3.fromRGB(140, 255, 155), font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
secretTag.Text = "TU LLAMADA"

-- ===================== controles =====================
local controls = Instance.new("Frame")
controls.Name = "Controls"
controls.AnchorPoint = Vector2.new(0.5, 1)
controls.Position = UDim2.new(0.5, 0, 1, -10)
controls.Size = UDim2.fromOffset(400, 228)
controls.BackgroundTransparency = 1
controls.Parent = root
local submitBar = flatButton(controls, { name = "Submit", x = 0, y = 0, w = 400, h = 56, text = "PUJA $1", fill = colors.gold, size = 17 })
local decrementButton = flatButton(controls, { name = "Minus", x = 0, y = 66, w = 192, h = 50, text = "-$1", fill = colors.purple, size = 17 })
local increment5Button = flatButton(controls, { name = "Plus5", x = 208, y = 66, w = 192, h = 50, text = "+$5", fill = colors.green, size = 17 })
local incrementButton = flatButton(controls, { name = "Plus1", x = 0, y = 126, w = 192, h = 88, text = "+$1\nOFERTA", fill = colors.green, size = 21 })
local passButton = flatButton(controls, { name = "Pass", x = 208, y = 126, w = 192, h = 88, text = "PASE", fill = colors.redButton, size = 25 })
local noBudgetBanner = Instance.new("TextLabel")
noBudgetBanner.Name = "NoBudget"
noBudgetBanner.Position = UDim2.fromOffset(0, 66)
noBudgetBanner.Size = UDim2.fromOffset(400, 148)
noBudgetBanner.BackgroundColor3 = Color3.fromRGB(110, 34, 34)
noBudgetBanner.Text = "SIN PRESUPUESTO\n\nesa ronda cuenta como puja nula"
noBudgetBanner.TextSize = 17
noBudgetBanner.Font = Enum.Font.GothamBlack
noBudgetBanner.TextColor3 = colors.text
noBudgetBanner.Visible = false
noBudgetBanner.Parent = controls
roundCorners(noBudgetBanner, 12)

-- ===================== resultado de ronda =====================
-- Franja compacta: el resultado no puede tapar la zona de pujas.
local resultFrame = Instance.new("Frame")
resultFrame.Name = "Result"
resultFrame.AnchorPoint = Vector2.new(0.5, 0)
resultFrame.Position = UDim2.new(0.5, 0, 0, 444)
resultFrame.Size = UDim2.fromOffset(520, 76)
resultFrame.BackgroundColor3 = colors.bar
resultFrame.BackgroundTransparency = 0.15
resultFrame.Visible = false
resultFrame.ZIndex = 3
resultFrame.Parent = root
roundCorners(resultFrame, 14)
local winnerLabel = label(resultFrame, { name = "Winner", x = 0, y = 10, w = 520, h = 28, text = "GANADOR", size = 21, color = colors.green, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local bidsLabel = label(resultFrame, { name = "Bids", x = 0, y = 40, w = 520, h = 18, text = "Tu puja: $0 · Rival: $0", size = 13, color = colors.text, alignX = Enum.TextXAlignment.Center })
local budgetsLabel = label(resultFrame, { name = "Budgets", x = 0, y = 56, w = 520, h = 16, text = "Saldo — vos: $0 · rival: $0", size = 12, color = colors.muted, alignX = Enum.TextXAlignment.Center })
-- Los textos van por encima del fondo de la franja.
winnerLabel.ZIndex = resultFrame.ZIndex + 1
bidsLabel.ZIndex = resultFrame.ZIndex + 1
budgetsLabel.ZIndex = resultFrame.ZIndex + 1

-- ===================== finales =====================
local finishedFrame = Instance.new("Frame")
finishedFrame.Name = "Finished"
finishedFrame.AnchorPoint = Vector2.new(0.5, 0.5)
finishedFrame.Position = UDim2.fromScale(0.5, 0.5)
finishedFrame.Size = UDim2.fromOffset(1020, 556)
finishedFrame.BackgroundColor3 = colors.bar
finishedFrame.BackgroundTransparency = 0
finishedFrame.Visible = false
finishedFrame.ZIndex = 4
finishedFrame.Parent = root
roundCorners(finishedFrame, 18)
stroke(finishedFrame, colors.gold, 4)
label(finishedFrame, { name = "Title", x = 0, y = 20, w = 1020, h = 36, text = "DRAFT COMPLETADO", size = 29, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local finishedSubtitle = label(finishedFrame, { name = "Subtitle", x = 0, y = 60, w = 1020, h = 16, text = "10 rondas completadas · poderes revelados", size = 12, color = colors.muted, alignX = Enum.TextXAlignment.Center })
local function finishedColumn(props: { [string]: any })
	local body = Instance.new("Frame")
	body.Name = props.name
	body.Position = UDim2.fromOffset(props.x, 92)
	body.Size = UDim2.fromOffset(466, 300)
	body.BackgroundColor3 = props.body
	body.BackgroundTransparency = 0.07
	body.Parent = finishedFrame
	roundCorners(body, 12)
	stroke(body, props.deep, 3)
	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(8, 8)
	header.Size = UDim2.fromOffset(450, 34)
	header.BackgroundColor3 = props.header
	header.Font = Enum.Font.GothamBlack
	header.Text = props.title
	header.TextSize = 15
	header.TextColor3 = colors.ink
	header.Parent = body
	roundCorners(header, 10)
	stroke(header, colors.ink, 2)
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(8, 48)
	list.Size = UDim2.fromOffset(450, 238)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = props.deep
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = body
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = list
	return { body = body, header = header, list = list }
end
local finishedYou = finishedColumn({ name = "YouCol", x = 26, title = "YOU", header = colors.blue, body = colors.blueBody, deep = colors.blueDeep })
local finishedRival = finishedColumn({ name = "RivalCol", x = 528, title = "RIVAL", header = colors.red, body = colors.redBody, deep = colors.redDeep })
local finishedWinner = label(finishedFrame, { name = "Winner", x = 30, y = 396, w = 960, h = 46, text = "", size = 24, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local doneButton = flatButton(finishedFrame, { name = "Done", x = 30, y = 448, w = 640, h = 70, text = "VOLVER AL LOBBY", fill = colors.gold, size = 22 })
local rematchButton = flatButton(finishedFrame, { name = "Rematch", x = 690, y = 448, w = 300, h = 70, text = "REVANCHA", fill = colors.cyan, size = 20 })

-- ===================== ruleta de premio =====================
-- Al ganar una partida el servidor sortea un meme y el cliente gira la ruleta
-- hasta frenar en ese meme (estilo apertura de cajas).
local victoryReel = require(ReplicatedStorage.VictoryReel)
local goldEdge = require(ReplicatedStorage.DraftAngel)
local ROULETTE_CELL = victoryReel.cell + victoryReel.gap
local function upperName(value: string): string
	local replaced = value
		:gsub("á", "Á"):gsub("é", "É"):gsub("í", "Í")
		:gsub("ó", "Ó"):gsub("ú", "Ú"):gsub("ü", "Ü")
		:gsub("ñ", "Ñ")
	return string.upper(replaced)
end
local rouletteFrame = Instance.new("Frame")
rouletteFrame.Name = "Roulette"
rouletteFrame.Size = UDim2.fromScale(1, 1)
rouletteFrame.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
rouletteFrame.BackgroundTransparency = 0.18
rouletteFrame.BorderSizePixel = 0
rouletteFrame.Visible = false
rouletteFrame.ZIndex = 50
rouletteFrame.Parent = gui
label(rouletteFrame, { name = "Title", x = 0, y = 70, w = DESIGN_W, h = 44, text = "¡GANASTE LA PARTIDA!", size = 34, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local rouletteSubtitle = label(rouletteFrame, { name = "Subtitle", x = 0, y = 118, w = DESIGN_W, h = 24, text = "Girando la ruleta de memes...", size = 15, color = colors.muted, alignX = Enum.TextXAlignment.Center })
local rouletteWindow = Instance.new("Frame")
rouletteWindow.Name = "Window"
rouletteWindow.AnchorPoint = Vector2.new(0.5, 0.5)
rouletteWindow.Position = UDim2.new(0.5, 0, 0.46, 0)
rouletteWindow.Size = UDim2.fromScale(.9,.4)
rouletteWindow.BackgroundColor3 = Color3.fromRGB(14, 17, 30)
rouletteWindow.BorderSizePixel = 0
rouletteWindow.ClipsDescendants = true
rouletteWindow.Parent = rouletteFrame
roundCorners(rouletteWindow, 14)
local rouletteStrip = Instance.new("Frame")
rouletteStrip.Name = "Strip"
rouletteStrip.Size = UDim2.fromOffset(0, 220)
rouletteStrip.BackgroundTransparency = 1
rouletteStrip.Parent = rouletteWindow
local rouletteLayout = Instance.new("UIListLayout")
rouletteLayout.FillDirection = Enum.FillDirection.Horizontal
rouletteLayout.Padding = UDim.new(0, victoryReel.gap)
rouletteLayout.SortOrder = Enum.SortOrder.LayoutOrder
rouletteLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rouletteLayout.Parent = rouletteStrip
local roulettePointer = Instance.new("TextLabel")
roulettePointer.Name = "Pointer"
roulettePointer.AnchorPoint = Vector2.new(0.5, 1)
roulettePointer.Position = UDim2.new(0.5, 0, 0.311, 0)
roulettePointer.Size = UDim2.fromOffset(40, 30)
roulettePointer.BackgroundTransparency = 1
roulettePointer.Font = Enum.Font.GothamBlack
roulettePointer.Text = "▼"
roulettePointer.TextSize = 30
roulettePointer.TextColor3 = colors.gold
roulettePointer.TextStrokeTransparency = 0.6
roulettePointer.ZIndex = 60
roulettePointer.Parent = rouletteFrame
local rouletteLine = roulettePointer:Clone()
rouletteLine.Name = "PointerLine"
rouletteLine.AnchorPoint = Vector2.new(0.5, 0)
rouletteLine.Position = UDim2.new(0.5, 0, 0.311, 0)
rouletteLine.Size = UDim2.fromOffset(4, 250)
rouletteLine.Text = "▲"
rouletteLine.BackgroundTransparency = 1
rouletteLine.BorderSizePixel = 0
rouletteLine.ZIndex = 60
rouletteLine.Parent = rouletteFrame
local prizeFrame = Instance.new("Frame")
prizeFrame.Name = "Prize"
prizeFrame.AnchorPoint = Vector2.new(0.5, 0.5)
prizeFrame.Position = UDim2.new(0.5, 0, 0.47, 0)
prizeFrame.Size = UDim2.fromOffset(340, 360)
prizeFrame.BackgroundColor3 = colors.bar
prizeFrame.BorderSizePixel = 0
prizeFrame.Visible = false
prizeFrame.ZIndex = 55
prizeFrame.Parent = rouletteFrame
roundCorners(prizeFrame, 16)
stroke(prizeFrame, colors.gold, 4)
local prizeImage = Instance.new("ImageLabel")
prizeImage.Name = "Image"
prizeImage.Position = UDim2.fromOffset(50, 20)
prizeImage.Size = UDim2.fromOffset(240, 240)
prizeImage.BackgroundTransparency = 1
prizeImage.ScaleType = Enum.ScaleType.Fit
prizeImage.Parent = prizeFrame
roundCorners(prizeImage, 12)
local prizeName = label(prizeFrame, { name = "Name", x = 10, y = 266, w = 320, h = 30, text = "", size = 22, color = colors.text, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local prizeMeta = label(prizeFrame, { name = "Meta", x = 10, y = 298, w = 320, h = 24, text = "", size = 14, color = colors.muted, alignX = Enum.TextXAlignment.Center })
local prizeButton = flatButton(prizeFrame, { name = "Continue", x = 20, y = 322, w = 300, h = 48, text = "VER RESULTADO", fill = colors.gold, size = 17 })
prizeButton.Visible = false
victoryReel.mount(rouletteFrame,rouletteWindow,rouletteStrip,roulettePointer,rouletteLine,prizeFrame)
local stopPrizeGlow: (() -> ())? = nil
local spinVersion = 0
rouletteFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if not rouletteFrame.Visible then
		spinVersion += 1
		if stopPrizeGlow then stopPrizeGlow(); stopPrizeGlow=nil end
	end
end)
local function showPrize(characterId: string, refund: number)
	local character = catalog.getById(characterId)
	if not character then return end
	local info = MemeImages.get(characterId)
	prizeImage.Image = if info then info.image else ""
	prizeName.Text = upperName(character.name)
	local style=effects.styles[character.rarity] or effects.styles.Common
	prizeMeta.Text = if refund > 0 then string.format("REPETIDO · +%d MONEDAS", refund) else style.title
	if gui.Enabled and rouletteFrame.Visible then require(ReplicatedStorage.AudioMixer).reward(character.rarity) end
	prizeMeta.TextColor3 = style.light
	local outline=prizeFrame:FindFirstChildOfClass("UIStroke")
	if outline then outline.Color=style.color end
	rouletteWindow.Visible = false
	roulettePointer.Visible = false
	rouletteLine.Visible = false
	rouletteSubtitle.Text = "TU RECOMPENSA"
	prizeFrame.Visible = true
	prizeButton.Visible = true
	raiseZIndex(prizeFrame, 60)
	if character.rarity=="Legendary" and outline then stopPrizeGlow=goldEdge(outline) end
end
local function buildRouletteStrip(characterId: string): number
	for _, child in ipairs(rouletteStrip:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local index = 0
	local targetIndex = 0
	for order = 1, 3 do
		-- El catálogo está agrupado por rareza; barajar cada vuelta evita que
		-- todas las cartas de una misma rareza queden pegadas en la tira.
		local roster = table.clone(catalog.all)
		for i = #roster, 2, -1 do
			local j = rng:NextInteger(1, i)
			roster[i], roster[j] = roster[j], roster[i]
		end
		for _, character in ipairs(roster) do
			index += 1
			local cell = Instance.new("Frame")
			cell.Name = character.id
			cell.LayoutOrder = index
			cell.Size = UDim2.fromOffset(victoryReel.cell, victoryReel.height)
			cell.BackgroundColor3 = Color3.fromRGB(24, 28, 48)
			cell.BorderSizePixel = 0
			cell.Parent = rouletteStrip
			roundCorners(cell, 12)
			local info = MemeImages.get(character.id)
			local image = Instance.new("ImageLabel")
			image.Name = "Image"
			image.Position = UDim2.fromOffset(6, 6)
			image.Size = UDim2.fromOffset(196, 196)
			image.BackgroundTransparency = 1
			image.Image = if info then info.image else ""
			image.ScaleType = Enum.ScaleType.Fit
			image.Parent = cell
			local style=effects.styles[character.rarity] or effects.styles.Common
			stroke(cell,style.color,2).Transparency=.35
			local cellName = label(cell, { name = "Name", x = 6, y = 204, w = 196, h = 35, text = upperName(character.name), size = 17, color = colors.text, wrapped=true, alignX = Enum.TextXAlignment.Center })
			cellName.TextScaled=true
			Instance.new("UITextSizeConstraint",cellName).MaxTextSize=18
			label(cell, { name = "Meta", x = 4, y = 241, w = 200, h = 22, text = style.title, size = 15, color = style.light, alignX = Enum.TextXAlignment.Center })
			if character.id == characterId and order == 2 then
				targetIndex = index
			end
		end
	end
	rouletteStrip.Size = UDim2.fromOffset(index * ROULETTE_CELL, victoryReel.height)
	return targetIndex
end
local function playRoulette(characterId: string, refund: number)
	spinVersion += 1
	local version=spinVersion
	if stopPrizeGlow then stopPrizeGlow();stopPrizeGlow=nil end
	local targetIndex = buildRouletteStrip(characterId)
	if targetIndex==0 then finishedFrame.Visible=true;return end
	rouletteSubtitle.Text="El premio está bajo las flechas"
	rouletteFrame.Visible = true
	gui.Enabled = true
	-- La ruleta tapa la pantalla de subasta.
	card.Visible = false
	controls.Visible = false
	resultFrame.Visible = false
	topBlock.Visible = false
	rivalPanel.frame.Visible = false
	youPanel.frame.Visible = false
	abandonButton.Visible = false
	subtitle.Visible = false
	bigAmount.Visible = false
	secretTag.Visible = false
	dimBackdrop.Visible = true
	prizeFrame.Visible = false
	prizeButton.Visible = false
	rouletteWindow.Visible = true
	roulettePointer.Visible = true
	rouletteLine.Visible = true
	rouletteStrip.Position = UDim2.fromOffset(-3 * ROULETTE_CELL, 0)
	local finalX = -((targetIndex - 1) * ROULETTE_CELL + victoryReel.cell / 2)
	local tween = TweenService:Create(rouletteStrip, TweenInfo.new(7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(finalX, 0),
	})
	tween.Completed:Once(function(state)
		if state~=Enum.PlaybackState.Completed or version~=spinVersion then return end
		local selected=rouletteStrip:FindFirstChild(characterId)
		for _,c in rouletteStrip:GetChildren() do
			if c:IsA("Frame") and c.LayoutOrder==targetIndex then selected=c;break end
		end
		local rim=if selected then selected:FindFirstChildOfClass("UIStroke") else nil
		if rim then rim.Color=colors.gold;rim.Transparency=0;rim.Thickness=4 end
		rouletteSubtitle.Text="¡ESTE ES TU MEME!"
		task.delay(.85,function() if version==spinVersion and rouletteFrame.Visible then showPrize(characterId, refund) end end)
	end)
	require(ReplicatedStorage.AudioMixer).follow(rouletteStrip,0,ROULETTE_CELL,tween,function() return gui.Enabled and rouletteFrame.Visible end)
	tween:Play()
	raiseZIndex(rouletteFrame, 55)
end


local cancelledFrame = Instance.new("Frame")
cancelledFrame.Name = "Cancelled"
cancelledFrame.AnchorPoint = Vector2.new(0.5, 0.5)
cancelledFrame.Position = UDim2.fromScale(0.5, 0.5)
cancelledFrame.Size = UDim2.fromOffset(620, 300)
cancelledFrame.BackgroundColor3 = colors.bar
cancelledFrame.BackgroundTransparency = 0.04
cancelledFrame.Visible = false
cancelledFrame.ZIndex = 4
cancelledFrame.Parent = root
roundCorners(cancelledFrame, 16)
stroke(cancelledFrame, colors.redButton, 3)
label(cancelledFrame, { name = "Title", x = 0, y = 56, w = 620, h = 32, text = "PARTIDA CANCELADA", size = 27, color = colors.redButton, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
label(cancelledFrame, { name = "Body", x = 40, y = 108, w = 540, h = 20, text = "Un participante abandonó la partida.", size = 14, color = colors.muted, alignX = Enum.TextXAlignment.Center })
local backButton = flatButton(cancelledFrame, { name = "Back", x = 40, y = 164, w = 540, h = 66, text = "VOLVER AL LOBBY", fill = colors.gold, size = 19 })

-- Las pantallas finales deben quedar por encima del fondo oscuro y de la mesa de subasta.
raiseZIndex(finishedFrame, 30)
raiseZIndex(cancelledFrame, 30)

-- ===================== estado y lógica =====================
local view = {
	active = false,
	matchId = nil :: string?,
	-- Se conserva al terminar para que la revancha sepa qué partida repetir.
	lastMatchId = nil :: string?,
	localSlot = "PlayerOne" :: Types.PlayerSlot,
	opponentName = "Rival",
	phase = "Waiting" :: string,
	round = 0,
	lastRound = 0,
	localBudget = 20,
	highBid = 0,
	highBidder = nil :: Types.PlayerSlot?,
	turnSlot = nil :: Types.PlayerSlot?,
	sendingAction = false,
	rematchPending = false,
	pendingAmount = 1,
	countdownEnds = 0,
	myTeam = {} :: { Types.TeamEntry & { name: string?, power: number? } },
	rivalTeam = {} :: { Types.TeamEntry & { name: string?, power: number? } },
}
local function youHeader(): string
	return "YOU · " .. player.Name
end
local function isMyTurn(): boolean
	return view.active and view.phase == "Bidding" and view.turnSlot == view.localSlot
end
local function clearFrame(frame: Instance)
	-- Sólo borra las filas; conserva UIListLayout/UIPadding del contenedor.
	for _, child in ipairs(frame:GetChildren()) do
		if child.Name == "Row" then child:Destroy() end
	end
end
local function renderList(roundFrame: ScrollingFrame, entries: { Types.TeamEntry & { name: string?, power: number? } })
	local old: {[number]:Frame}={}
	for _,child in roundFrame:GetChildren() do if child:IsA("Frame") and child.Name=="Row" then old[child.LayoutOrder]=child end end
	for i=1,math.max(5,#entries) do
		local entry=entries[i]
		local previous=old[i];old[i]=nil
		if previous and previous:GetAttribute("Id")==(if entry then entry.characterId else nil) then continue end
		if previous then previous:Destroy() end
		if not entry then presentation.slot(roundFrame,i);continue end
		local definition = catalog.getById(entry.characterId)
		local name = entry.name or (definition and definition.name) or entry.characterId
		local row=teamRow(roundFrame,name,entry.pricePaid,entry.power,entry.characterId,true)
		row.LayoutOrder=i;row:SetAttribute("Id",entry.characterId)
	end
	for _,c in old do c:Destroy() end
end
local function updateCounts()
	local myCount = #view.myTeam
	local rivalCount = #view.rivalTeam
	youPanel.count.Text = string.format("SELECCIONADOS (%d)", myCount)
	rivalPanel.count.Text = string.format("SELECCIONADOS (%d)", rivalCount)
	youPanel.empty.Visible = false
	rivalPanel.empty.Visible = false
	renderList(youPanel.list, view.myTeam)
	renderList(rivalPanel.list, view.rivalTeam)
end
-- Updates button states based on whose turn it is, who leads, and budget.
local function updateControlStates()
	local bidding = view.active and view.phase == "Bidding"
	local minimum = if view.highBid == 0 then 1 else view.highBid + 1
	local affordable = view.localBudget >= minimum
	local canControl = bidding and not view.sendingAction and view.turnSlot == view.localSlot and affordable
	local canPass = bidding and not view.sendingAction and view.turnSlot == view.localSlot
	submitBar.AutoButtonColor = canControl
	decrementButton.AutoButtonColor = canControl
	increment5Button.AutoButtonColor = canControl
	incrementButton.AutoButtonColor = canControl
	passButton.AutoButtonColor = canPass
	submitBar.BackgroundColor3 = if canControl then colors.gold else Color3.fromRGB(110, 100, 66)
	decrementButton.BackgroundColor3 = if canControl then colors.purple else Color3.fromRGB(84, 58, 122)
	increment5Button.BackgroundColor3 = if canControl then colors.green else Color3.fromRGB(46, 120, 55)
	incrementButton.BackgroundColor3 = if canControl then colors.green else Color3.fromRGB(46, 120, 55)
	passButton.BackgroundColor3 = if canPass then colors.redButton else Color3.fromRGB(120, 56, 56)
	if not bidding then
		submitBar.Text = "-"
	elseif view.turnSlot ~= view.localSlot then
		submitBar.Text = "ESPERANDO AL RIVAL..."
	elseif not affordable then
		submitBar.Text = "SIN PRESUPUESTO"
	elseif view.sendingAction then
		submitBar.Text = "ENVIANDO..."
	else
		submitBar.Text = string.format("OFERTAR $%d", view.pendingAmount)
	end
	noBudgetBanner.Visible = false
	for _,button in {submitBar,decrementButton,incrementButton,increment5Button} do button.Interactable=canControl end
	passButton.Interactable=canPass
	bigAmount.Text = if not bidding then "-" elseif view.highBid == 0 then "SIN OFERTAS" else string.format("$%d  ·  %s",view.highBid,if view.highBidder==view.localSlot then player.DisplayName else view.opponentName)
	for _,p in {youPanel,rivalPanel} do
		local lead=bidding and view.highBid>0 and ((view.highBidder==view.localSlot)==(p==youPanel))
		p.frame.Leading.Visible=lead;p.count.Visible=not lead
	end
	bigAmount.TextColor3 = if not bidding then colors.muted elseif view.highBid == 0 then colors.muted elseif view.highBidder == view.localSlot then colors.green else colors.gold
end
local function clampPending(value: number): number
	local minimum = if view.highBid == 0 then 1 else view.highBid + 1
	local budget = math.max(minimum, view.localBudget)
	return math.clamp(math.floor(value or minimum), minimum, budget)
end
local function adjust(delta: number)
	if not view.active or view.phase ~= "Bidding" then return end
	if view.turnSlot ~= view.localSlot or view.sendingAction then return end
	if view.localBudget < 1 then return end
	view.pendingAmount = clampPending(view.pendingAmount + delta)
	updateControlStates()
end
local function submitBid()
	if not view.active or view.phase ~= "Bidding" or view.matchId == nil then return end
	if view.sendingAction or view.turnSlot ~= view.localSlot then return end
	local minimum = if view.highBid == 0 then 1 else view.highBid + 1
	local amount = if view.pendingAmount then view.pendingAmount else minimum
	if view.localBudget < minimum then return end
	amount = math.clamp(math.floor(amount), minimum, view.localBudget)
	if amount > view.localBudget or amount < minimum then return end
	view.sendingAction = true
	updateControlStates()
	command:FireServer({ action = "PlaceBid", matchId = view.matchId, round = view.round, amount = amount })
end
local function passRound()
	if not view.active or view.phase ~= "Bidding" or view.turnSlot ~= view.localSlot or view.sendingAction then return end
	view.sendingAction = true
	updateControlStates()
	command:FireServer({ action = "Pass", matchId = view.matchId, round = view.round, amount = 1 })
end

-- Temporizador según el reloj del servidor.
task.spawn(function()
	while true do
		task.wait(0.1)
		if not view.active or view.phase ~= "Bidding" then continue end
		local remaining = math.max(0, view.countdownEnds - Workspace:GetServerTimeNow())
		timerLabel.Text = tostring(math.ceil(remaining))
		barFill.BackgroundTransparency=if remaining<=5 then .19*(1+math.cos(remaining*6.28)) else 0
		timerLabel.TextColor3 = if remaining <= 3 then Color3.fromRGB(255, 118, 118) else colors.gold
		local fraction = math.clamp(remaining / 10, 0, 1)
		barFill.Size = UDim2.fromScale(fraction, 1)
		barFill.BackgroundColor3 = if remaining <= 3 then Color3.fromRGB(255, 118, 118) elseif remaining <= 6 then colors.gold else colors.green
	end
end)

-- Abandonar pide confirmación: un misclick terminaba la partida de los dos.
local abandonArmed = false
local abandonToken = 0
local function resetAbandon()
	abandonArmed = false
	abandonToken += 1
	abandonButton.Text = "ABANDONAR"
end

-- Botón abandonar: deja la partida y vuelve al lobby.
table.insert(connections, abandonButton.Activated:Connect(function()
	if not view.active or not view.matchId then return end
	if not abandonArmed then
		abandonArmed = true
		abandonToken += 1
		local token = abandonToken
		abandonButton.Text = "¿ABANDONAR? TOCÁ DE NUEVO"
		task.delay(3, function()
			if token == abandonToken and abandonArmed then
				abandonArmed = false
				abandonButton.Text = "ABANDONAR"
			end
		end)
		return
	end
	resetAbandon()
	lobbyRequest:FireServer({ action = "Leave", matchId = view.matchId })
end))
table.insert(connections, incrementButton.Activated:Connect(function() adjust(1) end))
table.insert(connections, increment5Button.Activated:Connect(function() adjust(5) end))
table.insert(connections, decrementButton.Activated:Connect(function() adjust(-1) end))
table.insert(connections, submitBar.Activated:Connect(submitBid))
table.insert(connections, passButton.Activated:Connect(passRound))
table.insert(connections, doneButton.Activated:Connect(function()
	gui.Enabled = false
	view.active = false
	view.matchId = nil
end))
-- Revancha: pide otra mesa con el mismo rival. El servidor la arma cuando
-- los dos aceptan, y la partida nueva llega como un Start normal.
local rematchToken = 0
local function resetRematch()
	rematchToken += 1
	view.rematchPending = false
	rematchButton.Text = "REVANCHA"
	rematchButton.AutoButtonColor = true
end
table.insert(connections, rematchButton.Activated:Connect(function()
	if view.phase ~= "Finished" or not view.lastMatchId or view.rematchPending then return end
	view.rematchPending = true
	rematchToken += 1
	local token = rematchToken
	rematchButton.Text = "ESPERANDO…"
	rematchButton.AutoButtonColor = false
	lobbyRequest:FireServer({ action = "Rematch", matchId = view.lastMatchId })
	-- La oferta del servidor vence a los 60s: hay que reintentar antes.
	task.delay(55, function()
		if token == rematchToken and view.rematchPending then
			view.rematchPending = false
			rematchButton.Text = "NO SE PUDO · REINTENTAR"
			rematchButton.AutoButtonColor = true
		end
	end)
end))
table.insert(connections, lobbyState.OnClientEvent:Connect(function(snapshot: unknown)
	if not view.rematchPending then return end
	if typeof(snapshot) ~= "table" then return end
	local message = (snapshot :: any).message
	if typeof(message) == "string" and message ~= "" then
		-- Rechazo o expiración: se libera el botón para poder reintentar.
		view.rematchPending = false
		rematchButton.Text = "NO SE PUDO · REINTENTAR"
		rematchButton.AutoButtonColor = true
	end
end))
table.insert(connections, backButton.Activated:Connect(function()
	gui.Enabled = false
	view.active = false
	view.matchId = nil
end))

local function resetForNewMatch()
	view.myTeam = {}
	view.rivalTeam = {}
	view.highBid = 0
	view.highBidder = nil
	view.turnSlot = nil
	view.sendingAction = false
	view.lastRound = 0
	view.pendingAmount = 1
	view.round = 0
	view.phase = "Setup"
	view.lastMatchId = nil
	updateCounts()
	resetRematch()
	resetAbandon()
	topBlock.Visible = true
	rivalPanel.frame.Visible = true
	youPanel.frame.Visible = true
	abandonButton.Visible = true
	dimBackdrop.Visible = false
	finishedFrame.Visible = false
	cancelledFrame.Visible = false
	resultFrame.Visible = false
	card.Visible = true
	controls.Visible = true
	subtitle.Visible = true
	bigAmount.Visible = true
	secretTag.Visible = true
	subtitle.Text = "A LA SUBASTA"
end

table.insert(connections, routing.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local data = payload :: Types.MatchRouting
	if data.action == "Start" and typeof(data.matchId) == "string" then
		resetForNewMatch()
		view.active = true
		view.matchId = data.matchId
		view.localSlot = data.localSlot or "PlayerOne"
		view.opponentName = data.opponentName or "Rival"
		view.phase = "Setup"
		view.countdownEnds = Workspace:GetServerTimeNow() + 10
		gui.Enabled = true
		youPanel.header.Text = player.DisplayName.." · VOS"
		rivalPanel.header.Text = view.opponentName.." · JUGADOR"
		presentation.avatar(youPanel,player)
		local opponent: Player?=nil
		for _,p in Players:GetPlayers() do if p~=player and p.DisplayName==view.opponentName then opponent=p;break end end
		presentation.avatar(rivalPanel,opponent)
		presentation.cash(youPanel.budget,20);presentation.cash(rivalPanel.budget,20)
	elseif data.action == "Cancel" and view.active and data.matchId == view.matchId then
		view.active = false
		view.matchId = nil
		view.sendingAction = false
		local cancelTitle = cancelledFrame:FindFirstChild("Title") :: TextLabel?
		local cancelBody = cancelledFrame:FindFirstChild("Body") :: TextLabel?
		if cancelTitle and cancelBody then
			if data.leftByLocal then
				cancelTitle.Text = "ABANDONASTE LA PARTIDA"
				cancelBody.Text = "Saliste antes de que terminara la subasta."
			else
				cancelTitle.Text = "PARTIDA CANCELADA"
				cancelBody.Text = "Un participante abandonó la partida."
				if data.forfeitCoins then
					cancelBody.Text = string.format("Tu rival abandonó. Recibiste %d monedas.", data.forfeitCoins)
				end
			end
		end
		card.Visible = false
		controls.Visible = false
		resultFrame.Visible = false
		subtitle.Visible = false
		bigAmount.Visible = false
		secretTag.Visible = false
		topBlock.Visible = false
		rivalPanel.frame.Visible = false
		youPanel.frame.Visible = false
		abandonButton.Visible = false
		dimBackdrop.Visible = true
		finishedFrame.Visible = false
		cancelledFrame.Visible = true
		gui.Enabled = true
	end
end))

local stopEffects:(()->())?=nil
local function clearEffects()
	if stopEffects then stopEffects();stopEffects=nil end
end
table.insert(connections,card:GetPropertyChangedSignal("Visible"):Connect(function() if not card.Visible then clearEffects() end end))
table.insert(connections, state.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local snapshot = payload :: Types.AuctionSnapshot
	if not view.active or snapshot.matchId ~= view.matchId or snapshot.round < view.round then return end
	local sameRound = view.lastRound == snapshot.round
	local sameHighBid = view.highBid == snapshot.highBid
	view.matchId = snapshot.matchId
	view.phase = snapshot.phase
	view.round = snapshot.round
	view.localSlot = snapshot.localSlot
	view.localBudget = snapshot.localBudget
	view.countdownEnds = snapshot.deadline
	view.highBid = snapshot.highBid
	view.highBidder = snapshot.highBidder
	view.turnSlot = snapshot.turnSlot
	roundLabel.Text = string.format("RONDA %d / %d", snapshot.round, snapshot.totalRounds)
	setPips(snapshot.round)
	presentation.cash(youPanel.budget,snapshot.localBudget);presentation.cash(rivalPanel.budget,snapshot.opponentBudget)
	if sameRound and not sameHighBid then presentation.bid(bigAmount) end
	local character = snapshot.character
	if character then
		local memeInfo = MemeImages.get(character.id)
		local asset = memeInfo and memeInfo.image or nil
		memeImage.Image = asset or ""
		memeImage.Visible = asset ~= nil
		card:SetAttribute("MemeAspect",if memeInfo then memeInfo.width / memeInfo.height else 16 / 9)
		if asset then
			task.spawn(function()
				pcall(function()
					ContentProvider:PreloadAsync({ asset })
				end)
			end)
		end
		glyphCircle.Visible = asset == nil
		soonLabel.Visible = asset == nil
		glyphLabel.Text = character.portrait.glyph
		glyphLabel.TextColor3 = character.portrait.color
		glyphCircle.BackgroundColor3 = Color3.fromRGB(
			math.floor(character.portrait.color.R * 70 + 24),
			math.floor(character.portrait.color.G * 70 + 24),
			math.floor(character.portrait.color.B * 70 + 24)
		)
		if not sameRound or not stopEffects then
			clearEffects();stopEffects=effects.enter(imageFrame,imageOutline,character.rarity)
		end
	end
	view.lastRound = snapshot.round
	view.sendingAction = false
	-- Si nada cambió no se pisa la puja que el jugador estaba armando.
	if not sameRound or not sameHighBid or snapshot.phase ~= "Bidding" then
		view.pendingAmount = clampPending(view.highBid + 1)
	end
	local bidding = snapshot.phase == "Bidding"
	resultFrame.Visible = snapshot.phase == "RoundResult" or snapshot.phase == "Revealing"
	controls.Visible = bidding
	subtitle.Visible = bidding
	bigAmount.Visible = bidding
	secretTag.Visible = bidding
	if bidding then
		subtitle.Text = if character then character.name else "A LA SUBASTA"
		local style=effects.styles[if character then character.rarity else "Common"] or effects.styles.Common
		secretTag.Text="A LA SUBASTA   /   "..style.title.."   ·   PWR ?";secretTag.TextColor3=style.light
	end
	updateControlStates()
end))

table.insert(connections, bidResponse.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local data = payload :: Types.AuctionBidResponse
	if not view.active or data.matchId ~= view.matchId or data.round ~= view.round or view.phase ~= "Bidding" then return end
	view.sendingAction = false
	if not data.accepted then
		subtitle.Text = data.reason or "No se pudo pujar."
	end
	updateControlStates()
end))

table.insert(connections, reveal.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local data = payload :: Types.AuctionRoundReveal
	if not view.active or data.matchId ~= view.matchId or data.round ~= view.round then return end
	view.phase = "RoundResult"
	view.sendingAction = false
	resultFrame.Visible = true
	controls.Visible = false
	secretTag.Visible = false
	local myBudget = if view.localSlot == "PlayerOne" then data.playerOneBudget else data.playerTwoBudget
	local oppBudget = if view.localSlot == "PlayerOne" then data.playerTwoBudget else data.playerOneBudget
	bidsLabel.Text = if data.winner == "NoSale" then "Nadie ofreció por este personaje."
		else string.format("Adquirido por $%d — puja ganadora%s", data.winningBid, if data.viaTimeout then " (por tiempo)" else "")
	local opener = if data.round % 2 == 1 then "PlayerOne" else "PlayerTwo"
	local openerName = if opener == view.localSlot then "vos" else "el rival"
	local opening = if data.winner == "NoSale" then "Nadie abrió la subasta." else string.format("La subasta la abrió %s.", openerName)
	budgetsLabel.Text = string.format("Saldo — vos: $%d · rival: $%d · %s", myBudget, oppBudget, opening)
	presentation.cash(youPanel.budget,myBudget);presentation.cash(rivalPanel.budget,oppBudget)
	subtitle.Visible=false;bigAmount.Visible=false
	winnerLabel.Text = if data.winner == "NoSale" then "SIN VENTA" elseif data.winner == view.localSlot then "¡TE LLEVÁS EL MEME!" else "¡SE LO LLEVA EL RIVAL!"
	if data.winner==view.localSlot then presentation.coins(resultFrame) end
	winnerLabel.TextColor3 = if data.winner == "NoSale" then colors.muted elseif data.winner == view.localSlot then colors.green else colors.redButton
	if data.winner ~= "NoSale" then
		local entry: Types.TeamEntry & { name: string } = { characterId = data.characterId, round = data.round, pricePaid = data.winningBid, name = data.characterName }
		if data.winner == view.localSlot then
			table.insert(view.myTeam, entry)
		else
			table.insert(view.rivalTeam, entry)
		end
		updateCounts()
	end
	updateControlStates()
end))

local function fillFinishedList(list: ScrollingFrame, entries: { Types.RevealedTeamEntry })
	clearFrame(list)
	for _, entry in ipairs(entries) do
		local definition = catalog.getById(entry.characterId)
		local name = (definition and definition.name) or entry.characterId
		teamRow(list,name,entry.pricePaid,entry.power,entry.characterId,false)
	end
end
local waitingForRoulette = false
local rouletteReward = network:WaitForChild("RouletteReward", 10) :: RemoteEvent?
if rouletteReward then
	table.insert(connections, rouletteReward.OnClientEvent:Connect(function(payload: unknown)
		if typeof(payload) ~= "table" then return end
		local reward = payload :: { characterId: string, rarity: string, owned: boolean, refund: number? }
		if typeof(reward.characterId) ~= "string" then return end
		waitingForRoulette = false
		playRoulette(reward.characterId, reward.refund or 0)
	end))
end
table.insert(connections, prizeButton.Activated:Connect(function()
	rouletteFrame.Visible = false
	finishedFrame.Visible = true
end))

table.insert(connections, finished.OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then return end
	local data = payload :: Types.DraftFinishedSnapshot
	if not view.active or data.matchId ~= view.matchId then return end
	view.active = false
	view.phase = "Finished"
	view.lastMatchId = view.matchId
	view.matchId = nil
	card.Visible = false
	controls.Visible = false
	resultFrame.Visible = false
	subtitle.Visible = false
	bigAmount.Visible = false
	secretTag.Visible = false
	topBlock.Visible = false
	rivalPanel.frame.Visible = false
	youPanel.frame.Visible = false
	abandonButton.Visible = false
	dimBackdrop.Visible = true
	gui.Enabled = true
	fillFinishedList(finishedYou.list, data.localTeam)
	fillFinishedList(finishedRival.list, data.opponentTeam)
	-- Puntaje total: suma de poderes de los personajes que ganó cada uno.
	finishedYou.header.Text = string.format("%s · %d PTS", youHeader(), data.localScore)
	finishedRival.header.Text = string.format("%s · %d PTS", view.opponentName, data.opponentScore)
	finishedSubtitle.Text = string.format("10 rondas completadas · PUNTAJE TOTAL: VOS %d — RIVAL %d", data.localScore, data.opponentScore)
	local won = data.localScore > data.opponentScore
	local rewards = require(ReplicatedStorage.MatchRewards)
	if not won then
		finishedSubtitle.Text ..= string.format(" · +%d monedas", rewards.pvpParticipation)
	end
	if won then
		finishedWinner.Text = "GANADOR: " .. player.Name
		finishedWinner.TextColor3 = colors.green
	elseif data.opponentScore > data.localScore then
		finishedWinner.Text = "GANADOR: " .. view.opponentName
		finishedWinner.TextColor3 = colors.redButton
	else
		finishedWinner.Text = "EMPATE"
		finishedWinner.TextColor3 = colors.gold
	end
	-- Las filas se crean recién ahora; hay que subirlas por encima del fondo.
	raiseZIndex(finishedFrame, 30)
	resetRematch()
	-- Si gano, primero gira la ruleta y recien despues se ve el resumen.
	if won then
		waitingForRoulette = true
		task.delay(5, function()
			if waitingForRoulette then
				waitingForRoulette = false
				finishedFrame.Visible = true
			end
		end)
	else
		finishedFrame.Visible = true
	end
end))

-- Escala general para resoluciones menores.
local function resize()
	layout.apply({gui=gui,root=root,scale=scale,rival=rivalPanel,you=youPanel,top=topBlock,abandon=abandonButton,
		card=card,image=imageFrame,controls=controls,subtitle=subtitle,amount=bigAmount,tag=secretTag,result=resultFrame})
end
table.insert(connections,gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
table.insert(connections,card:GetPropertyChangedSignal("Visible"):Connect(resize))
table.insert(connections,card:GetAttributeChangedSignal("MemeAspect"):Connect(resize))
for _,button in {submitBar,decrementButton,incrementButton,increment5Button,passButton} do
	presentation.button(button)
	table.insert(connections,button.Activated:Connect(function() presentation.pop(button) end))
end
local camera = Workspace.CurrentCamera
if camera then
	table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
end
resize()
table.insert(connections, gui.Destroying:Connect(function()
	clearEffects()
	view.active = false
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
end))
