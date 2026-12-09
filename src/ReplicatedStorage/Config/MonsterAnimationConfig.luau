--!strict
-- Animation asset ids for the jointed monster rigs. An empty id means "not made yet": the
-- monster then keeps the procedural Systems/AnimationController for that state.
-- Never invent ids: publish the animation from the Animation Editor and paste the id here,
-- then add it to ASSET_MANIFEST.md.

local MonsterAnimationConfig = {}

-- AnimationController state name -> clip name below.
MonsterAnimationConfig.StateToClip = {
	Idle = "Idle",
	HeavyIdle = "Idle",
	Observing = "Observe",
	Listening = "Listen",
	Ambush = "Observe",
	Alert = "Alert",
	Walking = "Walk",
	Patrolling = "Walk",
	Investigating = "Walk",
	Crawling = "Walk",
	Searching = "Search",
	Running = "Run",
	Pursuing = "Run",
	FastCrawling = "Run",
	Emerging = "Emerge",
	Disappearing = "Vanish",
}

MonsterAnimationConfig.FadeSeconds = 0.25

MonsterAnimationConfig.Clips = {
	Copy = { Idle = "", Observe = "", Walk = "", Search = "", Run = "", Vanish = "", Grab = "" },
	Listener = { Idle = "", Listen = "", Walk = "", Search = "", Run = "", Vanish = "", Grab = "" },
	Crawler = {
		Idle = "",
		Observe = "",
		Walk = "",
		Search = "",
		Run = "",
		Emerge = "",
		Vanish = "",
		Grab = "",
	},
	Warden = { Idle = "", Alert = "", Walk = "", Search = "", Run = "", Vanish = "", Grab = "" },
} :: { [string]: { [string]: string } }

return MonsterAnimationConfig
