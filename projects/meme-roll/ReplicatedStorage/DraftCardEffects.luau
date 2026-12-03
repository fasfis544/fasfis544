--!strict
-- La rareza viene del snapshot público. No se consulta el poder del catálogo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local audio = require(ReplicatedStorage.AudioMixer)
local goldEdge = require(ReplicatedStorage.DraftAngel)
local fx = {}
local rgb = Color3.fromHex
fx.styles = {
	Common = {title="COMÚN", color=rgb("969BA6"), light=rgb("BEC3CF"), count=0, sound="Common"},
	Rare = {title="RARO", color=rgb("66ED91"), light=rgb("CDFFDD"), count=4, sound="Rare"},
	Epic = {title="ÉPICO", color=rgb("8952FF"), light=rgb("F36ADD"), count=7, sound="Epic"},
	Legendary = {title="LEGENDARIO", color=rgb("FFC640"), light=rgb("FFFBE8"), count=9, sound="Legendary"},
	Mythic = {title="MÍTICO", color=rgb("FF2448"), light=rgb("FF9000"), count=12, sound="Mythic"},
} :: {[string]: {title:string,color:Color3,light:Color3,count:number,sound:string}}

function fx.enter(image: Frame, rim: UIStroke, rarity: string): () -> ()
	local s = fx.styles[rarity] or fx.styles.Common
	local gold, fire = rarity=="Legendary", rarity=="Mythic"
	if gold then
		rim.Color,rim.Thickness,rim.Transparency=s.color,3,0
		audio.reward(s.sound)
		return goldEdge(rim)
	end
	local tweens: {Tween} = {}
	local layer = Instance.new("Frame")
	layer.Name,layer.Size,layer.BackgroundTransparency,layer.ZIndex = "AuctionFX",UDim2.fromScale(1,1),1,7
	layer.Parent = image
	local function animate(node: Instance, info: TweenInfo, values: {[string]:any})
		local t=TweenService:Create(node,info,values); table.insert(tweens,t); t:Play()
	end
	local zoom=Instance.new("UIScale")
	zoom.Scale,zoom.Parent=0.94,image
	animate(zoom,TweenInfo.new(.32,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
	rim.Color,rim.Thickness,rim.Transparency=s.color,if s.count==0 then 2 else 3,0
	audio.reward(s.sound)
	local gradient: UIGradient? = nil
	local conn: RBXScriptConnection? = nil
	local nozzle: Part? = nil
	if s.count>0 then
		local grad=Instance.new("UIGradient")
		grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,s.color),ColorSequenceKeypoint.new(.48,s.light),
			ColorSequenceKeypoint.new(.6,if fire then rgb("FFE781") else s.light),ColorSequenceKeypoint.new(1,s.color)})
		rim.Color=Color3.new(1,1,1); grad.Parent=rim; gradient=grad
		animate(rim,TweenInfo.new(if rarity=="Rare" then 1.8 else 1,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Transparency=if rarity=="Rare" then .34 else .2})
		animate(grad,TweenInfo.new(3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(.6,0),Rotation=if fire then 270 else 35})
		local function strip(name:string, parent: Instance, color: Color3): Frame
			local f=Instance.new("Frame"); f.Name=name; f.BorderSizePixel=0; f.BackgroundColor3=color
			f.AnchorPoint=Vector2.new(.5,.5); f.ZIndex=8; f.Parent=parent; return f
		end
		local glint=strip("Reflejo",layer,s.light)
		glint.Position=UDim2.fromScale(-.25,.5);glint.Size=UDim2.fromScale(.19,1.6);glint.Rotation=18
		glint.BackgroundTransparency=.78
		local mask=Instance.new("UIGradient");mask.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)});mask.Parent=glint
		animate(glint,TweenInfo.new(.7,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1,false,3),{Position=UDim2.fromScale(1.25,.5)})
		for i=1,s.count do
			local x=(i-.5)/s.count
			local dot=strip("Chispa",layer,s.light)
			local down=rarity=="Epic"
			dot.Position=UDim2.fromScale(x,if down then .01 else .98)
			dot.Size=UDim2.fromOffset(2,if fire then 6 else 3);dot.Rotation=35
			animate(dot,TweenInfo.new(if rarity=="Rare" then 2.3 else 1.3,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,-1,false,x*.9),
				{Position=UDim2.fromScale(x+.02,if down then .23 else .72),BackgroundTransparency=1})
		end
		animate(image,TweenInfo.new(2.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.new(.5,0,0,-3)})
		if fire then
			local lines={strip("FireLine",layer,s.light),strip("FireLine",layer,rgb("FFE39B"))}
			local flash=strip("Flash",layer,s.light); flash.Size=UDim2.fromScale(1,1);flash.Position=UDim2.fromScale(.5,.5);flash.BackgroundTransparency=.72
			animate(flash,TweenInfo.new(.26),{BackgroundTransparency=1})
			local part=Instance.new("Part");part.Name="DraftLocalFlames";part.Transparency=1;part.Anchored=true
			part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=false,false,false,false
			part.Size=Vector3.new(.1,.1,.1);part.Parent=Workspace;nozzle=part
			local e=Instance.new("ParticleEmitter");e.Enabled=false;e.Texture="rbxasset://textures/particles/fire_main.dds"
			e.Color=ColorSequence.new(s.light,s.color);e.LightEmission=.85;e.Rate=12;e.Lifetime=NumberRange.new(.22,.45)
			e.Speed=NumberRange.new(.3,.65);e.LockedToPart=true;e.Size=NumberSequence.new(.17,0);e.Parent=part
			local age=0
			conn=RunService.PreRender:Connect(function(dt)
				age+=dt
				local box=image.AbsoluteSize
				for j,line in lines do
					local t=(age*.37+(j-1)*.5)%1*4;local f=t%1;local side=math.floor(t)
					line.Size=if side%2==0 then UDim2.fromOffset(22,3) else UDim2.fromOffset(3,22)
					line.Position=if side==0 then UDim2.fromScale(f,.01) elseif side==1 then UDim2.fromScale(.99,f)
						elseif side==2 then UDim2.fromScale(1-f,.99) else UDim2.fromScale(.01,1-f)
				end
				if age<.4 then image.Rotation=math.sin(age*68)*(1-age/.4)*1.3 else image.Rotation=0 end
				local cam=Workspace.CurrentCamera
				if cam and box.X>0 then
					local p=image.AbsolutePosition
					local ray=cam:ScreenPointToRay(p.X+box.X*(.5+.44*math.sin(age*4)),p.Y-4)
					part.CFrame=CFrame.new(ray.Origin+ray.Direction*5)*cam.CFrame.Rotation;e.Enabled=true
				end
			end)
		end
	end
	return function()
		if conn then conn:Disconnect() end
		for _,t in tweens do t:Cancel();t:Destroy() end
		if nozzle then nozzle:Destroy() end
		if gradient then gradient:Destroy() end
		layer:Destroy();zoom:Destroy();image.Position=UDim2.fromScale(.5,0);image.Rotation=0
	end
end
return fx
