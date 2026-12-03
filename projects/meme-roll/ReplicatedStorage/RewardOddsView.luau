--!strict
local RewardOddsView = {}
type Row = { id: string, name: string, rarity: string, chance: number }

local rarityNames: { [string]: string } = { Common = "Común", Rare = "Raro", Epic = "Épico", Legendary = "Legendario", Mythic = "Mítico" }
local textColor = Color3.fromRGB(239, 244, 255)
local muted = Color3.fromRGB(169, 185, 207)

function RewardOddsView.mount(parent: GuiObject, zIndex: number, rowHeight: number, compare: boolean): ({ Row }?, { Row }?) -> ()
	local function caption(container: GuiObject, name: string, value: string, x: number, width: number, align: Enum.TextXAlignment): TextLabel
		local text = Instance.new("TextLabel")
		text.Name = name
		text.Position = UDim2.fromScale(x, 0)
		text.Size = UDim2.fromScale(width, 1)
		text.BackgroundTransparency, text.TextColor3 = 1, textColor
		text.TextSize, text.Font = math.floor(rowHeight * 0.54), Enum.Font.GothamBold
		text.TextXAlignment, text.TextTruncate = align, Enum.TextTruncate.AtEnd
		text.Text, text.ZIndex, text.Parent = value, zIndex + 1, container
		return text
	end
	local columns = Instance.new("Frame")
	columns.Name, columns.Position = "Columns", UDim2.fromOffset(12, 43)
	columns.Size, columns.BackgroundColor3 = UDim2.new(1, -24, 0, rowHeight), Color3.fromRGB(35, 47, 67)
	columns.BorderSizePixel, columns.ZIndex, columns.Parent = 0, zIndex, parent
	caption(columns, "Meme", "MEME · RAREZA", 0.02, 0.59, Enum.TextXAlignment.Left)
	if compare then
		caption(columns, "Base", "SIN AMULETO", 0.62, 0.17, Enum.TextXAlignment.Right)
		caption(columns, "Luck", "CON AMULETO", 0.80, 0.17, Enum.TextXAlignment.Right)
	else
		caption(columns, "Chance", "PROBABILIDAD", 0.70, 0.27, Enum.TextXAlignment.Right)
	end
	local list = Instance.new("ScrollingFrame")
	list.Name, list.Position = "Outcomes", UDim2.fromOffset(12, 43 + rowHeight)
	list.Size, list.CanvasSize = UDim2.new(1, -24, 1, -79 - rowHeight), UDim2.new()
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.AutomaticCanvasSize, list.ScrollingDirection = Enum.AutomaticSize.Y, Enum.ScrollingDirection.Y
	list.ScrollBarThickness, list.ZIndex, list.Parent = 6, zIndex, parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder, layout.Parent = Enum.SortOrder.LayoutOrder, list
	local footer = Instance.new("TextLabel")
	footer.Name, footer.Position = "OddsNote", UDim2.new(0, 12, 1, -34)
	footer.Size, footer.BackgroundTransparency = UDim2.new(1, -24, 0, 30), 1
	footer.Font, footer.TextSize, footer.TextColor3 = Enum.Font.Gotham, math.floor(rowHeight * 0.47), muted
	footer.TextWrapped, footer.ZIndex, footer.Parent = true, zIndex, parent
	return function(rows: { Row }?, alternate: { Row }?)
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then child:Destroy() end
		end
		list.CanvasPosition = Vector2.zero
		footer.Text = if rows then "Probabilidades redondeadas; la suma mostrada puede no ser exactamente 100 %." else "No se pudieron cargar las probabilidades. Volvé a abrir los detalles."
		if not rows then return end
		local byId: { [string]: number } = {}
		if alternate then
			for _, entry in alternate do byId[entry.id] = entry.chance end
		end
		for index, entry in rows do
			local row = Instance.new("Frame")
			row.Name, row.LayoutOrder = entry.id, index
			row.Size, row.BackgroundColor3 = UDim2.new(1, -8, 0, rowHeight), Color3.fromRGB(25, 35, 53)
			row.BackgroundTransparency = if index % 2 == 0 then 0 else 0.35
			row.BorderSizePixel, row.ZIndex, row.Parent = 0, zIndex, list
			caption(row, "Meme", entry.name .. " · " .. (rarityNames[entry.rarity] or entry.rarity), 0.02, if compare then 0.59 else 0.67, Enum.TextXAlignment.Left)
			caption(row, "Chance", string.format("%.5f %%", entry.chance), if compare then 0.62 else 0.71, if compare then 0.17 else 0.26, Enum.TextXAlignment.Right)
			if compare then
				caption(row, "Luck", string.format("%.5f %%", byId[entry.id] or 0), 0.80, 0.17, Enum.TextXAlignment.Right)
			end
		end
	end
end

return table.freeze(RewardOddsView)
