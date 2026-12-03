--!strict
-- Un reflejo dorado recorre únicamente el contorno existente de la carta.
local TweenService = game:GetService("TweenService")
return function(rim: UIStroke): () -> ()
	local original = rim.Color
	local glow = Instance.new("UIGradient")
	glow.Name = "GoldEdge"
	glow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(225, 158, 35)),
		ColorSequenceKeypoint.new(.38, Color3.fromRGB(255, 200, 64)),
		ColorSequenceKeypoint.new(.5, Color3.fromRGB(255, 241, 166)),
		ColorSequenceKeypoint.new(.62, Color3.fromRGB(255, 200, 64)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 158, 35)),
	})
	rim.Color = Color3.new(1, 1, 1)
	glow.Parent = rim
	local tween = TweenService:Create(glow, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360})
	tween:Play()
	return function()
		tween:Cancel()
		tween:Destroy()
		glow:Destroy()
		rim.Color = original
	end
end
