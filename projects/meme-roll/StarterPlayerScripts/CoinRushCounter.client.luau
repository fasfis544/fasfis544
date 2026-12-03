--!strict
-- Cartel compacto del evento x5: cuenta regresiva al próximo rush y cronómetro
-- mientras dura. Vive arriba a la derecha para no tapar el juego.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local GOLD = Color3.fromRGB(255, 205, 85)
local GOLD_DEEP = Color3.fromRGB(255, 165, 40)
local GOLD_TEXT = Color3.fromRGB(255, 232, 170)
local RED = Color3.fromRGB(255, 86, 66)
local WHITE = Color3.fromRGB(245, 250, 255)
local PANEL_A = Color3.fromRGB(13, 15, 27)
local PANEL_B = Color3.fromRGB(34, 28, 58)
local TRACK = Color3.fromRGB(46, 52, 76)
local SOON_SECONDS = 10

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 64)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 120, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 240, 140)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 190, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 214, 64)),
})

local function create(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in pairs(props) do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local gui = create("ScreenGui", {
	Name = "CoinRushCounter",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 9,
}, player:WaitForChild("PlayerGui"))

local panel = create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 58),
	Size = UDim2.fromOffset(236, 64),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, gui)
create("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
local panelGradient = create("UIGradient", { Color = ColorSequence.new(PANEL_A, PANEL_B), Rotation = 40 }, panel)
create("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(0, 0, 0), Transparency = 0.55 }, panel)

local stroke = create("UIStroke", { Thickness = 2, Color = GOLD }, panel)
local scale = create("UIScale", {}, panel)

-- Brillo que barre el cartel de izquierda a derecha.
local shine = create("Frame", {
	Name = "Shine",
	Position = UDim2.fromOffset(-60, -20),
	Size = UDim2.fromOffset(40, 110),
	Rotation = 18,
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
	ZIndex = 0,
}, panel)
create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, shine)

local flash = create("Frame", {
	Name = "Flash",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 0,
}, panel)

-- Columna izquierda: multiplicador. Columna derecha: textos y barra.
local badge = create("TextLabel", {
	Name = "Badge",
	Position = UDim2.fromOffset(9, 9),
	Size = UDim2.fromOffset(46, 46),
	BackgroundColor3 = Color3.fromRGB(255, 178, 36),
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBlack,
	Text = "x5",
	TextSize = 25,
	TextColor3 = Color3.fromRGB(46, 24, 0),
	ZIndex = 2,
}, panel)
create("UICorner", { CornerRadius = UDim.new(0, 12) }, badge)
create("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(110, 64, 0), Transparency = 0.35 }, badge)
local badgeGradient = create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(255, 224, 120), Color3.fromRGB(255, 152, 30)),
	Rotation = 90,
}, badge)

local title = create("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(66, 8),
	Size = UDim2.new(1, -76, 0, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "PRÓXIMO x5 EN",
	TextSize = 12,
	TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 2,
}, panel)

