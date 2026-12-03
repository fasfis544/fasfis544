--!strict
-- Coordenadas en píxeles de la zona segura; la carta conserva la proporción del arte.
local layout = {}
local function box(node: GuiObject,x:number,y:number,w:number,h:number)
	node.AnchorPoint=Vector2.zero;node.Position=UDim2.fromOffset(math.round(x),math.round(y))
	node.Size=UDim2.fromOffset(math.round(w),math.round(h))
end
local function fit(node: TextLabel | TextButton, cap: number)
	node.TextScaled=true
	local constraint=node:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	constraint.MinTextSize=8;constraint.MaxTextSize=cap;constraint.Parent=node
end
function layout.row(row: Frame, height: number)
	row.Size=UDim2.new(1,0,0,height)
	local pic=row:FindFirstChild("Glyph") :: GuiObject?
	if not pic then return end
	box(pic,2,1,height-2,height-2)
	local name=row:FindFirstChild("Name") :: TextLabel?
	if not name then return end
	local price=row:FindFirstChild("Price") :: TextLabel
	local power=row:FindFirstChild("Power") :: TextLabel
	local x=height+3
	name.Position=UDim2.fromOffset(x,0);name.Size=UDim2.new(1,-x-38,.55,0);fit(name,14)
	price.Position=UDim2.new(0,x,.55,0);price.Size=UDim2.new(1,-x-38,.45,0);fit(price,12)
	power.Position=UDim2.new(1,-37,0,1);power.Size=UDim2.new(0,35,1,-2);fit(power,12)
end
local function panel(p:any,x:number,y:number,w:number,h:number,compact:boolean)
	box(p.frame,x,y,w,h)
	local header=if compact then 28 else 43
	box(p.header,5,5,w-10,header);fit(p.header,if compact then 14 else 18)
	box(p.frame.Portrait,8,7,header-4,header-4)
	p.header.UIPadding.PaddingLeft=UDim.new(0,header)
	p.frame.Caption.Visible=not compact
	box(p.frame.Caption,5,header+11,w-10,13)
	local cashY=header+(if compact then 7 else 24)
	local cashH=if compact then 19 else 35
	box(p.budget,0,cashY,w,cashH);fit(p.budget,if compact then 18 else 31)
	local countY=cashY+cashH+1
	box(p.count,4,countY,w-8,15);fit(p.count,12)
	box(p.frame.Leading,5,countY,w-10,15)
	local listY=countY+18
	box(p.list,5,listY,w-10,math.max(30,h-listY-5))
	local rh=math.clamp(math.floor((h-listY-30)/5),15,42)
	p.list:SetAttribute("RowHeight",rh)
	for _,c in p.list:GetChildren() do if c:IsA("Frame") then layout.row(c,rh) end end
end
function layout.apply(u:any)
	local v=u.gui.AbsoluteSize
	local w,h=v.X,v.Y
	if w<1 or h<1 then return end
	if not u.card.Visible then
		u.root.Size=UDim2.fromOffset(1500,840);u.scale.Scale=math.min(w/1500,h/840,1)
		return
	end
	u.scale.Scale=1;u.root.Size=UDim2.fromOffset(w,h)
	local portrait=w<h
	local short=h<485
	local gap=if w<600 then 6 else 12
	local topH=if short then 34 else 56
	local panelW=if portrait then (w-3*gap)/2 else math.clamp(w*.22,128,310)
	local foot=if short then 58 else 0
	local panelH=if portrait then math.clamp(h*.26,140,225) else math.min(h-topH-foot-10,math.clamp(h*.59,195,410))
	local panelY=if portrait then topH+4 else topH+(h-foot-topH-panelH)*.49
	panel(u.rival,gap,panelY,panelW,panelH,portrait or short)
	panel(u.you,w-gap-panelW,panelY,panelW,panelH,portrait or short)
	local topW=math.min(w*.48,350)
	box(u.top,(w-topW)/2,0,topW,topH)
	box(u.top.Round,0,0,topW*.68,18);fit(u.top.Round,13)
	box(u.top.Timer,topW*.68,0,topW*.32,20);fit(u.top.Timer,19)
	box(u.top.BarBack,0,22,topW,4);box(u.top.Pips,0,29,topW,4)
	box(u.abandon,w-math.min(w*.22,120)-gap,0,math.min(w*.22,120),if short then 30 else 48);fit(u.abandon,12)
	local cw=if portrait then w-2*gap else w-2*(panelW+2*gap)
	cw=math.min(510,cw)
	local controlsH=if short then 50 else 106
	local cy=h-controlsH-4
	box(u.controls,(w-cw)/2,cy,cw,controlsH)
	local submit=u.controls.Submit;local pass=u.controls.Pass
	if short then
		-- En horizontal corto, los controles ocupan el pie completo.
		cw=math.min(w-2*gap,630);box(u.controls,(w-cw)/2,cy,cw,controlsH)
		local small=math.max(48,math.floor(cw*.12))
		for i,n in {"Minus","Plus1","Plus5"} do box(u.controls[n],(i-1)*(small+4),0,small,48) end
		local left=3*(small+4);local pw=math.max(50,cw*.17)
		box(submit,left,0,cw-left-pw-4,48);box(pass,cw-pw,0,pw,48)
	else
		local sw=(cw-8)/3
		for i,n in {"Minus","Plus1","Plus5"} do box(u.controls[n],(i-1)*(sw+4),0,sw,48) end
		box(submit,0,54,cw*.66-3,50);box(pass,cw*.66+2,54,cw*.34-2,50)
	end
	for _,n in {"Minus","Plus1","Plus5","Submit","Pass"} do fit(u.controls[n],if short then 14 else 19) end
	u.controls.Plus1.Text="+$1";u.controls.NoBudget.Visible=false
	local artTop=if portrait then panelY+panelH+gap else topH+gap
	local metaH=if short then 55 else 77
	local available=math.max(34,cy-artTop-metaH-gap)
	local aw=math.min(if portrait then w*.84 else w-2*(panelW+2*gap),470)
	local aspect=u.card:GetAttribute("MemeAspect") or 1
	local ah=math.min(available,aw/aspect,386);aw=ah*aspect
	local ay=artTop+math.max(0,(available-ah)*.5)
	box(u.card,(w-aw)/2,ay,aw,ah);u.image.Size=UDim2.fromScale(1,1)
	local captionW=if portrait then w-2*gap else math.min(580,w-2*(panelW+2*gap))
	local textY=ay+ah+3
	box(u.subtitle,(w-captionW)/2,textY,captionW,if short then 18 else 25);fit(u.subtitle,20)
	box(u.tag,(w-captionW)/2,textY+(if short then 18 else 25),captionW,14);fit(u.tag,13)
	box(u.amount,(w-captionW)/2,textY+(if short then 32 else 41),captionW,if short then 21 else 32);fit(u.amount,27)
	box(u.result,(w-captionW)/2,textY,captionW,math.min(74,h-textY-4))
	for i,n in {"Winner","Bids","Budgets"} do
		local l=u.result[n];l.Position=UDim2.fromScale(.02,({0,.4,.71})[i]);l.Size=UDim2.fromScale(.96,({.4,.30,.28})[i]);fit(l,if i==1 then 20 else 13)
	end
end
return layout
