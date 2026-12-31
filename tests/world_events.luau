local E=require("../src/shared/WorldEvents")
local count=0
local function test(name,fn)
    fn()
    count+=1
    print("PASS",name)
end
local function equal(a,b)
    assert(a==b,tostring(a).." ~= "..tostring(b))
end
local function rejected(fn)
    assert(not pcall(fn),"expected invalid input rejection")
end

test("six event IDs rotate without repeat, with exact durations and cooldowns",function()
    local seen={}
    for i=0,#E.Events-1 do
        local now=i*E.CycleSeconds
        local s=E.at(now)
        assert(s.event and not seen[s.event.id])
        seen[s.event.id]=true
        equal(s.startTime,now)
        equal(s.endTime,now+s.event.duration)
        equal(s.event.duration,480)
        equal(E.ActiveSeconds,480)
        equal(E.CycleSeconds,1800)
        equal(s.nextStart-s.endTime,1320)
        equal(E.at(s.endTime-.001).event.id,s.event.id)
        equal(E.at(s.endTime).event,nil)
        equal(E.at(s.nextStart-.001).event,nil)
        assert(E.at(s.nextStart).event.id~=s.event.id)
    end
    equal(E.at(0).event.id,E.at(E.CycleSeconds*#E.Events).event.id)
end)
test("48 UTC half-hour starts each day, exactly eight active minutes and 22 quiet",function()
    local day=math.floor(1800000000/86400)*86400
    local rotations={}
    for i=0,47 do
        local start=day+i*1800
        local current=E.at(start)
        equal(current.startTime,start); equal(current.endTime,start+480); equal(current.nextStart,start+1800)
        assert(current.event)
        rotations[current.event.id]=(rotations[current.event.id] or 0)+1
        equal(E.at(start+479.999).event.id,current.event.id)
        equal(E.at(start+480).event,nil)
        equal(E.at(start+1799.999).event,nil)
        assert(E.at(start+1800).event)
        assert(E.at(start+1800).event.id~=current.event.id)
        equal(E.at(start+6*1800).event.id,current.event.id)
        equal(start%3600,if i%2==0 then 0 else 1800)
    end
    for _,e in ipairs(E.Events) do equal(rotations[e.id],8) end
    equal(E.at(day+86400).event.id,E.at(day).event.id)
end)
test("UTC phase repeat and late join agree",function()
    local start=math.floor(1800000000/E.CycleSeconds)*E.CycleSeconds
    local first=E.at(start)
    equal(E.at(start+59).event.id,first.event.id)
    equal(E.at(first.endTime).event,nil)
    equal(E.at(first.nextStart).cycle,first.cycle+1)
end)
test("exact earned rewards rounded down and never exceed 1.5x",function()
    for i=0,#E.Events-1 do
        local now=i*E.CycleSeconds
        local s=E.at(now)
        local expected=s.event.multiplierBps
        for _,base in ipairs({0,1,21,99,100,10000,1e9}) do
            local a=E.earnedReward(base,now)
            equal(a,math.floor(base*expected/10000))
            assert(a>=base and a<=base*1.5)
            equal(E.earnedReward(base,s.endTime),base)
        end
    end
end)
test("per-event odds match declared integer basis points, inclusive boundary",function()
    local expected={
        blood_moon=2000,slime_rain=2000,meteor_shower=2000,
        celestial_starlight=2000,solar_flare=2000,eclipse=2000,
    }
    for i=0,#E.Events-1 do
        local now=i*E.CycleSeconds
        local s=E.at(now)
        local event=s.event
        equal(event.variantBps,expected[event.id])
        equal(E.rollVariant(true,now,1),event.variant)
        equal(E.rollVariant(true,now,event.variantBps),event.variant)
        equal(E.rollVariant(true,now,event.variantBps+1),nil)
        equal(E.rollVariant(true,now,10000),nil)
        local hits=0
        for roll=1,10000 do
            if E.rollVariant(true,now,roll) then hits+=1 end
            equal(E.rollVariant(false,now,roll),nil)
        end
        equal(hits,event.variantBps)
        equal(E.rollVariant(true,s.endTime,1),nil)
    end
end)
test("invalid times, rewards, eligibility and rolls fail closed",function()
    for _,t in ipairs({-1,math.huge,-math.huge,0/0,"now"}) do
        rejected(function() E.at(t) end)
    end
    for _,base in ipairs({-1,.5,1e10,math.huge,0/0,"10"}) do
        rejected(function() E.earnedReward(base,0) end)
    end
    for _,roll in ipairs({0,10001,-1,2.5,math.huge,0/0,"1"}) do
        rejected(function() E.rollVariant(true,0,roll) end)
    end
    rejected(function() E.rollVariant("paid",0,1) end)
end)
test("equipped event variants grant exact persistent 250x duck credits and 10x luck, strongest only",function()
    local empty=E.equippedStats({})
    equal(empty.duckMultiplier,1)
    equal(empty.luckMultiplier,1)
    for _,event in ipairs(E.Events) do
        local slots={event.variant}
        equal(E.equippedStats(slots).duckMultiplier,250)
        equal(E.equippedStats(slots).luckMultiplier,10)
        equal(E.duckCredits(0,slots),0)
        equal(E.duckCredits(1,slots),250)
        equal(E.duckCredits(6,slots),1500)
        equal(E.duckCredits(6,slots),1500) -- repeat banks, no one-time grant
        equal(E.duckCredits(6,{}),6) -- unequip restores base
    end
    local four={"crimson","slime","eclipse","eclipse"}
    equal(E.duckCredits(6,four),1500)
    equal(E.equippedStats(four).luckMultiplier,10)
    equal(E.duckCredits(1000000,four),250000000)
    equal(E.duckCredits(4,{"","","",""}),4)
    rejected(function() E.equippedStats({"crimson","","","",""}) end)
    rejected(function() E.equippedStats({"fake"}) end)
    rejected(function() E.equippedStats({[2]="slime"}) end)
    rejected(function() E.equippedStats({hidden="eclipse"}) end)
    rejected(function() E.duckCredits(1.5,{"eclipse"}) end)
    rejected(function() E.duckCredits(-1,{"eclipse"}) end)
    rejected(function() E.duckCredits(1000001,{"eclipse"}) end)
end)
test("10x favorable weights normalize to 10000 only on earned hatches; variants stay independent",function()
    local pool={
        {id="sproutling",weight=5200},{id="lantern",weight=3500},{id="comet",weight=800},
        {id="gull",weight=450},{id="leviathan",weight=25},{id="jackal",weight=25},
    }
    local rarities={sproutling="Common",lantern="Common",comet="Rare",gull="Rare",leviathan="Mythic",jackal="Mythic"}
    local base=E.hatchPool(pool,rarities,true,{})
    local paid=E.hatchPool(pool,rarities,false,{"eclipse","slime"})
    local lucky=E.hatchPool(pool,rarities,true,{"eclipse"})
    local four=E.hatchPool(pool,rarities,true,{"eclipse","crimson","slime","meteor"})
    local expected={2396,1613,3687,2074,115,115}
    local sum=0
    for i,entry in ipairs(pool) do
        equal(base[i].weight,entry.weight)
        equal(paid[i].weight,entry.weight)
        equal(lucky[i].weight,expected[i])
        equal(lucky[i].id,entry.id)
        equal(four[i].weight,lucky[i].weight)
        sum+=lucky[i].weight
    end
    equal(sum,10000)
    equal(pool[1].weight,5200) -- pure, no mutation of catalog
    equal(E.rollVariant(true,0,2000),"crimson")
    equal(E.rollVariant(true,0,2001),nil)
    equal(E.rollVariant(false,0,1),nil)
    -- Preserve tiny positive species even when normalized weight rounds to zero.
    local extreme=E.hatchPool({{id="a",weight=1},{id="b",weight=9999}},{a="Common",b="Mythic"},true,{"eclipse"})
    equal(extreme[1].weight,1)
    equal(extreme[2].weight,9999)
    rejected(function() E.hatchPool({{id="a",weight=9999}},{a="Rare"},true,{}) end)
    rejected(function() E.hatchPool({{id="a",weight=5000},{id="a",weight=5000}},{a="Rare"},true,{}) end)
    rejected(function() E.hatchPool({{id="a",weight=10000}},{a="invalid"},true,{}) end)
end)
print("World event groups passed:",count)
