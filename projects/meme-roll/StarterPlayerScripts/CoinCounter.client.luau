--!strict
-- Contador de monedas de Trollface. El total llega por el atributo `Coins` del jugador.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local touch = game:GetService("UserInputService").TouchEnabled

local player = Players.LocalPlayer
local COIN_ICON = "rbxthumb://type=Asset&id=123308819401428&w=150&h=150"

local gui = Instance.new("ScreenGui")
gui.Name = "MemeCoinCounter"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 18, 1, -18)
panel.Size = UDim2.fromOffset(150, 48)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
panel.BackgroundTransparency = 0.18
panel.Parent = gui
if touch then
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	panel.AnchorPoint = Vector2.zero
	panel.Position = UDim2.fromOffset(12, 4)
	local scale = Instance.new("UIScale")
	scale.Scale, scale.Parent = 0.72, panel
end
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(255, 205, 85)
stroke.Parent = panel

local icon = Instance.new("ImageLabel")
icon.Name = "Icon"
icon.Position = UDim2.fromOffset(8, 8)
icon.Size = UDim2.fromOffset(32, 32)
icon.BackgroundTransparency = 1
icon.Image = COIN_ICON
icon.ScaleType = Enum.ScaleType.Fit
icon.Parent = panel

local count = Instance.new("TextLabel")
count.Name = "Count"
count.Position = UDim2.fromOffset(46, 0)
count.Size = UDim2.fromOffset(94, 48)
count.BackgroundTransparency = 1
count.Font = Enum.Font.GothamBlack
count.Text = "x 0"
count.TextSize = 22
count.TextColor3 = Color3.fromRGB(255, 214, 120)
count.TextXAlignment = Enum.TextXAlignment.Left
count.Parent = panel

local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0, 93, 1, -70)
toast.Size = UDim2.fromOffset(120, 30)
toast.BackgroundTransparency = 1
toast.Font = Enum.Font.GothamBlack
toast.Text = ""
toast.TextSize = 22
toast.TextColor3 = Color3.fromRGB(255, 214, 120)
toast.TextStrokeTransparency = 0.4
toast.Visible = false
toast.Parent = gui
local toastStart = toast.Position
if touch then
	toastStart = UDim2.fromOffset(110, 38)
	toast.Position = toastStart
end

local function render(total: number)
	count.Text = "x " .. tostring(total)
end

local function showToast(amount: number)
	toast.Text = "+" .. tostring(amount)
	toast.Visible = true
	toast.TextTransparency = 0
	TweenService:Create(toast, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = toastStart - UDim2.fromOffset(0, if touch then 14 else 30),
		TextTransparency = 1,
	}):Play()
	task.delay(0.85, function()
		toast.Visible = false
		toast.TextTransparency = 0
		toast.Position = toastStart
	end)
end

local total = (player:GetAttribute("Coins") :: number?) or 0
render(total)

player:GetAttributeChangedSignal("Coins"):Connect(function()
	local value = (player:GetAttribute("Coins") :: number?) or 0
	-- Solo avisa cuando suma de verdad (no al cargar el saldo guardado).
	if value > total and player:GetAttribute("WalletReady") == true then
		showToast(value - total)
	end
	total = value
	render(value)
end)

-- Con la wiki abierta el saldo no se muestra: tapa la pantalla y suma ruido.
local function syncWiki()
	gui.Enabled = player:GetAttribute("WikiOpen") ~= true
end
syncWiki()
player:GetAttributeChangedSignal("WikiOpen"):Connect(syncWiki)
