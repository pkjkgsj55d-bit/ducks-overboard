local P=require("../src/shared/PierDash")
local C=require("../src/shared/Config")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local ok=true
for i,g in ipairs(P.Gates) do local lane,along,side=C.locate(g.x,g.z) ok=ok and lane==i and math.abs(along-P.Along)<1e-6 and math.abs(side)<1e-6 end
check("one flag on every pier",ok and #P.Gates==4)
check("the pad is on the deck, clear of the eggs",math.sqrt(P.Pad.x^2+P.Pad.z^2)+P.Pad.r<23.5 and math.sqrt((P.Pad.x+8)^2+(P.Pad.z-8)^2)>P.Pad.r+2.8)
local function start() local run=P.new(0) run.now=0 P.step(run,P.Pad.x,9,P.Pad.z,0) return run end
-- Runs in a straight line at a set speed, looking 15 times a second.
local function go(run,x,z,speed,y,every)
    every=every or 1/15
    while true do
        local px,pz=run.px or P.Pad.x,run.pz or P.Pad.z
        local d=math.sqrt((x-px)^2+(z-pz)^2)
        if d<1e-6 then return end
        local s=math.min(1,speed*every/d)
        run.px,run.pz=px+(x-px)*s,pz+(z-pz)*s
        run.now+=every
        if P.step(run,run.px,y or 9,run.pz,run.now)=="done" then run.done=run.now end
    end
end
local function lap(run,speed,y,every) go(run,0,0,speed,y,every) for _,g in ipairs(P.Gates) do go(run,g.x,g.z,speed,y,every) go(run,0,0,speed,y,every) end go(run,P.Pad.x,P.Pad.z,speed,y,every) end
local run=start() lap(run,20) check("a clean lap finishes",run.done~=nil and run.start==0)
run=start() lap(run,28,nil,.4) check("a sprinter with late updates finishes",run.done~=nil)
run=start() lap(run,60) check("running at twice the top speed never passes a flag",run.leg==1)
run=start() lap(run,20,40) check("flying over the flags does not count",run.leg==1)
run=start() lap(run,20,4.6) check("swimming past the flags does not count",run.leg==1)
run=start() for i=1,4 do for _=1,5 do run.now+=.2 P.step(run,P.Gates[i].x,9,P.Gates[i].z,run.now) end end
check("warping from flag to flag never counts, even when it waits there",run.leg==1)
run=start() for i=1,5 do run.now+=.1 local g=P.target(i) P.step(run,g.x,100,g.z,run.now) end
check("positions high in the sky never count",run.leg==1)
run=start() go(run,0,0,20) go(run,P.Gates[1].x,P.Gates[1].z-9,20) local leg=run.leg
run.px,run.pz=0,0 run.now+=.5 P.step(run,0,9,0,run.now)
check("a trip home by wave costs time and passes nothing",leg==2 and run.leg==2 and run.start==-P.Washed)
go(run,P.Gates[2].x,P.Gates[2].z,20) check("and the race goes on from there",run.leg==3)
run=start() go(run,0,0,20) go(run,0,-20,20) P.step(run,0,9,-50,run.now+.05) P.step(run,0,9,-20,run.now+.5) run.now+=.5
check("a harbor correction back to the same spot is free",run.start==0 and not run.held)
run=start() P.step(run,0/0,9,0,1) check("broken numbers are ignored",run.leg==1 and run.x==P.Pad.x)
run=P.new(0) for i=1,4 do P.step(run,P.Gates[1].x,9,P.Gates[1].z,i*.05) end
check("the first position to arrive cannot be the first flag",run.leg==1 and run.x==P.Pad.x)
check("clock reads well",P.clock(65.27)=="1:05.2" and P.clock(9.99)=="0:09.9")
