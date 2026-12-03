--!strict
-- Engine-driven particles: no loops, remotes or continuous instance creation.
local ChairEffects = {}
type Theme = { primary: Color3, secondary: Color3, aura: Color3 }
local themes: { [string]: Theme } = {
	AngelTungThrone = { primary = Color3.fromRGB(255, 212, 105), secondary = Color3.fromRGB(255, 251, 226), aura = Color3.fromRGB(255, 222, 148) },
	SdlgPacmanThrone = { primary = Color3.fromRGB(255, 51, 73), secondary = Color3.fromRGB(250, 200, 66), aura = Color3.fromRGB(30, 19, 31) },
	TrollfaceThrone = { primary = Color3.fromRGB(178, 107, 255), secondary = Color3.fromRGB(245, 247, 255), aura = Color3.fromRGB(130, 71, 215) },
}

local function emitter(parent: Instance, name: string, color: Color3, rate: number, smoke: boolean): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = if smoke then "rbxasset://textures/particles/smoke_main.dds" else "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Rate, e.Lifetime, e.Speed = rate, NumberRange.new(1.3, 2.1), NumberRange.new(0.35, 0.9)
	e.SpreadAngle, e.EmissionDirection = Vector2.new(28, 28), Enum.NormalId.Top
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-32, 32)
	e.Acceleration, e.Drag = Vector3.new(0, 0.3, 0), 0.4
	e.LightEmission = if smoke then 0.12 else 0.75
	e.LightInfluence = if smoke then 0.6 else 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if smoke then 0.65 else 0.06), NumberSequenceKeypoint.new(0.35, if smoke then 1.15 else 0.22), NumberSequenceKeypoint.new(1, if smoke then 1.55 else 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, if smoke then 0.88 else 0.15), NumberSequenceKeypoint.new(0.75, if smoke then 0.94 else 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = parent
	return e
end

function ChairEffects.apply(chair: Model)
	if chair:GetAttribute("ChairEffectsVersion") == 1 then return end
	local theme = themes[chair.Name]
	assert(theme, "Unknown chair theme")
	local seat = chair:FindFirstChild("PreviewSeat")
	assert(seat and seat:IsA("Seat"), "Chair seat missing")
	for index, side in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Name, a.Position, a.Parent = "ChairGlints" .. index, Vector3.new(side * 1.65, 0.8, 1), seat
		emitter(a, "ThemeGlints", theme.primary, 4, false)
		local b = Instance.new("Attachment")
		b.Name, b.Position, b.Parent = "ChairAccent" .. index, Vector3.new(side * 1.65, -1.9, 0.1), seat
		emitter(b, "AccentGlints", theme.secondary, 2, false)
		if chair.Name ~= "AngelTungThrone" then emitter(b, "SoftAura", theme.aura, 1.5, true) end
	end
	local lamp = Instance.new("Attachment")
	lamp.Name, lamp.Position, lamp.Parent = "ChairGlow", Vector3.new(0, 0.5, 0.5), seat
	local light = Instance.new("PointLight")
	light.Name, light.Color, light.Brightness, light.Range, light.Shadows = "ThemeLight", theme.primary, 0.65, 7, false
	light.Parent = lamp
	if chair.Name == "AngelTungThrone" then
		local a = Instance.new("Attachment")
		a.Name, a.Position, a.Parent = "HaloDust", Vector3.new(0, 3.75, 1), seat
		local dust = emitter(a, "GoldenHaloDust", theme.primary, 3, false)
		dust.Speed, dust.Acceleration = NumberRange.new(0.1, 0.3), Vector3.new(0, -0.18, 0)
	elseif chair.Name == "SdlgPacmanThrone" then
		local tear = chair:FindFirstChild("CyanTear")
		if tear then
			local a = Instance.new("Attachment") a.Name, a.Parent = "TearGlint", tear
			local e = emitter(a, "CyanSpark", Color3.fromRGB(75, 245, 255), 1.5, false)
			e.Size = NumberSequence.new(0.10, 0)
		end
	end
	chair:SetAttribute("ChairEffectsVersion", 1)
end

return table.freeze(ChairEffects)
