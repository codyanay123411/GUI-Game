--!strict
-- Every sound the game makes is played here, so the same rules hold everywhere:
-- variation, a least gap per sound, big sounds first, and a cap on sounds at once.
-- Built on Roblox's audio objects (AudioPlayer, Wire, AudioFader), so sound placed in the 3D world can join later.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Catalog = require(script.Parent.Parent.Config.SoundCatalog)
local Theme = require(script.Parent.PrototypeGuiTheme)

export type Levels = { music: number, effects: number, interface: number, muted: boolean }
type Variant = { player: AudioPlayer, from: number, to: number? }
type Voice = { player: AudioPlayer, rank: number, startedAt: number, endsAt: number }
type Track = { player: AudioPlayer, fader: AudioFader, handed: boolean, playing: boolean, startedAt: number }
type Bed = { players: { AudioPlayer }, target: number, now: number, base: number, overlap: number?, active: number }

local Sounds = {}
-- key, whether it played, and why not. Music changes arrive as "Music:<state>".
Sounds.Played = Instance.new("BindableEvent")
Sounds.LevelsChanged = Instance.new("BindableEvent")

local MUSIC_FADE = 4
local MUSIC_OVERLAP = 2
local DUCK = 0.35
local started = false
local folder: Folder
local faders: { [string]: AudioFader } = {}
local variants: { [string]: { Variant } } = {}
local lastAt: { [string]: number } = {}
local lastPick: { [string]: number } = {}
local voices: { Voice } = {}
local levels: Levels = table.clone(Catalog.Defaults)
local phone = false
local bigUntil = 0
local duckUntil = 0
local musicState = "Off"
local musicScale = 1
local musicToken = 0
local track: Track? = nil
local lastTrack: { [string]: number } = {}
local beds: { [string]: Bed } = {}
local random = Random.new()

local function wire(from: Instance, to: Instance)
	local item = Instance.new("Wire")
	item.SourceInstance = from
	item.TargetInstance = to
	item.Parent = from
end

local function newFader(name: string, to: Instance): AudioFader
	local item = Instance.new("AudioFader")
	item.Name = name
	item.Parent = folder
	wire(item, to)
	return item
end

local function newPlayer(name: string, id: string, to: Instance): AudioPlayer
	local item = Instance.new("AudioPlayer")
	item.Name = name
	item.Asset = "rbxassetid://" .. id
	item.Parent = folder
	wire(item, to)
	return item
end

local function fade(item: AudioFader, volume: number, seconds: number)
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = volume }):Play()
end

local function applyLevels()
	local settings = Theme.Presentation
	local quiet = if phone then Catalog.PhoneQuiet else 1
	faders.Master.Volume = if levels.muted then 0 else 1
	faders.Music.Volume = levels.music * quiet
	faders.Ambience.Volume = levels.effects * quiet
	faders.Effects.Volume = levels.effects
	-- The server-wide interface settings still apply on top of the player's own slider.
	faders.Interface.Volume = if settings.InterfaceSoundsEnabled then levels.interface * math.min(1, settings.MasterUIVolume * 2) else 0
end

-- Big moments lower the music so they land.
local function duck(seconds: number)
	duckUntil = math.max(duckUntil, os.clock() + seconds)
	fade(faders.Duck, DUCK, 0.25)
	task.delay(seconds, function()
		if os.clock() >= duckUntil - 0.05 then fade(faders.Duck, 1, 1.2) end
	end)
end

