-- Saving switched on while pets have no store yet: a real walk, rescue, bank, leave and rejoin work,
-- and every pet, carry, route and portal grant stays refused. Uses the default mock store only.
local function check(ok,why) assert(ok,"STORAGE FENCE SIM FAILED: "..why.." @"..clock) end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local A=once("Saver") wait(1.5)
local C,M=server.cache.Config,server.cache.MapExpansionPolicy
local Pet,Rules,Carry=server.cache.PetService,server.cache.PetRules,server.cache.CarryCapacity
C.wave=function() return nil,999,0 end
C.golden=function() return nil,999,0 end
local function flock(b) local n=0 for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end return n end
local function action(b,...) context={player=b.p} Rep.Dock.PetAction:FireServer(...) context=nil wait(1.3) end
local thrown=0
local function walk(b,x,z)
    for _=1,6500 do
        local q=b.r.Position local dx,dz=x-q.X,z-q.Z local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then wait(.1) return end
        local go=math.min(d,18/30) local nx,nz=q.X+go*dx/d,q.Z+go*dz/d
        b.r.CFrame=CFrame.new(nx,9,nz) b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18) step(1/30)
        if (b.r.Position.X-nx)^2+(b.r.Position.Z-nz)^2>1 then thrown+=1 check(thrown<5,"sent back at "..nx..","..nz) end
    end
    error("walk never finished")
end
local function path(b,l) for _,q in ipairs(l) do walk(b,q[1],q[2]) end end
check(A.p:GetAttribute("Storage")=="Online" and A.p:GetAttribute("PetStorage")=="Unavailable","storage states")
local function baseline(b,when)
    local e=Pet.zoneEvidence(b.p)
    check(e and e.carryLevel==0 and e.lifetimeCreditedDucks==0 and next(e.inventory.stacks)==nil and #e.inventory.slots==0,"proof is not the empty baseline "..when)
    check(Carry.limit(e,C.Limit)==C.Limit,"carry limit grew "..when)
    check(petState[b.p.Name].tokens==Rules.read(nil,server.cache.PetCatalog.StarterTokens).tokens and next(petState[b.p.Name].owned)==nil,"pets or tokens granted "..when)
end
baseline(A,"at join")
-- Real trip: hub, pier, bridge, six ducks from the first field, its own bank.
local cell=M.RescueCells.StarterCells[6]
path(A,{{0,-192},{-32,-162},{-32,-20},{-8,-20},{0,0},{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0},{180,10}})
check(flock(A)==0,"route picked something up")
local first=M.RescueCells.starterSpots(cell)[1]
local sign=if first.x<cell.x then -1 else 1
walk(A,cell.x+sign*45.5,10)
for _,spot in ipairs(M.RescueCells.starterSpots(cell)) do
    if flock(A)>=6 then break end
    if (if spot.x<cell.x then -1 else 1)==sign then walk(A,cell.x+sign*45.5,spot.z) walk(A,spot.x,spot.z) walk(A,cell.x+sign*45.5,spot.z) end
end
local n=flock(A) check(n>=6,"only "..n.." rescued")
-- More may join on the way in, so the count that matters is the one that was banked.
walk(A,cell.x,cell.z) check(flock(A)==0 and A.p:GetAttribute("Saved")>=n,"not banked: "..flock(A).." following, "..tostring(A.p:GetAttribute("Saved")).." saved of "..n)
n=A.p:GetAttribute("Saved")
baseline(A,"after banking")
-- Every grant that needs the missing store is refused.
action(A,"Hatch","harbor") action(A,"CarryUpgrade",0) action(A,"Equip","oracle") action(A,"EquipSlots",{"oracle:Normal"})
check(not Pet.reward or Pet.reward(A.p,"bottle:1",1)~=true,"one-time reward granted")
baseline(A,"after trying to buy")
check((A.p:GetAttribute("MapZone") or "starter")=="starter","portal opened")
-- Walking still works right after all of that.
walk(A,cell.x+10,cell.z) walk(A,cell.x,cell.z) check(thrown==0,"sent back "..thrown.." times")
-- Leave, come back: the rescues are there, once.
Players.PlayerRemoving:Fire(A.p) A.p.Parent=nil wait(1)
check(STORE.p1 and STORE.p1.total==n,"saved "..tostring(STORE.p1 and STORE.p1.total).." of "..n)
local B=once("Saver2") wait(1.5)
check(B.p:GetAttribute("Saved")==n or B.p:GetAttribute("Total")==n,"rejoin lost the rescues")
baseline(B,"after rejoining")
walk(B,10,-192) walk(B,0,-192) check(thrown==0,"sent back after rejoining")
Players.PlayerRemoving:Fire(B.p) B.p.Parent=nil wait(1) check(STORE.p1.total==n,"rescues counted twice")
check(Pet.zoneEvidence(B.p)==nil,"proof outlives the player")
print("PASS storage fence",n,"rescued, banked, saved and reloaded; all grants refused")
