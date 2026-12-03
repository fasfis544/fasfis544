--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local art = require(ReplicatedStorage.LobbyArt)
local dock = {}
local ink = Color3.fromHex("201830")
function dock.line(parent: GuiObject, color: Color3, width: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color,stroke.Thickness,stroke.Parent = color,width,parent
end
local function round(parent: GuiObject, px: number)
	local corner=Instance.new("UICorner")
	corner.CornerRadius,corner.Parent=UDim.new(0,px),parent
end
function dock.tint(parent: GuiObject, a: Color3,b: Color3)
	local gradient=Instance.new("UIGradient")
	gradient.Color,gradient.Rotation,gradient.Parent=ColorSequence.new(a,b),80,parent
end
local function tile(parent: Instance, name: string, key: string, caption: string, top: string, bottom: string, order: number): TextButton
	local b=Instance.new("TextButton")
	b.Name,b.Text,b.LayoutOrder=name,"",order
	b.Size=UDim2.fromOffset(76,76)
	b.BackgroundColor3,b.BorderSizePixel,b.AutoButtonColor=ink,0,false
	b.ZIndex,b.Parent=2,parent
	round(b,14)
	local face=Instance.new("Frame")
	face.Name,face.Position,face.Size="Enamel",UDim2.fromOffset(3,3),UDim2.new(1,-6,1,-9)
	face.BackgroundColor3,face.BorderSizePixel,face.ZIndex=Color3.new(1,1,1),0,3
	face.Parent=b
	round(face,11)
	dock.tint(face,Color3.fromHex(top),Color3.fromHex(bottom))
	local glint=Instance.new("Frame")
	glint.Position,glint.Size=UDim2.fromOffset(7,4),UDim2.fromOffset(18,3)
	glint.BackgroundTransparency,glint.BackgroundColor3,glint.BorderSizePixel=.4,Color3.new(1,1,1),0
	glint.ZIndex,glint.Parent=4,face
	round(glint,2)
	art.draw(face,key)
	local text=Instance.new("TextLabel")
	text.Name,text.BackgroundTransparency,text.Font="Caption",1,Enum.Font.GothamBlack
	text.Text,text.TextColor3,text.TextSize=caption,Color3.new(1,1,1),16
	text.Size,text.Position=UDim2.fromScale(1,.34),UDim2.fromScale(0,.65)
	text.ZIndex,text.Parent = 6,face
	local outline=Instance.new("UIStroke")
	outline.Color,outline.Thickness,outline.Parent=ink,1.7,text
	local scale=Instance.new("UIScale")
	scale.Parent=b
	local animation: Tween?=nil
	local function bounce(value: number)
		if animation then animation:Cancel() end
		animation=TweenService:Create(scale,TweenInfo.new(.12,Enum.EasingStyle.Quad),{Scale=value})
		animation:Play()
	end
	b.MouseEnter:Connect(function() bounce(1.055) end)
	b.MouseLeave:Connect(function() bounce(1) end)
	b.MouseButton1Down:Connect(function() bounce(.94) end)
	b.MouseButton1Up:Connect(function() bounce(1) end)
	return b
end
function dock.build(gui: ScreenGui)
	local function rail(name: string,right: boolean): Frame
		local box=Instance.new("Frame")
		box.Name,box.BackgroundTransparency=name,1
		box.Size=UDim2.fromOffset(76,if right then 76 else 244)
		box.AnchorPoint=Vector2.new(if right then 1 else 0,.5)
		box.Position=UDim2.new(if right then 1 else 0,if right then -14 else 14,.5,0)
		if right and UserInputService.TouchEnabled then
			box.Position = UDim2.new(1, -100, .5, 0)
		end
		box.Parent=gui
		local list=Instance.new("UIListLayout")
		list.Padding,list.SortOrder,list.Parent=UDim.new(0,8),Enum.SortOrder.LayoutOrder,box
		local scale=Instance.new("UIScale")
		scale.Parent=box
		local function resize()
			local v=gui.AbsoluteSize
			scale.Scale=math.clamp(math.min(v.Y/655,v.X/750),.60,1.12)
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
		resize()
		return box
	end
	local left,right=rail("LobbyActions",false),rail("SpinAction",true)
	local play=tile(left,"Play","Play","JUGAR","A6F85E","199B75",1)
	tile(left,"OpenBoostShop","Shop","TIENDA","FFDD73","F38839",2)
	local wiki=tile(left,"OpenWiki","Wiki","WIKI","8AF2FF","5182F3",3)
	tile(right,"OpenPaidRoulette","Spin","GIRAR","F4A0FF","A05AF1",1)
	return play,wiki,left,right
end
return dock
