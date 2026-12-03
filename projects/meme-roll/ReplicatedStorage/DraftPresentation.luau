--!strict
-- Decoración del versus: los importes y los integrantes llegan del servidor.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local ProximityPromptService=game:GetService("ProximityPromptService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local audio=require(ReplicatedStorage.AudioMixer)
local effects=require(ReplicatedStorage.DraftCardEffects)
local images=require(ReplicatedStorage.MemeImages)
local layout=require(ReplicatedStorage.DraftLayout)
local ui={}
local function tween(o:Instance,time:number,props:{[string]:any})
	local t=TweenService:Create(o,TweenInfo.new(time,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props);t:Play();return t
end
function ui.pop(obj:GuiObject)
	local scale=obj:FindFirstChild("Feedback") :: UIScale?
	if not scale then scale=Instance.new("UIScale");scale.Name="Feedback";scale.Parent=obj end
	scale.Scale=.91;tween(scale,.22,{Scale=1})
end
function ui.bid(obj:TextLabel)
	ui.pop(obj);obj.Rotation=-1.6;tween(obj,.18,{Rotation=0});audio.play("Tick")
end
function ui.button(button:TextButton)
	local g=Instance.new("UIGradient");g.Rotation=90;g.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),ColorSequenceKeypoint.new(.77,Color3.fromHex("F8F8FA")),
		ColorSequenceKeypoint.new(.8,Color3.fromHex("C9CAD4")),ColorSequenceKeypoint.new(1,Color3.fromHex("B3B4C4"))});g.Parent=button
