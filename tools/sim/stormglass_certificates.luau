-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        return nil
    end
    local best=nil
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
            local x,z=from.X-p.Position.X,from.Z-p.Position.Z
            local top,inside
            if p.Name=="Walkable island" then
                top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
            else
                top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN1 SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2);Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end
local A,B=new("A"),new("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
local Transit=server.cache.MapExpansionSession
local Jump=server.cache.JumpProgressionService
local Pet=server.cache.PetService
local O=server.cache.OuterRescueRoute
check(Transit.ready() and Jump.ready(),"actual Dock bindings")
local geometry=workspace.MapExpansionPreview
check(geometry:GetAttribute("HazardsWired")==true,"actual live wave flag")
local function prompt(id)
    local m=geometry:FindFirstChild(id)
    for _,d in ipairs(m:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end
end
local ferry=prompt("main1_ferry")
local back=prompt("outer_ferry_back")
local main2=prompt("main2_gate")
check(ferry.Enabled and back.Enabled,"both ferry prompts")
local function gateStatus(id)
 for _,d in ipairs(geometry[id]:GetDescendants()) do if d:IsA("TextLabel") and d.Name=="GateStatus" then return d.Text end end
end
check(gateStatus("main2_gate")=="400 physical / level 10 / jump 4 / 3 certificates / prestige 1" and main2.ObjectText=="400 rescues / 3 certificates","actual earned gate copy")
check(gateStatus("main1_ferry")=="Free travel / bank first" and gateStatus("outer_ferry_back")=="Free travel / bank first" and gateStatus("storm_return")=="Free travel / bank first","actual free return labels")

local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(if pr.Parent and pr.Parent.Parent and pr.Parent.Parent.Name=="main2_gate" or pr.Parent and pr.Parent.Parent and pr.Parent.Parent.Name=="storm_return" then .45 else .18)
end
local function walkDirect(b,x,z,feet)
    feet=feet or 6
    for _=1,1500 do
        local p=b.r.Position
        local dx,dz=x-p.X,z-p.Z
        local d=math.sqrt(dx*dx+dz*dz)
        -- Move <=18 studs/sec on the analytic deck.
        local nx=if d>18/30 then p.X+dx/d*18/30 else x
        local nz=if d>18/30 then p.Z+dz/d*18/30 else z
        b.r.CFrame=CFrame.new(nx,feet+3,nz)
        b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
        step(1/30)
        if math.abs(b.r.Position.X-x)<.05 and math.abs(b.r.Position.Z-z)<.05 then wait(.1);return end
    end
    error("walk never finished: "..x..","..z.." current "..b.r.Position.X..","..b.r.Position.Z)
end
-- When the real central hub is relocated, travel its actual safe spine;
-- never fake a warp across the unwalkable gulf to preserve old assertions.
local function walk(b,x,z,feet)
    if M.hubDistrict and Transit.zone(b.p)=="starter" and b.r.Position.Z< -140 and z> -130 then
        walkDirect(b,0,-192)
        walkDirect(b,-32,-162)
        walkDirect(b,-32,-20)
        walkDirect(b,-8,-20)
    end
    walkDirect(b,x,z,feet)
end
local function walkToMain2(b)
    local goal=nil
    for _,g in ipairs(M.Gates) do if g.id=="main2_gate" then goal=g;break end end
    if math.abs(goal.z)>100 then
        if b.r.Position.Z> -140 then
            walk(b,0,0);walkDirect(b,-8,-20);walkDirect(b,-32,-20);walkDirect(b,-32,-162)
        end
        walkDirect(b,0,-192)
    end
    walkDirect(b,goal.x,goal.z)
end
local function eventCount(b,n)
    local count=0
    for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then count+=1 end end
    return count
end
local function giantAfter(delay)
    local t=workspace:GetServerTimeNow()+delay
    local cycle=math.ceil((t-18)/64)
    while cycle%3~=1 do cycle+=1 end
    return 18+64*cycle
end
local function untilTime(t)
    local delta=t-workspace:GetServerTimeNow()
    if delta>0 then wait(delta) end
end
local function credits(b)return petState[b.p.Name].creditedDucks end
local function tokens(b)return petState[b.p.Name].tokens end
local function saved(b)return b.p:GetAttribute("Saved") end
local function score(b)return b.p:GetAttribute("Score") end


local function eq(a,b,why) check(a==b,why.." "..tostring(a).." != "..tostring(b)) end
local function state(who) return petState[who.p.Name] end
local function exp(who) return state(who).expedition end
local function action(who,name,arg,mode,delay)
 context={player=who.p};Rep.Dock.PetAction:FireServer(name,arg,mode);context=nil;wait(delay or .21)
end
local function wallet(who) return state(who).creditedDucks end
local function lifetime(who) return state(who).lifetimeCreditedDucks end
local function row(who,id)
 for _,item in ipairs(exp(who).permits) do if item.id==id then return item end end
 error("missing certificate "..id)
end
action(A,"State");eq(exp(A).routeCertificatesAvailable,true,"real route installed")
eq(#exp(A).catalog,5,"wardrobe unchanged");eq(#exp(A).permits,3,"certificate chain exact")
eq(row(A,"outer_permit").cost,120,"outer cost")
eq(row(A,"breakwater_permit").cost,450,"breakwater cost")
eq(row(A,"tempest_permit").cost,1200,"tempest cost")
eq(exp(A).permitChainCount,0,"initial zero")
action(A,"BuyExpeditionItem","outer_permit");eq(wallet(A),0,"locked initial purchase")
action(A,"BuyExpeditionItem",{"outer_permit",cost=0});eq(wallet(A),0,"forged table")
action(A,"BuyExpeditionItem","outer_permit",0);eq(wallet(A),0,"forged third argument")
action(A,"BuyExpeditionItem","eclipse_permit");eq(exp(A).ownedItems.eclipse_permit,nil,"unimplemented permit blocked")
walkToMain2(A);trigger(A,main2);eq(Transit.zone(A.p),"starter","no certificate no travel")
walk(A,0,0)
local function getFerry(b)
    for try=1,12 do
        -- Begin just before long calm; if wave interrupts walking then reset path.
        if b.r.Position.Z<20 then
            walk(b,-5,0);walk(b,-5,101)
        end
        trigger(b,ferry)
        if Transit.zone(b.p)=="outer" then return end
        print("ferry attempt",try,b.p:GetAttribute("MapTransitMessage"),b.p:GetAttribute("Flock"),b.r.Position.X,b.r.Position.Z)
        if #(b.p:GetAttribute("Flock") or "")>0 then walk(b,-5,0);walk(b,0,0) end
        wait(3)
    end
    error("failed to enter ferry")
end
local function fullTrip()
    walk(A,0,322)
    for i=1,3 do local s=O.Spots[i];walk(A,s.x,s.z) end
    walk(A,0,322);walk(A,0,380);walk(A,40,420);walk(A,98,420)
    for i=4,6 do local s=O.Spots[i];walk(A,s.x,s.z) end
    check(A.p:GetAttribute("OuterTaken"):sub(1,6)=="222222","full physical flock")
    walk(A,98,420);walk(A,0,420)
end
-- Every late physical rescue and every XP point is actually earned here:
-- no imported profile, test wallet, fake permit, private method replacement,
-- or claimed server fields. Walk the safe north/east Outer routes repeatedly.
getFerry(A)
for i=1,80 do
 if saved(A)>=400 then break end
 wait(12);fullTrip()
 if i%10==0 then print("ACTUAL earned rescues",saved(A),"XP",score(A),"wallet",wallet(A)) end
end
check(saved(A)>=400 and score(A)>=495,"earned all physical/XP thresholds")
check(wallet(A)>=400,"actual earned wallet")
walk(A,-22,420);trigger(A,back);wait(.25)
check(Transit.zone(A.p)=="starter" and Jump.snapshot(A.p).appliedStage>=3,"return to starter")
-- No certificates yet. Missing chain rejects even with real physical progress.
action(A,"BuyExpeditionItem","breakwater_permit");eq(exp(A).permitChainCount,0,"missing outer proof")
action(A,"BuyExpeditionItem","tempest_permit");eq(exp(A).permitChainCount,0,"missing chain and prestige")
-- Genuine earned prestige, not a debug or profile injection.
local gems=exp(A).gems
action(A,"RechartVoyage",0,true)
eq(exp(A).prestige,1,"actual earned prestige")
eq(exp(A).gems,gems+7,"ordinary earned prestige gems")
local savedBefore,xpBefore,tokensBefore=saved(A),score(A),tokens(A)
local course=workspace:FindFirstChild("SecretTideSteps")
local entry
for _,d in ipairs(course:GetDescendants()) do if d:IsA("ProximityPrompt") and d.ActionText=="Investigate" then entry=d end end
local Ob=server.cache.SecretObby
local function padFeet(x,z)
    for _,q in ipairs(Ob.Pads) do if math.abs(x-q.x)<=q.w/2 and math.abs(z-q.z)<=q.d/2 then return q.y end end
    return 83.5
end
local function obby()
    local old,px,ph,tk=credits(A),score(A),saved(A),tokens(A)
    walk(A,13.6,13.6);trigger(A,entry)
    check(A.p:GetAttribute("SecretObbyActive")==true and A.r.Position.X>700,"actual obby entrance")
    eq(A.h.JumpPower,58,"obby always baseline")
    for i=2,#Ob.Pads do
        local q=Ob.Pads[i]
        for _=1,100 do
            local at=A.r.Position
            local dx,dz=q.x-at.X,q.z-at.Z
            local d=math.sqrt(dx*dx+dz*dz)
            local x,z=if d>.55 then at.X+dx/d*.55 else q.x,if d>.55 then at.Z+dz/d*.55 else q.z
            A.r.CFrame=CFrame.new(x,padFeet(x,z)+3,z)
            A.r.AssemblyLinearVelocity=Vector3.new((x-at.X)*30,0,(z-at.Z)*30)
            step(1/30)
            if d<.55 then break end
        end
        if A.r.Position.X<700 then break end
    end
    wait(1)
    check(not A.p:GetAttribute("SecretObbyActive"),"obby complete")
    eq(credits(A),old+350,"actual fixed credit")
    eq(score(A),px,"no obby XP");eq(saved(A),ph,"no physical obby rescue");eq(tokens(A),tk,"no obby tokens")
end
-- Four actual independent obby completions supply 1400 fixed earned credits.
for _=1,4 do obby() end
eq(saved(A),savedBefore,"obby no physical");eq(score(A),xpBefore,"obby no XP");eq(tokens(A),tokensBefore,"obby no egg tokens")
check(wallet(A)>=1770 and lifetime(A)>=500 and Jump.snapshot(A.p).appliedStage>=4,"actual funds and supported jump")
local baseline=wallet(A)
local lt=lifetime(A)
local gemsBefore=exp(A).gems
local oldProof=Pet.zoneEvidence(A.p).expedition
check(table.isfrozen(oldProof) and table.isfrozen(oldProof.owned) and table.isfrozen(oldProof.receipts),"validated immutable proof")
check(not pcall(function() oldProof.owned.tempest_permit=true end),"proof cannot mutate")
-- Missing generated return geometry fails private readiness and purchase.
local returnModel=geometry:FindFirstChild("storm_return")
check(returnModel,"return route model")
returnModel.Parent=nil;wait(.6)
check(not Transit.ready(),"missing return fails private readiness")
check(not main2.Enabled and gateStatus("main2_gate")=="Transit temporarily unavailable","actual disabled gate copy on lost route")
action(A,"State");eq(exp(A).routeCertificatesAvailable,false,"unavailable state")
action(A,"BuyExpeditionItem","outer_permit");eq(wallet(A),baseline,"no purchase when route absent")
eq(exp(A).permitChainCount,0,"no ownership on failure")
returnModel.Parent=geometry;wait(.6)
check(Transit.ready(),"recovered route")
check(main2.Enabled and gateStatus("main2_gate")=="400 physical / level 10 / jump 4 / 3 certificates / prestige 1","restored gate copy without per-player claim")
local returnAnchor=returnModel:FindFirstChild("Server transit prompt anchor")
check(returnAnchor,"actual return prompt anchor")
returnAnchor.Parent=nil;wait(.6)
check(not Transit.ready(),"missing actual prompt fails readiness")
action(A,"BuyExpeditionItem","outer_permit");eq(wallet(A),baseline,"no purchase without actual return prompt")
returnAnchor.Parent=returnModel;wait(.6)
check(Transit.ready(),"restored actual prompt")
action(A,"State")
eq(exp(A).routeCertificatesAvailable,true,"recovered shop")
local debit=0
for i,x in ipairs({{"outer_permit",120},{"breakwater_permit",450},{"tempest_permit",1200}}) do
 local id,cost=x[1],x[2]
 check(row(A,id).canBuy,"server quote eligible "..id)
 action(A,"BuyExpeditionItem",id)
 debit+=cost
 eq(wallet(A),baseline-debit,"exact earned credit debit")
 eq(lifetime(A),lt,"lifetime earnings unchanged")
 eq(saved(A),savedBefore,"no physical debit");eq(score(A),xpBefore,"no XP debit");eq(tokens(A),tokensBefore,"no egg token debit");eq(exp(A).gems,gemsBefore,"no gem debit")
 eq(exp(A).permitChainCount,i,"chain stage")
 eq(exp(A).lastReceipt.receipt.kind,"buy","actual receipt")
 eq(exp(A).lastReceipt.receipt.key,id,"receipt key")
 eq(exp(A).lastReceipt.receipt.currency,"credits","receipt currency")
 eq(exp(A).lastReceipt.receipt.amount,cost,"receipt exact amount")
 local receipt=exp(A).lastReceipt.id
 check(type(receipt)=="string","server receipt")
 action(A,"BuyExpeditionItem",id)
 eq(wallet(A),baseline-debit,"duplicate purchase no charge")
 eq(exp(A).lastReceipt.id,receipt,"duplicate no new receipt")
end
eq(debit,1770,"total unchanged chain costs")
check(not oldProof.owned.outer_permit,"immutable old proof not changed")
local actual=Pet.zoneEvidence(A.p).expedition
check(actual.owned.tempest_permit and actual.owned.breakwater_permit and actual.owned.outer_permit,"all actual private receipts")
check(table.isfrozen(actual.receipts) and table.isfrozen(actual.receipts[exp(A).lastReceipt.id]),"deep frozen receipts")
action(A,"EquipExpeditionItem","tempest_permit");eq(next(exp(A).wearables),nil,"certificate is not wearable")
-- Real gate with actual purchased proof, no prior imported/test-only records.
walkToMain2(B);trigger(B,main2)
eq(Transit.zone(B.p),"starter","other player cannot enter")
local beforeGate=wallet(A)
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"stormglass","actual bought chain unlock")
local acceptedStorm=server.cache.AcceptedMovementEvidence.read(A.p)
check(acceptedStorm and acceptedStorm.zone=="stormglass" and acceptedStorm.supported and acceptedStorm.supportKind=="deck","actual Stormglass evidence only after accepted arrival")
check(math.abs(A.r.Position.X-1680)<1 and math.abs(A.r.Position.Z-1200)<1,"real arrival")
eq(wallet(A),beforeGate,"no charge at gate")
check(Jump.snapshot(A.p).appliedStage>=4,"spending does not revoke jump")
local storm=server.cache.StormglassRescueRoute
local returnPrompt=prompt("storm_return")
local oldTokens=tokens(A);local oldSaved=saved(A);local oldLife=lifetime(A)
walk(A,1680,1088)
for i=1,3 do local s=storm.Spots[i];walk(A,s.x,s.z) end
eq(wallet(A),beforeGate,"no instant pickup payout")
walk(A,1680,1088);walk(A,1680,1200)
eq(saved(A),oldSaved+3,"actual Stormglass physical bank")
eq(tokens(A),oldTokens+24,"actual Stormglass egg tokens")
check(wallet(A)>=beforeGate+3 and wallet(A)<=beforeGate+4,"actual prestige credit bank")
eq(lifetime(A)-oldLife,wallet(A)-beforeGate,"actual earned lifetime delta")
-- Citadel Beacon adventure: exact actual earned gate above; no seeded title.
eq(A.p:GetAttribute("StormBeacons"),"111000000","one beacon from actual north bank")
eq(B.p:GetAttribute("StormBeacons"),"000000000","B has separate progress")
local keeperEvents=eventCount(A,"CitadelKeeper")
local function route(lane,start,finish)
    local r=M.Zones.stormglass.routes[lane]
    walk(A,1680+r.dx*112,1200+r.dz*112)
    for i=start,finish do local spot=storm.Spots[i];walk(A,spot.x,spot.z) end
end
local function backToBank(lane)
    local r=M.Zones.stormglass.routes[lane]
    walk(A,1680+r.dx*112,1200+r.dz*112);walk(A,1680,1200)
end
-- First east pickup lost to hostile high teleport: must not mark it.
route(2,4,4)
eq(A.p:GetAttribute("StormBeacons"),"111000000","unbanked east no success")
local lostWallet,lostSaved,lostXP,lostTokens=wallet(A),saved(A),score(A),tokens(A)
A.r.CFrame=CFrame.new(1680,200,1200);wait(.4)
eq(A.p:GetAttribute("StormBeacons"),"111000000","failed movement no marks")
eq(wallet(A),lostWallet,"failure no credits");eq(saved(A),lostSaved,"failure no physical")
eq(score(A),lostXP,"failure no XP");eq(tokens(A),lostTokens,"failure no tokens")
-- Refilled north rescue legitimate bank but no distinct progress or finale.
route(1,1,1);backToBank(1)
eq(A.p:GetAttribute("StormBeacons"),"111000000","repeat site no progress")
eq(eventCount(A,"CitadelKeeper"),keeperEvents,"no repeat-site prize")
-- East and west each three real sites.
route(2,4,6);backToBank(2)
eq(A.p:GetAttribute("StormBeacons"),"111111000","two actual lamps")
route(3,7,9)
eq(A.p:GetAttribute("StormBeacons"),"111111000","west only carried")
local priorXP,priorSaved,priorTokens=score(A),saved(A),tokens(A)
local priorWallet,priorLifetime=wallet(A),lifetime(A)
eq(exp(A).prestige,1,"known ordinary prestige multiplier")
eq(state(A).eventMultiplier,1,"no equipped event multiplier")
eq(state(A).duckMultiplier,1.1,"actual credited factor includes known ordinary prestige")
local priorEvent=#events
backToBank(3)
eq(A.p:GetAttribute("StormBeacons"),"111111111","all distinct physically banked")
eq(saved(A),priorSaved+3,"finale no extra physical")
eq(tokens(A),priorTokens+24,"finale no extra tokens")
-- Prestige 1 yields 1.1 credits per physical duck with fractional carry.
-- Since prestige, the only paid banks were ordinary 3+1+3 (=7; .7 carry).
-- Final 3 therefore award exactly four credits, lifetime and wallet alike.
eq(wallet(A),priorWallet+4,"finale no extra wallet credits beyond ordinary 1.1x+carry")
eq(lifetime(A),priorLifetime+4,"finale no extra lifetime credits")
eq(eventCount(A,"CitadelKeeper"),keeperEvents+1,"one finale")
local ordinaryXP,homeCount,homeScore=0,0,0
for i=priorEvent+1,#events do
    local e=events[i]
    if e.to==A.p.Name and e[1]=="Home" then ordinaryXP+=e[3];homeCount+=1;homeScore=e[3] end
    if e.to==A.p.Name and e[1]=="Order" then ordinaryXP+=e[2] end
end
eq(homeCount,1,"one ordinary physical bank receipt")
check(homeScore==6 or homeScore==12,"three-duck ordinary triangular bank with optional crew doubling")
eq(score(A)-priorXP-ordinaryXP,75,"exact standalone 75 XP finale beyond ordinary bank")
eq(score(A),priorXP+ordinaryXP+75,"exact ordinary bank and one 75 XP finale")
eq(B.p:GetAttribute("StormBeacons"),"000000000","no cross player progress")
eq(eventCount(B,"CitadelKeeper"),0,"no cross player finale")
wait(.3);eq(eventCount(A,"CitadelKeeper"),keeperEvents+1,"no bank replay")
local banked=wallet(A)
wait(.3);eq(wallet(A),banked,"no replay")
walk(A,1680,1228);trigger(A,returnPrompt)
eq(Transit.zone(A.p),"starter","actual return")
eq(wallet(A),banked,"no return toll")
-- Existing owner retains all receipts while missing geometry recovers tenant.
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"stormglass","actual reentry")
eq(A.p:GetAttribute("StormBeacons"),"111111111","same-session return preserves marks")
eq(eventCount(A,"CitadelKeeper"),keeperEvents+1,"return entry no re-award")
returnModel.Parent=nil;wait(.8)
eq(Transit.zone(A.p),"starter","missing route emergency recovery")
eq(wallet(A),banked,"no recovery charge/mint")
action(A,"State");eq(exp(A).permitChainCount,3,"prior ownership retained")
eq(exp(A).routeCertificatesAvailable,false,"missing route unavailable")
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"starter","missing geometry denies new entry")
returnModel.Parent=geometry;wait(.6)
action(A,"State");eq(exp(A).permitChainCount,3,"receipts survive route restored")
eq(exp(B).permitChainCount,0,"other player's ownership unchanged")
-- Completed A dies/respawns in Stormglass, returns and refills: roster-owned
-- completion retained, no new finale XP. No persistence or imported progress.
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"stormglass","complete user reentry before reset")
local old=A.p.Character
local m=Instance.new("Model");m.Name="A-respawn";m.Parent=workspace
local rr=Instance.new("Part");rr.Name="HumanoidRootPart";rr.Size=Vector3.new(2,2,1);rr.CFrame=CFrame.new(0,9,0);rr.Parent=m
local hh=Instance.new("Humanoid");hh.Name="Humanoid";raw[hh].p.Health=100;raw[hh].p.MaxHealth=100;raw[hh].p.HipHeight=2;raw[hh].p.RigType=Enum.HumanoidRigType.R15;hh.Parent=m
raw[A.p].p.Character=m;A.p.CharacterAdded:Fire(m);A.r=rr;A.h=hh;wait(.5);old:Destroy()
eq(Transit.zone(A.p),"starter","completed reset falls back to starter")
eq(A.p:GetAttribute("StormBeacons"),"111111111","completed reset preserves session progress")
eq(wallet(A),banked,"reset no mint")
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"stormglass","actual reentry after completed reset")
local art=runScript("OuterRescue",{player=A.p})
local hud=runScript("Lookout",{player=A.p})
setSize(A.p.PlayerGui.Lookout,390,844)
wait(.3)
local title=false
for _,d in ipairs(A.p.PlayerGui.Lookout:GetDescendants()) do
    if d:IsA("TextLabel") and d.Text=="Citadel Keeper" then title=true end
