--!strict
-- Keep the Studio camera rig and animation. Supply the mix and fill light when
-- the older presentation does not include them. All changes are client-local.
local RS = game:GetService("ReplicatedStorage")
local Collection = game:GetService("CollectionService")
local Sounds = game:GetService("SoundService")
local C = require(RS.Config.FilmConfig)
local audio = require(RS.Config.AudioConfig).Opening
local voices: { [string]: string } = audio.VoiceId
local Finish = {}

local function track(name: string, id: string, gain: number): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = gain
	sound.SoundId = "rbxassetid://" .. id
	sound.Parent = Sounds
	return sound
end

local function follow(sound: Sound?, t: number)
	if not sound or not sound.IsLoaded or t < 0 or t >= sound.TimeLength then
		return
	end
	if not sound.IsPlaying then
		sound.TimePosition = t
		sound:Play()
	elseif math.abs(sound.TimePosition - t) > audio.Drift then
		sound.TimePosition = t
	end
end

local function support(): Part?
	for _, root in Collection:GetTagged(C.RootTag) do
		if root:IsA("Folder") and root:IsDescendantOf(workspace) then
			if root:FindFirstChild("FilmKey") then
				return nil
			end
			local part = Instance.new("Part")
			part.Name = "FilmKey"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Transparency = 1
			part.Size = Vector3.one * 0.1
			part.Parent = root
			return part
		end
	end
	return nil
end

function Finish.wrap(base: any, tl: any): any
	if tl.FilmId then
		return base
	end
	local view = table.clone(base)
	local fill: Part? = nil
	local light: PointLight? = nil
	local bed: Sound? = nil
	local voice: Sound? = nil
	local language = ""
	local function mix()
		if not bed then
			bed = track("StationMix", audio.FilmId, audio.FilmGain)
		end
		if language ~= tl.Language then
			language = tl.Language
			if voice then
				voice:Destroy()
			end
			voice = track("StationRadio", voices[language] or voices.en, audio.VoiceGain)
		end
	end
	function view.preloadList(): { Instance }
		local list = base.preloadList()
		mix()
		if bed then
			table.insert(list, bed)
		end
		if voice then
			table.insert(list, voice)
		end
		return list
	end
	function view.begin(calm: boolean)
		base.begin(calm)
		if fill then
			return
		end
		fill = support()
		if fill then
			local key = Instance.new("PointLight")
			key.Color = Color3.fromRGB(table.unpack(C.Key))
			key.Shadows = false
			key.Brightness = 0
			key.Parent = fill
			light = key
		end
		local sets = workspace:FindFirstChild("TLS_ClientSets")
		local face = sets and sets:FindFirstChild("ReceiverFace", true)
		if face and face:IsA("BasePart") then
			face.Color = Color3.fromRGB(table.unpack(C.Dial))
			if fill then
				require(script.Parent.FilmReceiver).detail(fill, face)
			end
		end
	end
	function view.space(name: string, t: number): CFrame
		if name == "Void" then
			return CFrame.new(table.unpack(C.RadioOrigin))
		end
		return base.space(name, t)
	end
	function view.update(t: number, previous: number)
		base.update(t, previous)
		mix()
		follow(bed, t)
		follow(voice, t)
		local camera = workspace.CurrentCamera
		if fill and light and camera then
			fill.CFrame = camera.CFrame * CFrame.new(-0.25, 0.42, 0.2)
			for _, frame in C.KeyFrames do
				if t < frame[1] then
					light.Brightness = frame[2]
					light.Range = frame[3]
					break
				end
			end
		end
	end
	function view.finish()
		if fill then
			fill:Destroy()
		end
		if voice then
			voice:Destroy()
		end
		if bed then
			bed:Destroy()
		end
		light, fill, voice, bed = nil, nil, nil, nil
		language = ""
		base.finish()
	end
	return view
end
return Finish