local function startTrack(state: string, seconds: number)
	local ids = Catalog.Music[state]
	if not ids or #ids == 0 then return end
	local index = random:NextInteger(1, #ids)
	if #ids > 1 and index == lastTrack[state] then index = index % #ids + 1 end
	lastTrack[state] = index
	local own = newFader("Track", faders.Music)
	own.Volume = 0
	local item = newPlayer("Music" .. state, ids[index], own)
	item.Volume = Catalog.MusicVolume
	fade(own, musicScale, seconds)
	track = { player = item, fader = own, handed = false, playing = false, startedAt = os.clock() }
end

local function remove(old: Track)
	old.player:Destroy()
	old.fader:Destroy()
end

local function stepMusic()
	local current = track
	if not current then return end
	local item = current.player
	if not current.playing then
		if item.IsReady then item:Play(); current.playing = true; current.startedAt = os.clock() end
		return
	end
	local length = item.TimeLength
	if not current.handed and musicState ~= "Calm" and length > 0 and item.TimePosition >= length - MUSIC_OVERLAP then
		-- War and final music: the next track comes in over the tail of this one.
		current.handed = true
		startTrack(musicState, MUSIC_OVERLAP)
		task.delay(MUSIC_OVERLAP + 1, remove, current)
	elseif not item.IsPlaying and os.clock() - current.startedAt > 1 then
		track = nil
		remove(current)
		if musicState ~= "Calm" then return end
		-- Calm music: a stretch of silence, then again.
		local token = musicToken
		task.delay(random:NextNumber(Catalog.CalmGap.Min, Catalog.CalmGap.Max), function()
			if token == musicToken and track == nil then startTrack("Calm", 0.5) end
		end)
	end
end

local function stepBeds(dt: number)
	for _, bed in beds do
		if bed.now ~= bed.target then
			local change = math.clamp(bed.target - bed.now, -dt / 2, dt / 2)
			bed.now += change
		end
		local on = bed.now > 0.005
		local overlap = bed.overlap
		if not overlap then
			local item = bed.players[1]
			item.Volume = bed.base * bed.now
			if on and not item.IsPlaying and item.IsReady then item:Play() elseif not on and item.IsPlaying then item:Stop() end
			continue
		end
		-- A recording that fades at its ends: two players take turns and overlap.
		local first, second = bed.players[bed.active], bed.players[3 - bed.active]
		if not on then
			if first.IsPlaying then first:Stop() end
			if second.IsPlaying then second:Stop() end
			continue
		end
		if not first.IsPlaying and not second.IsPlaying and first.IsReady then first.TimePosition = 0; first:Play() end
		for _, item in bed.players do
			local length, at = item.TimeLength, item.TimePosition
			local gain = if item.IsPlaying and length > 0 then math.clamp(math.min(at, length - at) / overlap, 0, 1) else 0
			item.Volume = bed.base * bed.now * gain
		end
		if first.IsPlaying and first.TimeLength > 0 and first.TimePosition >= first.TimeLength - overlap and not second.IsPlaying then
			second.TimePosition = 0
			second:Play()
			bed.active = 3 - bed.active
		end
	end
end

function Sounds.Start()
	if started then return end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	folder.Parent = SoundService
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	faders.Master = newFader("Master", output)
	faders.Duck = newFader("Duck", faders.Master)
	faders.Music = newFader("Music", faders.Duck)
	for _, name in { "Ambience", "Effects", "Interface" } do faders[name] = newFader(name, faders.Master) end
	for key, entry in Catalog.Events do
		local list: { Variant } = {}
		for _, id in entry.ids do
			for _, region in entry.regions or { { 0 } } do
				local item = newPlayer(key, id, faders[entry.group])
				if #region > 1 or region[1] > 0 then item.PlaybackRegion = NumberRange.new(region[1], region[2] or 60000) end
				table.insert(list, { player = item, from = region[1], to = region[2] })
			end
		end
		variants[key] = list
	end
	for name, bed in Catalog.Ambience do
		local players = {}
		for _ = 1, if bed.overlap then 2 else 1 do
			local item = newPlayer("Ambience" .. name, bed.id, faders.Ambience)
			item.Volume = 0
			item.Looping = bed.overlap == nil
			table.insert(players, item)
		end
		beds[name] = { players = players, target = 0, now = 0, base = bed.volume, overlap = bed.overlap, active = 1 }
	end
	Theme.PresentationChanged.Event:Connect(applyLevels)
	applyLevels()
	RunService.Heartbeat:Connect(function(dt)
		stepMusic()
		stepBeds(dt)
	end)
end

-- Plays the sound for one game event, if the rules allow it now. `force` skips only the gap, for the sound check.
function Sounds.Play(key: string, force: boolean?): boolean
	if not started then Sounds.Start() end
	local entry = Catalog.Events[key]
	local list = variants[key]
	if not entry or not list then return false end
	local function skip(why: string): boolean
		Sounds.Played:Fire(key, false, why)
		return false
	end
	if #list == 0 then return skip("no sound yet") end
	if entry.notice and not Theme.Presentation.NotificationSoundsEnabled then return skip("notices off") end
	local now = os.clock()
	if not force and now - (lastAt[key] or -math.huge) < entry.gap then return skip("too soon") end
	if not force and entry.rank == 1 and entry.group == "Effects" and now < bigUntil then return skip("behind a big sound") end
	for index = #voices, 1, -1 do
		local voice = voices[index]
		if now >= voice.endsAt or (not voice.player.IsPlaying and now - voice.startedAt > 0.3) then table.remove(voices, index) end
	end
	local pick = random:NextInteger(1, #list)
	if #list > 1 and pick == lastPick[key] then pick = pick % #list + 1 end
	local variant = list[pick]
	local item = variant.player
	if not item.IsReady then return skip("still loading") end
	for index = #voices, 1, -1 do
		if voices[index].player == item then table.remove(voices, index) end
	end
	if #voices >= (if phone then Catalog.Voices.phone else Catalog.Voices.other) then
		-- Full: the quietest, oldest sound makes room, unless this one matters less.
		local weakest = 1
		for index, voice in voices do
			local other = voices[weakest]
			if voice.rank < other.rank or (voice.rank == other.rank and voice.startedAt < other.startedAt) then weakest = index end
		end
		if voices[weakest].rank > entry.rank then return skip("too many sounds") end
		voices[weakest].player:Stop()
		table.remove(voices, weakest)
	end
	lastAt[key], lastPick[key] = now, pick
	local speed = (entry.speed or 1) * (1 + random:NextNumber(-1, 1) * (entry.pitch or 0))
	item.PlaybackSpeed = speed
	item.Volume = math.clamp(entry.volume * (1 + random:NextNumber(-0.08, 0.08)), 0, 3)
	item.TimePosition = variant.from
	item:Play()
	local length = ((variant.to or item.TimeLength) - variant.from) / speed
	table.insert(voices, { player = item, rank = entry.rank, startedAt = now, endsAt = now + length + 0.1 })
	if entry.rank >= 3 then
		bigUntil = now + math.min(length, 4)
		duck(length)
	end
	Sounds.Played:Fire(key, true)
	return true
end

-- Calm, War, Final or Off. A change crossfades; `scale` lowers it (the lobby and waiting room).
function Sounds.SetMusic(state: string, scale: number?)
	if not started then Sounds.Start() end
	local wanted = scale or 1
	if state == musicState then
		if wanted ~= musicScale then
			musicScale = wanted
			if track then fade(track.fader, wanted, 1) end
		end
		return
	end
	musicState, musicScale = state, wanted
	musicToken += 1
	local old = track
	if old then
		track = nil
		fade(old.fader, 0, MUSIC_FADE)
		task.delay(MUSIC_FADE + 0.1, remove, old)
	end
	if state ~= "Off" then startTrack(state, MUSIC_FADE) end
	Sounds.Played:Fire("Music:" .. state, true)
end

function Sounds.MusicState(): string return musicState end

-- How much of each ambience bed to mix in, 0 to 1. Beds left out fade away.
function Sounds.SetAmbience(mix: { [string]: number })
	if not started then Sounds.Start() end
	for name, bed in beds do bed.target = math.clamp(mix[name] or 0, 0, 1) end
end

function Sounds.Ambience(): { [string]: number }
	local out = {}
	for name, bed in beds do out[name] = bed.target end
	return out
end

function Sounds.Levels(): Levels return table.clone(levels) end

function Sounds.SetLevels(wanted: Levels)
	if not started then Sounds.Start() end
	levels = {
		music = math.clamp(wanted.music, 0, 1),
		effects = math.clamp(wanted.effects, 0, 1),
		interface = math.clamp(wanted.interface, 0, 1),
		muted = wanted.muted == true,
	}
	applyLevels()
	Sounds.LevelsChanged:Fire()
end

function Sounds.SetPhone(isPhone: boolean)
	if not started then Sounds.Start() end
	phone = isPhone
	applyLevels()
end

function Sounds.IsPhone(): boolean return phone end

return Sounds
