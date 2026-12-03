--!strict
-- Tienda de monedas con Robux. Solo muestra precios y pide el prompt;
-- el saldo se acredita en el servidor al confirmarse la compra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local snapshot = network:WaitForChild("CoinShopSnapshot") :: RemoteFunction
local purchase = network:WaitForChild("CoinPackPurchase") :: RemoteEvent
local feedback = network:WaitForChild("CoinShopFeedback") :: RemoteEvent
local CoinPacks = require(ReplicatedStorage:WaitForChild("CoinPacks"))
local gui = player:WaitForChild("PlayerGui"):WaitForChild("AnimeDraftLobbyUI", 20) :: ScreenGui
local shopPanel = gui:WaitForChild("BoostShopModal"):WaitForChild("Panel") :: Frame

local connections: { RBXScriptConnection } = {}
local gold = Color3.fromRGB(255, 214, 64)
local white = Color3.fromRGB(240, 246, 255)
local muted = Color3.fromRGB(160, 177, 205)
local COIN_ICON = "rbxthumb://type=Asset&id=123308819401428&w=150&h=150"

local function corner(parent: Instance, radius: number)
	local object = Instance.new("UICorner")
	object.CornerRadius, object.Parent = UDim.new(0, radius), parent
end
local function text(parent: Instance, value: string, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
	local object = Instance.new("TextLabel")
	object.Position, object.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	object.BackgroundTransparency, object.TextWrapped = 1, true
	object.Text, object.TextSize, object.TextColor3, object.Font = value, size, color, Enum.Font.GothamBold
	object.Parent = parent
	return object
end

-- Boton de entrada, dentro del panel de tienda del lobby.
local openButton = Instance.new("TextButton")
openButton.Name = "OpenCoinShop"
openButton.Position, openButton.Size = UDim2.fromOffset(342, 16), UDim2.fromOffset(166, 32)
openButton.ZIndex = 23
openButton.BackgroundColor3, openButton.BorderSizePixel = Color3.fromRGB(58, 45, 12), 0
openButton.Text, openButton.Font, openButton.TextSize = "COMPRAR MONEDAS", Enum.Font.GothamBold, 12
openButton.TextColor3 = gold
openButton.Parent = shopPanel
corner(openButton, 9)
local openStroke = Instance.new("UIStroke")
openStroke.Color, openStroke.Transparency, openStroke.Parent = gold, 0.45, openButton

local shade = Instance.new("TextButton")
shade.Name, shade.Text, shade.AutoButtonColor = "CoinShopModal", "", false
shade.Size, shade.BackgroundColor3, shade.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(), 0.2
shade.Visible, shade.ZIndex, shade.Parent = false, 60, gui
local panel = Instance.new("Frame")
panel.Name, panel.Size, panel.AnchorPoint = "Panel", UDim2.fromOffset(760, 440), Vector2.new(0.5, 0.5)
panel.Position, panel.BackgroundColor3, panel.BorderSizePixel = UDim2.fromScale(0.5, 0.5), Color3.fromRGB(13, 19, 30), 0
panel.ZIndex, panel.Parent = 61, shade
corner(panel, 20)
local scale = Instance.new("UIScale")
scale.Parent = panel
local outline = Instance.new("UIStroke")
outline.Color, outline.Transparency, outline.Parent = gold, 0.5, panel
text(panel, "TIENDA  /  MONEDAS", 24, 16, 500, 22, 13, muted).TextXAlignment = Enum.TextXAlignment.Left
local title = text(panel, "CARGÁ TU SALDO", 24, 42, 500, 36, 28, white)
title.TextXAlignment = Enum.TextXAlignment.Left
local balance = text(panel, "SALDO: 0 MONEDAS", 24, 78, 500, 22, 14, gold)
balance.TextXAlignment = Enum.TextXAlignment.Left
local close = Instance.new("TextButton")
close.Name, close.Text, close.Position, close.Size = "Close", "X", UDim2.fromOffset(712, 16), UDim2.fromOffset(32, 32)
close.BackgroundColor3, close.BorderSizePixel, close.TextColor3 = Color3.fromRGB(36, 44, 62), 0, muted
close.Font, close.TextSize, close.Parent = Enum.Font.GothamBold, 14, panel
corner(close, 8)

type Card = { frame: Frame, coins: TextLabel, buy: TextButton, note: TextLabel, accent: UIStroke }
local cards: { [string]: Card } = {}

local function status(value: string)
	local label = panel:FindFirstChild("Status") :: TextLabel?
	if label then label.Text = value end
end

local function refreshPrices()
	-- El servidor ignora pedidos muy seguidos (devuelve nil): se reintenta una vez.
	local data: any = nil
	for attempt = 1, 2 do
		local ok, result = pcall(function() return snapshot:InvokeServer() end)
		if ok and typeof(result) == "table" then data = result break end
		if attempt == 1 then task.wait(0.9) end
	end
	if typeof(data) ~= "table" then
		status("No se pudieron cargar los packs. Probá de nuevo en un rato.")
		return
	end
	for _, pack in data.packs do
		local card = cards[pack.id]
		if card then
			card.coins.Text = tostring(pack.coins)
			if pack.available then
				card.buy.Text = tostring(pack.price) .. " ROBUX"
				card.buy.BackgroundColor3, card.buy.Active, card.buy.AutoButtonColor = gold, true, true
			else
				card.buy.Text = "PRÓXIMAMENTE"
				card.buy.BackgroundColor3, card.buy.Active, card.buy.AutoButtonColor = Color3.fromRGB(46, 54, 70), false, false
			end
		end
	end
	status("Las monedas de tienda no se pueden usar en la ruleta.")
end

local function showBalance()
	local coins = player:GetAttribute("ShopCoins")
	balance.Text = "SALDO DE TIENDA: " .. tostring(if typeof(coins) == "number" then coins else 0) .. " MONEDAS"
end

for index, id in CoinPacks.order do
	local pack = CoinPacks.get(id)
	if pack then
		local frame = Instance.new("Frame")
		frame.Name, frame.Position, frame.Size = id, UDim2.fromOffset(24 + (index - 1) * 240, 112), UDim2.fromOffset(224, 274)
		frame.BackgroundColor3, frame.BorderSizePixel, frame.ZIndex = Color3.fromRGB(24, 33, 48), 0, 62
		frame.Parent = panel
		corner(frame, 14)
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Transparency, stroke.Parent = pack.accent, 0.4, frame
		local icon = Instance.new("ImageLabel")
		icon.Position, icon.Size, icon.BackgroundTransparency = UDim2.fromOffset(88, 16), UDim2.fromOffset(48, 48), 1
		icon.Image, icon.ScaleType, icon.Parent = COIN_ICON, Enum.ScaleType.Fit, frame
		local packName = text(frame, pack.label, 12, 70, 200, 22, 15, pack.accent)
		packName.Font = Enum.Font.GothamBlack
		local coins = text(frame, tostring(pack.coins), 12, 92, 200, 48, 38, white)
		coins.Font = Enum.Font.GothamBlack
		local caption = text(frame, "MONEDAS", 12, 140, 200, 18, 11, muted)
		local note = text(frame, pack.note, 12, 164, 200, 40, 11, muted)
		note.TextColor3 = Color3.fromRGB(140, 158, 182)
		local buy = Instance.new("TextButton")
		buy.Name, buy.Position, buy.Size = "Buy", UDim2.fromOffset(16, 218), UDim2.fromOffset(192, 40)
		buy.BackgroundColor3, buy.BorderSizePixel = Color3.fromRGB(46, 54, 70), 0
		buy.Text, buy.Font, buy.TextSize, buy.TextColor3 = "CARGANDO…", Enum.Font.GothamBlack, 14, Color3.fromRGB(13, 22, 32)
		buy.Active, buy.AutoButtonColor, buy.ZIndex, buy.Parent = false, false, 63, frame
		corner(buy, 10)
		cards[id] = { frame = frame, coins = coins, buy = buy, note = note, accent = stroke }
		local lastBuy = -math.huge
		table.insert(connections, buy.Activated:Connect(function()
			if not buy.Active then return end
			-- Evita compras duplicadas por doble click; el servidor también lo valida.
			if os.clock() - lastBuy < 1.5 then return end
			lastBuy = os.clock()
			purchase:FireServer(id)
		end))
		local index2 = index
		task.spawn(function()
			-- Pulso suave en el borde de cada pack.
			while frame.Parent do
				local alpha = 0.4 + 0.25 * (0.5 + 0.5 * math.sin(os.clock() * 1.6 + index2))
				if shade.Visible then stroke.Transparency = alpha end
				task.wait(0.05)
			end
		end)
	end
end
local statusLabel = text(panel, "", 24, 398, 712, 24, 12, muted)
statusLabel.Name = "Status"
statusLabel.TextXAlignment = Enum.TextXAlignment.Left

local function resize()
	local camera = workspace.CurrentCamera
	if camera then
		scale.Scale = math.min(1, (camera.ViewportSize.X - 24) / 784, (camera.ViewportSize.Y - 24) / 464)
	end
end
local camera = workspace.CurrentCamera
if camera then
	table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
end
resize()

local function raiseZIndex(object: GuiObject, value: number)
	object.ZIndex = value
	for _, child in ipairs(object:GetChildren()) do
		if child:IsA("GuiObject") then raiseZIndex(child, value + 1) end
	end
end
raiseZIndex(shade, 60)

local function setOpen(open: boolean)
	shade.Visible = open
	if open then
		-- Un solo modal a la vez: cierra la wiki y la tienda de mejoras.
		local wiki = gui:FindFirstChild("WikiModal") :: GuiObject?
		if wiki then wiki.Visible = false end
		local boosts = gui:FindFirstChild("BoostShopModal") :: GuiObject?
		if boosts then boosts.Visible = false end
		showBalance()
		status("Cargando precios…")
		task.spawn(refreshPrices)
	end
end
table.insert(connections, openButton.Activated:Connect(function() setOpen(true) end))
table.insert(connections, close.Activated:Connect(function() setOpen(false) end))
table.insert(connections, player:GetAttributeChangedSignal("ShopCoins"):Connect(function()
	showBalance()
end))
table.insert(connections, feedback.OnClientEvent:Connect(function(message: unknown)
	if typeof(message) == "string" then status(message) end
end))
table.insert(connections, gui.Destroying:Connect(function()
	for _, connection in connections do connection:Disconnect() end
end))
