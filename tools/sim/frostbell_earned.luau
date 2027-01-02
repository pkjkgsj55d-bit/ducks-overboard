-- Actual authored Harbor, accepted dry movement and bank-funded winter egg.
-- Deterministic roll fixture only; no injected wallet, profile or support.
local A,B=once("Winter"),once("Peer")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local P=server.cache.PetCatalog
local function state(b)return petState[b.p.Name] end
local function walk(b,x,z)
    for _=1,4000 do
        local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
        if d<.05 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.15)
            local e=E.read(b.p);check(e and e.supported and e.supportKind=="deck","real support")
            return
        end
        local go=math.min(d,16/30)
        b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*16,0,dz/d*16)
        step(1/30)
    end
    error("walk failed")
end
local function path(b,points) for _,q in ipairs(points) do walk(b,q[1],q[2]) end end
local function action(kind,arg,mode)
    context={player=A.p};Rep.Dock.PetAction:FireServer(kind,arg,mode);context=nil;wait(1.25)
end
local function hatchEvents(from)
    local own,peer
    for i=from+1,#events do
        local e=events[i]
        if e[1]=="Hatch" then
            if e.to==A.p.Name then check(not own,"duplicate owner effect");own=e
            elseif e.to==B.p.Name then check(not peer,"duplicate peer effect");peer=e end
        end
    end
    return own,peer
end
check(#P.Eggs==2 and #workspace.PetEggs:GetChildren()>2,"two actual authored stations and art")
path(A,{{106,-192},{106,-182}})
local tokens=state(A).tokens
local before=calls
action("Hatch","frostbell")
check(state(A).tokens==tokens and calls==before and not state(A).owned.frostbell,"insufficient earned tokens no RNG/debit")
path(A,{{106,-192},{0,-192},{-32,-192},{-32,-162},{-100,-162},{-100,-100}})
local cell=M.RescueCells.StarterCells[3]
for _,spot in ipairs(M.RescueCells.starterSpots(cell)) do
    if state(A).tokens>=96 then break end
    walk(A,spot.x,spot.z);walk(A,cell.x,cell.z)
end
check(state(A).tokens>=96 and A.p:GetAttribute("Saved")>=7,"actual earned banked duck funds")
check(state(A).tokens==40+A.p:GetAttribute("Saved")*8,"funds from real banks only")
path(A,{{-100,-162},{-32,-162},{-32,-192},{0,-192},{106,-192},{106,-182}})
tokens=state(A).tokens
before=calls
local i=#events
local odds=state(A).eggOdds.frostbell
action("Hatch","frostbell")
local own,peer=hatchEvents(i)
if SEED==2 then
    check(state(A).message=="Egg unavailable" and state(A).tokens==tokens and calls==before and not own and not peer,"February fails before RNG and FX")
else
    check(own and peer and calls==before+2,"exact real two rolls, owner/peer presentation")
    check(state(A).tokens==tokens-90 and state(A).owned.frostbell==1,"actual 90 earned debit and owned puffin")
    check(own[3]=="frostbell" and own[5].eggId=="frostbell" and own[5].hatchPresentationId==state(A).hatchPresentationId,"exact earned result/serial/source")
    check(peer[5].eggId=="frostbell" and peer[5].eggOdds==nil and own[5].eggOdds,"owner-only pre-roll odds")
    for j,v in ipairs(odds) do check(own[5].eggOdds[j].id==v.id and own[5].eggOdds[j].weight==v.weight,"exact pre-roll live odds") end
    action("Equip","frostbell")
    check(state(A).equipped=="frostbell" and state(A).speciesMultiplier==60,"real equipped 60x species")
end
local saved=state(A).tokens
local oldCalls=calls
i=#events
action("Preview","frostbell","Hatch")
own,peer=hatchEvents(i)
check(own and own[5].preview and own[5].eggId=="frostbell" and not peer and state(A).tokens==saved and calls==oldCalls,"Studio preview local only no grants")
check(state(B).tokens==40 and not state(B).owned.frostbell,"private peer unaffected")
print("PASS Frostbell actual generated route/bank funds",SEED,A.p:GetAttribute("Saved"),state(A).tokens,"season/odds/presentation/equip/preview")
