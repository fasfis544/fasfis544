--!strict
-- El silencio recuerda el volumen anterior. Los ajustes rápidos se envían en lote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local config = require(ReplicatedStorage.AudioConfig)
local remote = ReplicatedStorage:WaitForChild("AudioPreferenceChange") :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "AudioSettings", false, 12
-- Mismo espacio que el HUD del lobby: así el botón queda en la misma fila.
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")
local function button(parent: Instance, name: string, text: string, x: number, y: number, width: number): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.Position, b.Size = name,text,UDim2.fromOffset(x,y),UDim2.fromOffset(width,36)
	b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(44,49,81), Color3.fromRGB(241,246,255)
	b.Font, b.TextSize, b.Parent = Enum.Font.GothamBold,14,parent
	local corner = Instance.new("UICorner")
	corner.Parent = b
	return b
end
-- Icono chico entre el signo de pregunta y ABRIR MENÚ.
local launch = button(gui,"Audio","♫",0,0,38)
local bottom = if UserInputService.TouchEnabled then -102 else -18
launch.AnchorPoint, launch.Position = Vector2.new(1,1), UDim2.new(1,-18,1,bottom)
launch.Size = UDim2.fromOffset(38,38)
launch.BackgroundColor3, launch.TextColor3 = Color3.fromRGB(23,31,51), Color3.fromRGB(78,222,248)
launch.Font, launch.TextSize, launch.AutoButtonColor = Enum.Font.GothamBlack,26,false
local launchCorner = Instance.new("UICorner")
launchCorner.CornerRadius = UDim.new(0,10)
launchCorner.Parent = launch
local launchRing = Instance.new("UIStroke")
launchRing.Color, launchRing.Transparency, launchRing.Thickness = Color3.fromRGB(78,222,248), 0.82, 1.5
launchRing.Parent = launch
launch.MouseEnter:Connect(function()
	launch.BackgroundColor3 = Color3.fromRGB(32,44,72)
	launchRing.Transparency = 0.25
end)
launch.MouseLeave:Connect(function()
	launch.BackgroundColor3 = Color3.fromRGB(23,31,51)
	launchRing.Transparency = 0.82
end)
local panel = Instance.new("Frame")
panel.Name, panel.Size, panel.AnchorPoint = "AudioPanel", UDim2.fromOffset(270,150),Vector2.new(1,1)
panel.Position, panel.BackgroundColor3 = UDim2.new(1,-18,1,bottom-46), Color3.fromRGB(21,25,45)
panel.Visible, panel.Parent = false, gui
local corner = Instance.new("UICorner")
corner.Parent = panel
local panelRing = Instance.new("UIStroke")
panelRing.Color, panelRing.Transparency, panelRing.Thickness = Color3.fromRGB(78,222,248), 0.7, 1.5
panelRing.Parent = panel
local close = button(panel,"Close","Cerrar",94,106,82)
close.Activated:Connect(function() panel.Visible = false end)
launch.Activated:Connect(function() panel.Visible = not panel.Visible end)
local pending: {[string]: number | boolean} = {}
local scheduled = false
local function change(key: string, value: number | boolean)
	if player:GetAttribute("AudioPreferencesReady") ~= true then return end
	player:SetAttribute(key,value)
	pending[key] = value
	if scheduled then return end
	scheduled = true
	task.delay(.18,function()
		scheduled = false
		remote:FireServer(pending)
		pending = {}
	end)
end
local connections: {RBXScriptConnection} = {}
-- Con el lobby oculto (partida en curso) el botón tampoco se muestra, igual que el de ayuda.
local lobbyGui = player:WaitForChild("PlayerGui"):WaitForChild("AnimeDraftLobbyUI", 10) :: ScreenGui?
local function syncVisibility()
	gui.Enabled = player:GetAttribute("WikiOpen") ~= true and (lobbyGui == nil or (lobbyGui.Enabled and not lobbyGui:GetAttribute("DockCovered")))
	if not gui.Enabled then panel.Visible = false end
end
syncVisibility()
table.insert(connections,player:GetAttributeChangedSignal("WikiOpen"):Connect(syncVisibility))
if lobbyGui then
	table.insert(connections,lobbyGui:GetAttributeChangedSignal("DockCovered"):Connect(syncVisibility))
	table.insert(connections,lobbyGui:GetPropertyChangedSignal("Enabled"):Connect(syncVisibility))
end
local function row(prefix: string, title: string, y: number, default: number)
	local key, muteKey = prefix.."Volume", prefix.."Muted"
	local down = button(panel,prefix.."Down","−",10,y,38)
	local mute = button(panel,prefix.."Mute","",56,y,158)
	local up = button(panel,prefix.."Up","+",222,y,38)
	local function level(): number
		local value = player:GetAttribute(key)
		return if typeof(value) == "number" then value else default
	end
	local function render()
		mute.Text = if player:GetAttribute("AudioPreferencesReady") ~= true then "Cargando…"
			elseif player:GetAttribute(muteKey) then title.." · silenciado"
			else string.format("%s · %d%%",title,math.round(level()*100))
	end
	up.Activated:Connect(function() change(key,math.min(1,level()+.1)) end)
	down.Activated:Connect(function() change(key,math.max(0,level()-.1)) end)
	mute.Activated:Connect(function() change(muteKey,player:GetAttribute(muteKey) ~= true) end)
	for _, attr in {key,muteKey,"AudioPreferencesReady"} do
		table.insert(connections,player:GetAttributeChangedSignal(attr):Connect(render))
	end
	render()
end
row("Music","Música",12,config.defaultMusic)
row("Effects","Efectos",58,config.defaultEffects)
script.Destroying:Once(function()
	for _, c in connections do c:Disconnect() end
	gui:Destroy()
end)
