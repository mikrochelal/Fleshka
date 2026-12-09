--!strict
-- Plays published animation clips on a jointed monster rig. Returns false whenever it
-- cannot (no Animator, no id yet), so the caller keeps using the procedural
-- Systems/AnimationController for that state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.MonsterAnimationConfig)

type Entry = { animator: Animator, tracks: { [string]: AnimationTrack }, current: AnimationTrack? }

local MonsterAnimator = {}

local entries: { [Model]: Entry } = {}

local function entryFor(model: Model): Entry?
	local e = entries[model]
	if e then
		return e
	end
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	if not animator then
		return nil
	end
	local created: Entry = { animator = animator, tracks = {}, current = nil }
	entries[model] = created
	model.Destroying:Connect(function()
		entries[model] = nil
	end)
	return created
end

-- True when this monster has at least one clip id filled in.
function MonsterAnimator.hasClips(monster: string): boolean
	local clips = Config.Clips[monster]
	if not clips then
		return false
	end
	for _, id in clips do
		if id ~= "" then
			return true
		end
	end
	return false
end

-- Plays the clip for an AnimationController state name. Returns true if a clip is playing.
function MonsterAnimator.setState(model: Model, monster: string, state: string): boolean
	local clipName = Config.StateToClip[state]
	local clips = Config.Clips[monster]
	local id = clipName and clips and clips[clipName]
	if not id or id == "" then
		MonsterAnimator.stop(model)
		return false
	end
	local e = entryFor(model)
	if not e then
		return false
	end
	local track = e.tracks[clipName :: string]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = e.animator:LoadAnimation(animation)
		loaded.Looped = clipName ~= "Vanish" and clipName ~= "Grab" and clipName ~= "Emerge"
		e.tracks[clipName :: string] = loaded
		track = loaded
	end
	if e.current == track and track.IsPlaying then
		return true
	end
	if e.current then
		e.current:Stop(Config.FadeSeconds)
	end
	track:Play(Config.FadeSeconds)
	e.current = track
	return true
end

function MonsterAnimator.stop(model: Model)
	local e = entries[model]
	if e and e.current then
		e.current:Stop(Config.FadeSeconds)
		e.current = nil
	end
end

return MonsterAnimator
