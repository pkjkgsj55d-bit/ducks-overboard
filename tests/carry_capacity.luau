local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local K=require("../src/shared/CarryCapacity")
local I=require("../src/shared/PetInventoryPolicy")
local X=require("../src/shared/ExpeditionEconomy")
local Rules=require("../src/shared/PetRules")
local n=0
local function eq(a,b,label) n+=1; assert(a==b,(label or "")..": "..tostring(a).." ~= "..tostring(b)) end
local function op(id,kind,fields)
    local o={id=id,kind=kind,time=1}
    for k,v in pairs(fields) do o[k]=v end
    return o
end
local function upgrade(d,l,id)
    return Rules.apply(d,40,op(id or "up"..l,"carryUpgrade",{expectedLevel=l}))
end
eq(K.limit(nil,C.Limit),30);eq(K.capacity(0),30);eq(K.capacity(50),120)
for level=0,49 do
    local step=K.capacity(level+1)-K.capacity(level)
    assert(step==1 or step==2)
    assert(K.cost(level)>0)
    if level>0 then assert(K.cost(level)>K.cost(level-1)) end
    eq(K.limit({ready=true,carryLevel=level,inventory={slots={"forged"}}},30),K.capacity(level))
end
eq(K.cost(50),0)
for _,level in ipairs({-1,51,1.5,math.huge,0/0,"50"}) do eq(K.limit({ready=true,carryLevel=level},30),30) end
eq(K.limit({ready=false,carryLevel=50},30),30)
local s=Rules.read({v=1,tokens=90,owned={oracle=4},equipped="oracle",receipts={},creditedDucks=2000000},40)
eq(s.carryLevel,0);eq(next(s.carryReceipts),nil)
local no,why=upgrade(Rules.read(nil,40),0);eq(why,"INSUFFICIENT");eq(no.carryLevel,0)
local oldCredits=s.creditedDucks;local spend=0
for level=0,49 do
    local before=s; local cost=K.cost(level)
    s=upgrade(s,level);spend+=cost
    eq(s.carryLevel,level+1);eq(s.creditedDucks,before.creditedDucks-cost)
    eq(s.lifetimeCreditedDucks,oldCredits);eq(s.tokens,90)
    local replay=upgrade(s,level);eq(replay.creditedDucks,s.creditedDucks)
    s.receipts["up"..level]=nil;s.signatures["up"..level]=nil
    replay=upgrade(s,level);eq(replay.creditedDucks,s.creditedDucks)
    local stale,reason=upgrade(s,level,"stale"..level);eq(reason,"STALE_CARRY_LEVEL");eq(stale.creditedDucks,s.creditedDucks)
