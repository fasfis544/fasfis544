--!strict
-- Monedas de Trollface esparcidas por el mapa. El servidor valida la recogida y lleva la cuenta.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local WalletService = require(script.Parent.WalletService)
local CoinRushService = require(script.Parent.CoinRushService)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local COIN_IMAGE = "rbxthumb://type=Asset&id=123308819401428&w=700&h=700"
local COIN_DIAMETER = 2
local COIN_THICKNESS = 0.35
local BEAD_COUNT = 24
local BEAD_SIZE = 0.15
local BEAD_RADIUS = 0.88
local COIN_COUNT = 26
local RESPAWN_TIME = 20
-- Aparicion: 25% mas de monedas que antes. Durante el x5, otro 50% extra encima.
local SPAWN_FACTOR = 1.25
local RUSH_SPAWN_FACTOR = 1.5
-- Luz normal y luz del x5: mas brillo, mas alcance y color mas calido.
local BASE_BRIGHTNESS = 0.45
local BASE_RANGE = 6
local RUSH_BRIGHTNESS = 2.4
local RUSH_RANGE = 11
local RUSH_LIGHT_COLOR = Color3.fromRGB(255, 214, 110)
local RUSH_PARTICLE_RATE = 16
local RUSH_MATERIAL = Enum.Material.Neon
local AREA = { minX = -54, maxX = 54, minZ = -44, maxZ = 44 }
-- La moneda se inclina para que se vea la cara del Trollface desde la camara.
local COIN_TILT = math.rad(-55)
local COIN_TILT_LIFT = 0.82
local COIN_CLEARANCE = 0.18
local COIN_MIN_DISTANCE = 6
local GROUND_Y = 0.3

local TABLE_CENTERS = {
	Vector3.new(-45, 0, 30), Vector3.new(-15, 0, 30), Vector3.new(15, 0, 30), Vector3.new(45, 0, 30),
	Vector3.new(-45, 0, 9), Vector3.new(-15, 0, 9), Vector3.new(15, 0, 9), Vector3.new(45, 0, 9),
	Vector3.new(-45, 0, -12), Vector3.new(-15, 0, -12), Vector3.new(15, 0, -12), Vector3.new(45, 0, -12),
	Vector3.new(-45, 0, -33), Vector3.new(-15, 0, -33), Vector3.new(15, 0, -33), Vector3.new(45, 0, -33),
	Vector3.new(0, 0, 38),
}

local CoinService = {}

local rng = Random.new()
local coins: { Model } = {}
local coinConnections: { [Model]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}
local container: Folder? = nil

local GOLD_EDGE = Color3.fromRGB(226, 170, 60)
local GOLD_RING = Color3.fromRGB(150, 100, 30)
local GOLD_FACE = Color3.fromRGB(198, 142, 48)
local GOLD_BEAD = Color3.fromRGB(240, 190, 86)

local function isFarFromTables(position: Vector3): boolean
	for _, center in ipairs(TABLE_CENTERS) do
		local delta = position - center
		if Vector2.new(delta.X, delta.Z).Magnitude < 9 then
			return false
		end
	end
	return true
end

-- Dos monedas no pueden quedar encimadas.
local function isFarFromCoins(position: Vector3): boolean
	for _, coin in ipairs(coins) do
		local x = (coin:GetAttribute("BaseX") :: number?) or 0
		local z = (coin:GetAttribute("BaseZ") :: number?) or 0
		if (Vector2.new(position.X, position.Z) - Vector2.new(x, z)).Magnitude < COIN_MIN_DISTANCE then
			return false
		end
	end
	return true
end

local function randomSpot(): Vector3
	for _ = 1, 60 do
		local position = Vector3.new(
			rng:NextNumber(AREA.minX, AREA.maxX),
			0,
			rng:NextNumber(AREA.minZ, AREA.maxZ)
		)
		if isFarFromTables(position) and isFarFromCoins(position) then
			return position
		end
	end
	return Vector3.new(0, 0, 0)
end

-- Cuantas monedas debe haber en el mapa y cada cuanto vuelve una recogida.
-- El x5 suma un 50% extra sobre la aparicion normal.
local function spawnFactor(): number
	return if CoinRushService.isActive() then SPAWN_FACTOR * RUSH_SPAWN_FACTOR else SPAWN_FACTOR
end

local function targetCoinCount(): number
	return math.max(1, math.round(COIN_COUNT * spawnFactor()))
end

local function respawnDelay(): number
	return RESPAWN_TIME / spawnFactor()
end

-- Rango de alturas validas para que la moneda caiga al piso (pasto o escalones
-- de piedra) y no encima de mesas, arboles ni farolas.
local GROUND_MIN = GROUND_Y - 1.0
local GROUND_MAX = GROUND_Y + 2.2

