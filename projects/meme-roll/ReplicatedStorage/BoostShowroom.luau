--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local models = require(ReplicatedStorage:WaitForChild("BoostModels"))
local catalog = require(ReplicatedStorage:WaitForChild("BoostCatalog"))
local BoostShowroom = {}

function BoostShowroom.build()
	local arena = Workspace:WaitForChild("AnimeDraftGrassArena")
	assert(not arena:FindFirstChild("BoostShowroom"), "Showroom already exists; inspect before replacing")
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "BoostShowroom", arena
	for index, id in catalog.order do
		local item = catalog.items[id]
		local center = Vector3.new(if index == 1 then -144 else -132, 20.55, -18)
		local stand = Instance.new("Model")
		stand.Name, stand.Parent = id .. "Display", folder
		local function block(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material): Part
			local p = Instance.new("Part")
			p.Name, p.Size, p.Position = name, size, center + offset
			p.Anchored, p.Material, p.Color = true, material, color
			p.Parent = stand
			return p
		end
		block("Plinth", Vector3.new(8, 1.2, 7), Vector3.new(0, 0.6, 0), Color3.fromRGB(18, 24, 38), Enum.Material.Metal)
		block("LightBand", Vector3.new(8.06, 0.1, 7.06), Vector3.new(0, 1.14, 0), item.accent, Enum.Material.Neon)
		block("DisplayTop", Vector3.new(7.7, 0.2, 6.7), Vector3.new(0, 1.3, 0), Color3.fromRGB(41, 52, 66), Enum.Material.Metal)
		local display = models.create(id)
		display.Name = "Exhibit"
		display:ScaleTo(if index == 1 then 1.6 else 1.15)
		-- Face the plaza approach (+Z).
		display:PivotTo(CFrame.new(center + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, math.pi, 0))
		display.Parent = stand
		local header = block("Header", Vector3.new(8, 1.6, 0.25), Vector3.new(0, 6.9, -2.5), Color3.fromRGB(18, 24, 38), Enum.Material.Metal)
		local surface = Instance.new("SurfaceGui")
		surface.Face, surface.CanvasSize = Enum.NormalId.Back, Vector2.new(800, 160)
		surface.LightInfluence = 0
		surface.Parent = header
		local title = Instance.new("TextLabel")
		title.Size, title.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		title.Font, title.TextSize, title.TextColor3 = Enum.Font.GothamBlack, 34, item.accent
		title.Text = item.name .. "\n" .. item.badge
		title.Parent = surface
		local reverse = surface:Clone()
		reverse.Name, reverse.Face, reverse.Parent = "ReverseSign", Enum.NormalId.Front, header
		for _, x in { -3.5, 3.5 } do
			block("Support", Vector3.new(0.18, 5, 0.18), Vector3.new(x, 3.8, -2.5), item.accent, Enum.Material.Metal)
		end
		local trigger = block("ShowcaseButton", Vector3.new(2.6, 0.25, 1), Vector3.new(0, 1.5, 2.6), item.accent, Enum.Material.Neon)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name, prompt.ActionText, prompt.ObjectText = "ViewBoost", "Ver mejora", item.name
		prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 12, false
		prompt:SetAttribute("BoostId", id)
		prompt.Parent = trigger
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = item.accent, 0.8, 10
		light.Parent = trigger
		task.wait()
	end
	return folder
end

return table.freeze(BoostShowroom)
