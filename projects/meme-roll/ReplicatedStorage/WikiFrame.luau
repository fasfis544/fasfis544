--!strict
-- Marco de carta con rareza progresiva para cualquier GuiObject.
-- Borde con gradiente, resplandor por capas, barrido de luz, chispas,
-- estrellas y llamas. Todo procedural, sin imagenes externas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local TierModule = require(ReplicatedStorage:WaitForChild("WikiFrameTiers"))
local startFire = require(ReplicatedStorage:WaitForChild("WikiFrameFire"))

type Tier = TierModule.Tier

type Options = {
	textSize: number?,
	font: Enum.Font?,
}

export type Handle = {
	root: Frame,
	text: TextLabel,
	setTier: (tier: Tier) -> (),
	destroy: () -> (),
}

local WikiFrame = {}

-- Radio (studs) en el que siguen vivos los efectos de un cartel.
local LIVE_RADIUS = 62
-- A partir de esta cantidad de carteles cerca se emiten la mitad de particulas.
local CROWD_LIMIT = 8

local liveBadges = 0

local function new(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className) :: any
	for key, value in pairs(props) do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function gradientColors(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	if #colors == 2 then
		return ColorSequence.new(colors[1], colors[2])
	end
	local points = {}
	for index, color in ipairs(colors) do
		local alpha = (index - 1) / (#colors - 1)
		table.insert(points, ColorSequenceKeypoint.new(alpha, color))
	end
	return ColorSequence.new(points)
end

local function addCorner(inst: GuiObject, radius: number)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
end

-- Punto sobre el borde del cartel (para chispas y brasas).
local function edgePoint(size: Vector2): Vector2
	local side = math.random(1, 4)
	if side == 1 then
		return Vector2.new(math.random() * size.X, 1)
	elseif side == 2 then
		return Vector2.new(math.random() * size.X, size.Y - 1)
	elseif side == 3 then
		return Vector2.new(1, math.random() * size.Y)
	end
	return Vector2.new(size.X - 1, math.random() * size.Y)
end

-- Dibuja una capa de efectos de un tier y devuelve la funcion para apagarla.
local function buildLayers(root: Frame, tier: Tier, bounds: Vector2): () -> ()
	local alive = true
	local running: { [Tween]: boolean } = {}
	local stopFire = if tier.flames then startFire(root, tier.flames, tier.corner) else nil

	local function play(inst: Instance, info: TweenInfo, props: { [string]: any }): Tween
		local tween = TweenService:Create(inst, info, props)
		running[tween] = true
		tween.Completed:Once(function() running[tween] = nil end)
		tween:Play()
		return tween
	end

	local function size(): Vector2
		local absolute = root.AbsoluteSize
		if absolute.X > 8 and absolute.Y > 8 then
			return absolute
		end
		return bounds
	end

	-- Escala de particulas segun el alto del cartel (el cartel chico usa menos px).
	local function unit(): number
		return math.clamp(size().Y / 96, 0.5, 1.5)
	end

	local function inRange(): boolean
		local camera = Workspace.CurrentCamera
		if not camera then
			return false
		end
		local gui = root.Parent
		if gui and gui:IsA("BillboardGui") then
			local target = gui.Adornee
			if not target and gui.Parent and gui.Parent:IsA("BasePart") then
				target = gui.Parent
			end
			if target and target:IsA("BasePart") then
				return (target.Position - camera.CFrame.Position).Magnitude <= LIVE_RADIUS
			end
		end
		return true
	end

	-- Resplandor: tres halos redondeados por detras del borde.
	local spread = tier.glowSpread
	local glow: Frame? = nil
	local outerHalo: Frame? = nil
	if spread > 0 then
		local layers = {
			{ grow = spread * 2, alpha = tier.glowTransparency - 0.06 },
			{ grow = spread * 5, alpha = tier.glowTransparency + 0.08 },
			{ grow = spread * 9, alpha = tier.glowTransparency + 0.16 },
		}
		for index, layer in ipairs(layers) do
			local halo = new("Frame", {
				Name = if index == 1 then "GlowInner" else "GlowHalo" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, layer.grow, 1, layer.grow),
				BackgroundColor3 = tier.glow,
				BackgroundTransparency = math.clamp(layer.alpha, 0, 1),
				BorderSizePixel = 0,
				ZIndex = 4 - index,
			}, root) :: Frame
			addCorner(halo, tier.corner + layer.grow / 2)
			if index == 1 then
				glow = halo
			elseif index == 3 then
				outerHalo = halo
			end
		end
	end

	-- Borde con gradiente.
	local border = new("Frame", {
		Name = "Border",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, root) :: Frame
	addCorner(border, tier.corner)
	local borderGradient = new("UIGradient", {
		Color = gradientColors(tier.border),
		Rotation = tier.angle or 90,
	}, border) :: UIGradient
	do
		local stroke = new("UIStroke", {
			Color = tier.glow,
			Thickness = 1,
			Transparency = 0.65,
		}, border)
		if tier.pulse then
			play(stroke, TweenInfo.new(tier.pulse.speed, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = if tier.id == "green" then 0.38 else 0.08 })
		end
		if tier.id == "violet" then
			borderGradient.Offset = Vector2.new(-0.45, 0)
			play(borderGradient, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Offset = Vector2.new(0.45, 0) })
		end
	end
	-- Brillos metalicos: el gradiente del borde gira despacio.
	if tier.shimmer then
		play(
			borderGradient,
			TweenInfo.new(tier.shimmer, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Rotation = (tier.angle or 90) + 360 }
		)
	end

	-- Barrido: banda de luz que gira sobre el borde.
	local sweep = tier.sweep
	if sweep then
		local band = new("Frame", {
			Name = "Sweep",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = sweep.color,
			BackgroundTransparency = sweep.transparency,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, root) :: Frame
		addCorner(band, tier.corner)
		local mask = new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.4, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.6, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, band) :: UIGradient
		play(mask, TweenInfo.new(sweep.speed, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {
			Rotation = 360,
		})
	end

	-- Cuerpo (tapa el centro del borde y recorta el destello interno).
	local body = new("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(tier.thickness, tier.thickness),
		Size = UDim2.new(1, -tier.thickness * 2, 1, -tier.thickness * 2),
		BackgroundColor3 = tier.plate,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 7,
	}, root) :: Frame
	addCorner(body, math.max(2, tier.corner - tier.thickness))

	-- Filo interior caliente para los tiers altos.
	if tier.thickness >= 3 then
		local inner = new("UIStroke", {
			Color = tier.border[2] or tier.border[1],
			Thickness = 1,
			Transparency = 0.5,
		}, body) :: UIStroke
		if tier.pulse then
			play(
				inner,
				TweenInfo.new(tier.pulse.speed * 0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = 0.15 }
			)
		end
	end

	-- Calor interno del mitico: resplandor rojo que sube desde la base.
	if tier.id == "mythic" then
		local heat = new("Frame", {
			Name = "Heat",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(1, 0.62),
			BackgroundColor3 = Color3.fromRGB(255, 70, 30),
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, body) :: Frame
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0.3),
			}),
		}, heat)
		play(
			heat,
			TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ BackgroundTransparency = 0.5 }
		)
	end

	local glint = tier.glint
	if glint then
		local sheen = new("Frame", {
			Name = "Glint",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(-0.35, 0.5),
			Size = UDim2.fromScale(0.16, 1.6),
			Rotation = 22,
			BackgroundColor3 = glint.color,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 8,
		}, body) :: Frame
		new("UIGradient", {
			Rotation = 0,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, sheen)
		play(
			sheen,
			TweenInfo.new(glint.speed, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.8),
			{ Position = UDim2.fromScale(1.35, 0.5) }
		)
	end

	-- Adornos en las esquinas (dorado y mitico).
	if tier.ornaments then
		for _, anchor in ipairs({
			Vector2.new(0, 0),
			Vector2.new(1, 0),
			Vector2.new(0, 1),
			Vector2.new(1, 1),
		}) do
			local gem = new("Frame", {
				Name = "Ornament",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(anchor.X, anchor.Y),
				Size = UDim2.fromOffset(8, 8),
				Rotation = 45,
				BackgroundColor3 = tier.border[#tier.border],
				BorderSizePixel = 0,
				ZIndex = 9,
			}, root) :: Frame
			addCorner(gem, 1)
			new("UIStroke", {
				Color = tier.glow,
				Thickness = 1,
				Transparency = 0.2,
			}, gem)
		end
	end

	-- Pulso de brillo.
	if tier.pulse and glow then
		glow.BackgroundTransparency = tier.pulse.from
		play(
			glow,
			TweenInfo.new(tier.pulse.speed, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ BackgroundTransparency = tier.pulse.to }
		)
	end

	-- Respiracion del halo mitico (calor que late).
	if tier.id == "mythic" and glow and spread > 0 then
		play(
			glow,
			TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Size = UDim2.new(1, spread * 2 + 6, 1, spread * 2 + 6) }
		)
	end

	-- Particulas: chispas azules.
	local sparks = tier.sparks
	local function emitSpark()
		if not sparks then return end
		local box = size()
		local point = edgePoint(box)
		local scale = unit()
		local radius = math.max(1, sparks.size * scale)
		local dot = new("Frame", {
			Name = "Spark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(point.X, point.Y),
			Size = UDim2.fromOffset(radius, radius),
			BackgroundColor3 = sparks.color,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, root) :: Frame
		addCorner(dot, radius)
		local tween = play(
			dot,
			TweenInfo.new(if tier.id == "green" then 1.35 else 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromOffset(
					point.X + math.random(-5, 5) * scale,
					point.Y - math.random(6, 12) * scale
				),
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(1, 1),
			}
		)
		tween.Completed:Once(function()
			dot:Destroy()
		end)
	end

	-- Particulas: estrellitas en las esquinas.
	local stars = tier.stars
	local function emitStar()
		if not stars then return end
		local box = size()
		local scale = unit()
		local inset = 5 * scale
		local point = Vector2.new(math.random()*box.X, inset)
		local holder = new("Frame", {
			Name = "Star",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(point.X, point.Y),
			Size = UDim2.fromOffset(10*scale, 10*scale),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, root) :: Frame
		for _, rotation in ipairs({ 45, -45 }) do
			local bar = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, 0, 0.24, 0),
				Rotation = rotation,
				BackgroundColor3 = stars.color,
				BorderSizePixel = 0,
				ZIndex = 10,
			}, holder) :: Frame
			addCorner(bar, 4)
		end
		local tween = play(
			holder,
			TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ Position = UDim2.fromOffset(point.X+4*scale, box.Y-1), Size = UDim2.fromOffset(1, 1), Rotation = 32 }
		)
		tween.Completed:Once(function()
			holder:Destroy()
		end)
	end

	-- Llamas fijas en el borde inferior: lenguas que titilan.
	if tier.flames then
		local flames = tier.flames
		local scale = unit()
		if bounds.X > 8 then
			local count = math.clamp(math.floor(bounds.X / 62), 4, 16)
			for index = 1, count do
				local spot = (index - 0.5) / count
				local width = (8 + math.random() * 4) * scale
				local height = (16 + math.random() * 10) * scale
				local tongue = new("Frame", {
					Name = "Flame",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromOffset(
						bounds.X * spot + math.random(-4, 4) * scale,
						bounds.Y + 1
					),
					Size = UDim2.fromOffset(width, height),
					BackgroundColor3 = flames.bottom,
					BorderSizePixel = 0,
					ZIndex = 10,
				}, root) :: Frame
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, tongue)
				new("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(flames.top, flames.bottom),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.45, 0.2),
						NumberSequenceKeypoint.new(1, 0),
					}),
				}, tongue)
				local core = new("Frame", {
					Name = "Core",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale(0.5, 1),
					Size = UDim2.fromScale(0.42, 0.55),
					BackgroundColor3 = Color3.fromRGB(255, 226, 140),
					BackgroundTransparency = 0.1,
					BorderSizePixel = 0,
					ZIndex = 11,
				}, tongue) :: Frame
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, core)
				play(
					tongue,
					TweenInfo.new(
						0.45 + math.random() * 0.3,
						Enum.EasingStyle.Sine,
						Enum.EasingDirection.InOut,
						-1,
						true,
						math.random()
					),
					{
						Size = UDim2.fromOffset(width * 1.2, height * 1.5),
						Rotation = math.random(-9, 9),
					}
				)
			end
		end
	end

	-- Particulas: brasas flotando.
	local embers = tier.embers
	local function emitEmber()
		if not embers then return end
		local box = size()
		local scale = unit()
		local x = math.random() * box.X
		local radius = math.random(2, 3) * scale
		local ember = new("Frame", {
			Name = "Ember",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, box.Y),
			Size = UDim2.fromOffset(radius, radius),
			BackgroundColor3 = embers.color,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, root) :: Frame
		addCorner(ember, radius)
		local tween = play(
			ember,
			TweenInfo.new(0.9 + math.random() * 0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromOffset(
					x + math.random(-7, 7) * scale,
					box.Y - (16 + math.random(0, 14)) * scale
				),
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(1, 1),
			}
		)
		tween.Completed:Once(function()
			ember:Destroy()
		end)
	end

	local timers = { spark = 0, star = 0, ember = 0, flare = 0 }

	local worker = if sparks or stars or embers then task.spawn(function()
		while alive do
			if root.Parent == nil then
				break
			end
			if inRange() then
				local clock = os.clock()
				local skip = if liveBadges >= CROWD_LIMIT then 2 else 1
				if sparks and clock >= timers.spark then
					timers.spark = clock + sparks.every * skip
					emitSpark()
				end
				if stars and clock >= timers.star then
					timers.star = clock + stars.every * skip
					emitStar()
				end
				if embers and clock >= timers.ember then
					timers.ember = clock + embers.every * skip
					emitEmber()
				end
				if outerHalo and tier.id == "mythic" and clock >= timers.flare then
					timers.flare = clock + 2.4
					local base = outerHalo.BackgroundTransparency
					play(
						outerHalo,
						TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true),
						{ BackgroundTransparency = math.max(0, base - 0.22) }
					)
				end
			end
			task.wait(0.07)
		end
	end) else nil

	return function()
		alive = false
		if worker and coroutine.status(worker) == "suspended" then task.cancel(worker) end
		if stopFire then stopFire() end
		for tween in pairs(running) do tween:Cancel() end
		table.clear(running)
	end
