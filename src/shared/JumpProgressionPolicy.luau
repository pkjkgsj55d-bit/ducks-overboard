-- Pure G10 entitlement and conservative motion policy. No Roblox services, currency writes or remotes.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local Inventory=if scriptRef then require(scriptRef.Parent.PetInventoryPolicy) else require("./PetInventoryPolicy")
local Events=if scriptRef then require(scriptRef.Parent.WorldEvents) else require("./WorldEvents")
local J={}
J.Gravity=196.2
J.MaxPower=160
J.MaxPetBoostBps=1500
J.HalfCrest=3.2
J.ClearanceMargin=.35
J.SampleSlop=.12
J.HeightSlop=1.25
J.Stage=table.freeze({
 table.freeze({id=1,level=1,credits=0,power=58}),
 table.freeze({id=2,level=3,credits=40,power=82}),
 table.freeze({id=3,level=6,credits=150,power=104}),
 table.freeze({id=4,level=10,credits=500,power=128}),
 table.freeze({id=5,level=15,credits=1500,power=145}),
})
J.Waves=table.freeze({
 starter=table.freeze({clearance=2.8,legacy=true}),
 giant=table.freeze({clearance=14}),
 breaker=table.freeze({clearance=24}),
 tsunami=table.freeze({clearance=38}),
})
local rarityBps={Common=0,Uncommon=200,Rare=400,Epic=600,Legendary=700,Mythic=800,Secret=1000}
local tierBps={Normal=0,Gold=200,Diamond=400,Prismatic=600}
local function finite(n)
 return type(n)=="number" and n==n and math.abs(n)<1e13
end
local function whole(n,lo,hi)
 return finite(n) and n%1==0 and n>=lo and n<=hi
end
local function powerOk(p)
 return finite(p) and p>=58 and p<=J.MaxPower
end
function J.stage(level,credits)
 if not whole(level,1,1e6) or not whole(credits,0,1e12) then return nil,"BAD_PROGRESS" end
 local n=1
 for i,s in ipairs(J.Stage) do
  if level>=s.level and credits>=s.credits then n=i end
 end
 return n
end
-- Call on server-owned profile/loadout changes only; rarities is trusted catalog map.
-- Never use client attributes, luckMultiplier or duckMultiplier as power.
function J.entitlement(level,credits,inventory,rarities)
 local stage,reason=J.stage(level,credits)
 if not stage then return nil,reason end
 if type(rarities)~="table" then return nil,"BAD_CATALOG" end
 if not pcall(Inventory.validate,inventory) then return nil,"BAD_INVENTORY" end
 local strongest=0
 for _,key in ipairs(inventory.slots) do
  local stack=inventory.stacks[key]
  local rarity=rarityBps[rarities[stack.species]]
  local tier=tierBps[stack.tier]
  if rarity==nil or tier==nil then return nil,"UNKNOWN_PET" end
  local variant=0
  if stack.variant~=Inventory.DefaultVariant then
   local known=false
   for _,event in ipairs(Events.Events) do
    if event.variant==stack.variant then known=true; break end
   end
   if not known then return nil,"UNKNOWN_VARIANT" end
   variant=100
  end
  strongest=math.max(strongest,rarity+tier+variant)
 end
 strongest=math.min(strongest,J.MaxPetBoostBps)
 local base=J.Stage[stage].power
 return table.freeze({stage=stage,basePower=base,petBoostBps=strongest,
  power=math.min(J.MaxPower,base*(10000+strongest)/10000)})
end
function J.apex(power)
 assert(powerOk(power),"invalid power")
 return power*power/(2*J.Gravity)
end
function J.airtime(power)
 assert(powerOk(power),"invalid power")
 return 2*power/J.Gravity
end
-- Analytic flat-deck ideal window. Relative speed is |crest longitudinal speed -
-- player longitudinal speed|; crossing width includes both front and rear edges.
-- This predicts timing only; live award needs observed swept clearance.
function J.crossingWindow(power,wave,relativeSpeed)
 if not powerOk(power) or not J.Waves[wave] or not finite(relativeSpeed) or relativeSpeed<=0 or relativeSpeed>100 then return nil end
 local required=J.Waves[wave].clearance+J.ClearanceMargin
 local v2=power^2-2*J.Gravity*required
 if v2<0 then return nil end
 local root=math.sqrt(v2)
 local first=(power-root)/J.Gravity
 local last=(power+root)/J.Gravity
 local half=J.HalfCrest/relativeSpeed
 if last-first<2*half then return nil end
 return {earliestCenter=first+half,latestCenter=last-half,entryAfterLaunch=first,
  exitAfterLaunch=last,landAfterLaunch=J.airtime(power),clearance=required}
