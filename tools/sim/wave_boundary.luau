-- Actual generated map, now pickup-free Starter, ordinary accepted dry movement.
-- Regression: both boundary directions retain actual exposed contact but never punish safe deck.
local A,B=once("Boundary"),once("Peer")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local G=server.cache.StarterWaveGeometry
local function ev(P,kind)
 local n=0; for _,e in ipairs(events) do if e.to==P.p.Name and e[1]==kind then n+=1 end end;return n
end
local function walk(x,z)
 for _=1,4000 do
  local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
  if d<.0001 then A.r.AssemblyLinearVelocity=Vector3.zero; wait(.12);return end
  local go=math.min(d,16/30)
  A.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
  A.r.AssemblyLinearVelocity=Vector3.new(dx/d*16,0,dz/d*16)
  step(1/30)
 end
 error("walk")
end
walk(-32,-192);walk(-32,-162);walk(-32,-20);walk(-8,-20);walk(0,0)
local function rel()return workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch") end
-- Leave during a real calm interval and visit the retired first east site.
for _=1,1800 do local w,eta=C.wave(rel(),2);if not w and eta>=4 then break end;step(1/30) end
walk(29,0)
check(A.p:GetAttribute("Flock")=="" and A.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"retired east site has no collectible")
local protectedOnly=SEED==3
local leaving=SEED==2 or protectedOnly
local startX=if leaving then 18.1-4/30 else 18.1
walk(startX,0)
check(math.abs(A.r.Position.X-startX)<.0001 and C.onBank(startX,0)==leaving,"actual dry boundary position")
-- Next approaching east wave: remain at exposed bank rim until last genuinely
-- noncontact accepted sample; final path crosses into bank after real contact.
local nextAt=19.634285714285717
while nextAt<rel()+.15 do nextAt+=48 end
-- Another intervening crest could cross while waiting: choose nearest of all
-- three east phases instead of waiting across earlier waves.
for cycle=0,20 do for _,phase in ipairs({0,15,28}) do
 local q=19.634285714285717+48*cycle+phase
 if q>=rel()+.15 and q<nextAt then nextAt=q end
end end
while rel()+.085<nextAt do step(1/30) end
step(nextAt-rel())
local prior=E.read(A.p)
check(prior and prior.supported and prior.supportKind=="deck" and math.abs(prior.x-startX)<.0001,"actual accepted exposed predecessor")
local t0=prior.serverTime-Rep.Dock:GetAttribute("Epoch")
local x0=prior.x;local dt=1/30;local vx=if leaving then 4 else -4;local x1=x0+vx*dt
local function s(x,t)return{x=x,z=0,feetY=6,time=t,bodyRadius=1,bodyHeight=6}end
if protectedOnly then
    local home,wave=ev(A,"Home"),ev(A,"Wave")
    local old=petState[A.p.Name].tokens
    local h,ok=G.sweep(C,s(x0,t0),s(x0,t0+.1))
    local actual=false
    for _,v in ipairs(h) do if v.contact then actual=true end end
    check(ok and actual,"protected deck visually overlaps solid crest")
    wait(.15)
    check(math.abs(A.r.Position.X-x0)<.001 and ev(A,"Wave")==wave and ev(A,"Home")==home
        and petState[A.p.Name].tokens==old,"protected deck remains harmless")
    print("PASS ACTUAL WAVE BOUNDARY protected")
    return
end
local edge=18.00001
local hits,ok
if leaving then hits,ok=G.sweep(C,s(edge,t0+(edge-x0)/4),s(x1,t0+dt))
else hits,ok=G.sweep(C,s(x0,t0),s(edge,t0+(x0-edge)/4)) end
check(ok,"valid actual exposed subsegment")
local hit=false
for _,h in ipairs(hits) do if h.lane==2 and h.contact then hit=true end end
check(hit,"actual analytic solid contact before protected bank")
local home,wave=ev(A,"Home"),ev(A,"Wave")
local old=petState[A.p.Name].tokens
local peer=petState[B.p.Name].tokens
A.r.CFrame=CFrame.new(x1,9,0);A.r.AssemblyLinearVelocity=Vector3.new(vx,0,0)
-- 0.034 to reliably satisfy Dock 30Hz comparison in the exact fake clock.
step(.034)
check(C.onBank(x1,0)~=leaving,"actual boundary endpoint")
print("ACTUAL BOUNDARY",t0,x0,x1,"HOME",ev(A,"Home")-home,"WAVE",ev(A,"Wave")-wave,"tokens",old,petState[A.p.Name].tokens,"peer",peer,petState[B.p.Name].tokens)
check(petState[B.p.Name].tokens==peer,"peer unaffected")
check(ev(A,"Wave")==wave+1 and ev(A,"Home")==home and petState[A.p.Name].tokens==old,"corrected exposed contact and no bank")
print("PASS ACTUAL WAVE BOUNDARY",if leaving then "leaving" else "entering")
