--!nolint SameLineStatement
-- The whole saved record: every change is all or nothing, repeats and old owners are refused, and a damaged record is never accepted.
-- The parts of PetCatalog that count. tools/check.py compares the prices below with the real file.
local Catalog={StarterTokens=40,RescueTokens=8,Guarantee={rare=5,chase=25},
    Pets={sproutling={rarity="Common"},lantern={rarity="Common"},comet={rarity="Rare"},gull={rarity="Rare"},tidecrab={rarity="Uncommon"},ray={rarity="Epic"},nautilus={rarity="Legendary"},
        leviathan={rarity="Mythic"},jackal={rarity="Mythic"},moth={rarity="Mythic"},hydra={rarity="Mythic"},oracle={rarity="Secret"}},
    Eggs={{id="harbor",cost=40,pool={{id="sproutling",weight=5000},{id="lantern",weight=3000},{id="comet",weight=1500},{id="jackal",weight=500}}},
        {id="rift",cost=90,pool={{id="gull",weight=9000},{id="hydra",weight=1000}}}}}
local P=require("../src/shared/Profile").with(Catalog)
local Config=require("../src/shared/Config")
local Mission=require("../src/shared/Mission")
local epoch,seq=1,0
local function same(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function copy(a) if type(a)~="table" then return a end local b={} for k,v in pairs(a) do b[k]=copy(v) end return b end
local function op(kind,t) t.kind,t.epoch,t.seq,t.time=kind,epoch,seq+1,1000+seq return t end
local function bank(n,more) local b={physical=n,daring=0,double=false,seen={1},gold={}} for k,v in pairs(more or {}) do b[k]=v end return b end
local function must(d,o)
    local before=copy(d)
    local after,why=P.apply(d,o)
    assert(why=="OK",o.kind..": "..why) assert(same(d,before),o.kind.." changed the caller's record")
    seq+=1 assert(after.ops.seq==seq and same(after,P.read(after)),"not stable") return after
end
local function refuse(d,o,want)
    local before=copy(d)
    local after,why=P.apply(d,o)
    assert(after==d and same(d,before) and string.find(why,want,1,true)==1,"wanted "..want..", got "..why)
end
local d=P.begin(P.fresh(),1)
assert(same(d,P.read(d)))
local tokens=d.pets.tokens
local first=op("home",bank(3,{seen={1,2},gold={2},daring=2})) d=must(d,first)
assert(d.rescue.total==3 and d.rescue.points==6+2+Config.GoldBonus and d.rescue.best==3 and d.rescue.gold["2"] and d.pets.tokens==tokens+3*Catalog.RescueTokens,"a bank pays by the game's own rules")
local was=d.rescue.points d=must(d,op("home",bank(8,{double=true}))) assert(d.rescue.points==was+2*(21+12))
refuse(d,first,"REPLAY")
local skip=op("home",bank(1)) skip.seq+=1 refuse(d,skip,"GAP")
local stale=op("home",bank(1)) stale.epoch=2 refuse(d,stale,"STALE_EPOCH")
refuse(d,op("home",bank(0)),"REFUSED") refuse(d,op("home",bank(31)),"REFUSED") refuse(d,op("gift",{}),"REFUSED") refuse(d,op("world",{zone="moon"}),"REFUSED")
for k,v in pairs({score=1000999,tokenRate=1000,finale=75,siteCount=1,daring=Config.DaringCap+1,gold={3},seen={99},sites={1},zone="stormglass"}) do refuse(d,op("home",bank(2,{[k]=v})),"REFUSED") end
assert(not pcall(P.apply,d,{kind="home",epoch=1,seq=0/0,time=1}),"a broken number")
was=d.rescue.points local helped=seq d=must(d,op("buddy",{bank=helped})) d=must(d,op("order",{order=1})) assert(d.rescue.points==was+Config.BuddyStars+Config.order(1).reward)
refuse(d,op("buddy",{bank=helped}),"REFUSED") refuse(d,op("buddy",{bank=0}),"REFUSED") refuse(d,op("order",{order=1}),"REFUSED") d=must(d,op("order",{order=5})) refuse(d,op("order",{order=3}),"REFUSED")
d=must(d,op("home",bank(2))) refuse(d,op("buddy",{bank=seq}),"REFUSED")
-- A bank that waits for a crewmate still counts after a smaller one.
d=must(d,op("home",bank(3))) helped=seq d=must(d,op("home",bank(1))) d=must(d,op("buddy",{bank=helped})) refuse(d,op("buddy",{bank=helped}),"REFUSED")
refuse(d,op("trim",{trim=1,gift=9}),"REFUSED")
refuse(d,op("trim",{trim=3}),"REFUSED") refuse(d,op("trim",{trim=50}),"REFUSED")
-- A whole career: carry upgrades, certificates, a voyage, every world, every site, and the one-time finale.
d=must(d,op("world",{zone="outer"})) refuse(d,op("world",{zone="stormglass"}),"REFUSED") refuse(d,op("world",{zone="aurora"}),"REFUSED")
while d.rescue.total<420 do d=must(d,op("home",bank(30,{zone="outer"}))) end
d=must(d,op("trim",{trim=3}))
while d.pets.creditedDucks<5000 do d=must(d,op("obbyCredit",{})) end
d=must(d,op("expedition",{action="prestige",expectedPrestige=0,confirm=true}))
refuse(d,op("world",{zone="stormglass"}),"REFUSED")
for _,key in ipairs({"outer_permit","breakwater_permit","tempest_permit"}) do d=must(d,op("expedition",{action="buy",key=key})) end
d=must(d,op("carryUpgrade",{expectedLevel=0})) d=must(d,op("carryUpgrade",{expectedLevel=1}))
d=must(d,op("home",bank(33)))
d=must(d,op("world",{zone="stormglass"}))
local function storm(...) return op("home",bank(9,{zone="stormglass",sites={...}})) end
d=must(d,storm(1,3)) assert(d.sites.stormglass=="101000000" and not d.finale)
refuse(d,storm(10),"REFUSED") refuse(d,storm(),"REFUSED")
was=d.rescue.points d=must(d,storm(2,4,5,6,7,8,9)) assert(d.finale and d.rescue.points==was+39+75)
was=d.rescue.points d=must(d,storm(2)) assert(d.rescue.points==was+39,"the finale paid twice")
refuse(d,op("world",{zone="embervault"}),"REFUSED")
while d.rescue.total<900 or Mission.level(d.rescue.points)<29 do d=must(d,op("home",bank(30))) end
refuse(d,op("world",{zone="aurora"}),"REFUSED") d=must(d,op("world",{zone="embervault"}))
d=must(d,op("home",bank(9,{zone="embervault",sites={1,2,3,4,5,6,7,8,9}}))) d=must(d,op("world",{zone="aurora"}))
d=must(d,op("home",bank(9,{zone="aurora",sites={9}})))
-- Hatching spends and grants together, or does neither. Price, pool and odds are the catalog's.
local function egg(id,roll,more) local o={egg=id,roll=roll,variantRoll=5000,eventTime=1000} for k,v in pairs(more or {}) do o[k]=v end return op("hatch",o) end
tokens=d.pets.tokens local hatch=egg("harbor",9999) local _,_,award=P.apply(d,hatch) assert(award and award.species=="jackal","which pet?") d=must(d,hatch)
assert(d.pets.tokens==tokens-40 and d.hatched.harbor==1 and d.pets.owned.jackal==1)
for k,v in pairs({cost=1,pet="oracle",pool={{id="oracle",weight=10000}},pets=Catalog.Pets,guarantee={rare=1,chase=1}}) do refuse(d,egg("harbor",1,{[k]=v}),"REFUSED") end
refuse(d,egg("moon",1),"REFUSED") refuse(d,egg("harbor",0),"REFUSED")
for _=1,3 do d=must(d,egg("harbor",1)) end d=must(d,op("fuse",{key="10:sproutling6:NormalNormal"}))
refuse(d,op("reward",{source="secret:1",value=2}),"REFUSED") d=must(d,op("reward",{source="secret:1",value=1})) assert(select(2,P.apply(d,op("reward",{source="secret:1",value=1})))=="NO_NEW_REWARD")
d=must(d,op("expedition",{action="spin",key="voyage_30",roll=10000})) assert(d.pets.owned.jackal==2,"a pet from the wheel")
-- Every actual permanent receipt shape must remain valid.
d=must(d,op("expedition",{action="claim",key="first_light"}))
d=must(d,op("expedition",{action="spin",key="voyage_100",roll=1}))
d=must(d,op("expedition",{action="spin",key="voyage_300",roll=7001}))
d=must(d,op("expedition",{action="spin",key="voyage_800",roll=7001}))
assert(d.pets.expedition.accessories.beacon_charm,"first accessory receipt")
local fallback=false
for _,receipt in pairs(d.pets.expedition.receipts) do
    if receipt.kind=="spin" and receipt.key=="voyage_800" then fallback=receipt.fallback==true and receipt.currency=="gems" end
end
assert(fallback,"duplicate accessory fallback receipt")
-- With nothing left, nothing hatches.
do local poor=P.begin(P.fresh(),1) local was0,was1=epoch,seq epoch,seq=1,0 poor=must(poor,egg("harbor",1)) refuse(poor,egg("harbor",1),"NOT_GRANTED") epoch,seq=was0,was1 end
-- Equipping again and again leaves nothing behind.
for i=1,40 do d=must(d,op("equip",{pet=if i%2==0 then "jackal" else ""})) end assert(next(d.pets.receipts)==nil and next(d.pets.signatures)==nil)
-- A new owner: old operations are void, everything earned stays, and one-time rewards stay paid.
local old=op("home",bank(1))
local moved=P.begin(d,2)
assert(moved.ops.epoch==2 and moved.ops.seq==0 and moved.rescue.total==d.rescue.total and moved.pets.tokens==d.pets.tokens and same(moved.pets.owned,d.pets.owned) and next(moved.pets.receipts)==nil)
refuse(moved,old,"STALE_EPOCH") assert(not pcall(P.begin,moved,2) and not pcall(P.begin,moved,1),"ownership went back")
-- Any damage is an error, never a fresh start.
for name,harm in pairs({
    version=function(r) r.v=2 end,total=function(r) r.rescue.total=-1 end,nan=function(r) r.rescue.points=0/0 end,best=function(r) r.rescue.best=r.rescue.total+1 end,
    marks=function(r) r.sites.stormglass="10x000000" end,short=function(r) r.sites.stormglass="1" end,blank=function(r) r.sites.stormglass="" end,half=function(r) r.sites.stormglass="111111110" end,nofinale=function(r) r.finale=false end,gate=function(r) r.pets.expedition.owned.tempest_permit=nil end,skipped=function(r) r.worlds.embervault=nil end,poor=function(r) r.rescue.total=300 end,trimmed=function(r) r.rescue.trim=7 end,kind=function(r) r.rescue.seen["99"]=true end,golden=function(r) r.rescue.gold["8"]=true end,huge=function(r) r.rescue.best=120 end,credits=function(r) r.pets.lifetimeCreditedDucks=r.pets.creditedDucks end,gift=function(r) r.pets.creditedDucks+=1 end,nolife=function(r) r.pets.lifetimeCreditedDucks=0 end,receipt=function(r) r.pets.receipts["1:1"]=5 end,tokengift=function(r) r.pets.tokens+=1 end,
    nohatches=function(r) r.hatched=nil end,free=function(r) r.hatched.harbor-=1 r.hatched.rift+=1 end,rich=function(r) r.rescue.total+=1 r.rescue.points+=1 end,stranger=function(r) local i=r.pets.inventory for k,x in pairs(i.stacks) do if not table.find(i.slots,k) then
        r.pets.owned.nobody=x.count r.pets.owned[x.species]-=x.count if r.pets.owned[x.species]==0 then r.pets.owned[x.species]=nil end
        i.stacks[k]=nil x.species="nobody" i.stacks["6:nobody"..#x.variant..":"..x.variant..x.tier]=x return end end error("no spare pet") end,forgot=function(r) r.pets.earnedOnce["secret:1"]=nil end,extra=function(r) r.note="x" end,extrapet=function(r) r.pets.vip=true end,extrabag=function(r) r.pets.inventory.vip=true end,
    clone=function(r) for _,x in pairs(r.pets.inventory.stacks) do x.count+=1 r.pets.owned[x.species]+=1 break end end,order=function(r) r.rescue.order=nil end,oldpets=function(r) r.pets.v=1 end,world=function(r) r.worlds.moon=true end,finale=function(r) r.finale="yes" end,
    tokens=function(r) r.pets.tokens=-5 end,pets=function(r) r.pets=nil end,ops=function(r) r.ops.seq=.5 end,trim=function(r) r.rescue.trim=nil end,
    baseline=function(r) r.pets.expedition.baselinePhysical=r.rescue.total+1 end,
}) do local r=copy(d) harm(r) assert(not pcall(P.read,r),"accepted damage: "..name) end
-- Legacy per-entry clones must not smuggle arbitrarily large unknown fields
-- into otherwise valid compact inventory or permanent receipts.
do
    local function rejectExtra(change,label)
        local r=copy(d)
        change(r)
        assert(not pcall(P.read,r),"accepted extra "..label)
    end
    rejectExtra(function(r) local _,stack=next(r.pets.inventory.stacks);assert(stack);stack.extra=string.rep("x",12000) end,"stack")
    rejectExtra(function(r) local _,stack=next(r.pets.inventory.stacks);stack.extra={payload=string.rep("x",12000)} end,"nested stack")
    rejectExtra(function(r) local _,receipt=next(r.pets.expedition.receipts);assert(receipt);receipt.extra=string.rep("x",12000) end,"receipt")
    rejectExtra(function(r) local _,receipt=next(r.pets.expedition.receipts);receipt.extra={payload=string.rep("x",12000)} end,"nested receipt")
    rejectExtra(function(r)
        for _,receipt in pairs(r.pets.expedition.receipts) do
            if receipt.kind=="buy" then receipt.roll=1;return end
        end
        error("missing genuine purchase receipt")
    end,"inapplicable receipt field")
end
-- Leaving out any one field is damage too, never a default. The old readers would fill most of them in.
do
    local function without(t,path) for k,v in pairs(t) do
        local r=copy(d) local at=r for _,step in ipairs(path) do at=at[step] end at[k]=nil
        assert(not pcall(P.read,r),"accepted without "..table.concat(path,".").."."..tostring(k))
    end end
    without(d,{}) without(d.ops,{"ops"}) without(d.hatched,{"hatched"}) without(d.rescue,{"rescue"}) without(d.pets.inventory,{"pets","inventory"}) without(d.pets.expedition,{"pets","expedition"})
    without(d.pets,{"pets"})
end
-- Five hundred random lives: totals always add up, whatever is refused on the way.
math.randomseed(7)
for life=1,500 do
    epoch,seq=1,0 local r=P.begin(P.fresh(),1) local ducks=0
    for _=1,12 do
        local n=math.random(0,8) local o=op("home",bank(n)) local roll=math.random()
        if roll<.2 and seq>0 then o.seq-=1 elseif roll<.3 then o.epoch+=1 end
        local after,said=P.apply(r,o)
        if said=="OK" then ducks+=n seq+=1 end
        r=after
        if math.random()<.1 then epoch+=1 seq=0 r=P.begin(r,epoch) end
    end
    assert(r.rescue.total==ducks and r.pets.tokens==P.fresh().pets.tokens+ducks*Catalog.RescueTokens,"life "..life)
end
print("PASS saved record: all or nothing, no repeats, no old owners, damage refused, 500 lives")
