--!strict
-- Authored geometry shared by the showroom, previews and equipped cosmetics.
local BoostModels = {}
local dark = Color3.fromRGB(23, 31, 45)
local steel = Color3.fromRGB(95, 116, 135)
local cyan = Color3.fromRGB(47, 225, 255)
local gold = Color3.fromRGB(239, 180, 57)
local green = Color3.fromRGB(30, 191, 113)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Color, p.Material = color, material or Enum.Material.Metal
	p.Shape = if shape == Enum.PartType.Ball then Enum.PartType.Block else shape or Enum.PartType.Block
	if shape == Enum.PartType.Ball then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ring(parent: Instance, name: string, center: CFrame, radius: number, thickness: number, color: Color3, neon: boolean?)
	for i = 1, 32 do
		local a = i * math.pi / 16
		part(parent, name, Vector3.new(radius * 0.2, thickness, thickness),
			center * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0), color,
			if neon then Enum.Material.Neon else Enum.Material.Metal)
	end
end

local function boot(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	part(m, "TreadSole", Vector3.new(1.18, 0.22, 2.15), CFrame.new(0, 0.11, -0.28), dark, Enum.Material.SmoothPlastic)
	part(m, "EnergyMidsole", Vector3.new(1.2, 0.09, 2.12), CFrame.new(0, 0.26, -0.28), cyan, Enum.Material.Neon)
	part(m, "ArmoredToe", Vector3.new(1.12, 0.52, 1.8), CFrame.new(0, 0.55, -0.38), steel)
	part(m, "ToeBumper", Vector3.new(1.15, 0.26, 0.12), CFrame.new(0, 0.44, -1.32), dark)
	part(m, "AnkleShell", Vector3.new(1.05, 1.02, 0.95), CFrame.new(0, 1.05, 0.15), dark)
	part(m, "Cuff", Vector3.new(1.17, 0.18, 1.06), CFrame.new(0, 1.57, 0.15), steel)
	part(m, "CuffLining", Vector3.new(0.84, 0.03, 0.76), CFrame.new(0, 1.67, 0.15), dark, Enum.Material.Fabric)
	part(m, "Tongue", Vector3.new(0.61, 0.83, 0.15), CFrame.new(0, 1.06, -0.39) * CFrame.Angles(-0.18, 0, 0), steel)
	for i = 1, 4 do
		part(m, "Lace", Vector3.new(0.7, 0.055, 0.07), CFrame.new(0, 0.79 + i * 0.14, -0.5) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.14 else -0.14), cyan)
		part(m, "Grip", Vector3.new(1.21, 0.09, 0.14), CFrame.new(0, 0.045, -1.1 + i * 0.4), dark, Enum.Material.SmoothPlastic)
	end
	for _, side in { -1, 1 } do
		part(m, "SideArmor", Vector3.new(0.12, 0.4, 1.2), CFrame.new(side * 0.59, 0.63, -0.38), dark)
		for i = 1, 3 do
			part(m, "SpeedSlash", Vector3.new(0.035, 0.27, 0.11), CFrame.new(side * 0.66, 0.66, -0.92 + i * 0.27) * CFrame.Angles(-0.45, 0, 0), cyan, Enum.Material.Neon)
		end
	end
	local turbine = CFrame.new(0, 0.86, 0.95)
	part(m, "TurbineHousing", Vector3.new(0.65, 0.76, 0.76), turbine * CFrame.Angles(0, math.pi / 2, 0), steel, nil, Enum.PartType.Cylinder)
	part(m, "TurbineCore", Vector3.new(0.035, 0.59, 0.59), turbine * CFrame.new(0, 0, 0.34) * CFrame.Angles(0, math.pi / 2, 0), cyan, Enum.Material.Neon, Enum.PartType.Cylinder)
	part(m, "TurbineHub", Vector3.new(0.18, 0.2, 0.2), turbine * CFrame.new(0, 0, 0.39) * CFrame.Angles(0, math.pi / 2, 0), dark, nil, Enum.PartType.Cylinder)
	for i = 1, 6 do
		part(m, "Impeller", Vector3.new(0.1, 0.27, 0.055), turbine * CFrame.new(0, 0, 0.39) * CFrame.Angles(0, 0, i * math.pi / 3) * CFrame.new(0, 0.19, 0), dark)
	end
	m.WorldPivot = CFrame.identity
	return m
end

function BoostModels.create(id: string): Model
	local m = Instance.new("Model")
	m.Name = id
	if id == "TurboBoots" then
		for i, name in { "LeftBoot", "RightBoot" } do
			local b = boot(name)
			b:PivotTo(CFrame.new(if i == 1 then -0.85 else 0.85, 0, 0) * CFrame.Angles(0, if i == 1 then -0.13 else 0.13, 0))
			b.Parent = m
		end
	elseif id == "FortuneCharm" then
		local center = CFrame.new(0, 1.9, 0)
		ring(m, "OuterGold", center, 1.48, 0.15, gold)
		ring(m, "InnerGold", center, 1.25, 0.055, gold)
		ring(m, "EmeraldInlay", center, 1.37, 0.055, green, true)
		for i = 0, 3 do
			local leaf = center * CFrame.Angles(0, 0, i * math.pi / 2 + math.pi / 4)
			for _, side in { -1, 1 } do
				part(m, "CloverGoldEdge", Vector3.new(0.66, 0.91, 0.24), leaf * CFrame.new(side * 0.2, 0.55, 0), gold, nil, Enum.PartType.Ball)
				part(m, "EmeraldLeaf", Vector3.new(0.55, 0.79, 0.27), leaf * CFrame.new(side * 0.2, 0.55, -0.06), green, nil, Enum.PartType.Ball)
			end
			part(m, "LeafVein", Vector3.new(0.04, 0.62, 0.035), leaf * CFrame.new(0, 0.48, -0.21), Color3.fromRGB(145, 255, 172), Enum.Material.Neon)
		end
		part(m, "Stem", Vector3.new(0.12, 0.95, 0.13), center * CFrame.new(0.15, -0.69, -0.06) * CFrame.Angles(0, 0, 0.25), gold)
		part(m, "Heartstone", Vector3.new(0.34, 0.34, 0.24), center * CFrame.new(0, 0, -0.25) * CFrame.Angles(0, 0, math.pi / 4), Color3.fromRGB(162, 255, 197), Enum.Material.Neon)
		for i = 1, 8 do
			local cf = center * CFrame.Angles(0, 0, i * math.pi / 4) * CFrame.new(0, 1.48, -0.12)
			part(m, "GemSetting", Vector3.new(0.26, 0.26, 0.17), cf * CFrame.Angles(0, 0, math.pi / 4), gold)
			part(m, "CutEmerald", Vector3.new(0.17, 0.17, 0.2), cf * CFrame.new(0, 0, -0.06) * CFrame.Angles(0, 0, math.pi / 4), green, Enum.Material.Neon)
		end
		ring(m, "PendantLoop", CFrame.new(0, 3.6, 0), 0.2, 0.07, gold)
	else
		error("Unknown boost model: " .. id)
	end
	m.WorldPivot = CFrame.identity
	return m
end

return table.freeze(BoostModels)
