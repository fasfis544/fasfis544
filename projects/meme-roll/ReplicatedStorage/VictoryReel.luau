--!strict
-- La pista usa coordenadas locales centradas. Al rotar el teléfono sólo cambia
-- su escala; el tween siempre termina en el centro de la tarjeta premiada.
local reel = { cell = 208, gap = 12, height = 270 }
local function box(node: GuiObject, cx:number, y:number, w:number, h:number)
	node.AnchorPoint=Vector2.new(.5,0);node.Position=UDim2.fromOffset(math.round(cx),math.round(y))
	node.Size=UDim2.fromOffset(math.round(w),math.round(h))
end
function reel.mount(frame:Frame, window:Frame, strip:Frame, pointer:TextLabel, bottom:TextLabel, prize:Frame)
	local canvas=Instance.new("Frame");canvas.Name="ReelOrigin"
	canvas.BackgroundTransparency=1;canvas.Size=UDim2.fromOffset(0,0);canvas.Position=UDim2.fromScale(.5,.5)
	canvas.Parent=window
	local scale=Instance.new("UIScale");scale.Parent=canvas
	strip.AnchorPoint=Vector2.new(0,.5);strip.Parent=canvas
	local title=frame:WaitForChild("Title") :: TextLabel
	local sub=frame:WaitForChild("Subtitle") :: TextLabel
	local art=prize:WaitForChild("Image") :: ImageLabel
	local name=prize:WaitForChild("Name") :: TextLabel
	local meta=prize:WaitForChild("Meta") :: TextLabel
	local button=prize:WaitForChild("Continue") :: TextButton
	local bg=Instance.new("UIGradient");bg.Rotation=75;bg.Color=ColorSequence.new(Color3.fromHex("283854"),Color3.fromHex("0E1020"))
	frame.BackgroundColor3=Color3.new(1,1,1);frame.BackgroundTransparency=0;bg.Parent=frame
	local outline=Instance.new("UIStroke");outline.Color=Color3.fromHex("71603C");outline.Thickness=1;outline.Parent=window
	title.TextScaled=true;local tc=Instance.new("UITextSizeConstraint");tc.MaxTextSize=36;tc.Parent=title
	name.TextScaled=true;local nc=Instance.new("UITextSizeConstraint");nc.MaxTextSize=24;nc.Parent=name
	local function resize()
		local w,h=frame.AbsoluteSize.X,frame.AbsoluteSize.Y
		if w<1 or h<1 then return end
		local short=h<390
		local titleH=if short then 28 else 44
		local subH=if short then 18 else 26
		local gap=if short then 5 else 13
		local pointerH=if short then 16 else 23
		local railW=math.min(w-(if w<500 then 20 else 52),1340)
		local s=math.min(railW/(if w<h then 2.45 else 4.7)/reel.cell,
			(h-titleH-subH-2*pointerH-4*gap-12)/(reel.height+18),1.32)
		scale.Scale=math.max(.28,s)
		local railH=(reel.height+18)*scale.Scale
		local prizeH=math.min(490,h-titleH-subH-4*gap-8)
		local prizeW=math.min(w*.82,450,math.max(210,prizeH*.97))
		local sectionH=if prize.Visible then prizeH+gap else railH+2*pointerH
		local top=(h-titleH-subH-gap-sectionH)/2
		box(title,w/2,top,w-24,titleH);box(sub,w/2,top+titleH,w-28,subH)
		sub.TextSize=if short then 13 else 17
		local start=top+titleH+subH+gap
		box(window,w/2,start+pointerH,railW,railH)
		for _,p in {pointer,bottom} do p.TextSize=pointerH;p.TextYAlignment=Enum.TextYAlignment.Center end
		box(pointer,w/2,start,32,pointerH);box(bottom,w/2,start+pointerH+railH,32,pointerH)
		box(prize,w/2,start+gap,prizeW,prizeH)
		local pad=if short then 7 else 14
		local artH=math.min(prizeW-2*pad,prizeH-3*pad-99)
		box(art,prizeW/2,pad,prizeW-2*pad,artH)
		box(name,prizeW/2,artH+pad+3,prizeW-16,26)
		box(meta,prizeW/2,artH+pad+30,prizeW-16,19)
		box(button,prizeW/2,prizeH-48-pad,prizeW-2*pad,48)
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	prize:GetPropertyChangedSignal("Visible"):Connect(resize)
	resize()
end
return reel
