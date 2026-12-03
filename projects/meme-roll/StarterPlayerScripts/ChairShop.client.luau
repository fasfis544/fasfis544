--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local catalog = require(ReplicatedStorage:WaitForChild("ChairCatalog"))
local templates = ReplicatedStorage:WaitForChild("ChairModels")
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local request = network:WaitForChild("ChairShopSnapshot") :: RemoteFunction
local command = network:WaitForChild("ChairShopCommand") :: RemoteEvent
local update = network:WaitForChild("ChairShopUpdate") :: RemoteEvent
local lobby = player.PlayerGui:WaitForChild("AnimeDraftLobbyUI") :: ScreenGui
local modal = lobby:WaitForChild("BoostShopModal") :: GuiObject
local panel = modal:WaitForChild("Panel") :: Frame
local boostStatus = panel:WaitForChild("BoostStatus") :: TextLabel
local connections: { RBXScriptConnection } = {}
local white, muted = Color3.fromRGB(240, 246, 255), Color3.fromRGB(165, 180, 205)
local function label(parent: Instance, name: string, value: string, position: UDim2, size: UDim2, fontSize: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name, t.Text, t.Position, t.Size = name, value, position, size
	t.BackgroundTransparency, t.TextColor3, t.TextSize, t.TextWrapped = 1, color, fontSize, true
	t.Font, t.ZIndex, t.Parent = Enum.Font.GothamBold, 24, parent
	return t
end
local function button(parent: Instance, name: string, value: string, x: number, y: number, w: number, h: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.Position, b.Size = name, value, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	b.BackgroundColor3, b.TextColor3, b.Font, b.TextSize, b.ZIndex = color, Color3.fromRGB(15, 20, 33), Enum.Font.GothamBold, 12, 24
	b.Parent = parent
	local c = Instance.new("UICorner") c.CornerRadius, c.Parent = UDim.new(0, 7), b
	return b
end
local improvements = button(panel, "BoostsTab", "MEJORAS", 24, 77, 126, 19, muted)
local chairsTab = button(panel, "ChairsTab", "SILLAS", 158, 77, 178, 19, Color3.fromRGB(255, 214, 90))
local content = Instance.new("Frame")
content.Name, content.Position, content.Size = "ChairSection", UDim2.fromOffset(24, 98), UDim2.fromOffset(712, 375)
content.BackgroundTransparency, content.Visible, content.ZIndex, content.Parent = 1, false, 23, panel
local status = label(panel, "ChairStatus", "Elegí una silla para comprar o equipar.", UDim2.fromOffset(24, 483), UDim2.fromOffset(712, 28), 12, muted)
status.Visible = false
local unequip = button(content, "UseDefault", "USAR SILLA NORMAL", 465, 342, 235, 28, muted)
local balance = label(content, "Coins", "SALDO: ...", UDim2.fromOffset(10, 342), UDim2.fromOffset(440, 28), 13, white)
balance.TextXAlignment = Enum.TextXAlignment.Left
local buttons: { [string]: TextButton } = {}
local robuxButtons: { [string]: TextButton } = {}
local robuxPrices: { [string]: number } = {}
local badges: { [string]: TextLabel } = {}
local previews: { { camera: Camera, focus: Vector3, distance: number } } = {}
local state: any = nil
local pending = false
for index, id in catalog.order do
	local item = catalog.items[id]
	local card = Instance.new("Frame")
	card.Name, card.Position, card.Size = id, UDim2.fromOffset((index - 1) * 240, 0), UDim2.fromOffset(232, 330)
	card.BackgroundColor3, card.BorderSizePixel, card.ZIndex, card.Parent = Color3.fromRGB(24, 33, 48), 0, 23, content
	local c = Instance.new("UICorner") c.CornerRadius, c.Parent = UDim.new(0, 12), card
	label(card, "Title", item.name, UDim2.fromOffset(8, 8), UDim2.fromOffset(216, 40), 15, item.color)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name, viewport.Position, viewport.Size = "Preview", UDim2.fromOffset(4, 46), UDim2.fromOffset(224, 190)
	viewport.BackgroundTransparency, viewport.ZIndex, viewport.Ambient = 1, 24, Color3.fromRGB(185, 195, 215)
	viewport.LightColor, viewport.LightDirection, viewport.Parent = Color3.new(1, 1, 1), Vector3.new(-1, -1, -2), card
	local world = Instance.new("WorldModel") world.Parent = viewport
	local model = templates:WaitForChild(id):Clone() :: Model
	model:PivotTo(CFrame.identity) model.Parent = world
	local cf, size = model:GetBoundingBox()
	local camera = Instance.new("Camera") camera.FieldOfView, camera.Parent = 38, viewport
	viewport.CurrentCamera = camera
	table.insert(previews, { camera = camera, focus = cf.Position, distance = math.max(size.Y, size.X) * 1.8 })
	badges[id] = label(card, "Ownership", "CARGANDO…", UDim2.fromOffset(8, 236), UDim2.fromOffset(216, 24), 12, white)
	label(card, "Description", "Cosmética permanente · una equipada", UDim2.fromOffset(8, 260), UDim2.fromOffset(216, 21), 10, muted)
	local b = button(card, "Action", tostring(item.price) .. " MONEDAS", 12, 288, 208, 32, item.color)
	local robux = button(card, "BuyRobux", "ROBUX", 120, 288, 100, 32, Color3.fromRGB(123, 227, 166))
	robux.Visible = false
	buttons[id] = b
	robuxButtons[id] = robux
	table.insert(connections, b.Activated:Connect(function()
		if pending or not state or not state.ready or state.equipped == id then return end
		pending, status.Text = true, "Guardando la operación…"
		command:FireServer(if state.owned[id] then "Equip" else "Buy", id)
		task.delay(12, function() if pending then pending = false status.Text = "La confirmación tarda. Volvé a abrir la tienda para consultar." end end)
	end))
	table.insert(connections, robux.Activated:Connect(function()
		if pending or not state or not state.ready or state.owned[id] or not robuxPrices[id] then return end
		pending, status.Text = true, "Abriendo la compra…"
		command:FireServer("BuyRobux", id)
		task.delay(12, function() if pending then pending = false status.Text = "Volvé a abrir la tienda para consultar la compra." end end)
	end))
end
local function showBalance()
	local earned = player:GetAttribute("Coins") or 0
	local purchased = player:GetAttribute("ShopCoins") or 0
	balance.Text = string.format("GANADAS: %d    ·    DE TIENDA: %d", earned, purchased)
end
local function render(data: any, message: string?)
	if typeof(data) ~= "table" then return end
	state, pending = data, false
	showBalance()
	for _, id in catalog.order do
		local equipped = data.equipped == id
		local price = robuxPrices[id]
		local showRobux = price ~= nil and data.ready and not data.owned[id]
		local coinPrice = tostring(catalog.items[id].price) .. " MONEDAS"
		badges[id].Text = if equipped then "EQUIPADA ✓" elseif data.owned[id] then "EN TU COLECCIÓN" else coinPrice
		buttons[id].Text = if not data.ready then "CARGANDO SALDO…" elseif equipped then "EQUIPADA" elseif data.owned[id] then "EQUIPAR" else coinPrice
		buttons[id].Size = UDim2.fromOffset(if showRobux then 100 else 208, 32)
		buttons[id].Active = data.ready and not equipped
		buttons[id].BackgroundTransparency = if equipped then 0.45 else 0
		robuxButtons[id].Visible = showRobux
		if price then robuxButtons[id].Text = tostring(price) .. " ROBUX" end
	end
	status.Text = message or "Las monedas de tienda se usan primero. Tu silla aparece al sentarte en una mesa."
end
local checkingPrices = false
local function refreshPrices()
	if checkingPrices then return end
	checkingPrices = true
	for _, id in catalog.order do
		local passId = catalog.items[id].passId
		if passId > 0 then
			local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, passId, Enum.InfoType.GamePass)
			robuxPrices[id] = if ok and info.IsForSale and typeof(info.PriceInRobux) == "number" then info.PriceInRobux else nil
		end
	end
	checkingPrices = false
	if state and not pending then render(state, status.Text) end
end
local function refresh()
	task.spawn(refreshPrices)
	-- El servidor ignora snapshots muy seguidos (devuelve nil): se reintenta una vez.
	for attempt = 1, 2 do
		local ok, data = pcall(function() return request:InvokeServer() end)
		if ok and typeof(data) == "table" then
			render(data)
			return
		end
		if attempt == 1 then task.wait(0.45) end
	end
end
local function selectChairs(enabled: boolean)
	content.Visible, status.Visible, boostStatus.Visible = enabled, enabled, not enabled
	for _, id in { "TurboBoots", "FortuneCharm" } do (panel:FindFirstChild(id) :: GuiObject).Visible = not enabled end
	(panel:FindFirstChild("Odds") :: GuiObject).Visible = false
	if enabled then task.spawn(refresh) end
end
table.insert(connections, chairsTab.Activated:Connect(function() selectChairs(true) end))
table.insert(connections, improvements.Activated:Connect(function() selectChairs(false) end))
table.insert(connections, unequip.Activated:Connect(function()
	if pending or not state or not state.ready then return end
	pending = true command:FireServer("Unequip", "")
	task.delay(12, function() if pending then pending = false status.Text = "Volvé a abrir la tienda para consultar tu silla equipada." end end)
end))
table.insert(connections, update.OnClientEvent:Connect(render))
table.insert(connections, modal:GetPropertyChangedSignal("Visible"):Connect(function() if modal.Visible and content.Visible then task.spawn(refresh) end end))
table.insert(connections, player:GetAttributeChangedSignal("Coins"):Connect(showBalance))
table.insert(connections, player:GetAttributeChangedSignal("ShopCoins"):Connect(showBalance))
-- Si el saldo termina de cargar con la tienda abierta, se destraban los botones.
table.insert(connections, player:GetAttributeChangedSignal("WalletReady"):Connect(function()
	if player:GetAttribute("WalletReady") == true and content.Visible and modal.Visible then
		task.spawn(refresh)
	end
end))
local elapsed = 0
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	if not content.Visible or not modal.Visible or not lobby.Enabled then return end
	elapsed += dt
	for _, preview in previews do
		local a = math.sin(elapsed * 0.35) * 0.4
		preview.camera.CFrame = CFrame.lookAt(preview.focus + Vector3.new(math.sin(a), 0.18, -math.cos(a)) * preview.distance, preview.focus)
	end
end))
table.insert(connections, lobby.Destroying:Connect(function() for _, connection in connections do connection:Disconnect() end end))