-- Altura real del terreno para que la moneda no quede enterrada ni flotando.
-- Solo se aceptan superficies transitables (normales verticales): paredes, postes
-- y vallas se saltan y el rayo sigue hacia abajo.
local function groundHeight(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if container then { container } else {}
	local start = position + Vector3.new(0, 40, 0)
	for _ = 1, 8 do
		local result = Workspace:Raycast(start, Vector3.new(0, -80, 0), params)
		if not result then
			return GROUND_Y
		end
		if result.Normal.Y >= 0.6 and result.Position.Y >= GROUND_MIN and result.Position.Y <= GROUND_MAX then
			return result.Position.Y
		end
		start = result.Position - Vector3.new(0, 0.05, 0)
	end
	return GROUND_Y
end

-- Moneda con relieve: cuerpo dorado, aro interior, cara con el Trollface y borde de bolitas.
local function buildCoin(): Model
	local model = Instance.new("Model")
	model.Name = "MemeCoin"

	local function cylinder(name: string, diameter: number, thickness: number, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(thickness, diameter, diameter)
		part.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		part.Color = color
		part.Material = Enum.Material.Metal
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end

	cylinder("Body", COIN_DIAMETER, COIN_THICKNESS, GOLD_EDGE)
	cylinder("Ring", 1.66, COIN_THICKNESS + 0.02, GOLD_RING)
	cylinder("Face", 1.54, COIN_THICKNESS + 0.04, GOLD_FACE)

	-- El emblema va en una placa plana: en un Decal la proyeccion siempre es correcta.
	local plate = Instance.new("Part")
	plate.Name = "Emblem"
	plate.Size = Vector3.new(1.16, 0.06, 1.16)
	plate.CFrame = CFrame.new(0, COIN_THICKNESS / 2 + 0.05, 0)
	plate.Color = GOLD_FACE
	plate.Material = Enum.Material.Metal
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanTouch = false
	plate.CanQuery = false
	plate.TopSurface = Enum.SurfaceType.Smooth
	plate.BottomSurface = Enum.SurfaceType.Smooth
	plate.Parent = model

	-- El emblema va en un SurfaceGui: los assets tipo Decal no se pueden usar
	-- como textura directa (rbxassetid:// falla), pero si via miniatura.
	-- Se pone en las dos caras para que siempre se vea al girar.
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "FaceGui"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 441
		gui.CanvasSize = Vector2.new(512, 512)
		gui.LightInfluence = 0
		gui.Parent = plate

		local emblem = Instance.new("ImageLabel")
		emblem.Name = "Trollface"
		emblem.Size = UDim2.fromScale(1, 1)
		emblem.BackgroundTransparency = 1
		emblem.Image = COIN_IMAGE
		emblem.ScaleType = Enum.ScaleType.Fit
		emblem.Parent = gui
	end

	for index = 1, BEAD_COUNT do
		local angle = (index - 1) / BEAD_COUNT * math.pi * 2
		local bead = Instance.new("Part")
		bead.Name = "Bead"
		bead.Shape = Enum.PartType.Ball
		bead.Size = Vector3.new(BEAD_SIZE, BEAD_SIZE, BEAD_SIZE)
		bead.CFrame = CFrame.new(math.cos(angle) * BEAD_RADIUS, COIN_THICKNESS / 2, math.sin(angle) * BEAD_RADIUS)
		bead.Color = GOLD_BEAD
		bead.Material = Enum.Material.Metal
		bead.Anchored = true
		bead.CanCollide = false
		bead.CanTouch = false
		bead.CanQuery = false
		bead.TopSurface = Enum.SurfaceType.Smooth
		bead.BottomSurface = Enum.SurfaceType.Smooth
		bead.Parent = model
	end

	-- Zona de contacto invisible: hace falta para recogerla.
	local trigger = Instance.new("Part")
	trigger.Name = "Touch"
	trigger.Shape = Enum.PartType.Cylinder
	trigger.Size = Vector3.new(2.4, 2.6, 2.6)
	trigger.CFrame = CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90))
	trigger.Transparency = 1
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanTouch = true
	trigger.CanQuery = false
	trigger.Parent = model

	local glow = Instance.new("PointLight")
	glow.Name = "Glow"
	glow.Color = GOLD_BEAD
	glow.Brightness = BASE_BRIGHTNESS
	glow.Range = BASE_RANGE
	glow.Shadows = false
	glow.Parent = model

	-- Adornos del x5: se crean apagados y se prenden solo durante el evento.
	local body = model:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		local attachment = Instance.new("Attachment")
		attachment.Name = "RushPoint"
		attachment.Position = Vector3.new(0, 0.12, 0)
		attachment.Parent = body

		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "RushSparkle"
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 224, 120), Color3.fromRGB(255, 190, 70))
		sparkle.LightEmission = 0.55
		sparkle.LightInfluence = 0
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		sparkle.Lifetime = NumberRange.new(0.4, 0.8)
		sparkle.Rate = 0
		sparkle.Speed = NumberRange.new(1.2, 3.2)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Enabled = false
		sparkle.Parent = attachment

		local badge = Instance.new("BillboardGui")
		badge.Name = "RushBadge"
		badge.Size = UDim2.fromOffset(58, 32)
		badge.StudsOffset = Vector3.new(0, 2.1, 0)
		badge.MaxDistance = 80
		badge.AlwaysOnTop = false
		badge.Enabled = false
		badge.Parent = body

		local badgeText = Instance.new("TextLabel")
		badgeText.Size = UDim2.fromScale(1, 1)
		badgeText.BackgroundTransparency = 1
		badgeText.Font = Enum.Font.GothamBlack
		badgeText.Text = "x5"
		badgeText.TextScaled = true
		badgeText.TextColor3 = Color3.fromRGB(255, 226, 130)
		badgeText.Parent = badge

		local badgeStroke = Instance.new("UIStroke")
		badgeStroke.Thickness = 2
		badgeStroke.Color = Color3.fromRGB(78, 44, 0)
		badgeStroke.Parent = badgeText
	end

	return model
