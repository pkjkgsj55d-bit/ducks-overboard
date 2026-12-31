-- Run actual pure Luau modules; catalog fixtures are verified independently by Python.
local E=require("../../src/shared/WorldEvents")
local I=require("../../src/shared/PetInventoryPolicy")
local R=require("../../src/shared/PetRules")
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function out(k,v) print(k.."="..tostring(v)) end
local function poolOut(k,pool,rarity,earned,slots)
 local result=E.hatchPool(pool,rarity,earned,slots)
 local values={}
 for i,row in ipairs(result) do eq(row.id,pool[i].id); values[i]=tostring(row.weight) end
 out(k,table.concat(values,","))
end
local harbor={{id="sproutling",weight=1500},{id="lantern",weight=1500},{id="comet",weight=1000},{id="gull",weight=1000},{id="tidecrab",weight=3000},{id="ray",weight=1000},{id="nautilus",weight=500},{id="leviathan",weight=200},{id="jackal",weight=200},{id="oracle",weight=100}}
local rift={{id="lantern",weight=1500},{id="sproutling",weight=1500},{id="comet",weight=1000},{id="gull",weight=1000},{id="tidecrab",weight=3000},{id="ray",weight=1000},{id="nautilus",weight=500},{id="moth",weight=200},{id="hydra",weight=200},{id="oracle",weight=100}}
local rarity={sproutling="Common",lantern="Common",comet="Rare",gull="Rare",leviathan="Mythic",jackal="Mythic",moth="Mythic",hydra="Mythic",tidecrab="Uncommon",ray="Epic",nautilus="Legendary",oracle="Secret"}
poolOut("harbor_luck_weights",harbor,rarity,true,{"crimson"})
poolOut("rift_luck_weights",rift,rarity,true,{"crimson","meteor","solar",""})
poolOut("harbor_base",harbor,rarity,false,{"crimson"})
poolOut("rift_base",rift,rarity,true,{""})
local hits=0
for cycle=0,5 do
 local t=cycle*E.CycleSeconds
 local ev=E.at(t).event
 local actual=0
 for roll=1,10000 do
  if E.rollVariant(true,t,roll) then actual+=1 end
  eq(E.rollVariant(false,t,roll),nil)
 end
 if cycle==0 then hits=actual else eq(actual,hits) end
 eq(E.rollVariant(true,t+ev.duration,1),nil)
end
out("event_odds",hits)
local stats=E.equippedStats({"crimson","meteor","solar","eclipse"})
out("duck_multiplier",stats.duckMultiplier)
out("luck_multiplier",stats.luckMultiplier)
eq(E.duckCredits(6,{"crimson","meteor","solar","eclipse"}),1500)
eq(E.duckCredits(6,{""}),6)
eq(pcall(E.equippedStats,{"crimson","meteor","solar","eclipse","slime"}),false)
out("max_slots",I.MaxSlots)
out("fusion_cost",I.FusionCost)
local n=I.key("duck","Normal","Normal")
local g=I.key("duck","Normal","Gold")
local s=I.migrate({owned={duck=4},equipped=""})
local all,ok=I.equip(s,{n,n,n,n}); eq(ok,true); eq(#all.slots,4)
local _,denied=I.equip(s,{n,n,n,n,n}); eq(denied,false)
s=I.equip(s,{n})
local fused,receipt=I.fuse(s,n,"probe"); eq(fused.stacks[n].count,1); eq(fused.stacks[g].count,1)
eq(receipt.consumed,3); eq(receipt.produced,1)
local replay=I.fuse(fused,n,"probe"); eq(replay,fused)
local profile=R.read({v=1,tokens=50,owned={duck=4},equipped="duck",receipts={}},40)
local normalized=R.bankAward(profile,6,8)
eq(normalized.credited,6); eq(normalized.amount,48)
local hatch={kind="hatch",id="event",time=1,cost=40,eggId="harbor",roll=1,variantRoll=2000,eventTime=0,
 pool={{id="duck",weight=10000}},pets={duck={rarity="Common"}},guarantee={rare=5,chase=25}}
profile=R.apply(profile,40,hatch)
local key=I.key("duck","crimson","Normal")
eq(profile.inventory.stacks[key].count,1)
profile=R.apply(profile,40,{kind="equipSlots",id="equip",time=1,slots={key}})
local award=R.bankAward(profile,6,8)
eq(award.credited,1500); eq(award.amount,48)
award.id,award.kind,award.time="bank","earn",1
local before=profile.tokens
profile=R.apply(profile,40,award)
eq(profile.creditedDucks,1500); eq(profile.tokens,before+48)
profile=R.apply(profile,40,award)
eq(profile.creditedDucks,1500); eq(profile.tokens,before+48)
out("pure_policy_ok",1)
