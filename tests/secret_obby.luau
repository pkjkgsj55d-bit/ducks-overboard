local O=require("../src/shared/SecretObby")
local groups=0
local function test(name,f)
    f()
    groups+=1
    print("PASS",name)
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function near(a,b) assert(math.abs(a-b)<.01) end
-- A deterministic centre-to-centre movement trace at 18 studs/s; checks the
-- actual rules, not Roblox collision physics. Real jumps still need playtest.
local function cross(run,t,from,to)
    local a,b=O.Pads[from],O.Pads[to]
    local distance=math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)
    local length=math.ceil(distance/18/.04)
    local outcome
    for i=1,length do
        t+=.04
        local p=i/length
        local x=a.x+(b.x-a.x)*p
        local z=a.z+(b.z-a.z)*p
        local y=a.y+(b.y-a.y)*p+math.sin(p*math.pi)*2.2
        outcome=O.sample(run,t,x,y,z,if i==length then to else nil)
        assert(outcome~="reset","legal trace reset from "..from.." to "..to)
    end
    return t,outcome
end
test("portal requires authoritative readiness, empty flock and exact proximity",function()
    local p=O.Portal
    eq(O.canEnter(true,0,p.x,p.y,p.z),true)
    eq(O.canEnter(true,0,p.x+p.radius,p.y,p.z),true)
    eq(O.canEnter(true,0,p.x+p.radius+.01,p.y,p.z),false)
    eq(O.canEnter(false,0,p.x,p.y,p.z),false)
    eq(O.canEnter(true,1,p.x,p.y,p.z),false)
    eq(O.canEnter(true,0,math.huge,p.y,p.z),false)
    eq(O.canEnter(true,0,p.x,p.y+7,p.z),false)
end)
test("course jumps fit the standard avatar's gap envelope and remain outside harbor",function()
    for i,p in ipairs(O.Pads) do
        assert(p.x>600 and p.y>O.FallY+8)
        if i>1 then
            local a=O.Pads[i-1]
            local gapX=math.max(0,math.abs(a.x-p.x)-(a.w+p.w)/2)
            local gapZ=math.max(0,math.abs(a.z-p.z)-(a.d+p.d)/2)
            assert(math.sqrt(gapX^2+gapZ^2)<7)
            assert(math.abs(a.y-p.y)<=2)
        end
    end
end)
test("every legal checkpoint advances in order and completion is emitted only once",function()
    local run=O.new("run-1",100)
    local t=100
    for i=1,#O.Pads-1 do
        local result
        t,result=cross(run,t,i,i+1)
        eq(run.checkpoint,i+1)
        eq(result,if i==#O.Pads-1 then "complete" else "checkpoint")
    end
    eq(run.phase,"complete")
    local p=O.Pads[#O.Pads]
    for _=1,20 do
        t+=.05
        eq(O.sample(run,t,p.x,p.y,p.z,#O.Pads),"done")
    end
end)
test("fall and impossible movement reset same checkpoint; no free later checkpoint",function()
    local run=O.new("reset-1",0)
    local t,result=cross(run,0,1,2)
    eq(result,"checkpoint")
    local p=O.Pads[2]
    eq(O.sample(run,t+.05,p.x,O.FallY-1,p.z,nil),"reset")
    eq(run.checkpoint,2)
    O.reposition(run,t+.05)
    near(run.lastX,p.x)
    near(run.lastY,p.y)
    local finish=O.Pads[#O.Pads]
    eq(O.sample(run,t+.1,finish.x,finish.y,finish.z,#O.Pads),"reset")
    eq(run.checkpoint,2)
    O.reposition(run,t+.2)
    t,result=cross(run,t+.2,2,3)
    eq(result,"checkpoint")
    eq(run.checkpoint,3)
end)
test("airborne stalls, backwards clocks, forged contact and invalid coords fail closed",function()
    local run=O.new("r",0)
    local p=O.Pads[1]
    local q=O.Pads[2]
    eq(O.sample(run,.01,p.x,p.y,p.z,2),"running") -- false position cannot advance
    eq(run.checkpoint,1)
    eq(O.sample(run,.02,q.x,q.y,q.z,2),"reset")
    O.reposition(run,.03)
    eq(O.sample(run,1.5,p.x,p.y+1,p.z,nil),"reset")
    O.reposition(run,2)
    eq(O.sample(run,1,p.x,p.y,p.z,1),"reset")
    eq(O.sample(run,2.1,0/0,p.y,p.z,1),"reset")
    assert(not pcall(function() O.new("",0) end))
end)
test("100 independent repeat runs complete without a reward cooldown; each receipt exactly 350",function()
    local credit,receipts=0,{}
    local t=0
    for i=1,100 do
        local run=O.new("unique-"..i,t)
        for j=1,#O.Pads-1 do
            local result
            t,result=cross(run,t,j,j+1)
            if result=="complete" and not receipts[run.id] then
                receipts[run.id]=true
                credit+=O.Reward
            end
        end
        eq(run.phase,"complete")
        local p=O.Pads[#O.Pads]
        eq(O.sample(run,t,p.x,p.y,p.z,#O.Pads),"done")
        eq(credit,i*350)
    end
    eq(credit,35000)
end)
test("native-scale epoch validates only time; monotone checkpoint and replay rules remain",function()
    local t=1.8e9
    local run=O.new("real-clock",t)
    eq(run.lastTime,t);eq(run.stageTime,t);eq(run.lastGround,t)
    local result
    t,result=cross(run,t,1,2)
    eq(result,"checkpoint")
    local p=O.Pads[2]
    eq(O.sample(run,t-.01,p.x,p.y,p.z,2),"reset")
    eq(O.sample(run,t+.01,1e9,p.y,p.z,2),"reset")
    eq(O.sample(run,t+.01,p.x,0/0,p.z,2),"reset")
    eq(O.sample(run,math.huge,p.x,p.y,p.z,2),"reset")
    eq(O.sample(run,0/0,p.x,p.y,p.z,2),"reset")
    eq(O.sample(run,1e12,p.x,p.y,p.z,2),"reset")
    assert(not pcall(O.new,"invalid-time",math.huge))
    assert(not pcall(O.new,"invalid-time",1e12))
    assert(not pcall(O.reposition,run,0/0))
    assert(not O.canEnter(true,0,1e9,p.y,p.z))
    eq(run.checkpoint,2)
    t+=.1;O.reposition(run,t);eq(run.stageTime,t)
    for i=2,#O.Pads-1 do t,result=cross(run,t,i,i+1) end
    eq(result,"complete")
    eq(O.sample(run,t+.01,O.Pads[#O.Pads].x,O.Pads[#O.Pads].y,O.Pads[#O.Pads].z,#O.Pads),"done")
end)
print("Secret obby groups passed:",groups)
