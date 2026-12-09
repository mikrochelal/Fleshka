--!strict
-- Tunables for Systems/MonsterDirector: the shared "clue board" that lets the monsters act
-- as one mind. The director only suggests targets; each monster's own AI still applies the
-- fairness rules (warning before pursuit, no spawn in sight, cooldowns, sprint > speed).

local MonsterDirectorConfig = {}

MonsterDirectorConfig.TickSeconds = 1.0

-- Clue board
MonsterDirectorConfig.ClueHalfLife = 12 -- seconds for a clue to lose half its strength
MonsterDirectorConfig.ClueMinStrength = 0.05 -- weaker clues are forgotten
MonsterDirectorConfig.ClueMergeRadius = 12 -- studs: same-kind clues closer than this merge
MonsterDirectorConfig.MaxClues = 32
MonsterDirectorConfig.ListenerBoost = 1.5 -- what the Listener hears counts this much more

-- Orders
MonsterDirectorConfig.OrderCooldown = 8 -- seconds between orders to the same monster
MonsterDirectorConfig.ListenerThreshold = 0.25
MonsterDirectorConfig.WardenThreshold = 0.6
MonsterDirectorConfig.WardenRange = 160

-- Crawler cuts the group off at a vent ahead of where it is heading.
MonsterDirectorConfig.CrawlerLead = 40 -- studs ahead of the group
MonsterDirectorConfig.CrawlerMinPlayerDistance = 30 -- never pick a vent closer than this to a player
MonsterDirectorConfig.VentTag = "TLS_Vent" -- CONFIRM: tag used on Crawler vent points

-- THE COPY wants the transmitter to work, so it herds the group toward the next objective.
MonsterDirectorConfig.ShepherdStages = { Aware = "watch", Hunting = "herd", Hostile = "herd" }
MonsterDirectorConfig.TrendWindow = 10 -- seconds of distance history
MonsterDirectorConfig.ApproachSlope = -0.5 -- studs/s: below this the group is heading to the objective
MonsterDirectorConfig.AwaySlope = 0.5 -- studs/s: above this the group is walking away
MonsterDirectorConfig.AwaySeconds = 8 -- how long it must walk away before THE COPY herds
MonsterDirectorConfig.WatchFraction = 0.6 -- where on the way to the objective THE COPY waits
MonsterDirectorConfig.HerdOffset = 35 -- studs behind the group (on the wrong side) THE COPY appears

return MonsterDirectorConfig