end
check(title,"actual completed title portrait")
local artFolder=workspace:FindFirstChild("LocalStormglassRescue")
for lane=1,3 do check(artFolder:FindFirstChild("Beacon signal "..lane).Material==Enum.Material.Neon,"all three beacons restored") end
route(1,1,1)
local preXP,prePhysical,preTokens,preWallet=score(A),saved(A),tokens(A),wallet(A)
local preEvent=#events
backToBank(1)
eq(saved(A),prePhysical+1,"post-respawn ordinary physical")
eq(tokens(A),preTokens+8,"post-respawn ordinary tokens")
check(wallet(A)>=preWallet+1 and wallet(A)<=preWallet+2,"post-respawn ordinary credits")
local normalXP=0
for i=preEvent+1,#events do
    local e=events[i]
    if e.to==A.p.Name and e[1]=="Home" then normalXP+=e[3] end
    if e.to==A.p.Name and e[1]=="Order" then normalXP+=e[2] end
end
eq(score(A),preXP+normalXP,"post-respawn no duplicate finale XP")
eq(eventCount(A,"CitadelKeeper"),keeperEvents+1,"no repeat finale after respawn")
walk(A,1680,1228);trigger(A,returnPrompt);wait(.2)
eq(Transit.zone(A.p),"starter","completed return remains safe")
check(not workspace:FindFirstChild("LocalStormglassRescue"),"completed return cleans local beacons")
art.Destroying:Fire();hud.Destroying:Fire()
print("PASS same-session Citadel Beacon: nine banked sites, one 75 XP finale, two-player independence, return/respawn/refill, portrait title and actual beacon cleanup")
print("PASS actual earned certificate chain: physical",savedBefore,"XP",xpBefore,"lifetime",lt,"1770 debits, genuine prestige and Stormglass bank/return, unavailable recovery, no fixture")
