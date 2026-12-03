--!strict
local geometry = require(script.Parent.ChairGeometry)
local TungFace = {}
local timber = Color3.fromRGB(183, 112, 47)
local dark = Color3.fromRGB(62, 29, 18)
local cream = Color3.fromRGB(255, 244, 215)

function TungFace.build(): Model
	local m = Instance.new("Model")
	m.Name = "TungFace"
	local p = geometry.part
	-- Rounded log, rather than a flat oval: full cylindrical depth and an end-grain cap.
	p(m, "LogHead", Vector3.new(2.55, 1.56, 1.56), CFrame.new(0, 4.67, 0.53) * CFrame.Angles(0, 0, math.pi / 2), timber, Enum.Material.Wood, "Cylinder")
	p(m, "EndGrain", Vector3.new(0.045, 1.47, 1.47), CFrame.new(0, 5.965, 0.53) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(222, 166, 88), Enum.Material.Wood, "Cylinder")
	for _, radius in { 0.25, 0.45, 0.64 } do
		geometry.ring(m, "GrowthRing", CFrame.new(0, 5.991, 0.53) * CFrame.Angles(math.pi / 2, 0, 0), radius, 0.016, Color3.fromRGB(152, 91, 40))
	end
	for _, side in { -1, 1 } do
		local x = side * 0.36
		p(m, "EyeSocket", Vector3.new(0.77, 0.88, 0.33), CFrame.new(x, 5.19, -0.14), dark, nil, "Ellipsoid")
		p(m, "EyeWhite", Vector3.new(0.65, 0.75, 0.35), CFrame.new(x, 5.20, -0.29), cream, nil, "Ellipsoid")
		p(m, "BrownIris", Vector3.new(0.40, 0.48, 0.15), CFrame.new(x + side * 0.035, 5.18, -0.47), Color3.fromRGB(101, 51, 28), nil, "Ellipsoid")
		p(m, "Pupil", Vector3.new(0.23, 0.31, 0.10), CFrame.new(x + side * 0.035, 5.18, -0.56), Color3.fromRGB(16, 12, 11), nil, "Ellipsoid")
		p(m, "EyeHighlight", Vector3.new(0.11, 0.13, 0.05), CFrame.new(x - 0.05, 5.30, -0.62), cream, nil, "Ellipsoid")
		local brow = {
			Vector3.new(x - 0.31, 5.62, -0.24), Vector3.new(x - 0.15, 5.75, -0.25),
			Vector3.new(x + 0.12, 5.76, -0.25), Vector3.new(x + 0.30, 5.64, -0.24),
		}
		for i = 1, #brow - 1 do geometry.bar(m, "RaisedBrow", brow[i], brow[i + 1], 0.075, dark) end
		p(m, "Cheek", Vector3.new(0.43, 0.39, 0.27), CFrame.new(side * 0.49, 4.63, -0.15), timber, nil, "Ellipsoid")
	end
	p(m, "NoseBridge", Vector3.new(0.24, 0.52, 0.36), CFrame.new(0, 4.94, -0.32), timber, nil, "Ellipsoid")
	p(m, "NoseTip", Vector3.new(0.43, 0.28, 0.40), CFrame.new(0, 4.73, -0.49), timber, nil, "Ellipsoid")
	for _, x in { -0.13, 0.13 } do
		p(m, "Nostril", Vector3.new(0.08, 0.06, 0.045), CFrame.new(x, 4.65, -0.67), dark, nil, "Ellipsoid")
	end
	p(m, "SmileCavity", Vector3.new(1.05, 0.43, 0.25), CFrame.new(0.04, 4.28, -0.20) * CFrame.Angles(0, 0, 0.07), dark, nil, "Ellipsoid")
	for i = 1, 8 do
		local x = -0.40 + (i - 1) * 0.12
		p(m, "UpperTooth", Vector3.new(0.105, 0.135, 0.08), CFrame.new(x + 0.04, 4.34 + 0.37 * x * x, -0.345), cream)
	end
	local lip = { Vector3.new(-0.46, 4.20, -0.27), Vector3.new(-0.20, 4.06, -0.28), Vector3.new(0.16, 4.06, -0.28), Vector3.new(0.46, 4.23, -0.27) }
	for i = 1, #lip - 1 do geometry.bar(m, "LowerLip", lip[i], lip[i + 1], 0.065, timber) end
	-- Shallow longitudinal grain lines on the sides preserve the log silhouette.
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			local x = side * (0.64 + i * 0.035)
			p(m, "WoodGrain", Vector3.new(0.018, 1.8 + i * 0.12, 0.018), CFrame.new(x, 4.64, 0.23 + i * 0.1), Color3.fromRGB(133, 74, 30))
		end
	end
	m.WorldPivot = CFrame.identity
	return m
end

return table.freeze(TungFace)
