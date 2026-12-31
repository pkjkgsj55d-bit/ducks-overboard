-- Actual authored static/runtime decks, genuine accepted motion, private rescue
-- and real bank receipts. No profile grants, seeded permits, warp, or fake deck.
local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,180 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
wait(.3)
local Transit=server.cache.MapExpansionSession
local Evidence=server.cache.AcceptedMovementEvidence
local Cells=M.RescueCells
local function walk(b,x,z)
    for _=1,6500 do
        local p=b.r.Position; local dx,dz=x-p.X,z-p.Z; local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then wait(.1);local e=Evidence.read(b.p);check(e and e.supported and e.supportKind=="deck","actual accepted walk "..x..","..z);return end
        local go=math.min(d,18/30)
        b.r.CFrame=CFrame.new(p.X+dx/d*go,9,p.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
        step(1/30)
    end
    error("physical path failed "..x..","..z.." at "..b.r.Position.X..","..b.r.Position.Z)
end
local function ev(b,n)
    local c=0;for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then c+=1 end end;return c
end
local function safeCalm(lane)
    local start=clock
    while clock-start<65 do
        local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
        local d,eta=C.wave(t,lane)
        if not d and eta>=9 then return end
        wait(.1)
    end
    error("no genuine calm crossing window")
end
local function path(b,points)
    for _,q in ipairs(points) do walk(b,q[1],q[2]) end
end
local oldB=petState[B.p.Name].tokens
B.r.CFrame=CFrame.new(300,9,58);step(1/30);wait(.3)
check((B.p:GetAttribute("Flock") or "")=="" and B.p:GetAttribute("Saved")==0 and petState[B.p.Name].tokens==oldB,"forged far-bank warp denied")
check((B.r.Position.X-300)^2+(B.r.Position.Z-58)^2>20^2,"forged satellite position recovered")
path(A,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
safeCalm(2)
path(A,{{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0},{180,58}})
check((A.p:GetAttribute("Flock") or "")=="" and ev(A,"Found")==0 and ev(A,"Wave")==0 and ev(A,"Splash")==0,"main dock access dry and pickup-free")
local starter=Cells.StarterCells[6] -- x180,z58
check(starter.x==180 and starter.z==58 and C.onBank(180,58),"authored starter local bank")
local spot=Cells.starterSpots(starter)[1]
local a0=petState[A.p.Name].tokens
walk(A,spot.x,spot.z)
check((A.p:GetAttribute("Flock") or "")~="" and ev(A,"Found")==1,"new actual starter duck captured")
walk(A,180,58)
check(A.p:GetAttribute("Saved")==1 and petState[A.p.Name].tokens==a0+8 and (A.p:GetAttribute("Flock") or "")=="","new local bank actual one duck / eight tokens")
local homeCount=ev(A,"Home")
wait(1);check(ev(A,"Home")==homeCount and petState[A.p.Name].tokens==a0+8,"standing still does not replay local bank")
path(A,{{180,0},{126,0}})
safeCalm(2)
path(A,{{102,-5.7},{64,-5.7},{61,0},{49,0},{47,-5.7},{19,-5.7},{0,0}})
check(ev(A,"Found")==1 and ev(A,"Wave")==0,"actual safe return from enlarged starter")
safeCalm(3)
path(A,{{-5.7,19},{-5.7,47},{0,49},{0,61},{-5.7,64},{-5.7,101},{0,108},{0,124},{0,150}})
check(Transit.zone(A.p)=="outer","actual free boardwalk outer seam")
path(A,{{0,245},{0,420},{175,420},{600,420}})
-- Old centerline duck may have been banked; new satellite bank starts clean.
check((A.p:GetAttribute("Flock") or "")=="" and M.outerCell(600,420),"actual first Outer satellite bank")
local f0=ev(A,"Found")
path(A,{{600,780},{600,1140},{600,1500}})
check(ev(A,"Found")==f0 and Transit.zone(A.p)=="outer","all three wide physical satellite bridges preserve empty transit")
local last=Cells.OuterCells[8]
check(last.x==600 and last.z==1500,"actual farthest satellite")
local spot2=Cells.outerSpots(last)[1]
local before=petState[A.p.Name].tokens
local saved=A.p:GetAttribute("Saved")
walk(A,spot2.x,spot2.z)
check(ev(A,"Found")==f0+1 and (A.p:GetAttribute("Flock") or "")~="","farthest actual new Outer duck capture")
walk(A,600,1500)
check(A.p:GetAttribute("Saved")==saved+1 and petState[A.p.Name].tokens==before+8 and (A.p:GetAttribute("Flock") or "")=="","farthest real local bank physical receipt once")
path(A,{{600,1140},{600,780},{600,420}})
check(ev(A,"Found")==f0+1 and ev(A,"Splash")==0 and ev(A,"Wave")==0,"actual full far satellite return safe")
check(B.p:GetAttribute("Saved")==0 and petState[B.p.Name].tokens==oldB,"independent peer no grants")
print("PASS real spawn-to-old bank-to-expanded starter, actual local pickup and bank, physical outer seam, farthest 1080-stud satellite route + return, exact local bank receipts/no warp")
