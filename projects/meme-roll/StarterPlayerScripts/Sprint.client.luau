--!strict
-- Correr: Shift (teclado) o el boton tactil (celular) para esprintar.
-- La animacion de carrera la mezcla sola el script Animate del personaje.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local sprintIntent = ReplicatedStorage:WaitForChild("AnimeDraftDuel"):WaitForChild("SprintIntent") :: RemoteEvent

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local WALK_SPEED = 16
local SPRINT_SPEED = 28
local BASE_FOV = 70
local SPRINT_FOV = 78

local humanoid: Humanoid? = nil
local sprinting = false
local fovTween: Tween? = nil
-- Velocidad base del personaje (la del juego, no una fija).
local baseSpeed = WALK_SPEED

local function isSeated(): boolean
	return player:GetAttribute("SeatLocked") == true
end

local function applySpeed()
	if not humanoid then
		return
	end
	if isSeated() then
		-- Bloqueado en la mesa: la velocidad la manda el servidor.
		humanoid.WalkSpeed = 0
	elseif sprinting and not humanoid.Sit then
		humanoid.WalkSpeed = (player:GetAttribute("BoostSprintSpeed") :: number?) or SPRINT_SPEED
	else
		humanoid.WalkSpeed = (player:GetAttribute("BoostWalkSpeed") :: number?) or baseSpeed
	end
end

local function setFov(target: number)
	if not camera then
		return
	end
	if fovTween then
		fovTween:Cancel()
	end
	fovTween = TweenService:Create(camera, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = target,
	})
	fovTween:Play()
end

local function setSprint(active: boolean)
	if active and isSeated() then
		-- En la mesa el servidor descarta el sprint: no se enciende "solo".
		active = false
	end
	if sprinting == active then
		return
	end
	sprinting = active
	sprintIntent:FireServer(active)
	applySpeed()
	setFov(if active then SPRINT_FOV else BASE_FOV)
end

local function bindCharacter(character: Model?)
	humanoid = nil
	if not character then
		return
	end
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	-- Se respeta la velocidad base que tenga el personaje.
	baseSpeed = if humanoid.WalkSpeed > 0 then humanoid.WalkSpeed else WALK_SPEED
	applySpeed()
end

bindCharacter(player.Character)
player.CharacterAdded:Connect(function(character: Model)
	bindCharacter(character)
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed or input.KeyCode ~= Enum.KeyCode.LeftShift then
		return
	end
	setSprint(true)
end)

UserInputService.InputEnded:Connect(function(input: InputObject, processed: boolean)
	if input.KeyCode ~= Enum.KeyCode.LeftShift then
		return
	end
	setSprint(false)
end)

UserInputService.WindowFocusReleased:Connect(function()
	setSprint(false)
end)

-- Boton tactil para celular.
if UserInputService.TouchEnabled then
	local gui = Instance.new("ScreenGui")
	gui.Name = "SprintUI"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	local button = Instance.new("TextButton")
	button.Name = "Sprint"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -24, 1, -120)
	button.Size = UDim2.fromOffset(74, 74)
	button.BackgroundColor3 = Color3.fromRGB(22, 27, 48)
	button.BackgroundTransparency = 0.25
	button.Text = "CORRER"
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 14
	button.Font = Enum.Font.GothamBlack
	button.AutoButtonColor = false
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 37)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(160, 96, 246)
	stroke.Parent = button

	button.InputBegan:Connect(function()
				setSprint(true)
	end)
	button.InputEnded:Connect(function()
				setSprint(false)
	end)

	-- El menu de pujas ocupa la pantalla: el boton se oculta durante el draft.
	local draftGui = player:WaitForChild("PlayerGui"):WaitForChild("AnimeDraftDuelDraftUI", 20)
	if draftGui then
		button.Visible = not draftGui.Enabled
		draftGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			button.Visible = not draftGui.Enabled
		end)
	end
end

-- Si el jugador queda bloqueado en la silla, el sprint se corta.
player:GetAttributeChangedSignal("SeatLocked"):Connect(function()
	if isSeated() then setSprint(false) end
	applySpeed()
end)

RunService.RenderStepped:Connect(function()
	if humanoid then
		applySpeed()
	end
end)

game:GetService("Players").LocalPlayer.CharacterRemoving:Connect(function()
	humanoid = nil
end)
