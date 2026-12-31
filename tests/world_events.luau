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
        assert(s.event.duration>=120 and s.event.duration<=150)
        assert(s.nextStart-s.endTime>=450)
        equal(E.at(s.endTime-.001).event.id,s.event.id)
        equal(E.at(s.endTime).event,nil)
        equal(E.at(s.nextStart-.001).event,nil)
        assert(E.at(s.nextStart).event.id~=s.event.id)
    end
    equal(E.at(0).event.id,E.at(E.CycleSeconds*#E.Events).event.id)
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
        blood_moon=250,slime_rain=300,meteor_shower=175,
        celestial_starlight=200,solar_flare=150,eclipse=100,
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
print("World event groups passed:",count)