end

function WikiFrame.build(host: Instance, size: UDim2, initialTier: Tier, options: Options?): Handle
	local opts = options or {}
	local bounds = Vector2.new(size.X.Offset, size.Y.Offset)

	local root = new("Frame", {
		Name = "CardFrame",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, host) :: Frame

	local text = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 1, 0),
		Font = opts.font or Enum.Font.GothamBlack,
		TextSize = opts.textSize or 13,
		TextScaled = true,
		TextColor3 = initialTier.text,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextStrokeTransparency = 0.55,
		TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
		ZIndex = 12,
	}, root) :: TextLabel
	new("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = opts.textSize or 15 }, text)

	local stop: (() -> ())? = nil
	local current = initialTier
	local enter = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local transitions: { Tween } = {}
	local veil: Frame? = nil
	local function clearTransition()
		for _, tween in ipairs(transitions) do tween:Cancel(); tween:Destroy() end
		table.clear(transitions)
		if veil then veil:Destroy(); veil = nil end
	end
	local function transition(target: Instance, props: { [string]: any }): Tween
		local tween = TweenService:Create(target, enter, props)
		table.insert(transitions, tween)
		tween:Play()
		return tween
	end

	local function render(tier: Tier)
		if stop then
			stop()
			stop = nil
		end
		for _, child in ipairs(root:GetChildren()) do
			if child ~= text then
				child:Destroy()
			end
		end
		text.TextStrokeTransparency = if tier.flames then 0.12 else 0.75
		stop = buildLayers(root, tier, bounds)
	end

	render(initialTier)
	liveBadges += 1

	local released = false
	local function release()
		if released then
			return
		end
		released = true
		clearTransition()
		if stop then stop(); stop = nil end
		liveBadges = math.max(0, liveBadges - 1)
	end
	root.Destroying:Connect(release)

	local handle: Handle = {
		root = root,
		text = text,
		setTier = function(tier: Tier)
			if released then return end
			clearTransition()
			if tier.id ~= current.id then
				local old = current
				current = tier
				render(tier)
				local cover = new("Frame", { Name = "Transition", Size = UDim2.fromScale(1,1),
					BorderSizePixel = 0, BackgroundColor3 = old.plate, ZIndex = 11 }, root) :: Frame
				veil = cover
				addCorner(cover, old.corner)
				local rim = new("UIStroke", { Color = old.border[1], Thickness = old.thickness }, cover)
				transition(rim, { Transparency = 1 })
				transition(cover, { BackgroundTransparency = 1 }).Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed and veil == cover then
						veil = nil
						cover:Destroy()
					end
				end)
			end
			text.TextTransparency = 0.32
			transition(text, { TextColor3 = tier.text, TextTransparency = 0 })
		end,
		destroy = function()
			release()
			if stop then
				stop()
				stop = nil
			end
			root:Destroy()
		end,
	}

	return handle
end

return WikiFrame