end

local function visibleParts(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name ~= "Touch" then
			table.insert(list, descendant)
		end
	end
	return list
end

local function emblemImages(model: Model): { ImageLabel }
	local list: { ImageLabel } = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ImageLabel") then
			table.insert(list, descendant)
		end
	end
	return list
end

local function placeCoin(model: Model, position: Vector3)
	local ground = groundHeight(position)
	-- Se levanta un poco mas para que la moneda nunca se meta en el pasto ni en
	-- los escalones de piedra, y se vea completa en cualquier angulo del giro.
	local spot = Vector3.new(position.X, ground + COIN_TILT_LIFT + COIN_CLEARANCE, position.Z)
	model:SetAttribute("BaseX", spot.X)
	model:SetAttribute("BaseY", spot.Y)
	model:SetAttribute("BaseZ", spot.Z)
	model:SetAttribute("Collected", false)
	for _, part in ipairs(visibleParts(model)) do
		part.Transparency = 0
	end
	local trigger = model:FindFirstChild("Touch")
	if trigger then
		trigger.CanTouch = true
	end
	model:PivotTo(CFrame.new(spot) * CFrame.Angles(COIN_TILT, 0, 0))
end

-- Declaradas antes porque collectCoin las usa para apagar los adornos del x5.
local hideRushDecor: (model: Model) -> () = nil :: any
local setRushVisual: (model: Model, enabled: boolean) -> () = nil :: any

local function collectCoin(player: Player, model: Model)
	if model:GetAttribute("Collected") then
		return
	end
	model:SetAttribute("Collected", true)
	local trigger = model:FindFirstChild("Touch")
	if trigger then
		trigger.CanTouch = false
	end
	local amount = if CoinRushService.isActive() then CoinRushService.MULTIPLIER else 1
	WalletService.add(player, amount)
	-- Apaga cartel, particulas y luz en el acto: si no quedan flotando en el pasto
	-- hasta que la moneda reaparezca.
	hideRushDecor(model)
	for _, part in ipairs(visibleParts(model)) do
		TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
	end
	for _, image in ipairs(emblemImages(model)) do
		TweenService:Create(image, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
	end
	-- La moneda reaparece mas tarde en otro lugar del mapa.
	task.delay(respawnDelay(), function()
		if not model.Parent then
			return
		end
		placeCoin(model, randomSpot())
		setRushVisual(model, CoinRushService.isActive())
		for _, part in ipairs(visibleParts(model)) do
			part.Transparency = 1
			TweenService:Create(part, TweenInfo.new(0.35), { Transparency = 0 }):Play()
		end
		for _, image in ipairs(emblemImages(model)) do
			image.ImageTransparency = 1
			TweenService:Create(image, TweenInfo.new(0.35), { ImageTransparency = 0 }):Play()
		end
	end)
end

local function onTouched(hit: BasePart, model: Model)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	collectCoin(player, model)
end

-- Apaga solo los adornos visibles (cartel, particulas y luz), sin tocar el material.
function hideRushDecor(model: Model)
	local glow = model:FindFirstChild("Glow")
	if glow and glow:IsA("PointLight") then
		glow.Enabled = false
	end
	local sparkle = model:FindFirstChild("RushSparkle", true)
	if sparkle and sparkle:IsA("ParticleEmitter") then
		sparkle.Enabled = false
		sparkle.Rate = 0
	end
	local badge = model:FindFirstChild("RushBadge", true)
	if badge and badge:IsA("BillboardGui") then
		badge.Enabled = false
	end
end

-- Prende o apaga los efectos del x5 en una moneda.
function setRushVisual(model: Model, enabled: boolean)
	local glow = model:FindFirstChild("Glow")
	if glow and glow:IsA("PointLight") then
		glow.Enabled = true
		glow.Color = if enabled then RUSH_LIGHT_COLOR else GOLD_BEAD
		glow.Brightness = if enabled then RUSH_BRIGHTNESS else BASE_BRIGHTNESS
		glow.Range = if enabled then RUSH_RANGE else BASE_RANGE
	end
	local sparkle = model:FindFirstChild("RushSparkle", true)
	if sparkle and sparkle:IsA("ParticleEmitter") then
		sparkle.Rate = if enabled then RUSH_PARTICLE_RATE else 0
		sparkle.Enabled = enabled
	end
	local badge = model:FindFirstChild("RushBadge", true)
	if badge and badge:IsA("BillboardGui") then
		badge.Enabled = enabled
	end
	-- El oro pasa a neon para que la moneda se vea encendida.
	for _, name in ipairs({ "Body", "Ring", "Face" }) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Material = if enabled then RUSH_MATERIAL else Enum.Material.Metal
		end
	end
end

local function refreshRushVisual()
	local enabled = CoinRushService.isActive()
	for _, coin in ipairs(coins) do
		-- Las recogidas estan invisibles: no se les prende nada o el x5 queda flotando.
		if coin.Parent and not coin:GetAttribute("Collected") then
			setRushVisual(coin, enabled)
		end
	end
end

local function spawnCoin()
	if not container then
		return
	end
	local coin = buildCoin()
	placeCoin(coin, randomSpot())
	setRushVisual(coin, CoinRushService.isActive())
	coin.Parent = container
	table.insert(coins, coin)
	local trigger = coin:FindFirstChild("Touch")
	if trigger and trigger:IsA("BasePart") then
		coinConnections[coin] = trigger.Touched:Connect(function(hit: BasePart)
			onTouched(hit, coin)
		end)
	end
end

local function despawnCoin(coin: Model)
	local connection = coinConnections[coin]
	if connection then
		connection:Disconnect()
		coinConnections[coin] = nil
	end
	local index = table.find(coins, coin)
	if index then
		table.remove(coins, index)
	end
	coin:Destroy()
end

-- Ajusta la cantidad de monedas en el mapa al objetivo actual.
local function syncCoinCount()
	if not container then
		return
	end
	local target = targetCoinCount()
	while #coins < target do
		spawnCoin()
	end
	while #coins > target do
		despawnCoin(coins[#coins])
	end
end

-- Cuando arranca o termina el x5 cambian la cantidad y los efectos.
local function onRushChanged()
	syncCoinCount()
	refreshRushVisual()
end

function CoinService.init()
	local arena = Workspace:FindFirstChild("AnimeDraftGrassArena")
	local parent = arena or Workspace
	container = Instance.new("Folder")
	container.Name = "MemeCoins"
	container.Parent = parent

	syncCoinCount()

	-- Si arranca o termina el x5, se suman o se sacan monedas del mapa.
	table.insert(connections, ReplicatedStorage:GetAttributeChangedSignal("CoinRushActive"):Connect(onRushChanged))

	-- Giro y flotacion de todas las monedas. Durante el x5 giran mas rapido.
	task.spawn(function()
		local spin = 0
		local last = os.clock()
		while true do
			local time = os.clock()
			local delta = math.min(time - last, 0.1)
			last = time
			local rushing = CoinRushService.isActive()
			spin += (if rushing then 4.6 else 2.4) * delta
			local bobAmplitude = if rushing then 0.22 else 0.15
			for _, coin in ipairs(coins) do
				if coin.Parent then
					local x = (coin:GetAttribute("BaseX") :: number?) or 0
					local y = (coin:GetAttribute("BaseY") :: number?) or GROUND_Y
					local z = (coin:GetAttribute("BaseZ") :: number?) or 0
					local bob = math.sin(time * 2.2 + x * 0.3) * bobAmplitude
					coin:PivotTo(CFrame.new(x, y + bob, z) * CFrame.Angles(COIN_TILT, spin, 0))
				end
			end
			task.wait()
		end
	end)

	-- El saldo lo maneja WalletService (persistente); aca solo se crean las monedas.
end

function CoinService.shutdown()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in coinConnections do
		connection:Disconnect()
	end
	table.clear(coinConnections)
	table.clear(coins)
	if container then
		container:Destroy()
		container = nil
	end
end

return table.freeze(CoinService)
