-- Run from the repository root with luau tests/run.luau.
-- These tests drive the real shared modules. They do not simulate Roblox networking or collisions.
local C = require("../src/shared/Config")
local R = require("../src/shared/Rescue")
local Ledger = require("../src/shared/Ledger")

local cases, failures = 0, 0
local function test(name, run)
    cases += 1
    local ok, err = pcall(run)
    if ok then
        print("PASS", name)
    else
        failures += 1
        print("FAIL", name, err)
    end
end
local function equal(actual, expected)
    assert(actual == expected, "expected "..tostring(expected)..", got "..tostring(actual))
end
local function near(a,b)
    assert(math.abs(a-b) < 1e-6, "expected "..tostring(b)..", got "..tostring(a))
end
local function crew()
    return {count=0, untilTime=0}
end
local rootY = C.Floor + 3
local function touch(p, team, id, t)
    local s=C.Spots[id]
    return R.step(p, C, team, t, s.x, rootY, s.z, 0)
end
local function bank(p, team, t)
    return R.step(p, C, team, t, 0, rootY, 0, 0)
end

-- Constant-speed polyline through each pickup center and back to the bank.
-- Jump from rest vertically when a breaker is close on approach. No input after a loss.
local function route(lane, start, count, dt, dodge)
    local p,team=R.new(),crew()
    local x,z,t = 0,0,start
    local launch = -math.huge
    local last = {time=t,credit=11,x=x,y=rootY,z=z}
    local steps=0
    for k=1,count+1 do
        local s = if k<=count then C.Spots[(lane-1)*6+k] else {x=0,z=0}
        while true do
            local dx,dz=s.x-x,s.z-z
            local left=math.sqrt(dx*dx+dz*dz)
            if left<1e-5 then break end
            local wave = C.wave(t,lane)
            local _,along = C.locate(x,z)
            if dodge and wave and wave>along and wave-along<=10 and t-launch>0.6 then launch=t end
            local elapsed = math.min(dt,left/C.Speed)
            t+=elapsed
            x+=dx/left*C.Speed*elapsed
            z+=dz/left*C.Speed*elapsed
            local age=t-launch
            local h=if age<=0.6 then math.max(0,58*age-196.2*age*age/2) else 0
            local y=rootY+h
            local ok,credit=R.validStep(last,x,y,z,t)
            assert(ok,"legitimate motion rejected")
            last={x=x,y=y,z=z,time=t,credit=credit}
            local kind,n,points=R.step(p,C,team,t,x,y,z,h)
            steps+=1
            assert(steps<1000)
            if kind=="Splash" or kind=="Wave" or kind=="Home" then
                return kind,n,points,p,t-start
            end
        end
    end
    return "No bank",0,0,p,t-start
end

