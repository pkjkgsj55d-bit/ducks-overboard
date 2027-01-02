-- Pure deterministic pet checks. Roblox network and persistence adapter require Studio/live tests.
local Rules=require("../src/shared/PetRules")
local cases,failures=0,0
local function test(name,run)
    cases+=1
    local ok,err=pcall(run)
    if ok then print("PASS",name) else failures+=1; print("FAIL",name,err) end
end
local function eq(actual,expected)
    assert(actual==expected,"expected "..tostring(expected)..", got "..tostring(actual))
end
local function op(id,kind,fields)
    local data={id=id,kind=kind,time=1}
    for k,v in pairs(fields) do data[k]=v end
    return data
end
test("Frostbell returns every December through January UTC without a third pedestal",function()
    local P=require("../src/shared/PetCatalog")
    local egg=P.LimitedEgg
    eq(#P.Eggs,2); eq(#P.allEggs(),3); eq(P.allEggs()[3],egg)
    eq(P.eggById("frostbell"),egg); eq(P.eggById("unknown"),nil)
    eq(egg.cost,90); eq(egg.position,P.Eggs[1].position)
    eq(P.eggActive(egg,1000),true); eq(P.eggActive(egg,nil),false)
    eq(P.eggActive(nil,1000),false)
    for _,window in ipairs({{1796083200,1801440000},{1827619200,1832976000}}) do
        local start,stop=window[1],window[2]
        eq(P.eggActive(egg,start-1),false); eq(P.eggActive(egg,start),true)
        eq(P.eggActive(egg,stop-.5),true); eq(P.eggActive(egg,stop),false)
        for _,base in ipairs(P.Eggs) do eq(P.eggActive(base,stop),true) end
    end
    for _,offer in ipairs(P.allEggs()) do
        eq(P.eggById(offer.id),offer); assert(offer.shell and offer.trim)
    end
    for i,row in ipairs(P.Eggs[1].pool) do
        eq(egg.pool[i].weight,row.weight)
        eq(egg.pool[i].id,if row.id=="nautilus" then "frostbell" else row.id)
    end
    for _,base in ipairs(P.Eggs) do eq(Rules.roll(base.pool,9001),"nautilus") end
    eq(Rules.roll(egg.pool,9001),"frostbell"); eq(Rules.roll(egg.pool,9500),"frostbell")
    for _,key in ipairs({"rarity","duckMultiplier","cooldown","scoopRadius","scoopCap"}) do
        eq(P.Pets.frostbell[key],P.Pets.nautilus[key])
    end
    local hatch=op("winter","hatch",{eggId=egg.id,cost=egg.cost,pool=egg.pool,pets=P.Pets,
        guarantee=P.Guarantee,roll=9001,variantRoll=10000,eventTime=1000})
    local d=Rules.apply(nil,90,hatch)
    eq(d.tokens,0); eq(d.owned.frostbell,1)
    d=Rules.apply(Rules.read(d,90),90,hatch)
    eq(d.owned.frostbell,1)
    d=Rules.apply(d,90,op("wear","equip",{pet="frostbell"}))
    eq(Rules.stats(Rules.read(d,90)).speciesMultiplier,60)
end)
test("exact weighted roll boundaries for both eggs",function()
    for _,pool in ipairs({
        {{id="sproutling",weight=3000},{id="lantern",weight=3000},{id="comet",weight=1750},{id="gull",weight=1750},{id="leviathan",weight=250},{id="jackal",weight=250}},
        {{id="lantern",weight=2500},{id="sproutling",weight=2500},{id="comet",weight=2000},{id="gull",weight=2000},{id="moth",weight=500},{id="hydra",weight=500}},
    }) do
        local counts={}
        for n=1,10000 do
            local id=Rules.roll(pool,n)
            counts[id]=(counts[id] or 0)+1
        end
        for _,entry in ipairs(pool) do eq(counts[entry.id],entry.weight) end
        for _,bad in ipairs({0,10001,1.5,math.huge,0/0}) do eq(pcall(Rules.roll,pool,bad),false) end
    end
end)
test("first hatch affordable, spends exactly once, duplicate award idempotent",function()
    local hatch=op("h1","hatch",{cost=40,pet="leviathan"})
    local d=Rules.apply(nil,40,hatch)
    eq(d.tokens,0); eq(d.owned.leviathan,1); assert(d.receipts.h1)
    d=Rules.apply(d,40,hatch)
    eq(d.tokens,0); eq(d.owned.leviathan,1)
    d=Rules.apply(d,40,op("h2","hatch",{cost=40,pet="jackal"}))
    eq(d.tokens,0); eq(d.owned.jackal,nil); eq(d.receipts.h2,nil)
end)
test("earnings and equip operations are idempotent, ownership enforced",function()
    local d=Rules.read(nil,40)
    local earn=op("bank","earn",{amount=48})
    d=Rules.apply(d,40,earn)
    d=Rules.apply(d,40,earn)
    eq(d.tokens,88)
    d=Rules.apply(d,40,op("h1","hatch",{cost=40,pet="jackal"}))
    d=Rules.apply(d,40,op("e1","equip",{pet="leviathan"}))
    eq(d.equipped,""); eq(d.receipts.e1,nil)
    d=Rules.apply(d,40,op("e2","equip",{pet="jackal"}))
    eq(d.equipped,"jackal")
    d=Rules.apply(d,40,op("e3","equip",{pet=""}))
    eq(d.equipped,"")
    eq(d.tokens,48)
end)
test("bad persisted shapes fail closed",function()
    for _,bad in ipairs({false,{},1,"wrong"}) do eq(pcall(Rules.read,bad,40),false) end
    for _,bad in ipairs({-1,1.5,math.huge,0/0,"40"}) do
        local d=Rules.read(nil,40); d.tokens=bad
        eq(pcall(Rules.read,d,40),false)
    end
    for _,bad in ipairs({-1,0,1.5,math.huge,0/0,"2"}) do
        local d=Rules.read(nil,40); d.owned.jackal=bad
        eq(pcall(Rules.read,d,40),false)
    end
    for _,bad in ipairs({-1,0/0,math.huge,"wrong"}) do
        local d=Rules.read(nil,40); d.receipts.bad=bad
        eq(pcall(Rules.read,d,40),false)
    end
    local d=Rules.read(nil,40); d.equipped="unowned"
    eq(pcall(Rules.read,d,40),false)
end)
test("bad operation cannot mint currency or mark a receipt",function()
    for _,bad in ipairs({-1,0,1.5,math.huge,0/0}) do
        local d=Rules.read(nil,40)
        eq(pcall(Rules.apply,d,40,op("bad","hatch",{cost=bad,pet="jackal"})),false)
        eq(d.tokens,40); eq(d.owned.jackal,nil); eq(d.receipts.bad,nil)
        eq(pcall(Rules.apply,d,40,op("bad","earn",{amount=bad})),false)
        eq(d.tokens,40); eq(d.receipts.bad,nil)
    end
    local d=Rules.read(nil,40)
    eq(pcall(Rules.apply,d,40,op("","earn",{amount=8})),false)
    eq(d.tokens,40)
end)
test("sanctuary catches one wave without scattering flock and deduplicates crest",function()
    local C=require("../src/shared/Config")
    local R=require("../src/shared/Rescue")
    local p,team=R.new(),{count=0,untilTime=0}
    local s=C.Spots[1]
    eq(R.step(p,C,team,0,s.x,9,s.z,0),"Found")
    local t=10+(115-45)/C.WaveSpeed
    local charged=0
    local function shield()
        charged+=1
        return true
    end
    eq(R.step(p,C,team,t,0,9,-45,0,nil,shield),"Shield")
    eq(#p.flock,1)
    eq(charged,1)
    R.step(p,C,team,t+.01,0,9,-45,0,nil,shield)
    eq(charged,1)
    eq(R.step(p,C,team,t+15,0,9,-45,0,nil,function() return false end),"Wave")
    eq(#p.flock,0)
end)
test("malformed weight pools reject instead of silently changing odds",function()
    for _,pool in ipairs({
        {{id="jackal",weight=9999}},
        {{id="jackal",weight=10001}},
        {{id="jackal",weight=10001},{id="gull",weight=-1}},
        {{id="jackal",weight=0},{id="gull",weight=10000}},
    }) do eq(pcall(Rules.roll,pool,1),false) end
end)

test("shared contact and skill capture preserves golden refill, dedup and flock cap",function()
    local C=require("../src/shared/Config")
    local R=require("../src/shared/Rescue")
    local a,b=R.new(),R.new()
    local id,_,number=C.golden(C.GoldFirst)
    assert(id and number>0)
    local team={count=0,untilTime=0,golden=id,goldNumber=number}
    -- A golden arrival refreshes a cooling ordinary duck, not one already in hand.
    a.taken[id]=C.GoldFirst+C.Refill
    local can,shiny=R.canCapture(a,team,id)
    eq(can,true); eq(shiny,true)
    local kind,gold=R.capture(a,C,team,id)
    eq(kind,C.Spots[id].kind); eq(gold,true)
    eq(a.carriedGold[id],true); eq(a.lastGold,number)
    eq(R.capture(a,C,team,id),nil); eq(#a.flock,1)
    -- Another player can collect the same scheduled golden bird independently.
    local _,personal=R.capture(b,C,team,id)
    eq(personal,true)
    local worth,golden=R.worth(a,C)
    eq(worth,1+C.GoldBonus); eq(golden,1)
    -- Banking pays the special stars, but only the physical duck count earns pet tokens.
    local event,n,score=R.step(a,C,team,C.GoldFirst+.1,0,9,0,0)
    eq(event,"Home"); eq(n,1); eq(score,1+C.GoldBonus)
    eq(a.gold[kind],true); eq(a.total,1); eq(#a.flock,0)
    eq(next(a.carriedGold),nil); eq(R.capture(a,C,team,id),nil)
    local wallet=Rules.apply(nil,40,op("capture-bank","earn",{amount=n*8}))
    eq(wallet.tokens,48); assert(score~=n*8,"stars and tokens must stay separate")
    R.refresh(a,C.GoldFirst+.1+C.Refill)
    local ordinary,stillGolden=R.capture(a,C,team,id)
    eq(ordinary,kind); eq(stillGolden,false)
    -- Losing an unbanked golden bird lets that player retry during its schedule.
    eq(R.release(b,C,C.GoldFirst+.2,false),1)
    eq(b.lastGold,0)
    local _,retry=R.capture(b,C,team,id)
    eq(retry,true)
    for index in ipairs(C.Spots) do
        if #b.flock<C.Limit and index~=id then R.capture(b,C,team,index) end
    end
    eq(#b.flock,C.Limit)
    for index in ipairs(C.Spots) do eq(R.capture(b,C,team,index),nil) end
    eq(R.capture(b,C,team,0),nil)
end)

test("guarantees cap bad luck, prefer a new chase pet and survive old profiles",function()
    local pets={sproutling={rarity="Common"},lantern={rarity="Common"},comet={rarity="Rare"},gull={rarity="Rare"},leviathan={rarity="Mythic"},jackal={rarity="Mythic"}}
    local pool={{id="sproutling",weight=3000},{id="lantern",weight=3000},{id="comet",weight=1750},{id="gull",weight=1750},{id="leviathan",weight=250},{id="jackal",weight=250}}
    local g={rare=5,chase=25}
    local d=Rules.read(nil,1e6)
    local function hatch(n,roll)
        local id=Rules.pick(pool,pets,d,g,roll)
        d=Rules.apply(d,1e6,op("h"..n,"hatch",{cost=40,pet=id,rarity=pets[id].rarity}))
        return id
    end
    -- The worst roll every time still reaches every tier on schedule.
    local rares,chases={},{}
    for n=1,50 do
        local r=pets[hatch(n,1)].rarity
        if r~="Common" then table.insert(rares,n) end
        if r=="Mythic" then table.insert(chases,n) end
    end
    eq(rares[1],5); eq(rares[2],10); eq(chases[1],25); eq(chases[2],50); eq(#chases,2)
    assert(d.owned.leviathan==1 and d.owned.jackal==1,"second guarantee should be the missing pet")
    -- Normal odds are untouched when nothing is due.
    local fresh=Rules.read(nil,40)
    for roll=1,10000 do eq(Rules.pick(pool,pets,fresh,g,roll),Rules.roll(pool,roll)) end
    -- A natural win resets the count. Older saves without counters still load and hatch.
    d=Rules.read({v=1,tokens=500,owned={},equipped="",receipts={}},40)
    hatch("x",1); eq(d.dryChase,1)
    hatch("y",10000); eq(d.dryChase,0); eq(d.dryRare,0)
    for _,bad in ipairs({-1,.5,"3",0/0}) do
        local p=Rules.read(nil,40); p.dryChase=bad
        eq(pcall(Rules.read,p,40),false)
    end
end)
test("hatch chooses from the saved profile, replays exactly and honors a new pet when guaranteed",function()
    local pets={a={rarity="Common"},b={rarity="Rare"},m={rarity="Mythic"},n={rarity="Mythic"}}
    local pool={{id="a",weight=9000},{id="b",weight=900},{id="m",weight=50},{id="n",weight=50}}
    local function hatch(id,roll) return op(id,"hatch",{cost=40,roll=roll,pool=pool,pets=pets,guarantee={rare=5,chase=25}}) end
    -- Two sessions both hold a copy at 23 dry hatches. Only the saved profile counts.
    local saved=Rules.read({v=1,tokens=400,owned={m=1},equipped="",receipts={},dryRare=1,dryChase=23},40)
    saved=Rules.apply(saved,40,hatch("one",1))
    eq(saved.awards.one,"a"); eq(saved.dryChase,24)
    saved=Rules.apply(saved,40,hatch("two",1))
    eq(saved.awards.two,"n"); eq(saved.dryChase,0)
    -- A retry after an unclear network result changes nothing and reveals the same pet.
    local tokens=saved.tokens
    saved=Rules.apply(saved,40,hatch("two",1))
    eq(saved.tokens,tokens); eq(saved.awards.two,"n"); eq(saved.owned.n,1)
    -- Even a natural Mythic roll becomes the missing one when the guarantee is due.
    local d=Rules.read({v=1,tokens=400,owned={m=1},equipped="",receipts={},dryRare=0,dryChase=24},40)
    eq(Rules.apply(d,40,hatch("due",9925)).awards.due,"n")
    d=Rules.read({v=1,tokens=400,owned={m=1},equipped="",receipts={},dryChase=9e12,dryRare=9e12},40)
    eq(d.dryChase,1000)
    -- Too poor: no award, no receipt, counters unchanged.
    d=Rules.read({v=1,tokens=10,owned={},equipped="",receipts={},dryChase=7},40)
    d=Rules.apply(d,40,hatch("poor",1)); eq(d.awards.poor,nil); eq(d.receipts.poor,nil); eq(d.dryChase,7)
    -- Old awards leave with their receipts.
    d=Rules.read({v=1,tokens=400,owned={a=1},equipped="",receipts={old=1},awards={old="a"}},40)
    local later=hatch("later",1); later.time=1+86400*4
    d=Rules.apply(d,40,later); eq(d.awards.old,nil); eq(d.awards.later,"a")
end)
print(string.format("Pet checks: %d/%d passed",cases-failures,cases))
assert(failures==0,"pet test failures")
