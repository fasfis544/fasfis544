--!strict
-- Client-only effects owned by one mythic frame.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

type Flames = { bottom: Color3, top: Color3, rate: number, texture: string }

return function(root: Frame, flames: Flames, radius: number): () -> ()
	local gui = root.Parent
	local head = if gui then gui.Parent else nil
	local anchors: { Attachment } = {}
	local emitters: { ParticleEmitter } = {}
	local lines: { Frame } = {}
	for i = 1, 2 do
		local line = Instance.new("Frame")
		line.Name = "FireLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Size = UDim2.fromOffset(10, 2)
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BorderSizePixel = 0
		line.ZIndex = 10
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(flames.bottom, Color3.fromRGB(255, 245, 178))
		gradient.Transparency = NumberSequence.new(1, 0)
		gradient.Parent = line
		line.Parent = root
		table.insert(lines, line)

		if gui and gui:IsA("BillboardGui") and head and head:IsA("BasePart") then
			local anchor = Instance.new("Attachment")
			anchor.Name = "WikiFireAnchor"
			anchor.Parent = head
			local emitter = Instance.new("ParticleEmitter")
			emitter.Name = "WikiFlame"
			emitter.Enabled = false
			emitter.Texture = flames.texture
			emitter.Color = ColorSequence.new(flames.bottom, flames.top)
			emitter.Transparency = NumberSequence.new(0.18, 1)
			emitter.Size = NumberSequence.new(0.23, 0.04)
			emitter.Rate = flames.rate
			emitter.Lifetime = NumberRange.new(0.35, 0.6)
			emitter.Speed = NumberRange.new(0.6, 1.1)
			emitter.SpreadAngle = Vector2.new(12, 12)
			emitter.LightEmission = 0.8
			emitter.LockedToPart = true
			emitter.Parent = anchor
			table.insert(anchors, anchor)
			table.insert(emitters, emitter)
		end
	end

	local clock = 0
	local center = root.Position
	local conn = RunService.PreRender:Connect(function(dt)
		clock += dt
		local box = root.AbsoluteSize
		local w, h = box.X, box.Y
		if math.min(w,h) < 2 then return end
		local camera = Workspace.CurrentCamera
		if camera and gui and gui:IsA("BillboardGui") and head and head:IsA("BasePart") then
			local origin = head.Position + gui.StudsOffsetWorldSpace
			local screen, onScreen = camera:WorldToViewportPoint(origin)
			local near = onScreen and gui.Enabled and (origin-camera.CFrame.Position).Magnitude <= gui.MaxDistance
			for i, anchor in ipairs(anchors) do
				if near then
					-- Convert the card's pixel offsets at its actual depth to world coordinates.
					local ray = camera:ViewportPointToRay(screen.X + (i-1.5)*w*0.73, screen.Y+h/2)
					local d = (origin-ray.Origin):Dot(camera.CFrame.LookVector) / ray.Direction:Dot(camera.CFrame.LookVector)
					anchor.WorldCFrame = CFrame.new(ray.Origin + ray.Direction*d)
				end
				emitters[i].Enabled = near
			end
			if not near then return end
		end
		root.Position = center + UDim2.fromOffset(math.sin(clock*14)*1.1, math.sin(clock*19)*0.65)
		-- A rounded rectangle parameterized by arc length; both streaks follow its tangent.
		local r = math.min(radius, h/2, w/2)
		local a, b, arc = w-2*r, h-2*r, math.pi*r/2
		local perimeter = 2*(a+b)+4*arc
		for i,line in ipairs(lines) do
			local d = (clock*55 + (i-1)*perimeter/2) % perimeter
			for side = 0,3 do
				local angle = side*math.pi/2
				local direction = Vector2.new(math.cos(angle), math.sin(angle))
				local normal = Vector2.new(-direction.Y, direction.X)
				local start = if side==0 then Vector2.new(r,0) elseif side==1 then Vector2.new(w,r)
					elseif side==2 then Vector2.new(w-r,h) else Vector2.new(0,h-r)
				local length = if side%2==0 then a else b
				if d < length + arc then
					local point = start + direction*math.min(d,length)
					if d > length then
						local theta = (d-length)/r
						point += direction*(r*math.sin(theta)) + normal*(r*(1-math.cos(theta)))
						angle += theta
					end
					line.Position = UDim2.fromOffset(point.X,point.Y)
					line.Rotation = math.deg(angle)
					break
				end
				d -= length + arc
			end
		end
	end)
	return function()
		conn:Disconnect()
		root.Position = center
		for i, anchor in ipairs(anchors) do
			emitters[i].Enabled = false
			emitters[i]:Clear()
			anchor:Destroy()
		end
		for _, line in ipairs(lines) do line:Destroy() end
	end
end