end
function ui.panel(p:any,tint:Color3)
	p.frame.BackgroundTransparency=.04;p.frame.BackgroundColor3=Color3.new(1,1,1)
	local grad=Instance.new("UIGradient");grad.Rotation=80
	grad.Color=ColorSequence.new(tint:Lerp(Color3.fromHex("0C1427"),.65),Color3.fromHex("101321"));grad.Parent=p.frame
	local inset=Instance.new("Frame");inset.Name="InnerTrim";inset.Position=UDim2.fromOffset(3,3);inset.Size=UDim2.new(1,-6,1,-6);inset.BackgroundTransparency=1;inset.Parent=p.frame
	Instance.new("UICorner",inset).CornerRadius=UDim.new(0,15)
	local trim=Instance.new("UIStroke");trim.Color=tint;trim.Transparency=.74;trim.Parent=inset
	for i=1,6 do
		local mark=Instance.new("Frame");mark.Name="Engraving";mark.BackgroundColor3=tint;mark.BackgroundTransparency=.84;mark.BorderSizePixel=0
		mark.Size=UDim2.fromOffset(2,6);mark.AnchorPoint=Vector2.new(.5,1);mark.Position=UDim2.new(1,-i*6-9,1,-5);mark.Rotation=30;mark.Parent=inset
	end
	local portrait=Instance.new("ImageLabel");portrait.Name="Portrait";portrait.BackgroundColor3=Color3.fromHex("111828");portrait.Parent=p.frame
	Instance.new("UICorner",portrait).CornerRadius=UDim.new(.26,0)
	local ring=Instance.new("UIStroke");ring.Color=tint;ring.Parent=portrait
	Instance.new("UIPadding",p.header)
	local leader=p.count:Clone();leader.Name="Leading";leader.Text="◆  LIDERANDO";leader.TextColor3=Color3.fromHex("FFE097");leader.Visible=false;leader.Parent=p.frame
	local pulse=TweenService:Create(leader,TweenInfo.new(.75,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{TextTransparency=.37})
	leader:GetPropertyChangedSignal("Visible"):Connect(function() if leader.Visible then pulse:Play() else pulse:Pause() end end)
	p.budget:SetAttribute("Amount",20);p.budget.Text="◉  $20"
	p.list.UIListLayout.Padding=UDim.new(0,2)
	p.list.UIPadding.PaddingTop=UDim.new(0,3)
end
function ui.avatar(panel:any,person:Player?)
	local photo=panel.frame.Portrait
	photo.Image=if person then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150",person.UserId) else ""
end
function ui.cash(label:TextLabel,value:number)
	local last=label:GetAttribute("Amount")
	if last==value then return end
	label:SetAttribute("Amount",value)
	local proxy=label:FindFirstChild("DisplayAmount") :: NumberValue?
	if not proxy then
		local v=Instance.new("NumberValue");v.Name="DisplayAmount";v.Value=last or value;v.Parent=label
		v.Changed:Connect(function(n) label.Text=string.format("◉  $%d",math.round(n)) end);proxy=v
	end
	tween(proxy,.35,{Value=value})
	label.TextColor3=if value>(last or 0) then Color3.fromHex("66ED91") else Color3.fromHex("FF687C")
	tween(label,.7,{TextColor3=Color3.fromHex("FFDA72")})
end
function ui.thumbnail(row:Frame,id:string,rarity:string,animate:boolean)
	local glyph=row:FindFirstChild("Glyph") :: TextLabel
	local image=images.get(id)
	if image then
		glyph.Text=""
		local icon=Instance.new("ImageLabel");icon.Name="Thumbnail";icon.Size=UDim2.fromScale(1,1)
		icon.Image=image.image;icon.ScaleType=Enum.ScaleType.Fit;icon.BackgroundTransparency=1;icon.Parent=glyph
	end
	local stroke=Instance.new("UIStroke");stroke.Color=(effects.styles[rarity] or effects.styles.Common).color;stroke.Transparency=.38;stroke.Parent=row
	layout.row(row,(row.Parent :: Instance):GetAttribute("RowHeight") or 40)
	if animate then ui.pop(row) end
end
function ui.slot(list:ScrollingFrame,i:number)
	local slot=Instance.new("Frame");slot.Name="Row";slot.LayoutOrder=i;slot.BackgroundColor3=Color3.fromHex("181D2B");slot.BorderSizePixel=0
	slot.Size=UDim2.new(1,0,0,list:GetAttribute("RowHeight") or 40);slot.Parent=list
	Instance.new("UICorner",slot).CornerRadius=UDim.new(0,5)
	local points={}
	for j=0,7 do
		table.insert(points,NumberSequenceKeypoint.new(j/8,0))
		table.insert(points,NumberSequenceKeypoint.new((j+.48)/8,1))
	end
	table.insert(points,NumberSequenceKeypoint.new(1,0))
	for _,y in {0,1} do
		local dash=Instance.new("Frame");dash.AnchorPoint=Vector2.new(0,y);dash.Position=UDim2.new(0,4,y,0)
		dash.Size=UDim2.new(1,-8,0,1);dash.BorderSizePixel=0;dash.BackgroundColor3=Color3.fromHex("627087");dash.BackgroundTransparency=.55;dash.Parent=slot
		local grad=Instance.new("UIGradient");grad.Transparency=NumberSequence.new(points);grad.Parent=dash
	end
	local text=Instance.new("TextLabel");text.BackgroundTransparency=1;text.Size=UDim2.fromScale(1,1);text.TextColor3=Color3.fromHex("8791A8")
	text.Font=Enum.Font.GothamMedium;text.TextSize=11;text.Text=string.format("–  –  –     ?   /   %02d     –  –  –",i);text.Parent=slot
end
function ui.pips(top:Frame)
	local band=Instance.new("Frame");band.Name="Pips";band.BackgroundTransparency=1;band.Parent=top
	for i=1,10 do
		local f=Instance.new("Frame");f.Name=tostring(i);f.BorderSizePixel=0;f.Size=UDim2.new(.1,-3,1,0);f.Position=UDim2.fromScale((i-1)/10,0);f.Parent=band
	end
	return function(n:number)
		for i=1,10 do (band:FindFirstChild(tostring(i)) :: Frame).BackgroundColor3=if i==n then Color3.fromHex("FFCC52") elseif i<n then Color3.fromHex("64ABB1") else Color3.fromHex("3A4052") end
	end
end
function ui.stage(gui:ScreenGui,pg:Instance)
	local shade=Instance.new("Frame");shade.Name="AuctionBackdrop";shade.Size=UDim2.fromScale(1,1);shade.BorderSizePixel=0
	shade.BackgroundColor3=Color3.fromHex("080C18");shade.BackgroundTransparency=.15;shade.ZIndex=0;shade.Parent=gui
	local g=Instance.new("UIGradient");g.Rotation=90;g.Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.5,.4),NumberSequenceKeypoint.new(1,.02)});g.Parent=shade
	local blur=Instance.new("BlurEffect");blur.Name="DraftFocus";blur.Size=4;blur.Enabled=false;blur.Parent=Lighting
	local saved: {[ScreenGui]:boolean}={};local prompts=ProximityPromptService.Enabled
	local function sync()
		blur.Enabled=gui.Enabled
		if gui.Enabled then
			prompts=ProximityPromptService.Enabled;ProximityPromptService.Enabled=false
			for _,name in {"CoinRushCounter","MemeCoinCounter"} do
				local h=pg:FindFirstChild(name)
				if h and h:IsA("ScreenGui") then saved[h]=h.Enabled;h.Enabled=false end
			end
		else
			ProximityPromptService.Enabled=prompts
			for h,enabled in saved do if h.Parent then h.Enabled=enabled end end;table.clear(saved)
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(sync)
	gui.Destroying:Once(function() blur:Destroy();if gui.Enabled then ProximityPromptService.Enabled=prompts;for h,v in saved do if h.Parent then h.Enabled=v end end end end)
end
function ui.coins(host:Frame)
	audio.play("Purchase")
	for i=1,5 do
		local f=Instance.new("TextLabel");f.Size=UDim2.fromOffset(20,20);f.BackgroundTransparency=1;f.ZIndex=9;f.Text="◉";f.TextColor3=Color3.fromHex("FFCD52");f.TextSize=17
		f.Position=UDim2.fromScale(if i%2==0 then .1 else .87,.6);f.Parent=host
		tween(f,.55,{Position=f.Position+UDim2.fromOffset(i*4-10,-20-i*3),TextTransparency=1});Debris:AddItem(f,.6)
	end
end
return ui
