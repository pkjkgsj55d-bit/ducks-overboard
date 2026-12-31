local E=require("../src/shared/LanternEcho")
local C=require("../src/shared/Config")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local run=E.new()
for i=1,40 do E.grow(run,i%3+1) end
local repeats=false
for i=2,40 do if run.pattern[i]==run.pattern[i-1] then repeats=true end assert(run.pattern[i]>=1 and run.pattern[i]<=4) end
check("no lantern twice in a row",not repeats)
run=E.new() for _=1,3 do E.grow(run,2) end
check("right steps then a full round",E.press(run,run.pattern[1])=="right" and E.press(run,run.pattern[2])=="right" and E.press(run,run.pattern[3])=="round")
E.grow(run,1) check("a new round starts from the first lantern",run.at==1)
check("a wrong step is caught",E.press(run,run.pattern[1]%4+1)=="wrong" and E.score(run)==3)
local safe=true
for i,p in ipairs(E.Pads) do
    local _,along=C.locate(p.x,p.z)
    safe=safe and along+E.Tile<C.Bank and E.padAt(p.x,p.z)==i and not E.inMiddle(p.x,p.z)
    -- Walking straight between any two tiles never touches a third.
    for j,q in ipairs(E.Pads) do for s=0,1,.02 do local hit=E.padAt(p.x+(q.x-p.x)*s,p.z+(q.z-p.z)*s) assert(hit==nil or hit==i or hit==j,"crosses another tile") end end
end
check("tiles are apart and out of reach of waves",safe)
check("the pace has a floor",E.beat(1)>E.beat(5) and E.beat(99)>=.38)
