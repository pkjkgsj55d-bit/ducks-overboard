-- Sprint, fatigue and the server's movement budget.
local S=require("../src/shared/Stamina")
local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local function near(a,b,e) assert(math.abs(a-b)<=e,"expected "..b..", got "..a) end
local function runOut(ducks,dt)
    local s,t=S.new(),0
    while S.step(s,dt,true,true,ducks,false) do t+=dt end
    assert(s.winded and s.value==0)
    return t,s
end
for _,dt in ipairs({1/60,1/30,1/10}) do
    near(runOut(0,dt),S.Max/S.Drain,.15)
    near(runOut(6,dt),S.Max/(S.Drain+6*S.DrainPerDuck),.15)
end
assert(runOut(6,1/30)<runOut(0,1/30)*.7)
print("PASS a full flock tires a runner sooner, at any frame rate")
local _,s=runOut(0,1/30)
assert(S.speed(s)==S.Winded and S.Winded<S.Walk and S.Winded>C.WaveSpeed)
local t=0
while s.winded do assert(not S.step(s,1/30,true,true,0,false)) t+=1/30 end
near(t,S.Recovered/S.Stroll,.1)
assert(S.step(s,1/30,true,true,0,false) and S.speed(s)==S.Sprint)
print("PASS a winded player slows, cannot sprint until recovered and still outruns a wave")
local function recover(moving,home)
    local q=S.new() q.value=0
    S.step(q,.5,false,moving,0,home)
    return q.value
end
assert(recover(false,false)>recover(true,false) and recover(true,true)==2*recover(true,false))
local idle=S.new() idle.value=50
S.step(idle,.1,true,false,0,false)
assert(idle.value>50 and not idle.running)
for _,bad in ipairs({1,"true",{}}) do assert(not S.step(S.new(),.1,bad,true,0,false)) end
local cap=S.new() S.step(cap,99,false,false,0,true) assert(cap.value==S.Max)
print("PASS rest and home restore faster, standing still never drains, odd requests do nothing")
local function travel(speed,allowance)
    local last={x=0,y=9,z=0,time=0,credit=11}
    for i=1,120 do
        local ok,credit=R.validStep(last,i*speed/30%1e9,9,0,i/30,allowance)
        if i*speed/30>120 then return true end
        if not ok then return false end
        last={x=i*speed/30,y=9,z=0,time=i/30,credit=credit}
    end
    return true
end
assert(travel(S.Sprint,S.Allowance) and not travel(S.Sprint*1.6,S.Allowance))
assert(travel(S.Walk) and not travel(S.Walk*1.6))
print("PASS the server accepts real sprinting and still rejects speed cheats")
-- The jump cue must leave a sprinter the same reaction time as a walker.
for _,delay in ipairs({0,.1,.25,.35}) do
    local eta=C.contact(50+3.2+.47*(C.WaveSpeed+S.Sprint),50,S.Sprint)
    assert(eta and eta<.48)
    local age=eta-delay
    assert(58*age-196.2*age^2/2>=C.JumpClearance)
end
print("PASS jump cue still works at sprint speed")
