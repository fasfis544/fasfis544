--!strict
local Workspace = game:GetService("Workspace")
local arena = Workspace:WaitForChild("AnimeDraftGrassArena")
type Reservation = { model: Model, first: Player, second: Player? }
local byMatch: { [string]: Reservation } = {}
local byPlayer: { [Player]: Seat } = {}
local occupied: { [Model]: boolean } = {}
local tables = {}

for _, model in arena:GetChildren() do
	if model:IsA("Model") and model.Name:match("^Mesa%d+$") then
		local seats: { Seat } = {}
		for _, item in model:GetDescendants() do
			if item:IsA("Seat") then table.insert(seats, item) end
		end
		if #seats == 2 then tables[model] = seats end
	end
end

local reservations = {}

local function available(seat: Seat, player: Player?): boolean
	local occupant = seat.Occupant
	return seat.Parent ~= nil and not seat.Disabled and
		(occupant == nil or (player ~= nil and occupant.Parent == player.Character))
end

function reservations.reserve(id: string, first: Player, second: Player?, preferred: string?): boolean
	if byMatch[id] or byPlayer[first] or (second and byPlayer[second]) then return false end
	local bestModel: Model? = nil
	local firstSeat: Seat?, secondSeat: Seat?
	local origin = if first.Character then first.Character:GetPivot().Position else Vector3.zero
	local closest = math.huge
	for model, seats in tables do
		if occupied[model] or (preferred and model.Name ~= preferred) then continue end
		local a, b = seats[1], seats[2]
		if not (available(a, first) and available(b, second)) then a, b = b, a end
		local distance = (a.Position - origin).Magnitude
		if distance < closest and available(a, first) and available(b, second) then
			closest, bestModel, firstSeat, secondSeat = distance, model, a, b
		end
	end
	if not bestModel or not firstSeat or not secondSeat then return false end
	occupied[bestModel] = true
	byMatch[id] = { model = bestModel, first = first, second = second }
	byPlayer[first] = firstSeat
	if second then byPlayer[second] = secondSeat end
	return true
end

function reservations.seatFor(player: Player): Seat?
	return byPlayer[player]
end

function reservations.release(id: string)
	local entry = byMatch[id]
	if not entry then return end
	byMatch[id], occupied[entry.model], byPlayer[entry.first] = nil, nil, nil
	if entry.second then byPlayer[entry.second] = nil end
end

return reservations