end
eq(s.creditedDucks,oldCredits-spend)
eq(s.carryLevel,50)
local max,why=upgrade(s,50);eq(why,"MAX_CARRY_LEVEL");eq(max.creditedDucks,s.creditedDucks)
eq(pcall(Rules.apply,s,40,op("bad","carryUpgrade",{expectedLevel=50,cost=0})),false)
eq(pcall(Rules.apply,s,40,op("up0","carryUpgrade",{expectedLevel=1})),false)
local wrong=Rules.read(s,40);wrong.carryReceipts.up0=nil;eq(pcall(Rules.read,wrong,40),false)
local p=R.new();local crew={golden=nil,goldNumber=0,count=0,untilTime=0}
local c=table.clone(C);c.Spots={}
for i=1,121 do c.Spots[i]={kind=1} end -- policy capacity limit; real coordinates tested in simulator
local active=30
p.readCarryLimit=function() return active end
for i=1,30 do assert(R.capture(p,c,crew,i));eq(R.worth(p,c),if i<=6 then i*(i+1)/2 else 21+(i-6)*6) end
eq(R.capture(p,c,crew,31),nil)
active=120
for i=31,120 do assert(R.capture(p,c,crew,i));eq(R.worth(p,c),21+(i-6)*6) end
eq(R.capture(p,c,crew,121),nil)
eq(R.release(p,c,0,true),120);eq(p.total,120);eq(p.best,120);eq(#p.flock,0)
eq(R.capacity({readCarryLimit=function() return 121 end},C),30)
eq(R.capacity({readCarryLimit=function() return math.huge end},C),30)
eq(R.capacity({carryLimit=120},C),30)
local x,b,r=X.apply(nil,0,{id="claim",kind="claim",key="full_flock"},{physical=120,xp=705,best=120,gold=0,crewPairs=0})
eq(b,0);eq(x.gems,2);eq(r.amount,2)
eq(pcall(function() X.voyage(X.read(nil),{physical=121,xp=129,best=121,gold=0,crewPairs=0}) end),false)
-- Production species ids, exact requested endpoints, fusion uses excess not total.
local rates={sproutling=1.3,lantern=1.5,tidecrab=2.5,comet=5,gull=10,ray=27.5,nautilus=60,leviathan=95,jackal=150,moth=225,hydra=300,oracle=10000}
rates.frostbell=60
local function legacy(id,amount)
    return Rules.read({v=1,tokens=40,owned={[id]=amount or 1},equipped=id,receipts={}},40)
end
local function bank(d,count,id) return Rules.apply(d,40,op(id,"earn",Rules.bankAward(d,count,8))) end
for id,rate in pairs(rates) do
    eq(K.speciesBps(id,"Normal"),rate*10000,id)
    local d=legacy(id)
    eq(Rules.stats(d).duckMultiplier,rate)
    local a=Rules.bankAward(d,10,8);eq(a.credited,rate*10);eq(a.amount,80)
    d=bank(d,10,id);eq(d.creditedDucks,rate*10);eq(d.lifetimeCreditedDucks,rate*10)
end
local d=legacy("sproutling")
for i=1,10 do d=bank(d,1,"fraction"..i) end
eq(d.creditedDucks,13);eq(d.expedition.creditCarryBps,0);eq(d.tokens,120)
local d=Rules.read({v=1,tokens=40,owned={sproutling=1,lantern=1,comet=1,oracle=1},equipped="sproutling",receipts={}},40)
local keys={}
for _,id in ipairs({"sproutling","lantern","comet","oracle"}) do table.insert(keys,I.key(id,"Normal","Normal")) end
d=Rules.apply(d,40,op("four","equipSlots",{slots=keys}))
eq(Rules.stats(d).speciesMultiplier,10004.8)
local eligible={physical=100,xp=300,best=6,gold=0,crewPairs=0}
d=Rules.apply(d,40,op("prestige","expedition",{action="prestige",expectedPrestige=0,confirm=true,evidence=eligible}))
local a=Rules.bankAward(d,10,8);eq(a.credited,110052);eq(a.carryAfter,8000)
d=bank(d,10,"prestige-bank");eq(d.creditedDucks,110052)
local d=legacy("oracle",4)
local oracle=I.key("oracle","Normal","Normal")
d=Rules.apply(d,40,op("equip-all","equipSlots",{slots={oracle,oracle,oracle,oracle}}))
eq(Rules.stats(d).speciesMultiplier,39997)
local inv=d.inventory
-- Verified legacy profile with all four event fused Oracles to check hard bound.
local k=I.key("oracle","crimson","Prismatic")
local max=Rules.read(nil,40)
max.inventory={version=2,stacks={[k]={species="oracle",variant="crimson",tier="Prismatic",count=4}},slots={k,k,k,k},receipts={}}
max.owned={oracle=4};max.equipped="oracle"
max=Rules.read(max,40)
eq(Rules.stats(max).speciesBps,K.MaxSpeciesBps)
eq(Rules.stats(max).eventMultiplier,250);eq(Rules.stats(max).luckMultiplier,10)
local a=Rules.bankAward(max,120,8)
eq(a.credited,K.MaxSpeciesBps/10000*250*120);eq(a.amount,960)
local paid=Rules.apply(max,40,op("big","earn",a));eq(paid.creditedDucks,a.credited)
eq(Rules.apply(paid,40,op("big","earn",a)).creditedDucks,a.credited)
local forged=table.clone(a);forged.speciesBps=K.MaxSpeciesBps+500
eq(pcall(Rules.apply,max,40,op("forge","earn",forged)),false)
local overflow=Rules.read(max,40);overflow.creditedDucks=1e13-1;overflow.lifetimeCreditedDucks=1e13-1
eq(pcall(Rules.apply,overflow,40,op("overflow","earn",a)),false)
local oldAward={amount=8,physical=1,credited=1,tokenRate=8,eventMultiplier=1,prestige=0,carryBefore=0,carryAfter=0}
local old=Rules.read(nil,40);old.receipts.old=1;old.signatures.old="earn:8:1:1:8:1:0:0:0"
eq(Rules.apply(old,40,op("old","earn",oldAward)).creditedDucks,0)
eq(pcall(Rules.apply,old,40,op("new","earn",oldAward)),false)
print("Earned carry and exact species credit checks",n)
