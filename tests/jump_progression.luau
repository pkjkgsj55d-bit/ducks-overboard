local J=require("../src/shared/JumpProgressionPolicy")
local I=require("../src/shared/PetInventoryPolicy")
local count=0
local function test(name,f) f(); count+=1; print("PASS "..name) end
local function near(x,y) assert(math.abs(x-y)<1e-6,tostring(x).." != "..tostring(y)) end
local function inv(species,variant,tier,n)
 local s=I.migrate(nil)
 if species then
  local key=I.key(species,variant,tier)
  s.stacks[key]={species=species,variant=variant,tier=tier,count=n}
  for i=1,n do s.slots[i]=key end
 end
 return s
end
local rarity={a="Common",b="Rare",m="Mythic",u="Uncommon",e="Epic",l="Legendary",s="Secret"}
local bounds={minX=-125,maxX=125,minZ=-125,maxZ=125}
local function ballistic(power,t) return power*t-.5*J.Gravity*t*t end
test("baseline fixed gravity apex; beginner even max pets cannot reach giant",function()
 local plain=assert(J.entitlement(1,0,inv(),rarity))
 local boosted=assert(J.entitlement(1,99999,inv("m","eclipse","Prismatic",4),rarity))
 near(plain.power,58); near(boosted.power,66.7)
 near(J.apex(58),58^2/392.4); assert(J.apex(boosted.power)+J.HeightSlop<14)
 assert(J.crossingWindow(plain.power,"starter",34))
 assert(not J.crossingWindow(boosted.power,"giant",34))
end)
test("both XP level and lifetime credits at exact boundaries",function()
 for i,s in ipairs(J.Stage) do
  assert(J.stage(s.level,s.credits)==i)
  if i>1 then
   assert(J.stage(s.level-1,s.credits)==i-1)
   assert(J.stage(s.level,s.credits-1)==i-1)
  end
 end
 assert(not J.stage(3,0/0)); assert(not J.stage(math.huge,0))
 assert(not J.stage(3,-1)); assert(not J.stage(3.5,40))
 assert(J.stage(1,1500)==1)
end)
test("verified four slots strongest-only cap 160; economy multipliers never affect jump",function()
 local one=assert(J.entitlement(15,1500,inv("m","eclipse","Prismatic",1),rarity))
 local four=assert(J.entitlement(15,1500,inv("m","eclipse","Prismatic",4),rarity))
 assert(one.petBoostBps==1500 and one.power==160 and one.power==four.power)
 assert(assert(J.entitlement(3,40,inv("a","Normal","Normal",1),rarity)).power==82)
 local p=inv("m","eclipse","Prismatic",1); p.slots[2]=p.slots[1]
 assert(not J.entitlement(15,1500,p,rarity))
 assert(not J.entitlement(15,1500,inv("fake","Normal","Normal",1),rarity))
 assert(not J.entitlement(15,1500,inv("m","fake","Normal",1),rarity))
end)
test("new rarity boost preserves stage thresholds, strongest and 15 percent cap",function()
 for id,bps in pairs({u=200,e=600,l=700,s=1000}) do
  local normal=assert(J.entitlement(3,40,inv(id,"Normal","Normal",4),rarity))
  assert(normal.stage==2 and normal.petBoostBps==bps)
  local high=assert(J.entitlement(15,1500,inv(id,"eclipse","Prismatic",4),rarity))
  assert(high.petBoostBps<=1500 and high.power<=160)
 end
 local beginner=assert(J.entitlement(1,100000,inv("s","eclipse","Prismatic",4),rarity))
 assert(beginner.stage==1 and not J.crossingWindow(beginner.power,"giant",34))
end)
test("whole crest walking/sprint windows and landing: giant 2, breaker 3, tsunami 4/5",function()
 for _,v in ipairs({{82,"giant"},{104,"breaker"},{128,"tsunami"},{145,"tsunami"}}) do
  local p,w=v[1],v[2]
  for _,relative in ipairs({34,42}) do
   local win=assert(J.crossingWindow(p,w,relative))
   local center=(win.earliestCenter+win.latestCenter)/2
   local half=J.HalfCrest/relative
   assert(center-half>=0 and center+half<J.airtime(p))
   assert(ballistic(p,center-half)>=win.clearance and ballistic(p,center+half)>=win.clearance)
   assert(win.landAfterLaunch==J.airtime(p))
   assert(28*win.landAfterLaunch<42)
  end
 end
 assert(not J.crossingWindow(82,"giant",5))
 assert(not J.crossingWindow(104,"tsunami",34))
 assert(not J.crossingWindow(145,"tsunami",0))
end)
test("swept observed clearance rejects low endpoints and malformed snapshots",function()
 assert(J.observedClear("giant",6,20.35,21))
 assert(not J.observedClear("giant",6,20.34,21))
 assert(not J.observedClear("giant",6,23,19))
 assert(not J.observedClear("unknown",6,100,100))
 assert(not J.observedClear("giant",6,math.huge,100))
end)
test("legitimate sample and descent accepted at 20/30/60Hz for every tier",function()
 for _,stage in ipairs(J.Stage) do
  for _,hz in ipairs({20,30,60}) do
   local p=stage.power
   local f=assert(J.beginFlight(p,6,0,1/hz))
   for step=1,math.ceil(J.airtime(p)*hz) do
    local t=step/hz
    assert(J.sampleFlight(f,6+ballistic(p,t),t),("stage %d, %.3f"):format(stage.id,t))
   end
  end
 end
end)
test("per-flight entitlement immutable; fly, midair entitlement, bad time and teleport rejected",function()
 local f=assert(J.beginFlight(58,6,10,10.03))
 assert(table.isfrozen(f))
 assert(not J.sampleFlight(f,6+14.35,10.30))
 assert(not J.sampleFlight(f,6+8,11.30))
 assert(not J.sampleFlight(f,6+40,10.05))
 assert(not J.sampleFlight(f,6,10.02))
 assert(not J.beginFlight(1000,6,10,10.03))
 assert(not J.beginFlight(58,6,10,10.4))
 assert(not J.sampleFlight(f,6+2,12.5))
 local upgraded=assert(J.beginFlight(145,6,10,10.03))
 assert(J.sampleFlight(upgraded,6+40,10.74))
 assert(not J.sampleFlight(f,6+40,10.74))
end)
test("bounded fall into water accepted; abyss/infinite flight rejected",function()
 local f=assert(J.beginFlight(82,6,0,.05))
 assert(J.sampleFlight(f,3,.2))
 assert(not J.sampleFlight(f,-100,.2))
 assert(not J.sampleFlight(f,3,2.5))
end)
test("horizontal burst budget unchanged; server-selected region required",function()
 local last={x=0,z=0,time=0,credit=11}
 local ok,credit=J.horizontal(last,9,0,.1,26,bounds)
 assert(ok and credit==2)
 last={x=9,z=0,time=.1,credit=credit}
 assert(not J.horizontal(last,19,0,.11,26,bounds))
 assert(not J.horizontal(last,150,0,1,26,bounds))
 assert(not J.horizontal(nil,0,0,0,26,bounds))
 assert(not J.horizontal(last,9,0,.01,26,bounds))
 assert(not J.horizontal(last,9,0,.2,math.huge,bounds))
 local large={minX=-600,maxX=600,minZ=-600,maxZ=600}
 local edge={x=124,z=0,time=10,credit=3}
 assert(J.horizontal(edge,129,0,10.1,26,large))
 assert(not J.horizontal(edge,129,0,10.1,26,bounds))
end)
assert(count==10)
print("Jump progression groups: "..count.."/10")
