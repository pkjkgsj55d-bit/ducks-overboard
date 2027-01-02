local H=require("../src/shared/Main1HazardRules")
local M=require("../src/shared/MapExpansionPolicy")
local J=require("../src/shared/JumpProgressionPolicy")
local t=82+3 -- first giant cycle of lane3
local w=M.waveAt("outer",3,t)
assert(w.id=="giant" and w.cycle==1)
local function p(t,x,along,y) return {t=t,x=x,z=420+along,feetY=y or 6} end
local function hit(a,b)
    local h,ok=H.sweep(a,b);assert(ok);return h
end
assert(#hit(p(t,0,w.front),p(t+.05,0,w.front))==1)
assert(#hit(p(t,60,w.front),p(t+.05,60,w.front))==0)
assert(#hit(p(t,0,-w.front),p(t+.05,0,-w.front))==0)
-- Entire moving crest skipped within accepted .25-second interval.
assert(#hit(p(t,0,w.front-4),p(t+.2,0,w.front+4))==1)
-- Bounding rectangle would intersect both axes, but intervals never overlap.
assert(#hit(p(t,60,w.front-2),p(t+.2,40,w.front+18))==0)
-- Wave appears within the sample; no valid clearance receipt at phase boundary.
local s=hit(p(81.95,0,270),p(82.05,0,270))
assert(#s==1 and s[1].cycle==1 and s[1].phaseEdge)
assert(not H.clear(s[1],{{zone="outer",lane=3,cycle=1,wave="giant",heightClear=true}}))
local a=hit(p(t,0,w.front),p(t+.05,0,w.front))[1]
assert(not H.clear(a,{}))
assert(not H.clear(a,{{zone="outer",lane=3,cycle=1,wave="giant",heightClear=false}}))
assert(H.clear(a,{{zone="outer",lane=3,cycle=1,wave="giant",heightClear=true}}))
assert(not H.clear(a,{{zone="outer",lane=2,cycle=1,wave="giant",heightClear=true}}))
assert(a.contact,"grounded body touches actual crest")
local above=hit(p(t,0,w.front,M.Floor+w.height+1),p(t+.05,0,w.front,M.Floor+w.height+1))[1]
assert(above and not above.contact and not H.clear(above,{}),"physical dodge safe without synthetic receipt")
local clipped=hit(p(t,0,w.front-18,M.Floor),p(t+.2,0,w.front,M.Floor+w.height+20))[1]
assert(clipped and not clipped.contact and clipped.overlapFeet0>M.Floor+w.height,
    "low endpoint outside actual time overlap cannot trigger false contact")
local edgeA,edgeB=p(t,52.5,w.front),p(t+.05,52.5,w.front)
edgeA.bodyRadius,edgeB.bodyRadius=1,1
assert(hit(edgeA,edgeB)[1].contact,"actual avatar footprint intersects visible edge")
assert(s[1].contact,"physical phase spawn contact remains real even without receipt")
local f=H.forecast(t,0,420+w.front-20,58,20)
-- forecast accepts world coordinates; stage 1 cannot clear even sprinting.
assert(f.active and not f.canClear)
local g=H.forecast(t,0,420+w.front-20,82,20)
assert(g.active and g.canClear)
assert(H.forecast(t,0,420-w.front,82,20)==nil)
assert(H.sweep(p(t,0,150),p(t+.3,0,150))==nil)
print("PASS one live south lane: exact swept ground/skip/corner/phase, fail-closed receipt match, beginner vs earned forecast")
