--!strict
local ServerStorage = game:GetService("ServerStorage")
local geometry = require(script.Parent.ChairGeometry)
local TrollChair = {}
local white, black = Color3.fromRGB(246, 246, 237), Color3.fromRGB(17, 18, 23)

function TrollChair.build(): Model
	local m = geometry.base("TrollfaceThrone", black, white)
	m:SetAttribute("DisplayName", "TRONO TROLLFACE")
	local p = geometry.part
	p(m, "BackSupport", Vector3.new(3.2, 2.7, 0.65), CFrame.new(0, 3.8, 1.2), black)
	local template = ServerStorage:WaitForChild("MemeWalkers"):WaitForChild("meme_trollface_3d")
	assert(template:IsA("Model"), "Missing sculpted Trollface")
	local face = template:Clone()
	face.Name = "SculptedTrollface"
	face:ScaleTo(0.64)
	face:PivotTo(CFrame.new(0, 2.7, 1.05))
	face.Parent = m
	-- Solid rear shell and sculpted armrests make it a throne, not an image cutout.
	p(m, "RoundedBackShell", Vector3.new(3.7, 3.5, 1.25), CFrame.new(0, 4.4, 1.45), black, nil, "Ellipsoid")
	for _, side in { -1, 1 } do
		p(m, "GrinArmrest", Vector3.new(0.85, 0.48, 2.5), CFrame.new(side * 1.67, 3.32, -0.1), white, nil, "Ellipsoid")
		for i = 1, 5 do
			p(m, "ArmStitch", Vector3.new(0.5, 0.035, 0.06), CFrame.new(side * 1.67, 3.56, -1.05 + i * 0.34), black)
		end
	end
	for i = 1, 8 do
		p(m, "ToothApron", Vector3.new(0.31, 0.33, 0.19), CFrame.new(-1.58 + i * 0.35, 1.9, -1.52), white)
	end
	return m
end

return table.freeze(TrollChair)
