--!strict
-- Guardamos solo campos modificados: una lectura fallida no pisa datos anteriores.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local config = require(ReplicatedStorage.AudioConfig)
local store = DataStoreService:GetDataStore("AudioPreferences_v1", if RunService:IsStudio() then "Studio" else "Live")
local remote = Instance.new("RemoteEvent")
remote.Name, remote.Parent = "AudioPreferenceChange", ReplicatedStorage
type Value = number | boolean
type Fields = {[string]: Value}
type Session = {dirty: Fields, ready: boolean, saving: boolean, last: number}
local defaults: Fields = {MusicVolume=config.defaultMusic, EffectsVolume=config.defaultEffects, MusicMuted=false, EffectsMuted=false}
local sessions: {[Player]: Session} = {}
local function valid(key: string, value: any): boolean
	if typeof(defaults[key]) == "number" then return typeof(value) == "number" and value >= 0 and value <= 1 end
	return typeof(defaults[key]) == "boolean" and typeof(value) == "boolean"
end
local function retry(callback: () -> any): (boolean, any)
	local failure: any = nil
	for attempt=1,3 do
		local ok, value = pcall(callback)
		if ok then return true, value end
		failure = value
		if attempt < 3 then task.wait(attempt) end
	end
	return false, failure
end
local function load(player: Player)
	if sessions[player] then return end
	local session: Session = {dirty={}, ready=false, saving=false, last=-math.huge}
	sessions[player] = session
	local ok, data = retry(function() return store:GetAsync(tostring(player.UserId)) end)
	if sessions[player] ~= session or player.Parent ~= Players then return end
	if not ok then warn("Audio: lectura no disponible; se usan los valores iniciales.", data) end
	for key, fallback in defaults do
		local value = if ok and typeof(data) == "table" then data[key] else nil
		player:SetAttribute(key, if valid(key,value) then value else fallback)
	end
	session.ready = true
	player:SetAttribute("AudioPreferencesReady",true)
end
local function save(player: Player, session: Session)
	while session.saving do task.wait(.1) end
	if not next(session.dirty) then return end
	session.saving = true
	local changes = session.dirty
	session.dirty = {}
	local ok, err = retry(function()
		return store:UpdateAsync(tostring(player.UserId),function(old)
			local merged: Fields = if typeof(old) == "table" then table.clone(old) else {}
			for key,value in changes do merged[key] = value end
			return merged
		end)
	end)
	if not ok then
		warn("Audio: no se pudieron guardar las preferencias.",err)
		for key,value in changes do
			if session.dirty[key] == nil then session.dirty[key] = value end
		end
	end
	session.saving = false
end
remote.OnServerEvent:Connect(function(player: Player, patch: unknown)
	local session = sessions[player]
	if not session or not session.ready or player.Parent ~= Players or typeof(patch) ~= "table" then return end
	local now = os.clock()
	if now-session.last < .1 then return end
	session.last = now
	local count = 0
	local changes: Fields = {}
	for key, value in patch do
		count += 1
		if count > 4 or typeof(key) ~= "string" or not valid(key,value) then return end
		changes[key] = value :: Value
	end
	for key, value in changes do
		if player:GetAttribute(key) ~= value then
			player:SetAttribute(key,value)
			session.dirty[key] = value
		end
	end
end)
Players.PlayerAdded:Connect(load)
for _, player in Players:GetPlayers() do task.spawn(load,player) end
Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then session.ready = false; save(player,session); sessions[player] = nil end
end)
task.spawn(function()
	while script.Parent do
		task.wait(30)
		for player, session in sessions do
			if not session.saving and next(session.dirty) then task.spawn(save,player,session) end
		end
	end
end)
game:BindToClose(function()
	local pending = 0
	for player,session in sessions do
		pending += 1
		task.spawn(function() save(player,session); pending -= 1 end)
	end
	while pending > 0 do task.wait(.1) end
end)