end
-- Called on actual swept contact, not for UI guesses. Both observed soles must
-- clear the authored wave height, even if replication skips across the crest.
-- Never reward/advance a pickup here; caller owns wave identity/dedupe.
function J.observedClear(wave,deck,previousFeet,currentFeet)
 if not J.Waves[wave] or not finite(deck) or not finite(previousFeet) or not finite(currentFeet) then return false end
 return math.min(previousFeet,currentFeet)-deck>=J.Waves[wave].clearance+J.ClearanceMargin
end
-- Start exactly once from server-verified supported feet, not from a client
-- "jump" request. Bracket launch by last ground sample and first airborne sample.
-- No flight can be restarted by an equip change or by a missing packet.
function J.beginFlight(power,groundFeet,lastGroundTime,firstAirTime)
 if not powerOk(power) or not finite(groundFeet) or not finite(lastGroundTime) or not finite(firstAirTime)
  or firstAirTime<lastGroundTime or firstAirTime-lastGroundTime>.25 then return nil,"BAD_LAUNCH" end
 return table.freeze({power=power,ground=groundFeet,earliest=lastGroundTime,latest=firstAirTime})
end
local function height(power,age)
 return power*age-.5*J.Gravity*age*age
end
-- Height/time tolerance covers batched replication; it is NOT a repeated extra
-- jump on each sample. Absolute upper envelope expires, including hovering.
-- Falling below start is permitted for bounded pits/water, never infinite flight.
function J.sampleFlight(flight,feet,t)
 if type(flight)~="table" or not powerOk(flight.power) or not finite(flight.ground)
  or not finite(flight.earliest) or not finite(flight.latest) or not finite(feet) or not finite(t)
  or flight.latest<flight.earliest or flight.latest-flight.earliest>.25 or t<flight.latest then return false,"BAD_SAMPLE" end
 local maxAge=t-flight.earliest
 local minAge=math.max(0,t-flight.latest-J.SampleSlop)
 local hiAge=maxAge+J.SampleSlop
 local peakAge=math.clamp(flight.power/J.Gravity,minAge,hiAge)
 local upper=math.min(J.apex(flight.power),height(flight.power,peakAge))+J.HeightSlop
 local lower=math.max(-32,-.5*J.Gravity*hiAge*hiAge-J.HeightSlop)
 local delta=feet-flight.ground
 if maxAge>2.4 or delta>upper or delta<lower then return false,"FLIGHT_ENVELOPE" end
 return true
end
-- Horizontal replication burst budget is unchanged from Rescue.validStep.
-- Bounds MUST be selected from a server-authorized region (including spawn,
-- portals and return), never from a client map hint. Ground/flight checks separate.
function J.horizontal(last,x,z,t,allowance,bounds)
 if not finite(x) or not finite(z) or not finite(t) or not finite(allowance) or allowance<=0 or allowance>60
  or type(bounds)~="table" or not finite(bounds.minX) or not finite(bounds.maxX)
  or not finite(bounds.minZ) or not finite(bounds.maxZ) or x<bounds.minX or x>bounds.maxX or z<bounds.minZ or z>bounds.maxZ then
  return false,"BAD_REGION"
 end
 if not last then return false,"REQUIRES_VERIFIED_SPAWN" end
 if not finite(last.x) or not finite(last.z) or not finite(last.time) or not finite(last.credit)
  or last.credit<0 or last.credit>11 or t<last.time then return false,"BAD_HISTORY" end
 local elapsed=math.min(t-last.time,1)
 local credit=math.min(11,last.credit+elapsed*allowance)-math.sqrt((last.x-x)^2+(last.z-z)^2)
 if credit<0 then return false,"MOVE_BUDGET" end
 return true,credit
end
return J
