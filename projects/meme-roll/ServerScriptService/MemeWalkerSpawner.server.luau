--!strict
-- Spawns 3D meme walkers (player gallery models) around the lobby/arena.

local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FOLDER_NAME = "MemeWalkers"
local CONTAINER_NAME = "ActiveMemeWalkers"

local SPAWN_EVERY = 8
local MAX_ACTIVE = 4
local LIFETIME = 10
local SPEED = 6
local FADE_TIME = 1.2

local AREA = { minX = -58, maxX = 58, minZ = -48, maxZ = 48 }
local arena = Workspace:FindFirstChild("AnimeDraftGrassArena")
local ground = arena and arena:FindFirstChild("Pasto")
local GROUND_Y = if ground and ground:IsA("BasePart") then ground.Position.Y + ground.Size.Y / 2 + 0.15 else 0.45

local TABLE_CENTERS = {
	Vector3.new(-45, 0, 30), Vector3.new(-15, 0, 30), Vector3.new(15, 0, 30), Vector3.new(45, 0, 30),
	Vector3.new(-45, 0, 9), Vector3.new(-15, 0, 9), Vector3.new(15, 0, 9), Vector3.new(45, 0, 9),
	Vector3.new(-45, 0, -12), Vector3.new(-15, 0, -12), Vector3.new(15, 0, -12), Vector3.new(45, 0, -12),
	Vector3.new(-45, 0, -33), Vector3.new(-15, 0, -33), Vector3.new(15, 0, -33), Vector3.new(45, 0, -33),
	Vector3.new(0, 0, 38),
}

local rng = Random.new()

local function getContainer(): Folder
	local existing = Workspace:FindFirstChild(CONTAINER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = CONTAINER_NAME
	folder.Parent = Workspace
	return folder
end

local function isFarFromTables(position: Vector3): boolean
	for _, center in ipairs(TABLE_CENTERS) do
		local delta = position - center
		if Vector2.new(delta.X, delta.Z).Magnitude < 10 then
			return false
		end
	end
	return true
end

local function randomSpawnPosition(): Vector3?
	for _ = 1, 20 do
		local x = rng:NextNumber(AREA.minX, AREA.maxX)
		local z = rng:NextNumber(AREA.minZ, AREA.maxZ)
		local position = Vector3.new(x, GROUND_Y, z)
		if isFarFromTables(position) then
			return position
		end
	end
	return nil
end

local function fadeAndDestroy(model: Model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			TweenService:Create(descendant, TweenInfo.new(FADE_TIME), { Transparency = 1 }):Play()
		elseif descendant:IsA("Decal") then
			TweenService:Create(descendant, TweenInfo.new(FADE_TIME), { Transparency = 1 }):Play()
		elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
			TweenService:Create(descendant, TweenInfo.new(FADE_TIME), { ImageTransparency = 1 }):Play()
		end
	end
	task.delay(FADE_TIME + 0.1, function()
		if model.Parent then
			model:Destroy()
		end
	end)
end

local function walkModel(model: Model)
	local angle = rng:NextNumber(0, math.pi * 2)
	local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = model:GetPivot().Position
	local startTime = os.clock()
	local lastTime = startTime
	local stepOffset = rng:NextNumber(0, math.pi * 2)

	while model.Parent and os.clock() - startTime < LIFETIME do
		local now = os.clock()
		local elapsed = now - startTime
		local dt = math.min(now - lastTime, 0.1)
		lastTime = now
		local nextPosition = position + direction * (SPEED * dt)
		if nextPosition.X < AREA.minX or nextPosition.X > AREA.maxX then direction = Vector3.new(-direction.X, 0, direction.Z) end
		if nextPosition.Z < AREA.minZ or nextPosition.Z > AREA.maxZ then direction = Vector3.new(direction.X, 0, -direction.Z) end
		nextPosition = position + direction * (SPEED * dt)
		if isFarFromTables(nextPosition) then
			position = Vector3.new(math.clamp(nextPosition.X, AREA.minX, AREA.maxX), GROUND_Y, math.clamp(nextPosition.Z, AREA.minZ, AREA.maxZ))
		else
			angle = rng:NextNumber(0, math.pi * 2)
			direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		end
		local bob = math.abs(math.sin(elapsed * 8 + stepOffset)) * 0.18
		local sway = math.sin(elapsed * 8 + stepOffset) * math.rad(4)
		local raised = position + Vector3.new(0, bob, 0)
		model:PivotTo(CFrame.lookAt(raised, raised + direction) * CFrame.Angles(0, 0, sway))
		task.wait(1 / 30)
	end

	if model.Parent then
		fadeAndDestroy(model)
	end
end

local function spawnOne(templates: Folder, container: Folder)
	local choices = templates:GetChildren()
	if #choices == 0 then
		return
	end
	local template = choices[rng:NextInteger(1, #choices)]
	if not template:IsA("Model") then
		return
	end
	local position = randomSpawnPosition()
	if not position then
		return
	end

	local clone = template:Clone()
	clone.Parent = container
	clone:PivotTo(CFrame.new(position, position + Vector3.new(0, 0, -1)))
	task.spawn(walkModel, clone)
end

local templates = ServerStorage:WaitForChild(FOLDER_NAME, 30)
if not templates or not templates:IsA("Folder") then
	warn("[MemeWalkerSpawner] MemeWalkers folder not found in ServerStorage")
	return
end

local container = getContainer()

task.spawn(function()
	while true do
		if #container:GetChildren() < MAX_ACTIVE then
			spawnOne(templates, container)
		end
		task.wait(SPAWN_EVERY)
	end
end)
