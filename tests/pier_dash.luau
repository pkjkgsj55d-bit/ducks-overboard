local P=require("../src/shared/PierDash")
local C=require("../src/shared/Config")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local ok=true
for i,g in ipairs(P.Gates) do local lane,along,side=C.locate(g.x,g.z) ok=ok and lane==i and math.abs(along-P.Along)<1e-6 and math.abs(side)<1e-6 end
check("one flag on every pier",ok and #P.Gates==4)
check("the pad is on the deck, clear of the eggs",math.sqrt(P.Pad.x^2+P.Pad.z^2)+P.Pad.r<23.5 and math.sqrt((P.Pad.x+8)^2+(P.Pad.z-8)^2)>P.Pad.r+2.8)
local run=P.new(0)
check("flags only count in order",P.step(run,P.Gates[2].x,P.Gates[2].z)==nil and P.step(run,P.Gates[1].x,P.Gates[1].z)=="gate" and run.leg==2)
run=P.new(0) run.x,run.z=P.Gates[1].x-6.8,P.Gates[1].z
check("running past between two looks still counts",P.step(run,P.Gates[1].x+6.8,P.Gates[1].z)=="gate")
run=P.new(0) run.x,run.z=P.Gates[1].x*1.5,P.Gates[1].z*1.5
check("being washed home past a flag does not count",P.step(run,0,0)==nil and run.start==-P.Washed)
run=P.new(0) for i=1,4 do assert(P.step(run,P.Gates[i].x,P.Gates[i].z)=="gate") end
check("home finishes",P.step(run,0,0)==nil and P.step(run,P.Pad.x,P.Pad.z)=="done")
check("clock reads well",P.clock(65.27)=="1:05.2" and P.clock(9.99)=="0:09.9")