test("map layout and first playable route in all four directions",function()
    equal(#C.Lanes,4)
    equal(C.CoreSpotCount,24)
    equal(C.LegacySpotCount,47)
    equal(#C.Spots,423)
    local seen={}
    local extraCounts={0,0,0,0}
    for i,s in ipairs(C.Spots) do
        equal(C.locate(s.x,s.z),s.lane)
        if i<=C.CoreSpotCount then equal(s.lane,1+math.floor((i-1)/6))
        elseif i<=C.LegacySpotCount then extraCounts[s.lane]+=1 end
        assert(C.Birds[s.kind])
        seen[s.kind]=true
    end
    equal(extraCounts[1],6);equal(extraCounts[2],6);equal(extraCounts[3],5);equal(extraCounts[4],6)
    for i in ipairs(C.Birds) do assert(seen[i],"unobtainable bird") end
    for lane=1,#C.Lanes do
        local result,n,score,p,seconds=route(lane,0,1,0.1,false)
        equal(result,"Home")
        equal(n,1)
        equal(score,1)
        equal(p.total,1)
        assert(seconds<5)
    end
end)

test("all calm routes, both forks, six birds, multiple sample rates",function()
    for lane=1,#C.Lanes do
        for _,interval in ipairs({0.05,0.10,0.20}) do
            for _,start in ipairs({0,45+(lane-1)*3,93+(lane-1)*3}) do
                local result,n,score,p,seconds=route(lane,start,6,interval,false)
                equal(result,"Home")
                equal(n,6)
                equal(score,21)
                equal(p.best,6)
                assert(p.seen[lane+2] and p.seen[8])
                -- Only the deliberate longer Lilac route receives its exact
                -- measured extra centerline distance / original speed.
                assert(seconds<=11+(if lane==3 then 21.664436097203435/C.Speed else 0))
            end
        end
    end
end)

test("missed and timed jumps on the same outward line, each lane",function()
    for lane=1,#C.Lanes do
        local start=10+(lane-1)*3
        local outcome,lost,_,p=route(lane,start,6,0.05,false)
        equal(outcome,"Wave")
        assert(lost>0)
        equal(p.total,0)
        equal(#p.flock,0)
        local outcome2,n,_,jumper=route(lane,start,6,0.05,true)
        equal(outcome2,"Home")
        equal(jumper.jumps,1)
        assert(n>=4 and n<=C.Limit)
    end
end)

test("phase sweep includes successful and failed unassisted full routes",function()
    -- Same shortest center-to-center route sampler and unchanged wave clock.
    -- Only Lilac site18 was deliberately moved away from the ferry:
    -- 21.6644360972 studs longer round trip (1.083221805s at C.Speed).
    local oldLast=22+95
    local newLast=math.sqrt(11.5^2+31.5^2)+math.sqrt(11.5^2+104.5^2)
    near(newLast-oldLast,21.664436097203435)
    for lane=1,#C.Lanes do
        local success=0
        for phase=0,47 do
            local kind,n=route(lane,10+(lane-1)*3+phase,6,0.1,false)
            assert(kind=="Home" or kind=="Wave", kind)
            if kind=="Home" then
                equal(n,6)
                success+=1
            end
        end
        equal(success,if lane==3 then 12 else 18)
        assert(success>0 and success<48)
    end
    print("  deterministic full-trip departure phases clear: 18/18/12/18 of 48")
end)

test("breaker schedule, lane phase and cadence over repeated cycles",function()
    for lane=1,#C.Lanes do
        local initial=10+(lane-1)*3
        local d,forecast,index=C.wave(0,lane)
        equal(d,nil)
        equal(forecast,initial)
        equal(index,0)
        for cycle=0,4 do
            for i,at in ipairs({0,15,28}) do
                local t=initial+48*cycle+at
                local dist,nextWave,no=C.wave(t,lane)
                equal(no,3*cycle+i)
                equal(nextWave,({15,13,20})[i])
                near(dist,115)
                near(C.wave(t+3,lane),115-3*C.WaveSpeed)
                equal(C.wave(t+7,lane),nil)
            end
        end
    end
end)

test("jump threshold and wave deduplication",function()
    local p,team=R.new(),crew()
    equal(touch(p,team,1,0),"Found")
    local t=10+70/C.WaveSpeed
    equal(R.step(p,C,team,t,0,rootY+C.JumpClearance,-45,C.JumpClearance),"Leap")
    R.step(p,C,team,t+0.01,0,rootY,-45,0)
    equal(p.jumps,1)
    assert(#p.flock>=1)
    equal(R.step(p,C,team,t+15,0,rootY+C.JumpClearance-0.01,-45,C.JumpClearance-0.01),"Wave")
    equal(#p.flock,0)
    equal(next(p.seen),nil)
    equal(touch(p,team,1,t+15.1),"Found")
end)

test("pickups are personal, capped, withheld while carried and replenished once",function()
    local a,b,team=R.new(),R.new(),crew()
    for i=1,C.Limit do equal(touch(a,team,i,0),"Found") end
    equal(touch(a,team,C.Limit+1,0),nil)
    equal(R.refresh(a,1e5),false)
    equal(touch(b,team,1,0),"Found")
    equal(touch(b,team,1,0),nil)
    equal(bank(a,team,1),"Home")
    equal(bank(a,team,1),nil)
    equal(a.total,C.Limit)
    equal(#b.flock,1)
    equal(R.refresh(a,1+C.Refill-0.001),false)
    equal(R.refresh(a,1+C.Refill),true)
    equal(R.refresh(a,1+C.Refill),false)
    equal(touch(a,team,1,1+C.Refill),"Found")
end)

test("team progression, overflow, exact bonus expiry and non-stacking windows",function()
    local team=crew()
    local function deposit(n,t,paid)
        local p=R.new()
        -- Synthetic deposits isolate team accounting from wave timing.
        for i=1,n do equal(touch(p,team,6+i,0),"Found") end
        local kind,flock,score=bank(p,team,t)
        equal(kind,"Home")
        equal(flock,n)
        equal(score,paid)
        equal(p.points,paid)
    end
    for _=1,3 do deposit(6,1,21) end
    deposit(5,2,15)
    equal(team.count,23)
    deposit(3,3,6)
    equal(team.count,2)
    equal(team.untilTime,3+C.Boost)
    for _=1,4 do deposit(6,4,42) end
    equal(team.count,2)
    equal(team.untilTime,4+C.Boost)
    deposit(1,team.untilTime-0.001,2)
    deposit(1,team.untilTime,1)
end)

test("miss, high jump, edge of bank, low water and unsupported areas",function()
    local p,team=R.new(),crew()
    equal(R.step(p,C,team,0,0,rootY,-29+C.Radius+0.01,0),nil)
    equal(R.step(p,C,team,0,0,14,-29,5),nil)
    equal(touch(p,team,1,0),"Found")
    equal(R.step(p,C,team,0,0,16,0,7),nil)
    equal(R.step(p,C,team,0,C.Bank+0.01,rootY,0,0),nil)
    equal(R.step(p,C,team,0,C.Bank,rootY,0,0),"Home")
    -- The old x120,z0 field connector is explicitly retired. It must
    -- no longer be treated as a safe movement surface or a bank.
    local retired,retiredLost=R.step(p,C,team,0,120,rootY,0,0)
    equal(retired,"Splash");equal(retiredLost,0);equal(p.total,1);equal(p.points,1)
    for _,v in ipairs({{20,4,0},{40,9,20},{120,9,30},{240,9,40},{360,9,30}}) do
        equal(touch(p,team,2,0),"Found")
        local kind,lost=R.step(p,C,team,1,v[1],v[2],v[3],0)
        equal(kind,"Splash")
        equal(lost,1)
        equal(p.total,1)
        equal(p.best,1)
        equal(p.points,1)
        equal(p.seen[2],nil)
    end
end)

test("trim progression rejects malformed or unauthorized inputs",function()
    local p=R.new()
    equal(R.setTrim(p,1),true)
    equal(R.setTrim(p,nil),false)
    for _,v in ipairs({false,{},0,2,3,-1,999,2.5,"1",math.huge,0/0}) do
        equal(R.setTrim(p,v),false)
        equal(p.trim,1)
    end
    p.total=5
    equal(R.setTrim(p,2),true)
    p.total=19
    equal(R.setTrim(p,3),false)
    equal(p.trim,2)
    p.total=20
    equal(R.setTrim(p,3),true)
end)

test("spawn, nonfinite coordinates, teleports, vertical burst and distance budget",function()
    equal(R.validStep(nil,0,rootY,0,0),true)
    equal(R.validStep(nil,24.1,rootY,0,0),false)
    local l={x=0,y=rootY,z=0,credit=11,time=0}
    for _,bad in ipairs({math.huge,-math.huge,0/0}) do
        equal(R.validStep(l,bad,rootY,0,0),false)
        equal(R.validStep(l,0,bad,0,0),false)
        equal(R.validStep(l,0,rootY,bad,0),false)
    end
    equal(R.validStep(l,95,rootY,0,10),false)
    equal(R.validStep(l,0,rootY+20,0,0.05),false)
    local ok,credit=R.validStep(l,6,rootY,8,0.1)
    equal(ok,true)
    near(credit,1)
    l={x=6,z=8,time=0.1,credit=credit,y=rootY}
    equal(R.validStep(l,9,rootY,8,0.1),false)
    equal(R.validStep(l,9,rootY,8,0.2),true)
    -- Sustained above-budget travel must exhaust the burst allowance.
    local slow={x=0,z=0,time=0,credit=11,y=rootY}
    local fast=slow
    local exhausted=false
    for i=1,12 do
        local t=i/10
        local valid,nextCredit=R.validStep(slow,2*i,rootY,0,t)
        assert(valid)
        slow={x=2*i,z=0,time=t,credit=nextCredit,y=rootY}
        if not exhausted then
            local allowed,remainder=R.validStep(fast,4*i,rootY,0,t)
            if allowed then
                fast={x=4*i,z=0,time=t,credit=remainder,y=rootY}
            else
                exhausted=true
            end
        end
    end
    assert(exhausted)
end)

local function session(id,n,points,best,t,seen)
    return {id=id,total=n,points=points,best=best,time=t,seen=seen or {}}
end

test("interleaved receipts are idempotent with out-of-order saves",function()
    local a=session("a",3,6,3,1,{[1]=true,[8]=true})
    local b=session("b",1,1,1,2,{[2]=true})
    local a2=session("a",5,9,3,3,{[3]=true})
    local profile
    for _,batch in ipairs({a,b,a2,a2,b,a}) do profile=Ledger.apply(profile,batch) end
    equal(profile.total,6)
    equal(profile.points,10)
    equal(profile.best,3)
    for _,i in ipairs({"1","2","3","8"}) do equal(profile.seen[i],true) end
    equal(profile.receipts.a[1],5)
    equal(profile.receipts.a[2],9)
    equal(profile.receipts.b[1],1)
    -- Neither half of a partially stale receipt may advance the other field.
    for _,stale in ipairs({session("a",4,12,3,4),session("a",6,8,3,4)}) do
        profile=Ledger.apply(profile,stale)
        equal(profile.total,6)
        equal(profile.points,10)
    end
    local newer=Ledger.apply(profile,session("c",2,3,2,4+86400*3))
    equal(next(newer.receipts),"c")
    equal(newer.total,8)
    equal(newer.points,13)
    equal(newer.best,3)
end)

test("reject unreadable profiles without silently replacing data",function()
    local a,b=Ledger.read(nil),Ledger.read(nil)
    a.seen["1"]=true
    equal(next(b.seen),nil)
    for _,bad in ipairs({false,{},1,"wrong"}) do
        local ok=pcall(Ledger.read,bad)
        equal(ok,false)
    end
    for _,key in ipairs({"total","points","best"}) do
        for _,value in ipairs({-1,0.5,math.huge,0/0,"10",1e13}) do
            local profile=Ledger.read(nil)
            profile[key]=value
            local ok=pcall(Ledger.read,profile)
            equal(ok,false)
        end
    end
    for _,key in ipairs({"v","seen","receipts"}) do
        local profile=Ledger.read(nil)
        profile[key]=nil
        local ok=pcall(Ledger.read,profile)
        equal(ok,false)
    end
end)

test("malformed nested receipts and album records fail closed",function()
    for index,receipts in ipairs({
        {a="corrupt"}, {a={1,2}}, {a={-1,1,3}}, {a={1,0/0,3}},
        {a={1,1,math.huge}}, {a={1,1,"3"}}, {[4]={1,1,3}},
    }) do
        local d=Ledger.read(nil)
        d.receipts=receipts
        local ok=pcall(Ledger.read,d)
        assert(not ok, "accepted bad receipt #"..index)
    end
    for index,seen in ipairs({{bad=true},{["2"]="yes"},{["1"]={}}}) do
        local d=Ledger.read(nil)
        d.seen=seen
        local ok=pcall(Ledger.read,d)
        assert(not ok, "accepted bad album #"..index)
    end
end)

test("invalid session deltas cannot reach a new save",function()
    for _,key in ipairs({"total","points","best","time"}) do
        for _,value in ipairs({-1,0.5,math.huge,0/0,"2"}) do
            local s=session("a",2,3,2,8)
            s[key]=value
            local ok=pcall(Ledger.apply,nil,s)
            assert(not ok, "accepted session "..key.." = "..tostring(value))
        end
    end
    for _,id in ipairs({"",false,42,{}}) do
        local ok=pcall(Ledger.apply,nil,session(id,1,1,1,8))
        assert(not ok, "accepted invalid session ID")
    end
    -- A previous best can be higher than the number rescued this session.
    local d=Ledger.apply(nil,session("old",6,21,6,8))
    d=Ledger.apply(d,session("new",1,1,6,9))
    equal(d.total,7)
    equal(d.best,6)
end)

test("jump cue respects approach speed, distance and safe zone",function()
    assert(C.contact(90,50,20)>1)
    near(C.contact(65,50,20),11.8/34)
    equal(C.contact(65,50,-20),nil)
    equal(C.contact(nil,50,0),nil)
    equal(C.contact(24,18,0),nil)
    equal(C.contact(42,50,20),nil)
    assert(C.contact(65,50,20,19))
    equal(C.contact(65,50,20,19.01),nil)
    for _,speed in ipairs({0,10,20}) do
        local atCue=50+3.2+(.47*(C.WaveSpeed+speed))
        local eta=C.contact(atCue,50,speed)
        assert(eta<.48)
        for _,delay in ipairs({0,.1,.25,.35}) do
            local age=eta-delay
            assert(58*age-196.2*age^2/2>=C.JumpClearance)
        end
    end
end)

test("batched movement cannot cross a whole wave between samples",function()
    local t=10+(115-60)/C.WaveSpeed
    local previous={x=0,z=-56,time=t}
    equal(R.step(R.new(),C,crew(),t+.25,0,9,-61,0,previous),"Wave")
    equal(R.step(R.new(),C,crew(),t+.25,0,13,-61,4,previous),"Leap")
end)

-- Crew goals: golden arrivals, wave bonus, orders, ranks and paired returns.
local function at(p,team,t,x,z,h)
    return R.step(p,C,team,t,x,rootY+(h or 0),z,h or 0)
end

test("golden schedule covers every bird, never repeats a pier and never uses the starter spot",function()
    equal(C.golden(0),nil)
    local kinds,lastLane={},nil
    for n=0,39 do
        local t=C.GoldFirst+C.GoldEvery*n
        local spot,left,number=C.golden(t)
        equal(number,n+1)
        equal(left,C.GoldStay)
        equal(C.golden(t+C.GoldStay-0.01),spot)
        equal(C.golden(t+C.GoldStay),nil)
        local s=C.Spots[spot]
        assert(s.lane~=lastLane and (spot-1)%6~=0)
        lastLane=s.lane
        kinds[s.kind]=true
    end
    for i in ipairs(C.Birds) do assert(kinds[i],"no golden "..i) end
end)

test("golden duck pays once, is personal, refills its spot and can be retried after a loss",function()
    local a,b,team=R.new(),R.new(),crew()
    equal(touch(a,team,2,0),"Found")
    equal(bank(a,team,1),"Home")
    equal(a.points,1)
    team.golden,team.goldNumber=2,1
    for _,p in ipairs({a,b}) do
        local kind,_,shiny=touch(p,team,2,2)
        equal(kind,"Found")
        equal(shiny,true)
        equal(touch(p,team,2,2),nil)
    end
    local _,_,score=bank(a,team,3)
    equal(score,1+C.GoldBonus)
    equal(a.gold[C.Spots[2].kind],true)
    equal(touch(a,team,2,4),nil)
    equal(R.step(b,C,team,4,20,4,0,0),"Splash")
    equal(next(b.gold),nil)
    local _,_,again=touch(b,team,2,5)
    equal(again,true)
    -- An ordinary bird already in the flock never turns golden or duplicates.
    local c=R.new()
    team.golden=nil
    touch(c,team,3,6)
    team.golden,team.goldNumber=3,2
    equal(touch(c,team,3,6),nil)
    equal(#c.flock,1)
end)

test("wave bonus needs passengers, is capped, doubles with the crew and is lost with the flock",function()
    local function leapOver(p,team,cycle)
        local t=10+48*cycle+70/C.WaveSpeed
        return at(p,team,t,0,-45,C.JumpClearance)
    end
    local p,team=R.new(),crew()
    local kind,gain=leapOver(p,team,0)
    equal(kind,"Leap")
    equal(gain,0)
    for i=7,12 do touch(p,team,i,60) end
    equal(#p.flock,6)
    for cycle=2,5 do leapOver(p,team,cycle) end
    equal(p.daring,C.DaringCap)
    equal(R.worth(p,C),21+C.DaringCap)
    team.untilTime=1e6
    local _,_,score=bank(p,team,300)
    equal(score,2*(21+C.DaringCap))
    equal(p.daring,0)
    local q=R.new()
    touch(q,team,7,0)
    leapOver(q,team,6)
    equal(q.daring,1)
    equal(R.step(q,C,team,400,20,4,0,0),"Splash")
    equal(q.daring,0)
    equal(R.worth(q,C),0)
end)

test("every order can be finished, pays once and the list repeats with a new pier",function()
    local p,team=R.new(),crew()
    local function trip(ids,t,gold)
        team.golden,team.goldNumber=gold,if gold then t else 0
        for _,id in ipairs(ids) do equal(touch(p,team,id,t),"Found") end
        equal(bank(p,team,t),"Home")
        local before=p.points
        R.progress(p,C,"Home",0)
        R.refresh(p,t+C.Refill)
        return p.points-before
    end
    equal(trip({1,2},0),0)
    equal(trip({1,2,3},100),5)
    R.progress(p,C,"Leap",0)
    equal(p.order,2)
    R.progress(p,C,"Leap",2)
    equal(p.order,3)
    equal(trip({1,2},200),0)
    equal(trip({7,8},300),0)
    equal(p.orderCount,2)
    equal(trip({7},400),6)
    equal(trip({1,2,3,4,5},500),0)
    equal(trip({1,2,3,4,5,6},600),10)
    equal(trip({1},700),0)
    equal(trip({2},800,2),10)
    equal(trip({1,2},900),0)
    equal(trip({1,7},1000),12)
    for i=1,3 do R.progress(p,C,"Leap",1) end
    equal(p.order,8)
    for i=1,3 do equal(trip({1,2,3,4,5,6},1100+100*i),0) end
    equal(trip({1,2},1500),12)
    equal(p.order,9)
    equal(p.orderCount,0)
    local _,first=C.order(3)
    local _,second=C.order(11)
    assert(first~=second)
    R.skip(p)
    equal(p.order,10)
end)

test("two piers can be combined on foot by circling outside the bank ring",function()
    local p,team=R.new(),crew()
    local x,z,t=0,-29,0
    equal(at(p,team,t,x,z),"Found")
    local last={x=x,y=rootY,z=z,time=t,credit=11}
    local function walk(tx,tz)
        while math.abs(tx-x)+math.abs(tz-z)>1e-6 do
            local d=math.sqrt((tx-x)^2+(tz-z)^2)
            local s=math.min(d,C.Speed/30)
            x,z,t=x+(tx-x)/d*s,z+(tz-z)/d*s,t+1/30
            local ok,credit=R.validStep(last,x,rootY,z,t)
            assert(ok)
            local kind=R.step(p,C,team,t,x,rootY,z,0,last)
            last={x=x,y=rootY,z=z,time=t,credit=credit}
            assert(kind==nil or kind=="Found" or kind=="Home",kind)
        end
    end
    for i=0,12 do local a=i/12*math.pi/2; walk(21*math.sin(a),-21*math.cos(a)) end
    equal(p.total,0)
    walk(29,0)
    equal(#p.flock,2)
    walk(0,0)
    equal(p.total,2)
    p.order=6
    R.progress(p,C,"Home",0)
    equal(p.order,7)
end)

test("paired return pays both once, needs two people and expires",function()
    local a,b,team=R.new(),R.new(),crew()
    local n=C.BuddyFlock
    equal(R.buddy(a,C,team,0,n),nil)
    equal(R.buddy(b,C,team,0,n-1),nil)
    equal(R.buddy(a,C,team,1,n),nil)
    equal(a.points,0)
    equal(R.buddy(b,C,team,1+C.BuddyWindow,n),a)
    equal(a.points,C.BuddyStars)
    equal(b.points,C.BuddyStars)
    equal(R.buddy(b,C,team,10,n),nil)
    equal(R.buddy(a,C,team,10.01+C.BuddyWindow,n),nil)
    equal(a.points,C.BuddyStars)
end)

test("ranks rise in order, announce once and hats match their names",function()
    for i,r in ipairs(C.Ranks) do
        equal(C.rank(r.need),i)
        if i>1 then equal(C.rank(r.need-1),i-1) end
    end
    equal(#C.Hats,#R.Unlocks)
    local p=R.new()
    p.points=C.Ranks[3].need
    R.progress(p,C,"Found",0)
    R.progress(p,C,"Found",0)
    equal(#p.news,1)
    equal(p.news[1][2],3)
    for i,need in ipairs(R.Unlocks) do
        p.total=need
        equal(R.setTrim(p,i),true)
        p.total=need-1
        if i>1 then equal(R.setTrim(p,i),false) end
    end
end)

test("golden finds save, old profiles still open and corrupt ones do not",function()
    local s=session("a",1,9,1,1)
    s.gold={[2]=true}
    local d=Ledger.apply({v=1,total=4,points=4,best=1,seen={},receipts={}},s)
    equal(d.gold["2"],true)
    equal(d.total,5)
    equal(Ledger.apply(d,session("b",1,1,1,2)).gold["2"],true)
    for _,bad in ipairs({5,{x=true},{["1"]="yes"}}) do
        d.gold=bad
        local ok=pcall(Ledger.read,d)
        equal(ok,false)
    end
end)

print(string.format("%d/%d groups passed",cases-failures,cases))
assert(failures==0,"test failures")
