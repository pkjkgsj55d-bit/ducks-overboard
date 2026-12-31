--!nocheck
--!nolint UnknownGlobal
-- All odds are integer weights; each egg totals exactly 10,000.
local P={}
P.Pets={
 sproutling={name="Sproutling",rarity="Common",duckMultiplier=1.3,color=Color3.fromRGB(90,220,140),skill="Ripple Scoop",cooldown=7},
 lantern={name="Lantern Wisp",rarity="Common",duckMultiplier=1.5,color=Color3.fromRGB(255,193,72),skill="Ripple Scoop",cooldown=7},
 comet={name="Comet Duck",rarity="Rare",duckMultiplier=5,color=Color3.fromRGB(80,177,255),skill="Ripple Scoop",cooldown=6},
 gull={name="Moon Gull",rarity="Rare",duckMultiplier=10,color=Color3.fromRGB(191,180,255),skill="Ripple Scoop",cooldown=6},
 leviathan={name="Gravestar Leviathan",rarity="Mythic",duckMultiplier=95,color=Color3.fromRGB(68,128,255),skill="Orbit Breaker",cooldown=22},
 jackal={name="Redline Jackal",rarity="Mythic",duckMultiplier=150,color=Color3.fromRGB(255,48,69),skill="Five Frames Missing",cooldown=20},
 moth={name="Cathedral Moth",rarity="Mythic",duckMultiplier=225,color=Color3.fromRGB(255,194,104),skill="Last Light Sanctuary",cooldown=26},
 hydra={name="Dead Channel Hydra",rarity="Mythic",duckMultiplier=300,color=Color3.fromRGB(63,244,214),skill="Pirate Broadcast",cooldown=24},
 tidecrab={name="Tideglass Crab",rarity="Uncommon",duckMultiplier=2.5,color=Color3.fromRGB(80,201,190),skill="Claw Sweep",cooldown=7,scoopRadius=9,scoopCap=3},
 ray={name="Aurora Ray",rarity="Epic",duckMultiplier=27.5,color=Color3.fromRGB(193,119,255),skill="Aurora Catch",cooldown=9,scoopRadius=12,scoopCap=4},
 nautilus={name="Crown Nautilus",rarity="Legendary",duckMultiplier=60,color=Color3.fromRGB(255,184,74),skill="Crown Current",cooldown=10,scoopRadius=14,scoopCap=5},
 oracle={name="Abyss Oracle",rarity="Secret",duckMultiplier=10000,color=Color3.fromRGB(241,109,195),skill="Abyss Sweep",cooldown=12,scoopRadius=16,scoopCap=5},
}
P.Eggs={
 {id="harbor",name="Harbor Egg",cost=40,position=Vector3.new(106,9,-182),pool={{id="sproutling",weight=1500},{id="lantern",weight=1500},{id="comet",weight=1000},{id="gull",weight=1000},{id="tidecrab",weight=3000},{id="ray",weight=1000},{id="nautilus",weight=500},{id="leviathan",weight=200},{id="jackal",weight=200},{id="oracle",weight=100}}},
 {id="rift",name="Rift Egg",cost=90,position=Vector3.new(106,9,-202),pool={{id="lantern",weight=1500},{id="sproutling",weight=1500},{id="comet",weight=1000},{id="gull",weight=1000},{id="tidecrab",weight=3000},{id="ray",weight=1000},{id="nautilus",weight=500},{id="moth",weight=200},{id="hydra",weight=200},{id="oracle",weight=100}}},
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
