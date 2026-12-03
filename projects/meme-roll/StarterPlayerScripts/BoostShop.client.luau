--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local catalog = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local oddsView = require(ReplicatedStorage:WaitForChild("RewardOddsView"))
local models = require(ReplicatedStorage:WaitForChild("BoostModels"))
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local snapshot = network:WaitForChild("BoostShopSnapshot") :: RemoteFunction
local purchase = network:WaitForChild("BoostPurchase") :: RemoteEvent
local feedback = network:WaitForChild("BoostFeedback") :: RemoteEvent
local lobby = player:WaitForChild("PlayerGui"):WaitForChild("AnimeDraftLobbyUI") :: ScreenGui
local connections: { RBXScriptConnection } = {}
local white, muted = Color3.fromRGB(240, 246, 255), Color3.fromRGB(166, 184, 204)
local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner") c.CornerRadius, c.Parent = UDim.new(0, radius), parent
end
local function text(parent: Instance, value: string, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Position, label.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	label.BackgroundTransparency, label.TextWrapped = 1, true
	label.Text, label.TextSize, label.TextColor3, label.Font = value, size, color, Enum.Font.GothamBold
	label.Parent = parent
	return label
end
local function button(parent: Instance, value: string, x: number, y: number, w: number, h: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	b.Text, b.Font, b.TextSize = value, Enum.Font.GothamBold, 13
	b.TextColor3, b.BackgroundColor3, b.BorderSizePixel = Color3.fromRGB(13, 22, 32), color, 0
	b.Parent = parent corner(b, 10)
	return b
end
local shade = Instance.new("TextButton")
shade.Name, shade.Text, shade.AutoButtonColor = "BoostShopModal", "", false
shade.Size, shade.BackgroundColor3, shade.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(), 0.2
shade.Visible, shade.ZIndex, shade.Parent = false, 20, lobby
local panel = Instance.new("Frame")
panel.Name, panel.Size, panel.AnchorPoint = "Panel", UDim2.fromOffset(760, 520), Vector2.new(0.5, 0.5)
panel.Position, panel.BackgroundColor3, panel.BorderSizePixel = UDim2.fromScale(0.5, 0.5), Color3.fromRGB(13, 19, 30), 0
panel.Parent = shade corner(panel, 20)
local scale = Instance.new("UIScale") scale.Parent = panel
text(panel, if catalog.anyTrial() then "MEME LAB  /  PRUEBA GRATUITA" else "MEME LAB  /  MEJORAS PERMANENTES", 24, 16, 650, 24, 13, muted).TextXAlignment = Enum.TextXAlignment.Left
text(panel, "EQUIPÁ TU VENTAJA", 24, 43, 650, 38, 29, white).TextXAlignment = Enum.TextXAlignment.Left
local close = button(panel, "X", 704, 18, 34, 34, muted)
close.Name = "Close"
local status = text(panel, if catalog.anyTrial() then "Prueba gratis · activá las mejoras para esta sesión" else "Pases permanentes · compra única con Robux", 24, 485, 712, 24, 12, muted)
status.Name = "BoostStatus"
local previews: { { model: Model, camera: Camera, focus: Vector3, distance: number } } = {}
local buyButtons: { [string]: TextButton } = {}
local offers: any = nil
for index, id in catalog.order do
	local item = catalog.items[id]
	local card = Instance.new("Frame")
	card.Name, card.Position, card.Size = id, UDim2.fromOffset(24 + (index - 1) * 364, 98), UDim2.fromOffset(348, 375)
	card.BackgroundColor3, card.BorderSizePixel, card.Parent = Color3.fromRGB(24, 33, 48), 0, panel
	corner(card, 14)
	local stroke = Instance.new("UIStroke") stroke.Color, stroke.Transparency, stroke.Parent = item.accent, 0.45, card
	text(card, item.name, 12, 12, 324, 25, 20, white)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name, viewport.Position, viewport.Size = "Preview", UDim2.fromOffset(10, 43), UDim2.fromOffset(328, 181)
	viewport.BackgroundTransparency, viewport.Ambient = 1, Color3.fromRGB(185, 195, 215)
	viewport.LightColor, viewport.LightDirection, viewport.Parent = Color3.new(1, 1, 1), Vector3.new(-1, -1, -2), card
	local world = Instance.new("WorldModel") world.Parent = viewport
	local model = models.create(id) model.Parent = world
	local cf, size = model:GetBoundingBox()
	local camera = Instance.new("Camera") camera.FieldOfView, camera.Parent = 36, viewport
	viewport.CurrentCamera = camera
	table.insert(previews, { model = model, camera = camera, focus = cf.Position, distance = math.max(size.X, size.Y, size.Z) * 2.1 })
	text(card, item.badge, 10, 225, 328, 25, 14, item.accent)
	text(card, if catalog.trialActive(id) then item.trialDescription else item.description, 12, 253, 324, 46, 12, muted)
	local buy = button(card, "CARGANDO…", 16, 322, 316, 38, item.accent)
	buy.Name, buyButtons[id] = "Buy", buy
	table.insert(connections, buy.Activated:Connect(function()
		if offers and offers[id] and offers[id].available then purchase:FireServer(id) end
	end))
end
local oddsButton = button(panel.FortuneCharm, "VER PROBABILIDADES POR MEME", 16, 299, 316, 19, muted)
oddsButton.Name = "ShowOdds"
oddsButton.TextSize = 10
local details = Instance.new("Frame")
details.Name, details.Position, details.Size = "Odds", UDim2.fromOffset(24, 98), UDim2.fromOffset(712, 375)
details.BackgroundColor3, details.BorderSizePixel = Color3.fromRGB(18, 24, 38), 0
details.Visible, details.Parent = false, panel
corner(details, 14)
local oddsHeader = text(details, "PREMIOS · SIN Y CON AMULETO", 284, 10, 412, 24, 12, muted)
oddsHeader.TextXAlignment = Enum.TextXAlignment.Right
local back = button(details, "← VOLVER A LOS OBJETOS", 16, 8, 270, 28, muted)
panel.ZIndex, details.ZIndex = 21, 22
for _, object in panel:GetDescendants() do
	if object:IsA("GuiObject") then
		object.ZIndex = if object == details then 22 elseif object:IsDescendantOf(details) then 23 else 21
	end
end
local renderOdds = oddsView.mount(details, 24, 28, true)
table.insert(connections, back.Activated:Connect(function() details.Visible = false end))
table.insert(connections, oddsButton.Activated:Connect(function() details.Visible = true end))
local loading = false
local function refresh()
	if loading then return end loading = true
	local ok, data = pcall(function() return snapshot:InvokeServer() end)
	loading = false
	if not ok or not data then
		offers = nil
		renderOdds(nil, nil)
		status.Text = "No se pudo cargar. Cerrá y volvé a abrir la tienda."
		return
	end
	offers = data.offers
	for _, id in catalog.order do
		local info, b = offers[id], buyButtons[id]
		if info.available and not info.freeTrial then
			local priceOk, price = pcall(function() return MarketplaceService:GetProductInfoAsync(catalog.items[id].passId, Enum.InfoType.GamePass) end)
			if priceOk and typeof(price.PriceInRobux) == "number" then info.price = price.PriceInRobux end
		end
		b.Text = if not info.available then info.reason elseif info.freeTrial then "ACTIVAR GRATIS" else tostring(info.price) .. " ROBUX · PARA SIEMPRE"
		b.AutoButtonColor, b.Active = info.available, info.available
		b.BackgroundTransparency = if info.available or info.owned then 0 else 0.5
	end
	renderOdds(data.base, data.boosted)
	status.Text = if data.freeTrial then "Prueba gratis · activá las mejoras para esta sesión" else "Pases permanentes · compra única con Robux"
end
local function open()
	if player:GetAttribute("SeatLocked") then return end
	shade.Visible, details.Visible = true, false
	task.spawn(refresh)
end
table.insert(connections, close.Activated:Connect(function() shade.Visible = false end))
local launcher = lobby:WaitForChild("LobbyActions"):WaitForChild("OpenBoostShop") :: TextButton
table.insert(connections, launcher.Activated:Connect(open))
table.insert(connections, ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer == player and prompt.Name == "ViewBoost" and catalog.items[prompt:GetAttribute("BoostId")] then open() end
end))
table.insert(connections, feedback.OnClientEvent:Connect(function(message) if typeof(message) == "string" then status.Text = message end end))
table.insert(connections, player:GetAttributeChangedSignal("SeatLocked"):Connect(function() if player:GetAttribute("SeatLocked") then shade.Visible = false end end))
for _, id in catalog.order do table.insert(connections, player:GetAttributeChangedSignal(catalog.items[id].attribute):Connect(function() if shade.Visible then task.delay(1, refresh) end end)) end
local elapsed = 0
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	if not shade.Visible or not lobby.Enabled then return end
	elapsed += dt
	local camera = workspace.CurrentCamera
	if camera then scale.Scale = math.min(1, (camera.ViewportSize.X - 24) / 760, (camera.ViewportSize.Y - 24) / 520) end
	for _, preview in previews do
		local a = 0.45 + math.sin(elapsed * 0.45) * 0.45
		preview.camera.CFrame = CFrame.lookAt(preview.focus + Vector3.new(math.sin(a), 0.35, -math.cos(a)) * preview.distance, preview.focus)
	end
end))
table.insert(connections, lobby.Destroying:Connect(function() for _, connection in connections do connection:Disconnect() end end))
