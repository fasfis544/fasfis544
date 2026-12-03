--!strict
-- Insignias dibujadas en una cuadrícula. Cada tramo de color es un solo Frame.
-- No dependen de subidas, fuentes de emoji ni imágenes de terceros.
local art = {}
local ink = Color3.fromHex("201830")
local palette = {
	["#"]=ink, W=Color3.fromHex("FFF9DC"), Y=Color3.fromHex("FFDF51"),
	O=Color3.fromHex("F29A30"), R=Color3.fromHex("FF4561"), B=Color3.fromHex("488DFF"),
	C=Color3.fromHex("70F5ED"), P=Color3.fromHex("AD66F9"), G=Color3.fromHex("58DD76"),
	D=Color3.fromHex("574477"), T=Color3.fromHex("13A7A7"),
} :: {[string]: Color3}
local sprites: {[string]: {string}} = {
	Play={
		"................",".....###........","....#WWY##......","....#WYYY##.....",
		"....#WYYYYY##...","....#WYYYYYYY#..","....#WYYYYYYYY#.","....#WYYYYYYYYY#",
		"....#WYYYYYYYOO#","....#WYYYYYOO##.","....#WYYYOO##...","....#WYOO##.....",
		"....#OO##.......",".....##.........","................","................",
	},
	Shop={
		"................","...##########...","..#RRWWRRWWRR#..","..#RRWWRRWWRR#..",
		".#RRWWWRRWWWRR#.",".#RRWWWRRWWWRR#.",".#RRWWWRRWWWRR#.",".##############.",
		"..#YWWWWYYWWW#..","..#YCCCDY#TTT#..","..#YCCCDY#TCT#..","..#YDDDDY#TTT#..",
		"..#YYYYYY#TTT#..","..#OOOOOO#TTT#..",".##############.","................",
	},
	Wiki={
		"................","....##########..","...#PPPPPPPPP#..","..#PWWWWWWWW##..",
		"..###########D#.","..#CBBBBBBBB#D#.","..#CBBCWBBBB#D#.","..#CBBWWWBBB#D#.",
		"..#CBWWYWWBB#D#.","..#CBBWWWBBB#D#.","..#CBBBWBBBB#D#.","..#CBBBBBBBB#D#.",
		"..#CBBBBBBBB#D#.","..###########D#.","...#WWWWWWWWW#..","....#########...",
	},
}
local wheelColors = {"R","O","Y","G","C","B","P","W"}
local function wheel(x: number,y: number): string
	local dx,dy=x-16.5,y-17.5
	local r=math.sqrt(dx*dx+dy*dy)
	if y<=9 and math.abs(dx)<=(9-y)*.62 then
		return if y<3 or math.abs(dx)>(8-y)*.62 then "#" else "R"
	end
	if r>14 then return "." end
	if r>12.8 or (r>10.9 and r<11.7) then return "#" end
	if r>=11.7 or r<2.4 then return "Y" end
	if r<3.6 then return "#" end
	local sector=(math.atan2(dy,dx)/math.pi*4+8)%8
	return if sector%1<.09 then "#" else wheelColors[math.floor(sector)+1]
end
function art.draw(parent: GuiObject, key: string)
	local rows=sprites[key]
	local size=if key=="Spin" then 32 else 16
	local icon=Instance.new("Frame")
	icon.Name="PixelArt"
	icon.AnchorPoint=Vector2.new(.5,0)
	icon.Position,icon.Size=UDim2.fromScale(.5,.04),UDim2.fromScale(.64,.64)
	icon.BackgroundTransparency,icon.ZIndex,icon.Parent=1,5,parent
	local function pixel(x: number,y: number): string
		if x>size then return "." end
		return if key=="Spin" then wheel(x,y) else string.sub(rows[y],x,x)
	end
	for y=1,size do
		local start=1
		while start<=size do
			local color=pixel(start,y)
			local stop=start+1
			while stop<=size and pixel(stop,y)==color do stop+=1 end
			if palette[color] then
				local run=Instance.new("Frame")
				run.BorderSizePixel,run.BackgroundColor3=0,palette[color]
				run.Position=UDim2.fromScale((start-1)/size,(y-1)/size)
				run.Size=UDim2.new((stop-start)/size,0,1/size,0)
				run.ZIndex,run.Parent=5,icon
			end
			start=stop
		end
	end
end
return art
