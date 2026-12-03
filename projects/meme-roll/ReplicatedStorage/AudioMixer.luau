--!strict
-- Singleton local. Una voz por efecto: ni el spam ni las reaperturas crean Sounds.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local config = require(ReplicatedStorage.AudioConfig)
assert(RunService:IsClient(), "AudioMixer solo se usa en el cliente")
local player = Players.LocalPlayer
local root = Instance.new("Folder")
root.Name, root.Parent = "MemeDraftAudio", SoundService
local function group(name: string): SoundGroup
	local bus = Instance.new("SoundGroup")
	bus.Name, bus.Parent = name, root
	return bus
end
local music, sfx, ui = group("Music"), group("SFX"), group("UI")
local mixer = {}
local sounds: {[string]: Sound} = {}
local random = Random.new()
local impactTween: Tween? = nil
local impactVoice: Sound? = nil
local uiKeys: {[string]: boolean} = { Click=true, Hover=true, Open=true, Close=true, Purchase=true, Error=true }
local connections: {RBXScriptConnection} = {}
local last: {[string]: number} = {}

local function volume(attribute: string, default: number): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then math.clamp(value,0,1) else default
end
local function refresh()
	music.Volume = if player:GetAttribute("MusicMuted") then 0 else volume("MusicVolume",config.defaultMusic)
	local level = if player:GetAttribute("EffectsMuted") then 0 else volume("EffectsVolume",config.defaultEffects)
	sfx.Volume, ui.Volume = level, level
end
refresh()
for _, key in {"MusicVolume","EffectsVolume","MusicMuted","EffectsMuted"} do
	table.insert(connections, player:GetAttributeChangedSignal(key):Connect(refresh))
end
function mixer.make(spec: config.Clip, bus: SoundGroup): Sound?
	-- Los archivos locales de prueba solo son válidos en la sesión de Studio.
	local id = if spec.id > 0 then "rbxassetid://" .. tostring(spec.id) else nil
	if id == nil and RunService:IsStudio() then
		local preview = ReplicatedStorage.AudioConfig:GetAttribute("Preview_" .. spec.name)
		if typeof(preview) == "string" and string.match(preview,"^rbxtemp://") then id = preview end
	end
	if not id then return nil end
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId = spec.name, id
	sound.Volume, sound.SoundGroup, sound.Parent = spec.volume, bus, root
	return sound
end
function mixer.preload(list: {Instance})
	if #list == 0 then return end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(list, function(id, status)
				if status ~= Enum.AssetFetchStatus.Success then warn("Audio no disponible:", id, status.Name) end
			end)
		end)
		if not ok then warn("Falló la precarga de audio:", err) end
	end)
end
local preload: {Instance} = {}
for key, spec in config.effects do
	local sound = mixer.make(spec, if uiKeys[key] then ui else sfx)
	if sound then sounds[key] = sound; table.insert(preload,sound) end
end
mixer.preload(preload)
mixer.music = music
function mixer.play(key: string)
	local sound = sounds[key]
	if not sound or not sound.IsLoaded or sound.SoundGroup == nil or sound.SoundGroup.Volume <= 0 then return end
	local now = os.clock()
	local cooldown = if key == "Tick" then 0.052 elseif key == "Hover" then 0.09 else 0.12
	if now - (last[key] or -math.huge) < cooldown then return end
	last[key] = now
	sound.PlaybackSpeed = if key == "Tick" or key == "Hover" or key == "Click"
		then random:NextNumber(1-config.pitchSpread,1+config.pitchSpread) else 1
	sound.TimePosition = 0
	sound:Play()
end
function mixer.reward(rarity: string)
	if not config.effects[rarity] then return end
	if impactTween then impactTween:Cancel(); impactTween = nil end
	if impactVoice then
		local previous = impactVoice
		for key, voice in sounds do
			if voice == previous then previous.Volume = config.effects[key].volume; break end
		end
		impactVoice = nil
	end
	if rarity == "Legendary" or rarity == "Mythic" then
		mixer.play("Impact")
		local voice = sounds[rarity]
		if voice then
			local base = config.effects[rarity].volume
			voice.Volume = base * config.impactBoost
			impactVoice = voice
			local fade = TweenService:Create(voice,TweenInfo.new(config.boostSeconds),{Volume=base})
			impactTween = fade
			fade:Play()
		end
	end
	mixer.play(rarity)
end
-- El puntero cruza celdas reales del tween; al frenarse la tira se espacian los tics.
function mixer.follow(strip: Frame, width: number, cell: number, tween: Tween, visible: () -> boolean)
	local function index(): number
		return math.floor((width/2-strip.Position.X.Offset)/cell)
	end
	local old = index()
	local connection = strip:GetPropertyChangedSignal("Position"):Connect(function()
		local nextIndex = index()
		if nextIndex ~= old and visible() then mixer.play("Tick") end
		old = nextIndex
	end)
	tween.Completed:Once(function() connection:Disconnect() end)
end
script.Destroying:Once(function()
	for _, c in connections do c:Disconnect() end
	if impactTween then impactTween:Cancel() end
	root:Destroy()
end)
return mixer
