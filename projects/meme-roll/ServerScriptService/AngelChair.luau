--!strict
local geometry = require(script.Parent.ChairGeometry)
local face = require(script.Parent.TungFace)
local AngelChair = {}
local ivory, gold = Color3.fromRGB(247, 238, 210), Color3.fromRGB(239, 184, 66)
local pearl = Color3.fromRGB(255, 253, 243)

function AngelChair.build(): Model
	local m = geometry.base("AngelTungThrone", gold, ivory)
	m:SetAttribute("DisplayName", "TRONO ANGELICAL TUNG TUNG")
	local p = geometry.part
	p(m, "IvoryBack", Vector3.new(3.2, 3.4, 0.6), CFrame.new(0, 4.1, 1.23), ivory)
	for _, x in { -1.6, 1.6 } do
		p(m, "GoldPillar", Vector3.new(0.25, 3.5, 0.75), CFrame.new(x, 4.2, 1.23), gold, Enum.Material.Metal)
		p(m, "Finial", Vector3.new(0.45, 0.6, 0.45), CFrame.new(x, 6.05, 1.23), gold, Enum.Material.Metal, "Ellipsoid")
	end
	face.build().Parent = m
	-- Layered feathers sweep out and upwards, with real depth and raised quills.
	for _, side in { -1, 1 } do
		geometry.bar(m, "WingBone", Vector3.new(side * 1.2, 4, 1.5), Vector3.new(side * 2.4, 5.7, 1.3), 0.3, gold)
		for i = 1, 10 do
			local x, y = side * (1.65 + i * 0.17), 3.5 + i * 0.2
			local cf = CFrame.new(x, y, 1.45 + i * 0.035) * CFrame.Angles(0.08 * side, 0, -side * (0.45 + i * 0.045))
			p(m, "FlightFeather", Vector3.new(0.44, 2.25, 0.35), cf, pearl, nil, "Ellipsoid")
			p(m, "GoldQuill", Vector3.new(0.045, 1.6, 0.045), cf * CFrame.new(0, 0, -0.19), gold, Enum.Material.Metal)
			p(m, "InnerFeather", Vector3.new(0.38, 1.05, 0.41), CFrame.new(side * (1.5 + i * 0.13), 3.5 + i * 0.16, 1.15) * CFrame.Angles(0, 0, -side * 0.7), ivory, nil, "Ellipsoid")
		end
		for i = 1, 6 do
			local cf = CFrame.new(side * (1.85 + i * 0.24), 4.35 + i * 0.23, 1.07) * CFrame.Angles(0, 0, side * (0.15 + i * 0.05))
			p(m, "LayeredWingFeather", Vector3.new(0.49, 1.45, 0.42), cf, pearl, nil, "Ellipsoid")
			p(m, "FeatherGoldTip", Vector3.new(0.16, 0.36, 0.12), cf * CFrame.new(0, -0.51, -0.17), gold, Enum.Material.Metal, "Ellipsoid")
		end
		p(m, "CloudArm", Vector3.new(0.9, 0.48, 1.7), CFrame.new(side * 1.65, 3.2, -0.1), pearl, nil, "Ellipsoid")
	end
	geometry.ring(m, "HaloGold", CFrame.new(0, 6.7, 1.0) * CFrame.Angles(math.pi / 2, 0, 0), 1.1, 0.12, gold, Enum.Material.Neon)
	for i = 1, 7 do
		p(m, "CloudBase", Vector3.new(1.05, 0.46, 1.15), CFrame.new(-1.8 + i * 0.45, 0.25, -0.1 + math.sin(i) * 0.5), pearl, nil, "Ellipsoid")
	end
	return m
end

return table.freeze(AngelChair)
