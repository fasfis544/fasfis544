--!strict
-- Solo se cambia de pista si la de destino ya cargó. Un ID fallido no corta el lobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local config = require(ReplicatedStorage.AudioConfig)
local mixer = require(ReplicatedStorage.AudioMixer)
type Track = { sound: Sound, level: number }
local preload: {Instance} = {}
local function tracks(list: {config.Clip}): {Track}
	local result: {Track} = {}
	for _, spec in list do
		local sound = mixer.make(spec, mixer.music)
		if sound then
			sound.Volume, sound.Looped = 0, true
			table.insert(result,{sound=sound,level=spec.volume})
			table.insert(preload,sound)
		end
	end
	return result
end
local normal, event = tracks(config.normal), tracks(config.event)
if #preload == 0 then return end
local active: Track? = nil
local fades: {[Sound]: Tween} = {}
local function fade(sound: Sound, target: number, duration: number)
	if fades[sound] then fades[sound]:Cancel() end
	local tween = TweenService:Create(sound,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Volume=target})
	fades[sound] = tween
	tween.Completed:Once(function(state)
		if fades[sound] ~= tween then return end
		fades[sound] = nil
		if target == 0 and state == Enum.PlaybackState.Completed and (not active or active.sound ~= sound) then
			sound:Stop()
		end
	end)
	tween:Play()
end
local function switch(nextTrack: Track)
	local old = active
	active = nextTrack
	local seconds = math.min(config.fadeSeconds, nextTrack.sound.TimeLength/3)
	if old then fade(old.sound,0,seconds) end
	if not nextTrack.sound.IsPlaying then nextTrack.sound.Volume = 0; nextTrack.sound:Play() end
	fade(nextTrack.sound,nextTrack.level,seconds)
end
local function pick(list: {Track}, after: number): Track?
	for n=1,#list do
		local track = list[(after+n-1)%#list+1]
		if track.sound.IsLoaded and track.sound.TimeLength > 0 then return track end
	end
	return nil
end
local function update()
	local list = if ReplicatedStorage:GetAttribute(config.eventAttribute) == true then event else normal
	if not pick(list,0) then list = normal end
	local current = active
	local index = if current then table.find(list,current) else nil
	if not current or not index then
		local nextTrack = pick(list,0)
		if nextTrack then switch(nextTrack) end
	elseif current.sound.TimeLength-current.sound.TimePosition <= math.min(config.fadeSeconds,current.sound.TimeLength/3) then
		local nextTrack = pick(list,index)
		if nextTrack and nextTrack ~= current then switch(nextTrack) end
	end
end
mixer.preload(preload)
local elapsed = 0
local step = RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.1 then elapsed = 0; update() end
end)
local changed = ReplicatedStorage:GetAttributeChangedSignal(config.eventAttribute):Connect(update)
script.Destroying:Once(function()
	step:Disconnect(); changed:Disconnect()
	for _, tween in fades do tween:Cancel() end
	for _, sound in preload do sound:Destroy() end
end)
