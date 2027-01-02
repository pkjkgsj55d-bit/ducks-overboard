-- Actual authored Outer, accepted dry movement, real ferry, bank-funded winter egg.
-- Seeds: Jan normal (1), Feb unavailable (2), Jan Blood Moon 2000 (3), 2001 (4).
-- Deterministic roll/time fixture only; no injected wallet, profile or support.
local A,B=once("Winter"),once("Peer")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local P=server.cache.PetCatalog
local O=server.cache.OuterRescueRoute
local S=server.cache.MapExpansionSession
local World=require("./WorldEvents")
local F=M.Ferry
local geometry=workspace.MapExpansionPreview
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
local function transit(id,expected)
    local gate=assert(geometry:FindFirstChild(id))
    local prompt
    for _,v in ipairs(gate:GetDescendants()) do if v:IsA("ProximityPrompt") then prompt=v;break end end
    check(prompt and prompt.Enabled,"real enabled ferry prompt")
    local old=state(A).tokens
    local saved=A.p:GetAttribute("Saved")
    local credits=state(A).creditedDucks
    context={player=A.p};prompt.Triggered:Fire(A.p);context=nil;wait(1.3)
    check(S.zone(A.p)==expected and S.zone(B.p)=="starter","actual private ferry transit")
    check(state(A).tokens==old and A.p:GetAttribute("Saved")==saved and state(A).creditedDucks==credits,"ferry creates no payout")
end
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
check(A.p:GetAttribute("FirstRescueZone")=="outer" and A.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"retired Starter sites inert")
local initial=state(A).tokens
path(A,{{106,-192},{0,-192},{F.PlazaX,F.PlazaZ}})
transit(F.PlazaGateId,"outer")
-- Seven actual calm north sites, all on the real island. One bank only,
-- no South challenge, no synthetic funds or pre-awarded collection.
walk(A,0,322)
local visited=0
for i,spot in ipairs(O.Spots) do
    if spot.lane==1 and not spot.cell then
        walk(A,spot.x,spot.z)
        check(A.p:GetAttribute("OuterTaken"):sub(i,i)=="2","actual private pickup "..i)
        visited+=1
    end
end
check(visited==7 and A.p:GetAttribute("Saved")==0 and state(A).tokens==initial,"seven carried, not yet credited")
path(A,{{0,322},{0,420}})
check(A.p:GetAttribute("Flock")=="" and A.p:GetAttribute("Saved")==visited,"actual single Outer bank")
check(state(A).creditedDucks==visited and state(A).tokens==initial+visited*P.RescueTokens and state(A).tokens>=P.LimitedEgg.cost,"funds from real banks only")
local homes=0
for _,e in ipairs(events) do if e.to==A.p.Name and e[1]=="Home" then homes+=1 end end
check(homes==1,"one genuine bank receipt")
walk(A,F.ReturnX,F.ReturnZ)
transit(F.ReturnGateId,"starter")
check((A.r.Position-Vector3.new(F.PlazaArrival.x,9,F.PlazaArrival.z)).Magnitude<.3,"actual return to Egg Market plaza")
path(A,{{106,-192},{106,-182}})
tokens=state(A).tokens
before=calls
local i=#events
local odds=state(A).eggOdds.frostbell
local event=World.at(workspace:GetServerTimeNow()).event
check(event and event.id=="blood_moon" and event.variantBps==2000,"fixed actual active event before hatch")
check(P.LimitedEgg.cost==90 and P.LimitedEgg.featured=="frostbell","unchanged seasonal egg")
local wanted=if SEED==3 then "crimson" else "Normal"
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
    local award=own[5].award
    check(award and award.species=="frostbell" and award.variant==wanted and award.tier=="Normal","real variant boundary and seasonal species")
    check(peer[5].award and peer[5].award.key==award.key,"peer sees only awarded presentation")
    local stack=state(A).inventory[award.key]
    check(stack and stack.species=="frostbell" and stack.variant==wanted and stack.count==1,"persisted result matches presentation")
    action("EquipSlots",{award.key})
    check(state(A).equipped=="frostbell" and state(A).speciesMultiplier==60,"real equipped 60x species")
    check(state(A).eventMultiplier==(if SEED==3 then 250 else 1) and state(A).luckMultiplier==(if SEED==3 then 10 else 1),"real equipped event stats only on variant")
end
local saved=state(A).tokens
local oldCalls=calls
i=#events
action("Preview","frostbell","Hatch")
own,peer=hatchEvents(i)
check(own and own[5].preview and own[5].eggId=="frostbell" and not peer and state(A).tokens==saved and calls==oldCalls,"Studio preview local only no grants")
check(state(B).tokens==40 and state(B).creditedDucks==0 and not state(B).owned.frostbell and next(state(B).inventory)==nil
    and B.p:GetAttribute("Saved")==0 and B.p:GetAttribute("Flock")=="","private peer unaffected")
print("PASS Frostbell actual Outer route/bank funds",SEED,A.p:GetAttribute("Saved"),state(A).tokens,"season/odds/presentation/equip/preview")
