--!strict
-- Shared primitives for solid, sit-able showroom chairs. No decals or image planes.
local ChairGeometry = {}

function ChairGeometry.part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: string?): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Color, p.Material = color, material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "Ellipsoid" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
	elseif shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

function ChairGeometry.bar(parent: Instance, name: string, a: Vector3, b: Vector3, width: number, color: Color3, material: Enum.Material?)
	return ChairGeometry.part(parent, name, Vector3.new(width, width, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, material)
end

function ChairGeometry.ring(parent: Instance, name: string, cf: CFrame, radius: number, width: number, color: Color3, material: Enum.Material?)
	for i = 1, 40 do
		local a, b = (i - 1) * math.pi / 20, i * math.pi / 20
		ChairGeometry.bar(parent, name, cf:PointToWorldSpace(Vector3.new(math.cos(a) * radius, math.sin(a) * radius, 0)), cf:PointToWorldSpace(Vector3.new(math.cos(b) * radius, math.sin(b) * radius, 0)), width, color, material)
	end
end

function ChairGeometry.base(name: string, frame: Color3, cushion: Color3): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("ShowroomOnly", true)
	m:SetAttribute("SalesEnabled", false)
	local p = ChairGeometry.part
	for _, x in { -1.45, 1.45 } do
		for _, z in { -1.05, 1.05 } do
			p(m, "Leg", Vector3.new(0.28, 2.05, 0.28), CFrame.new(x, 1.1, z), frame)
			p(m, "FootCap", Vector3.new(0.43, 0.18, 0.43), CFrame.new(x, 0.16, z), frame, Enum.Material.Metal)
		end
		p(m, "ArmPost", Vector3.new(0.24, 1.0, 0.24), CFrame.new(x * 1.12, 2.65, -0.8), frame)
		p(m, "Armrest", Vector3.new(0.42, 0.23, 2.65), CFrame.new(x * 1.12, 3.2, 0), frame)
	end
	p(m, "SeatFrame", Vector3.new(3.5, 0.23, 2.9), CFrame.new(0, 2.05, 0), frame, Enum.Material.Metal).CanCollide = true
	p(m, "Cushion", Vector3.new(3.2, 0.35, 2.65), CFrame.new(0, 2.29, 0), cushion, Enum.Material.Fabric)
	for _, x in { -1.25, 1.25 } do
		p(m, "CushionPiping", Vector3.new(0.045, 0.045, 2.45), CFrame.new(x, 2.48, 0), frame, Enum.Material.Metal)
	end
	for _, z in { -1.14, 1.14 } do
		p(m, "CushionPiping", Vector3.new(2.5, 0.045, 0.045), CFrame.new(0, 2.48, z), frame, Enum.Material.Metal)
	end
	local seat = Instance.new("Seat")
	seat.Name, seat.Size, seat.CFrame = "PreviewSeat", Vector3.new(2.7, 0.16, 2.15), CFrame.new(0, 2.51, -0.1)
	seat.Anchored, seat.Transparency, seat.CanCollide = true, 1, true
	seat.Parent = m
	m.PrimaryPart = seat
	m.WorldPivot = CFrame.identity
	return m
end

-- Solid tapered triangular prism, with flat front and full depth.
function ChairGeometry.spike(parent: Instance, name: string, width: number, height: number, depth: number, cf: CFrame, color: Color3)
	local wedge = Instance.new("WedgePart")
	wedge.Name, wedge.Size = name, Vector3.new(depth, height, width)
	wedge.CFrame = cf * CFrame.Angles(0, math.pi / 2, 0)
	wedge.Color, wedge.Material = color, Enum.Material.Metal
	wedge.Anchored, wedge.CanCollide, wedge.CanTouch = true, false, false
	wedge.Parent = parent
	return wedge
end

return table.freeze(ChairGeometry)
