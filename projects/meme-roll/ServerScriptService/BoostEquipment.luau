--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local models = require(ReplicatedStorage:WaitForChild("BoostModels"))
local BoostEquipment = {}

local function attach(model: Model, limb: BasePart, cf: CFrame)
	model:PivotTo(cf)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = limb, p
			weld.Parent = p
			p.Anchored = false
		end
	end
end

function BoostEquipment.equip(character: Model, boots: boolean, charm: boolean)
	if boots and not character:FindFirstChild("TurboBoots") then
		local pair = models.create("TurboBoots")
		for _, side in { "Left", "Right" } do
			local limb = character:FindFirstChild(side .. "Foot") or character:FindFirstChild(side .. " Leg")
			local boot = pair:FindFirstChild(side .. "Boot") :: Model
			if limb and limb:IsA("BasePart") then
				boot:ScaleTo(math.clamp(limb.Size.X / 1.05, 0.6, 1.8))
				attach(boot, limb, limb.CFrame * CFrame.new(0, -limb.Size.Y / 2 - 0.12, 0.05))
				local core = boot:FindFirstChild("TurbineCore") :: BasePart
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position, b.Position = Vector3.new(0, -0.18, 0), Vector3.new(0, 0.18, 0)
				a.Parent, b.Parent = core, core
				local trail = Instance.new("Trail")
				trail.Attachment0, trail.Attachment1, trail.Lifetime = a, b, 0.18
				trail.Color, trail.Transparency = ColorSequence.new(core.Color), NumberSequence.new(0.4, 1)
				trail.LightEmission, trail.Parent = 0.8, core
			else
				boot:Destroy()
			end
		end
		pair.Parent = character
	end
	if charm and not character:FindFirstChild("FortuneCharm") then
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			local pendant = models.create("FortuneCharm")
			pendant:ScaleTo(0.25)
			attach(pendant, torso, torso.CFrame * CFrame.new(0, -0.65, -torso.Size.Z / 2 - 0.14))
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = Color3.fromRGB(122, 255, 182)
			sparkles.Parent = pendant:FindFirstChild("Heartstone")
			pendant.Parent = character
		end
	end
end

return table.freeze(BoostEquipment)
