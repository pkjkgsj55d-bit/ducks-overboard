--!nocheck
--!nolint UnknownGlobal
-- All odds are integer weights; each egg totals exactly 10,000.
local P={}
P.Pets={
 sproutling={name="Sproutling",rarity="Common",color=Color3.fromRGB(90,220,140),skill="Ripple Scoop",cooldown=7},
 lantern={name="Lantern Wisp",rarity="Common",color=Color3.fromRGB(255,193,72),skill="Ripple Scoop",cooldown=7},
 comet={name="Comet Duck",rarity="Rare",color=Color3.fromRGB(80,177,255),skill="Ripple Scoop",cooldown=6},
 gull={name="Moon Gull",rarity="Rare",color=Color3.fromRGB(191,180,255),skill="Ripple Scoop",cooldown=6},
 leviathan={name="Gravestar Leviathan",rarity="Mythic",color=Color3.fromRGB(68,128,255),skill="Orbit Breaker",cooldown=22},
 jackal={name="Redline Jackal",rarity="Mythic",color=Color3.fromRGB(255,48,69),skill="Five Frames Missing",cooldown=20},
 moth={name="Cathedral Moth",rarity="Mythic",color=Color3.fromRGB(255,194,104),skill="Last Light Sanctuary",cooldown=26},
 hydra={name="Dead Channel Hydra",rarity="Mythic",color=Color3.fromRGB(63,244,214),skill="Pirate Broadcast",cooldown=24},
}
P.Eggs={
 {id="harbor",name="Harbor Egg",cost=40,position=Vector3.new(8,9,8),pool={{id="sproutling",weight=3000},{id="lantern",weight=3000},{id="comet",weight=1750},{id="gull",weight=1750},{id="leviathan",weight=250},{id="jackal",weight=250}}},
 {id="rift",name="Rift Egg",cost=90,position=Vector3.new(-8,9,8),pool={{id="lantern",weight=2500},{id="sproutling",weight=2500},{id="comet",weight=2000},{id="gull",weight=2000},{id="moth",weight=500},{id="hydra",weight=500}}},
}
-- Hatches without a win are counted and saved. The guarantee is shown next to the odds.
-- 25 Harbor hatches is about 125 rescues, a good first session instead of a thousand.
P.Guarantee={rare=5,chase=25}
P.StarterTokens=40
P.RescueTokens=8
P.AimDistance=30
P.EggDistance=18
P.Budgets={maxMarks=5,maxReplaySamples=24,maxCapture=4,orbitTime=4,shelterTime=6,recordTime=5,routeTime=8}
return P
