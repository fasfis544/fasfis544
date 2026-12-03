--!strict
-- Ruleta de memes paga (100 monedas). Usa la misma animacion que la ruleta de
-- victoria; el cobro y el sorteo los decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")

local catalog = require(ReplicatedStorage:WaitForChild("CharacterCatalog"))
local MemeImages = require(ReplicatedStorage:WaitForChild("MemeImages"))
local oddsView = require(ReplicatedStorage:WaitForChild("RewardOddsView"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local lobby = playerGui:WaitForChild("AnimeDraftLobbyUI") :: ScreenGui
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel") :: Folder
local spinRemote = network:WaitForChild("PaidRouletteRoll") :: RemoteEvent
local oddsSnapshot = network:WaitForChild("BoostShopSnapshot") :: RemoteFunction
local audio = require(ReplicatedStorage.AudioMixer)
local rng = Random.new()

local SPIN_PRICE = 100
local DESIGN_W, DESIGN_H = 1500, 840
local ROULETTE_CELL = 158
local ROULETTE_WINDOW = 700

local colors = {
	card = Color3.fromRGB(22, 27, 48),
	gold = Color3.fromRGB(255, 214, 64),
	green = Color3.fromRGB(74, 206, 88),
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(206, 212, 230),
	ink = Color3.fromRGB(13, 15, 27),
	bar = Color3.fromRGB(23, 25, 37),
	chip = Color3.fromRGB(10, 12, 22),
}

-- Precarga las miniaturas para que la ruleta no muestre recuadros vacios.
task.spawn(function()
	for _, url in ipairs(MemeImages.urls()) do
		pcall(function()
			ContentProvider:PreloadAsync({ url })
		end)
	end
end)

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

local function upperName(value: string): string
	local replaced = value
		:gsub("á", "Á"):gsub("é", "É"):gsub("í", "Í")
		:gsub("ó", "Ó"):gsub("ú", "Ú"):gsub("ü", "Ü")
		:gsub("ñ", "Ñ")
	return string.upper(replaced)
end

-- ===================== ruleta =====================
if lobby:FindFirstChild("PaidRoulette") then return end

local overlay = Instance.new("TextButton")
overlay.Name = "PaidRoulette"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
overlay.BackgroundTransparency = 0.18
overlay.BorderSizePixel = 0
overlay.Text = ""
overlay.AutoButtonColor = false
overlay.Visible = false
overlay.ZIndex = 40
overlay.Parent = lobby

local design = Instance.new("Frame")
design.Name = "Design"
design.AnchorPoint = Vector2.new(0.5, 0.5)
design.Position = UDim2.fromScale(0.5, 0.5)
design.Size = UDim2.fromOffset(DESIGN_W, DESIGN_H)
design.BackgroundTransparency = 1
design.ZIndex = 41
design.Parent = overlay
local scale = Instance.new("UIScale")
scale.Parent = design

local title = label(design, { name = "Title", x = 0, y = 64, w = DESIGN_W, h = 44, text = "RULETA MEMES", size = 34, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
title.ZIndex = 42
local subtitle = label(design, { name = "Subtitle", x = 0, y = 112, w = DESIGN_W, h = 24, text = "Pagá una tirada y mirá qué meme te toca.", size = 15, color = colors.muted, alignX = Enum.TextXAlignment.Center })
subtitle.ZIndex = 42

local balance = label(design, { name = "Balance", x = 24, y = 20, w = 420, h = 28, text = "SALDO: 0 MONEDAS", size = 16, color = colors.gold, font = Enum.Font.GothamBlack })
balance.ZIndex = 42

local close = Instance.new("TextButton")
close.Name = "Close"
close.Position = UDim2.fromOffset(DESIGN_W - 98, 80)
close.Size = UDim2.fromOffset(74, 46)
close.BackgroundColor3 = Color3.fromRGB(38, 42, 64)
close.Text = "X"
close.Font = Enum.Font.GothamBlack
close.TextSize = 22
close.TextColor3 = colors.text
close.AutoButtonColor = false
close.ZIndex = 45
close.Parent = design
roundCorners(close, 10)
stroke(close, colors.gold, 2)

local openOdds = flatButton(design, { name = "ShowOdds", x = (DESIGN_W - 360) / 2, y = 143, w = 360, h = 48, text = "VER PROBABILIDADES", fill = colors.muted, size = 22 })
openOdds.ZIndex = 46
local oddsGui = Instance.new("ScreenGui")
oddsGui.Name, oddsGui.ResetOnSpawn = "PaidRouletteOdds", false
oddsGui.DisplayOrder, oddsGui.ZIndexBehavior = 13, Enum.ZIndexBehavior.Global
oddsGui.ScreenInsets, oddsGui.Parent = lobby.ScreenInsets, playerGui
local oddsShade = Instance.new("TextButton")
oddsShade.Name, oddsShade.Size = "OddsShade", UDim2.fromScale(1, 1)
oddsShade.Text, oddsShade.AutoButtonColor, oddsShade.BackgroundTransparency = "", false, 0.35
oddsShade.BackgroundColor3, oddsShade.ZIndex, oddsShade.Visible, oddsShade.Parent = Color3.new(), 80, false, oddsGui
local oddsPanel = Instance.new("Frame")
oddsPanel.Name, oddsPanel.AnchorPoint, oddsPanel.Position = "Odds", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
oddsPanel.Size, oddsPanel.BackgroundColor3, oddsPanel.ZIndex, oddsPanel.Parent = UDim2.fromOffset(740, 570), colors.bar, 81, oddsShade
roundCorners(oddsPanel, 14)
local oddsScale = Instance.new("UIScale")
oddsScale.Parent = oddsPanel
local backOdds = flatButton(oddsPanel, { name = "Back", x = 12, y = 7, w = 140, h = 32, text = "VOLVER", fill = colors.muted, size = 17 })
backOdds.ZIndex = 83
local oddsTitle = label(oddsPanel, { name = "Title", x = 165, y = 7, w = 560, h = 32, text = "PROBABILIDADES POR MEME", size = 22, alignX = Enum.TextXAlignment.Right })
oddsTitle.ZIndex = 82
local renderOdds = oddsView.mount(oddsPanel, 82, 38, false)
local oddsRequest = 0
backOdds.Activated:Connect(function() oddsShade.Visible = false end)
lobby:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not lobby.Enabled then oddsShade.Visible = false end
end)
lobby.Destroying:Once(function() oddsGui:Destroy() end)
openOdds.Activated:Connect(function()
	if oddsShade.Visible then return end
	oddsShade.Visible = true
	oddsRequest += 1
	local request = oddsRequest
	renderOdds(nil, nil)
	oddsPanel.OddsNote.Text = "Cargando probabilidades…"
	oddsTitle.Text = "PROBABILIDADES POR MEME"
	for attempt = 1, 2 do
		local ok, data = pcall(function() return oddsSnapshot:InvokeServer() end)
		if request ~= oddsRequest or not oddsShade.Visible then return end
		if ok and data then
			oddsTitle.Text = if data.lucky then "AMULETO ACTIVO" else "SIN AMULETO"
			renderOdds(if data.lucky then data.boosted else data.base, nil)
			return
		end
		if attempt == 1 then task.wait(0.8) end
	end
	renderOdds(nil, nil)
end)

local rouletteWindow = Instance.new("Frame")
rouletteWindow.Name = "Window"
rouletteWindow.AnchorPoint = Vector2.new(0.5, 0.5)
rouletteWindow.Position = UDim2.new(0.5, 0, 0.46, 0)
rouletteWindow.Size = UDim2.fromOffset(ROULETTE_WINDOW, 250)
rouletteWindow.BackgroundColor3 = Color3.fromRGB(14, 17, 30)
rouletteWindow.BorderSizePixel = 0
rouletteWindow.ClipsDescendants = true
rouletteWindow.ZIndex = 42
rouletteWindow.Parent = design
roundCorners(rouletteWindow, 14)

local rouletteStrip = Instance.new("Frame")
rouletteStrip.Name = "Strip"
rouletteStrip.Size = UDim2.fromOffset(0, 220)
rouletteStrip.BackgroundTransparency = 1
rouletteStrip.ZIndex = 42
rouletteStrip.Parent = rouletteWindow
local rouletteLayout = Instance.new("UIListLayout")
rouletteLayout.FillDirection = Enum.FillDirection.Horizontal
rouletteLayout.Padding = UDim.new(0, 8)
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
roulettePointer.Parent = design

local rouletteLine = Instance.new("Frame")
rouletteLine.Name = "PointerLine"
rouletteLine.AnchorPoint = Vector2.new(0.5, 0)
rouletteLine.Position = UDim2.new(0.5, 0, 0.311, 0)
rouletteLine.Size = UDim2.fromOffset(4, 250)
rouletteLine.BackgroundColor3 = colors.gold
rouletteLine.BackgroundTransparency = 0.2
rouletteLine.BorderSizePixel = 0
rouletteLine.ZIndex = 60
rouletteLine.Parent = design

local spinButton = flatButton(design, { name = "Spin", x = (DESIGN_W - 460) / 2, y = 548, w = 460, h = 64, text = "GIRAR · " .. tostring(SPIN_PRICE) .. " MONEDAS", fill = colors.gold, size = 20 })
spinButton.ZIndex = 42

local status = label(design, { name = "Status", x = 0, y = 624, w = DESIGN_W, h = 24, text = "Cada tirada cuesta " .. tostring(SPIN_PRICE) .. " monedas y suma un meme a tu wiki.", size = 14, color = colors.muted, alignX = Enum.TextXAlignment.Center })
status.ZIndex = 42

-- Salida siempre visible, sin importar en qué estado esté la ruleta.
local exitButton = flatButton(design, { name = "Exit", x = (DESIGN_W - 420) / 2, y = 660, w = 420, h = 54, text = "SALIR", fill = colors.gold, size = 18 })
exitButton.ZIndex = 46

local prizeFrame = Instance.new("Frame")
prizeFrame.Name = "Prize"
prizeFrame.AnchorPoint = Vector2.new(0.5, 0.5)
prizeFrame.Position = UDim2.new(0.5, 0, 0.47, 0)
prizeFrame.Size = UDim2.fromOffset(340, 400)
prizeFrame.BackgroundColor3 = colors.bar
prizeFrame.BorderSizePixel = 0
prizeFrame.Visible = false
prizeFrame.ZIndex = 55
prizeFrame.Parent = design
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

local prizeName = label(prizeFrame, { name = "Name", x = 10, y = 262, w = 320, h = 28, text = "", size = 22, color = colors.text, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center })
local prizeMeta = label(prizeFrame, { name = "Meta", x = 10, y = 290, w = 320, h = 22, text = "", size = 14, color = colors.muted, alignX = Enum.TextXAlignment.Center })
local prizeButton = flatButton(prizeFrame, { name = "Again", x = 20, y = 316, w = 300, h = 34, text = "GIRAR OTRA VEZ · " .. tostring(SPIN_PRICE), fill = colors.gold, size = 13 })
local prizeClose = flatButton(prizeFrame, { name = "ClosePrize", x = 20, y = 356, w = 300, h = 34, text = "CERRAR", fill = Color3.fromRGB(58, 64, 88), size = 14, textColor = colors.text })

-- Aviso grande cuando el meme sorteado ya estaba en la wiki.
local notice = Instance.new("Frame")
notice.Name = "Notice"
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.Position = UDim2.new(0.5, 0, 0, exitButton.Position.Y.Offset + exitButton.Size.Y.Offset + 14)
notice.Size = UDim2.fromOffset(620, 56)
notice.BackgroundColor3 = colors.bar
notice.BorderSizePixel = 0
notice.Visible = false
notice.ZIndex = 62
notice.Parent = design
roundCorners(notice, 14)
stroke(notice, colors.gold, 3)
local noticeText = label(notice, { name = "Text", x = 10, y = 6, w = 600, h = 44, text = "", size = 17, color = colors.gold, font = Enum.Font.GothamBlack, alignX = Enum.TextXAlignment.Center, wrapped = true })
noticeText.ZIndex = 63

-- El botón de otra tirada se apaga si no alcanza el saldo, pero el premio
-- sigue en pantalla hasta que el jugador cierre la ventana.
local function refreshPrizeButton()
	local coins = player:GetAttribute("Coins")
	local canPay = typeof(coins) == "number" and coins >= SPIN_PRICE
	prizeButton.Active = canPay
	prizeButton.BackgroundColor3 = if canPay then colors.gold else Color3.fromRGB(72, 76, 96)
	prizeButton.TextColor3 = if canPay then colors.ink else colors.muted
	prizeButton.Text = if canPay then "GIRAR OTRA VEZ · " .. tostring(SPIN_PRICE) else "SIN MONEDAS PARA OTRA TIRADA"
end

local function setBalance(value: number)
	balance.Text = "SALDO: " .. tostring(value) .. " MONEDAS"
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
			cell.Size = UDim2.fromOffset(150, 220)
			cell.BackgroundColor3 = Color3.fromRGB(24, 28, 48)
			cell.BorderSizePixel = 0
			cell.ZIndex = 42
			cell.Parent = rouletteStrip
			roundCorners(cell, 12)
			local info = MemeImages.get(character.id)
			local image = Instance.new("ImageLabel")
			image.Name = "Image"
			image.Position = UDim2.fromOffset(5, 10)
			image.Size = UDim2.fromOffset(140, 140)
			image.BackgroundTransparency = 1
			image.Image = if info then info.image else ""
			image.ScaleType = Enum.ScaleType.Fit
			image.ZIndex = 43
			image.Parent = cell
			local cellName = label(cell, { name = "Name", x = 4, y = 156, w = 142, h = 22, text = upperName(character.name), size = 12, color = colors.text, alignX = Enum.TextXAlignment.Center })
			cellName.ZIndex = 43
			local cellMeta = label(cell, { name = "Meta", x = 4, y = 182, w = 142, h = 18, text = character.rarity, size = 11, color = character.portrait.color, alignX = Enum.TextXAlignment.Center })
			cellMeta.ZIndex = 43
			if character.id == characterId and order == 3 then
				targetIndex = index
			end
		end
	end
	rouletteStrip.Size = UDim2.fromOffset(index * ROULETTE_CELL, 220)
	return targetIndex
end

local function showPrize(characterId: string, owned: boolean, refund: number)
	local character = catalog.getById(characterId)
	if not character then return end
	local info = MemeImages.get(characterId)
	prizeImage.Image = if info then info.image else ""
	prizeName.Text = upperName(character.name)
	prizeMeta.Text = character.rarity
	if overlay.Visible then audio.reward(character.rarity) end
	prizeMeta.TextColor3 = character.portrait.color
	rouletteWindow.Visible = false
	roulettePointer.Visible = false
	rouletteLine.Visible = false
	spinButton.Visible = false
	status.Visible = false
	subtitle.Text = if owned then "YA LO TENÍAS EN TU WIKI" else "¡MEME NUEVO PARA TU WIKI!"
	notice.Visible = refund > 0
	noticeText.Text = "MEME REPETIDO · +" .. tostring(refund) .. " MONEDAS DE COMPENSACIÓN"
	refreshPrizeButton()
	prizeFrame.Visible = true
	raiseZIndex(prizeFrame, 60)
end

local spinning = false
local activeTween: Tween? = nil
local pendingPrize: { characterId: string, owned: boolean, refund: number }? = nil
local spinCancelled = false

local function spin()
	if spinning then return end
	if player:GetAttribute("SeatLocked") then
		status.Text = "Terminá la partida para girar."
		audio.play("Error")
		return
	end
	spinning = true
	spinButton.Active = false
	spinButton.Text = "GIRANDO…"
	status.Visible = true
	status.Text = "Consultando la tirada..."
	spinRemote:FireServer()
end
local rollConnection = spinRemote.OnClientEvent:Connect(function(result: any)
	if typeof(result) ~= "table" or result.ok ~= true then
		audio.play("Error")
		spinning = false
		spinButton.Active = true
		spinButton.Text = "GIRAR · " .. tostring(SPIN_PRICE) .. " MONEDAS"
		if typeof(result) == "table" then
			if typeof(result.coins) == "number" then setBalance(result.coins) end
			status.Text = if typeof(result.reason) == "string" then result.reason else "No se pudo girar."
		else
			status.Text = "No se pudo girar. Intentá de nuevo."
		end
		return
	end
	if typeof(result.coins) == "number" then setBalance(result.coins) end
	local characterId = result.characterId
	if typeof(characterId) ~= "string" then
		spinning = false
		return
	end
	local refund = if typeof(result.refund) == "number" then result.refund else 0
	if spinCancelled then
		-- Se cerró el modal durante la tirada: el premio ya está acreditado.
		spinCancelled = false
		spinning = false
		pendingPrize = { characterId = characterId, owned = result.owned == true, refund = refund }
		return
	end
	local targetIndex = buildRouletteStrip(characterId)
	prizeFrame.Visible = false
	notice.Visible = false
	spinButton.Visible = false
	status.Visible = true
	status.Text = ""
	rouletteWindow.Visible = true
	roulettePointer.Visible = true
	rouletteLine.Visible = true
	rouletteStrip.Position = UDim2.fromOffset(0, 0)
	subtitle.Text = "Girando la ruleta de memes..."
	local finalX = -((targetIndex - 1) * ROULETTE_CELL + 75) + ROULETTE_WINDOW / 2
	local tween = TweenService:Create(rouletteStrip, TweenInfo.new(7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(finalX, 0),
	})
	activeTween = tween
	local prize = { characterId = characterId, owned = result.owned == true, refund = refund }
	pendingPrize = prize
	tween.Completed:Once(function()
		if activeTween ~= tween then return end
		activeTween = nil
		pendingPrize = nil
		showPrize(prize.characterId, prize.owned, prize.refund)
		spinning = false
	end)
	audio.follow(rouletteStrip,ROULETTE_WINDOW,ROULETTE_CELL,tween,function() return lobby.Enabled and overlay.Visible end)
	tween:Play()
end)
script.Destroying:Once(function() rollConnection:Disconnect() end)

local function resize()
	local camera = Workspace.CurrentCamera
	if camera then
		local viewport = camera.ViewportSize
		scale.Scale = math.clamp(math.min(viewport.X / (DESIGN_W + 24), viewport.Y / (DESIGN_H + 24)), 0.42, 1)
		oddsScale.Scale = math.clamp(math.min((viewport.X - 32) / 740, (viewport.Y - 32) / 570), 0.1, 1)
	end
end

local function open()
	local coins = player:GetAttribute("Coins")
	setBalance(if typeof(coins) == "number" then coins else 0)
	-- Muestra una tira de cartas aunque todavia no se haya girado.
	buildRouletteStrip("")
	rouletteStrip.Position = UDim2.fromOffset(-((#catalog.all - 1) * ROULETTE_CELL + 75) + ROULETTE_WINDOW / 2, 0)
	prizeFrame.Visible = false
	notice.Visible = false
	rouletteWindow.Visible = true
	roulettePointer.Visible = true
	rouletteLine.Visible = true
	spinButton.Visible = true
	spinButton.Active = true
	spinButton.Text = "GIRAR · " .. tostring(SPIN_PRICE) .. " MONEDAS"
	status.Visible = true
	status.Text = "Cada tirada usa " .. tostring(SPIN_PRICE) .. " monedas ganadas jugando."
	subtitle.Text = "Pagá una tirada y mirá qué meme te toca."
	resize()
	overlay.Visible = true
	-- Si cerraron mientras giraba, al reabrir se muestra el premio ya acreditado.
	local prize = pendingPrize
	if prize and not spinning then
		pendingPrize = nil
		showPrize(prize.characterId, prize.owned, prize.refund)
	end
end

local function closePanel()
	if activeTween then
		-- Se corta la animación, pero el premio ya acreditado no se pierde.
		activeTween:Cancel()
		activeTween = nil
		spinning = false
	elseif spinning then
		spinCancelled = true
	end
	prizeFrame.Visible = false
	notice.Visible = false
	oddsShade.Visible = false
	overlay.Visible = false
end

close.Activated:Connect(closePanel)
prizeClose.Activated:Connect(closePanel)
exitButton.Activated:Connect(closePanel)
spinButton.Activated:Connect(spin)
prizeButton.Activated:Connect(function()
	if spinning then return end
	if not prizeButton.Active then
		status.Visible = true
		status.Text = "Necesitás " .. tostring(SPIN_PRICE) .. " monedas para otra tirada."
		audio.play("Error")
		return
	end
	spin()
end)
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local coins = player:GetAttribute("Coins")
	setBalance(if typeof(coins) == "number" then coins else 0)
	refreshPrizeButton()
end)
local camera = Workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
end

-- ===================== acceso desde la tienda =====================
local shortcut = lobby:WaitForChild("SpinAction"):WaitForChild("OpenPaidRoulette") :: TextButton
shortcut.Activated:Connect(function()
	if not spinning and not overlay.Visible and not player:GetAttribute("SeatLocked") then open() end
end)
local shopModal = lobby:WaitForChild("BoostShopModal", 30)
if shopModal then
	local panel = shopModal:FindFirstChild("Panel")
	if panel and panel:IsA("Frame") then
		local entry = Instance.new("TextButton")
		entry.Name = "OpenPaidRoulette"
		entry.Position = UDim2.fromOffset(520, 16)
		entry.Size = UDim2.fromOffset(170, 32)
		entry.BackgroundColor3 = colors.gold
		entry.Text = "RULETA MEMES"
		entry.Font = Enum.Font.GothamBlack
		entry.TextSize = 14
		entry.TextColor3 = colors.ink
		entry.AutoButtonColor = false
		entry.ZIndex = 23
		entry.Parent = panel
		roundCorners(entry, 10)
		entry.Activated:Connect(function()
			shopModal.Visible = false
			open()
		end)
	end
end
