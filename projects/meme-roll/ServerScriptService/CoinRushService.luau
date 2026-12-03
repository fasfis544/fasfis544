--!strict
-- Evento "x5": cada 5 minutos las monedas del mapa valen 5 veces durante 1 minuto.
-- El servidor es el único dueño del reloj; el cliente solo lee los atributos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local INTERVAL = 300
local DURATION = 60
local MULTIPLIER = 5
-- Tope de espera por vuelta para que shutdown no deje un hilo dormido 5 minutos.
local SLEEP_SLICE = 1

local CoinRushService = {}

local running = false
local activeUntil = 0

local function publish(isActive: boolean, endsAt: number, nextAt: number)
	ReplicatedStorage:SetAttribute("CoinRushActive", isActive)
	ReplicatedStorage:SetAttribute("CoinRushEndsAt", endsAt)
	ReplicatedStorage:SetAttribute("CoinRushNextAt", nextAt)
end

-- Duerme hasta el instante pedido (hora de servidor). Devuelve false si se apagó.
local function sleepUntil(target: number): boolean
	while running do
		local remaining = target - Workspace:GetServerTimeNow()
		if remaining <= 0 then
			return true
		end
		task.wait(math.min(remaining, SLEEP_SLICE))
	end
	return false
end

local function runLoop()
	local nextStart = Workspace:GetServerTimeNow() + INTERVAL
	publish(false, 0, nextStart)
	while running do
		if not sleepUntil(nextStart) then
			break
		end
		activeUntil = Workspace:GetServerTimeNow() + DURATION
		publish(true, activeUntil, nextStart)
		if not sleepUntil(activeUntil) then
			break
		end
		activeUntil = 0
		nextStart += INTERVAL
		publish(false, 0, nextStart)
	end
end

-- Consulta autoritativa que usa la recogida de monedas.
function CoinRushService.isActive(): boolean
	return Workspace:GetServerTimeNow() < activeUntil
end

function CoinRushService.init()
	if running then
		return
	end
	running = true
	ReplicatedStorage:SetAttribute("CoinRushInterval", INTERVAL)
	ReplicatedStorage:SetAttribute("CoinRushDuration", DURATION)
	task.spawn(runLoop)
end

function CoinRushService.shutdown()
	running = false
	activeUntil = 0
	publish(false, 0, 0)
end

CoinRushService.MULTIPLIER = MULTIPLIER

return table.freeze(CoinRushService)
