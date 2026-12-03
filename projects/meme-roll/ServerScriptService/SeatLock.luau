--!strict
-- Mantiene a los jugadores sentados y bloqueados mientras hay partida en curso.
-- El bloqueo es del servidor: el cliente no puede_DESbloquearse a si mismo.

local Players = game:GetService("Players")
local reservations = require(script.Parent.TableReservations)

type HumanoidState = {
	walkSpeed: number,
	useJumpPower: boolean,
	jumpPower: number,
	jumpHeight: number,
	autoRotate: boolean,
}

local SeatLock = {}

local locked: { [Player]: HumanoidState } = {}
local connections: { RBXScriptConnection } = {}

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return humanoid
end

local function freeze(humanoid: Humanoid)
	if humanoid.WalkSpeed ~= 0 then
		humanoid.WalkSpeed = 0
	end
	if humanoid.UseJumpPower then
		humanoid.UseJumpPower = false
	end
	if humanoid.JumpHeight ~= 0 then
		humanoid.JumpHeight = 0
	end
	if humanoid.JumpPower ~= 0 then
		humanoid.JumpPower = 0
	end
	if humanoid.AutoRotate then
		humanoid.AutoRotate = false
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function sitAndFreeze(player: Player)
	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	local root = getRoot(player)
	if not root then
		return
	end
	local seat = reservations.seatFor(player)
	if not seat then return end
	if seat.Occupant ~= humanoid then
		root.CFrame = CFrame.new(seat.Position + Vector3.new(0, 1.2, 0))
		seat:Sit(humanoid)
	end
	freeze(humanoid)
	-- Se ancla despues de que la silla acomode al personaje.
	task.delay(0.25, function()
		local currentRoot = getRoot(player)
		if currentRoot and locked[player] and not currentRoot.Anchored then
			currentRoot.Anchored = true
		end
	end)
end

-- Sienta al jugador y le impide levantarse o alejarse de la mesa.
function SeatLock.lock(player: Player)
	if locked[player] then
		return
	end
	-- Se bloquea ya mismo aunque el personaje esté cargando: si no hay
	-- humanoid todavía, se reintenta hasta que aparezca.
	locked[player] = { walkSpeed = 16, useJumpPower = false, jumpPower = 50, jumpHeight = 7.2, autoRotate = true }
	player:SetAttribute("SeatLocked", true)
	local function attempt(remaining: number)
		local state = locked[player]
		if not state then
			return
		end
		local humanoid = getHumanoid(player)
		if humanoid then
			state.walkSpeed = humanoid.WalkSpeed
			state.useJumpPower = humanoid.UseJumpPower
			state.jumpPower = humanoid.JumpPower
			state.jumpHeight = humanoid.JumpHeight
			state.autoRotate = humanoid.AutoRotate
			sitAndFreeze(player)
			return
		end
		if remaining > 0 then
			task.delay(0.5, function()
				attempt(remaining - 1)
			end)
		end
	end
	attempt(10)
end

-- Direccion horizontal desde la mesa hacia la silla: sirve para bajar al jugador al piso.
local function awayFromTable(seat: Seat): Vector3
	local reference: BasePart? = nil
	local set = seat.Parent and seat.Parent.Parent
	if set then
		for _, child in ipairs(set:GetChildren()) do
			if child:IsA("BasePart") and child ~= seat.Parent then
				if child.Size.X > 4 and child.Size.Z > 4 then
					reference = child
					break
				end
			end
		end
	end
	local origin = if reference then reference.Position else seat.Position
	local direction = Vector3.new(seat.Position.X - origin.X, 0, seat.Position.Z - origin.Z)
	if direction.Magnitude < 0.1 then
		direction = Vector3.new(0, 0, 1)
	end
	return direction.Unit
end

-- Devuelve el control al jugador y lo levanta de la silla.
function SeatLock.unlock(player: Player)
	local state = locked[player]
	locked[player] = nil
	player:SetAttribute("SeatLocked", false)
	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	local root = getRoot(player)
	if root then
		root.Anchored = false
	end
	-- Desocupar la silla: hay que sacar al personaje del Seat antes de levantarlo.
	local seat = humanoid.SeatPart
	humanoid.Sit = false
	if seat then
		seat.Disabled = true
		if root then
			local standPosition = seat.Position + awayFromTable(seat) * 3.5 + Vector3.new(0, 0.5, 0)
			root.CFrame = CFrame.new(standPosition)
		end
		task.delay(1, function()
			if seat.Parent then
				seat.Disabled = false
			end
		end)
	end
	if state then
		humanoid.WalkSpeed = state.walkSpeed
		humanoid.UseJumpPower = state.useJumpPower
		humanoid.JumpPower = state.jumpPower
		humanoid.JumpHeight = state.jumpHeight
		humanoid.AutoRotate = state.autoRotate
	else
		humanoid.WalkSpeed = 16
		humanoid.UseJumpPower = false
		humanoid.JumpPower = 50
		humanoid.JumpHeight = 7.2
		humanoid.AutoRotate = true
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	humanoid.Sit = false
end

function SeatLock.isLocked(player: Player): boolean
	return locked[player] ~= nil
end

-- Cierra el loop de refuerzo y las conexiones por jugador al apagar el servidor.
local shutdownLoop: (() -> ())? = nil

function SeatLock.init()
	local characterConnections: { [Player]: RBXScriptConnection } = {}
	local running = true
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player)
		local previous = characterConnections[player]
		if previous then previous:Disconnect() end
		characterConnections[player] = player.CharacterAdded:Connect(function(_character: Model)
			if locked[player] then
				task.defer(function()
					sitAndFreeze(player)
				end)
			end
		end)
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		-- Sin esto las conexiones y el estado de bloqueo quedan vivos para siempre.
		locked[player] = nil
		player:SetAttribute("SeatLocked", false)
		local connection = characterConnections[player]
		if connection then connection:Disconnect() end
		characterConnections[player] = nil
	end))
	-- Refuerza el bloqueo cada segundo por si el cliente intenta liberarse.
	task.spawn(function()
		while running do
			task.wait(1)
			for player in pairs(locked) do
				local humanoid = getHumanoid(player)
				if humanoid then
					freeze(humanoid)
					local root = getRoot(player)
					if root and not root.Anchored then
						root.Anchored = true
					end
				end
			end
		end
	end)
	shutdownLoop = function()
		running = false
		for player, connection in pairs(characterConnections) do
			connection:Disconnect()
			characterConnections[player] = nil
		end
	end
end

function SeatLock.shutdown()
	if shutdownLoop then shutdownLoop() end
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	for player in pairs(locked) do
		SeatLock.unlock(player)
	end
end

return table.freeze(SeatLock)
