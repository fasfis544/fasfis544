--!strict
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local catalog = require(ReplicatedStorage:WaitForChild("ChairCatalog"))
local geometry = require(script.Parent.ChairGeometry)
local effects = require(script.Parent.ChairEffects)
local builders = { require(script.Parent.AngelChair), require(script.Parent.SdlgChair), require(script.Parent.TrollChair) }
local ChairShowroom = {}

function ChairShowroom.build()
	local arena = Workspace:WaitForChild("AnimeDraftGrassArena")
	assert(not arena:FindFirstChild("PremiumChairShowroom"), "Inspect existing showroom before replacing")
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "PremiumChairShowroom", arena
	local accents = { Color3.fromRGB(255, 218, 119), Color3.fromRGB(244, 62, 88), Color3.fromRGB(230, 238, 255) }
	for index, builder in builders do
		local stand = Instance.new("Model")
		stand.Name = "ChairDisplay" .. index
		local x = 138 + (index - 2) * 8.5
		local center = Vector3.new(x, 20.55, -17)
		local base = geometry.part(stand, "Podium", Vector3.new(8.05, 0.5, 7.3), CFrame.new(center + Vector3.new(0, 0.25, 0)), Color3.fromRGB(23, 29, 42), Enum.Material.Metal)
		base.CanCollide = true
		geometry.part(stand, "PodiumTrim", Vector3.new(8.09, 0.07, 7.34), CFrame.new(center + Vector3.new(0, 0.48, 0)), accents[index], Enum.Material.Neon)
		local chair = builder.build()
		local price = catalog.items[catalog.order[index]].price
		chair:SetAttribute("SalesEnabled", true)
		chair:SetAttribute("Currency", "Coins")
		chair:SetAttribute("Price", price)
		effects.apply(chair)
		-- All chairs face the plaza's +Z entrance.
		local desired = CFrame.new(center + Vector3.new(0, 0.54, 0)) * CFrame.Angles(0, math.pi, 0)
		-- base() has a Seat primary part; transform local geometry, not its seat-centered pivot.
		for _, obj in chair:GetDescendants() do if obj:IsA("BasePart") then obj.CFrame = desired * obj.CFrame end end
		chair.Parent = stand
		local plaque = geometry.part(stand, "Plaque", Vector3.new(7.8, 0.9, 0.18), CFrame.new(center + Vector3.new(0, 0.8, 3.6)), Color3.fromRGB(18, 23, 35), Enum.Material.Metal)
		local gui = Instance.new("SurfaceGui")
		gui.Name, gui.Face, gui.CanvasSize, gui.LightInfluence = "ChairLabel", Enum.NormalId.Back, Vector2.new(780, 90), 0
		gui.Parent = plaque
		local title = Instance.new("TextLabel")
		title.Size, title.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		title.Font, title.TextSize, title.TextColor3 = Enum.Font.GothamBlack, 22, accents[index]
		title.Text = tostring(chair:GetAttribute("DisplayName")) .. "\n" .. tostring(price) .. " MONEDAS · TIENDA > SILLAS"
		title.Parent = gui
		local reverse = gui:Clone()
		reverse.Name, reverse.Face, reverse.Parent = "ReverseLabel", Enum.NormalId.Front, plaque
		stand.Parent = folder
		task.wait()
	end
	return folder
end

return table.freeze(ChairShowroom)