local timeLabel = create("TextLabel", {
	Name = "Time",
	Position = UDim2.fromOffset(64, 18),
	Size = UDim2.new(1, -76, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "--:--",
	TextSize = 25,
	TextColor3 = GOLD_TEXT,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 2,
}, panel)
create("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.55 }, timeLabel)
local timeGradient = create("UIGradient", { Color = RAINBOW, Enabled = false }, timeLabel)

-- La barra vive sólo en la columna de texto: nunca pasa por encima del badge.
local track = create("Frame", {
	Name = "Track",
	Position = UDim2.new(0, 66, 1, -8),
	Size = UDim2.new(1, -76, 0, 4),
	BackgroundColor3 = TRACK,
	BorderSizePixel = 0,
	ZIndex = 2,
}, panel)
create("UICorner", { CornerRadius = UDim.new(1, 0) }, track)

local fill = create("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = GOLD,
	BorderSizePixel = 0,
	ZIndex = 3,
}, track)
create("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
create("UIGradient", { Color = ColorSequence.new(GOLD, GOLD_DEEP), Rotation = 0 }, fill)

local active = false
local endsAt = 0
local nextAt = 0
local interval = 300
local duration = 60
local phase = ""
local punch = 0
local connections: { RBXScriptConnection } = {}

local function formatClock(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d", total // 60, total % 60)
end

local function tweenColor(object: Instance, property: string, color: Color3, time: number)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		[property] = color,
	}):Play()
end

-- Cambia el aspecto según el momento: espera, últimos segundos o evento activo.
local function applyPhase(nextPhase: string)
	if nextPhase == "active" then
		title.Text = "¡x5 ACTIVO!"
		title.TextColor3 = WHITE
		timeLabel.TextColor3 = Color3.new(1, 1, 1)
		timeGradient.Color = RAINBOW
		timeGradient.Enabled = true
		badgeGradient.Color = RAINBOW
		badge.TextColor3 = Color3.new(1, 1, 1)
		tweenColor(stroke, "Color", GOLD, 0.2)
		tweenColor(fill, "BackgroundColor3", GOLD, 0.2)
		panelGradient.Color = ColorSequence.new(Color3.fromRGB(44, 28, 10), Color3.fromRGB(56, 32, 54))
		punch = 0.2
		flash.BackgroundTransparency = 0.25
		TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	elseif nextPhase == "soon" then
		title.Text = "¡PREPARATE!"
		title.TextColor3 = RED
		timeLabel.TextColor3 = Color3.fromRGB(255, 150, 120)
		timeGradient.Enabled = false
		badgeGradient.Color = ColorSequence.new(Color3.fromRGB(255, 150, 110), Color3.fromRGB(220, 60, 40))
		badge.TextColor3 = Color3.fromRGB(60, 18, 8)
		tweenColor(stroke, "Color", RED, 0.2)
		tweenColor(fill, "BackgroundColor3", RED, 0.2)
		panelGradient.Color = ColorSequence.new(Color3.fromRGB(38, 18, 26), Color3.fromRGB(48, 22, 42))
		punch = 0.08
	else
		title.Text = "PRÓXIMO x5 EN"
		title.TextColor3 = GOLD
		timeLabel.TextColor3 = GOLD_TEXT
		timeGradient.Enabled = false
		badgeGradient.Color = ColorSequence.new(Color3.fromRGB(255, 224, 120), Color3.fromRGB(255, 152, 30))
		badge.TextColor3 = Color3.fromRGB(46, 24, 0)
		tweenColor(stroke, "Color", GOLD, 0.25)
		tweenColor(fill, "BackgroundColor3", GOLD, 0.25)
		panelGradient.Color = ColorSequence.new(PANEL_A, PANEL_B)
	end
end

local function readAttributes()
	active = ReplicatedStorage:GetAttribute("CoinRushActive") == true
	endsAt = (ReplicatedStorage:GetAttribute("CoinRushEndsAt") :: number?) or 0
	nextAt = (ReplicatedStorage:GetAttribute("CoinRushNextAt") :: number?) or 0
	interval = (ReplicatedStorage:GetAttribute("CoinRushInterval") :: number?) or 300
	duration = (ReplicatedStorage:GetAttribute("CoinRushDuration") :: number?) or 60
end

-- Un solo latido: texto, barra, pulso y barrido de brillo.
local function heartbeat(deltaTime: number, elapsed: number)
	local now = Workspace:GetServerTimeNow()
	local remaining = if active then endsAt - now else nextAt - now
	local known = active or nextAt > 0
	local nextPhase = if not known then "idle" elseif active then "active" elseif remaining <= SOON_SECONDS then "soon" else "idle"

	if nextPhase ~= phase then
		phase = nextPhase
		applyPhase(phase)
	end

	timeLabel.Text = if known then formatClock(remaining) else "--:--"

	local progress = 0
	if active and duration > 0 then
		progress = math.clamp((endsAt - now) / duration, 0, 1)
	elseif interval > 0 and nextAt > 0 then
		progress = math.clamp(1 - (nextAt - now) / interval, 0, 1)
	end
	fill.Size = UDim2.fromScale(math.max(progress, 0.01), 1)

	local amplitude, speed = 0.01, 2
	if phase == "active" then
		amplitude, speed = 0.035, 6
	elseif phase == "soon" then
		amplitude, speed = 0.022, 7
	end
	punch = punch * math.max(0, 1 - deltaTime * 4)
	scale.Scale = 1 + math.sin(elapsed * speed) * amplitude + punch

	local glow = if phase == "active" then 0.6 + math.sin(elapsed * 6) * 0.6 else 0
	stroke.Thickness = 2 + glow + punch * 3

	-- El brillo pasa cada 2.4 s; cuando el x5 está activo va el doble de rápido.
	local shineSpeed = if phase == "active" then 0.85 else 0.42
	local shineX = ((elapsed * shineSpeed) % 1) * 300 - 70
	shine.Position = UDim2.fromOffset(shineX, -20)
	panelGradient.Rotation = 40 + math.sin(elapsed * 0.5) * 20

	if phase == "active" then
		local rotation = (elapsed * 140) % 360
		timeGradient.Rotation = rotation
		badgeGradient.Rotation = rotation
	end
end

readAttributes()
for _, name in ipairs({ "CoinRushActive", "CoinRushEndsAt", "CoinRushNextAt", "CoinRushInterval", "CoinRushDuration" }) do
	table.insert(connections, ReplicatedStorage:GetAttributeChangedSignal(name):Connect(readAttributes))
end

local elapsed = 0
table.insert(connections, RunService.Heartbeat:Connect(function(deltaTime: number)
	elapsed += deltaTime
	heartbeat(deltaTime, elapsed)
end))

-- Con la wiki abierta el cartel se esconde: el modal ocupa toda la pantalla.
local function syncWiki()
	gui.Enabled = player:GetAttribute("WikiOpen") ~= true
end
syncWiki()
table.insert(connections, player:GetAttributeChangedSignal("WikiOpen"):Connect(syncWiki))

table.insert(connections, gui.Destroying:Connect(function()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
end))
