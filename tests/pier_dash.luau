local P=require("../src/shared/PierDash")
local C=require("../src/shared/Config")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local ok=true
for i,g in ipairs(P.Gates) do local lane,along,side=C.locate(g.x,g.z) ok=ok and lane==i and math.abs(along-P.Along)<1e-6 and math.abs(side)<1e-6 end
check("one flag on every pier",ok and #P.Gates==4)
check("the pad is on the deck, clear of the eggs",math.sqrt(P.Pad.x^2+P.Pad.z^2)+P.Pad.r<23.5 and math.sqrt((P.Pad.x+8)^2+(P.Pad.z-8)^2)>P.Pad.r+2.8)
-- Accepted positions are never far apart, so walk in small steps.
local function go(run,x,z,walking) while true do local dx,dz=x-run.x,z-run.z local d=math.sqrt(dx*dx+dz*dz) if d<1e-6 then return end local s=math.min(1,1/d) if P.step(run,run.x+dx*s,run.z+dz*s,walking~=false)=="done" then return "done" end end end
local run=P.new(0) go(run,0,0) go(run,P.Gates[2].x,P.Gates[2].z) check("flags only count in order",run.leg==1)
run=P.new(0) go(run,0,0) for i,g in ipairs(P.Gates) do go(run,g.x,g.z) assert(run.leg==i+1,"flag "..i) go(run,0,0) end
check("a whole lap finishes on the pad",go(run,P.Pad.x,P.Pad.z)=="done" and run.start==0)
run=P.new(0) go(run,0,0) go(run,P.Gates[1].x,P.Gates[1].z,false) local air=run.leg P.step(run,0,-66,true)
check("jumping past a flag counts once back on the deck",air==1 and run.leg==2)
run=P.new(0) go(run,0,0) go(run,0,-50) P.step(run,0,0,false)
check("a trip home by wave costs time and passes nothing",run.leg==1 and run.start==-P.Washed)
check("the wrong pier or the open sea is not a flag",P.step(P.new(0),60,0,true)==nil and P.step(P.new(0),30,-60,true)==nil)
check("clock reads well",P.clock(65.27)=="1:05.2" and P.clock(9.99)=="0:09.9")
