--!strict
local geometry = require(script.Parent.ChairGeometry)
local SdlgChair = {}
local black, red = Color3.fromRGB(20, 21, 29), Color3.fromRGB(179, 24, 42)
local gold = Color3.fromRGB(234, 190, 72)

function SdlgChair.build(): Model
	local m = geometry.base("SdlgPacmanThrone", black, red)
	m:SetAttribute("DisplayName", "TRONO SDLG / PACMAN")
	local p = geometry.part
	p(m, "BackArmor", Vector3.new(3.4, 3.25, 0.65), CFrame.new(0, 4.05, 1.25), black, Enum.Material.Metal)
	-- Opposing solid red/black SDLG peaks, plus smaller colored shoulder spikes.
	geometry.spike(m, "BlackPeak", 2.1, 4.7, 0.85, CFrame.new(-1.05, 5.15, 1.7), black)
	geometry.spike(m, "RedPeak", 2.1, 4.7, 0.85, CFrame.new(1.05, 5.15, 1.7) * CFrame.Angles(0, math.pi, 0), red)
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			local color = if (i + side) % 2 == 0 then red else gold
			geometry.spike(m, "ColoredSpike", 0.64, 1.25, 0.6, CFrame.new(side * (1.8 + i * 0.16), 3.0 + i * 0.65, 1.45) * CFrame.Angles(0, 0, -side * 0.42), color)
		end
		p(m, "ArmGoldTrim", Vector3.new(0.44, 0.08, 2.67), CFrame.new(side * 1.62, 3.34, 0), gold, Enum.Material.Metal)
	end
	-- Thick Pacman solid made of curved horizontal slices; mouth is an actual opening.
	local radius, centerY = 1.28, 4.5
	for i = 1, 52 do
		local y = -radius + (i - 0.5) * radius * 2 / 52
		local edge = math.sqrt(radius * radius - y * y)
		local right = math.min(edge, math.abs(y) / math.tan(math.rad(28)))
		p(m, "PacmanGoldBody", Vector3.new(edge + right, radius * 2 / 52 + 0.005, 0.66), CFrame.new((right - edge) / 2, centerY + y, 0.45), gold, Enum.Material.Metal)
	end
	for _, eye in { Vector3.new(-0.54, 4.89, 0.055), Vector3.new(0.13, 5.22, 0.055) } do
		p(m, "Eye", Vector3.new(0.31, 0.35, 0.15), CFrame.new(eye), black, nil, "Ellipsoid")
	end
	p(m, "CyanTear", Vector3.new(0.12, 0.31, 0.1), CFrame.new(-0.6, 4.64, -0.02) * CFrame.Angles(0, 0, -0.65), Color3.fromRGB(27, 231, 245), Enum.Material.Neon, "Ellipsoid")
	p(m, "GoldFrontRail", Vector3.new(3.5, 0.13, 0.17), CFrame.new(0, 2.08, -1.5), gold, Enum.Material.Metal)
	for _, x in { -1.18, 0, 1.18 } do
		p(m, "SeatStud", Vector3.new(0.18, 0.18, 0.18), CFrame.new(x, 2.06, -1.6), red, Enum.Material.Metal, "Ellipsoid")
	end
	return m
end

return table.freeze(SdlgChair)
