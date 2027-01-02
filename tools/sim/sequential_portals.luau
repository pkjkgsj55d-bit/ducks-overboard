-- Isolated imported lawful numeric progress fixture ONLY. Actual physical site
-- pickup, bank, movement, portal chain and private session unlock are not mocked.
-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
local networkIntegration=INTEGRATED_TRAVEL==true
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
    local f=assert(loadstring(SRC[n],n))
    local env=envFor(server,n,{Parent=parent,Destroying=signal()})
    if networkIntegration and n=="FastTravelServer" then env.os=table.clone(os);env.os.clock=function()return clock end end
    setfenv(f,env);resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN1 SIM FAILED: "..why.." @"..clock) end
os=table.clone(os);os.clock=function() return clock end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2)
    if networkIntegration then raw[p].p.UserId=if n=="A" then 101 else 202 end
    Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end
-- Isolated imported-profile fixture only. No test branch, injected permit,
-- debug endpoint or wallet seeding exists in any production file.
local Profiles=server.cache.Profiles
local Ledger=server.cache.Ledger
local PetFixture=server.cache.PetService
local X=server.cache.ExpeditionEconomy
local oldLoad=Profiles.load
Profiles.load=function(pl,p)
    oldLoad(pl,p)
    local first=pl.Name=="A"
    local d=Ledger.read({v=1,total=if first then 641 else 882,points=if first then 2600 else 4140,best=6,seen={},gold={},receipts={}})
    p.total,p.points,p.best=d.total,d.points,d.best
    p.rank=C.rank(p.points)
end
local lawful={physical=400,xp=495,best=6,gold=0,crewPairs=0}
local exp,c,receipt=X.apply(nil,2200,{id="import-prestige",kind="prestige",expectedPrestige=0,confirm=true},lawful)
assert(receipt)
for _,id in ipairs({"outer_permit","breakwater_permit","tempest_permit"}) do
    exp,c,receipt=X.apply(exp,c,{id="import-"..id,kind="buy",key=id},lawful)
    assert(receipt)
end
assert(c==430 and X.read(exp).owned.tempest_permit)
local bad=X.read(exp);bad.owned.tempest_permit=nil
local proof={}
local unavailable={}
local oldEvidence=PetFixture.zoneEvidence
PetFixture.zoneEvidence=function(pl)
    if unavailable[pl] then return nil end
    local e=oldEvidence(pl)
    if not e then return nil end
    local copy=table.clone(e)
    copy.lifetimeCreditedDucks=2200+e.lifetimeCreditedDucks
    copy.expedition=proof[pl]
    return table.freeze(copy)
end
local A,B=new("A"),new("B")
local networkOwners={[101]=false,[202]=false}
local networkState={}
local networkAction
local clientLoaders={}
local function mountLoader(player)
    local parent={}
    function parent:WaitForChild(name) assert(SRC[name]);return {__mod=name,Parent=parent} end
    local obj={Parent=parent,Destroying=signal()}
    local ctx={player=player}
    local env=envFor(ctx,"PortalLoading",obj)
    env.os={clock=function()return clock end}
    local f=assert(loadstring(SRC.PortalLoading));setfenv(f,env);resume(coroutine.create(f),ctx)
    return obj
end
if networkIntegration then
    clientLoaders[A.p]=mountLoader(A.p);clientLoaders[B.p]=mountLoader(B.p)
end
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
-- Single local renderer represents A's client (mock workspace is shared, not
-- separate native replicas). The peer's server authority stays fully exercised.
local culler=nil
local drawParts={}
local function assertDraw(zone)
    if not culler then return end
    local main=zone=="starter" or zone=="outer"
    for part,item in pairs(drawParts) do
        local active=item.zone==zone or (main and (item.zone=="starter" or item.zone=="outer"))
        check(part.LocalTransparencyModifier==(if active then item.alpha else 1),"actual portal destination invisible "..item.zone.." "..part.Name)
        check(part.CFrame==item.cf and part.CanCollide==item.collide and part.CanQuery==item.query,"draw culling changed actual support")
    end
end
if networkIntegration then
    for _=1,120 do if geometry:GetAttribute("GeometryParts") then break end;step(1/30) end
    check(geometry:GetAttribute("GeometryParts")~=nil,"actual map generated before local culler")
    for _,group in ipairs(geometry:GetChildren()) do
        local zone=if M.Zones[group.Name] then group.Name else group:GetAttribute("ZoneId")
        for _,part in ipairs(group:GetDescendants()) do
            if part:IsA("BasePart") then
                if part.LocalTransparencyModifier==nil then part.LocalTransparencyModifier=0 end
                if zone then drawParts[part]={zone=zone,alpha=part.LocalTransparencyModifier,cf=part.CFrame,collide=part.CanCollide,query=part.CanQuery} end
            end
        end
    end
    culler=runScript("PortalZoneRender",{player=A.p})
    assertDraw("starter")
end

local function prompt(id)
    local m=geometry:FindFirstChild(id)
    for _,d in ipairs(m:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end
end
local ferry=prompt("main1_ferry")
local back=prompt("outer_ferry_back")
local main2=prompt("main2_gate")
check(ferry.Enabled and back.Enabled,"both ferry prompts")
local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.18)
end
local function walk(b,x,z,feet)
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


local T=server.cache.MapTransitRules
local prefetchCounts={}
if PREFETCH_INTEGRATION then
    -- Test-only engine option/control: runtime remains StreamingEnabled=false.
    raw[workspace].p.StreamingEnabled=true
    function methods.RequestStreamAroundAsync(pl,target,timeout)
        local pending=Transit.snapshot(pl)
        check(pending.phase=="transit" and Transit.isTransitioning(pl),"prefetch not privately prepared")
        check(pending.pending.walkthrough and pl:GetAttribute("MapTransitActive")==true,"prefetch outside active walkthrough")
        local a=M.arrival(pending.pending.to)
        check(target.X==a.x and target.Y==M.Floor and target.Z==a.z,"prefetch target not exact authorized arrival")
        check(timeout>0 and timeout<T.PortalLeadSeconds,"prefetch timeout outside lead")
        prefetchCounts[pl]=(prefetchCounts[pl] or 0)+1
        task.wait(.07)
    end
end
local E=server.cache.AcceptedMovementEvidence
local Storm=server.cache.StormglassRescueRoute
local function eq(a,b,msg) check(a==b,msg.." ("..tostring(a).." != "..tostring(b)..")") end
proof[A.p]=X.read(exp)
proof[B.p]=bad
local function gate(id) return T.gate(id) end
local function approach(b,g,side,lateral)
    side=side or -1;lateral=lateral or 0
    local x,z=g.x+g.nx*side*4+g.nz*lateral,g.z+g.nz*side*4-g.nx*lateral
    -- If the coordinated spawn hub has relocated the main gate, follow its
    -- real north bridge and west bridge instead of cutting across water.
    if g.id=="main2_gate" and math.abs(g.z)>100 then
        if b.r.Position.Z>-100 then
            walk(b,-8,-20);walk(b,-32,-20);walk(b,-32,-162)
        end
        walk(b,0,-192)
    end
    walk(b,x,z)
end
local function cross(b,g,side,lateral,expect)
    side=side or -1;lateral=lateral or 0
    local startZone=Transit.zone(b.p)
    local startPrefetch=prefetchCounts[b.p] or 0
    local seenLoading,seenOverlay=false,false
    local targetX=g.x-g.nx*side*4+g.nz*lateral
    local targetZ=g.z-g.nz*side*4-g.nx*lateral
    for _=1,70 do
        if Transit.zone(b.p)~=startZone then break end
        local state=b.p:GetAttribute("PortalTransition") or ""
        if state:find("|loading|",1,true) then
            if not seenLoading and g.id=="main2_gate" and b==A then
                context={player=b.p};Rep.Dock.PetAction.OnServerEvent:Fire(b.p,"Preview","jackal","Skill");context=nil
                check(petState[b.p.Name].message=="Finish travelling first","actual preview denied before any mutation")
                for _=1,5 do step(1/30) end
                context={player=b.p};Rep.Dock.PetAction.OnServerEvent:Fire(b.p,"Skill",Vector3.new(b.r.Position.X+3,9,b.r.Position.Z));context=nil
                check(Pet.zoneEvidence(b.p).skillIdle and petState[b.p.Name].message=="Finish travelling first","real preview and skill denied during portal lead")
            end
            seenLoading=true
            if networkIntegration and b.p.PlayerGui:FindFirstChild("PortalTravel") then seenOverlay=true end
            step(1/30)
        else
            local p=b.r.Position
            local dx,dz=targetX-p.X,targetZ-p.Z
            local d=math.sqrt(dx*dx+dz*dz)
            if d>.03 then
                local move=math.min(d,.6)
                b.r.CFrame=CFrame.new(p.X+dx/d*move,9,p.Z+dz/d*move)
                b.r.AssemblyLinearVelocity=Vector3.new(dx/d*move*30,0,dz/d*move*30)
            end
            step(1/30)
            if d<=.03 and not state:find("|loading|",1,true) then break end
        end
    end
    wait(.5)
    eq(Transit.zone(b.p),expect,"accepted aperture "..g.id)
    if PREFETCH_INTEGRATION then
        eq(prefetchCounts[b.p] or 0,startPrefetch+(if expect~=startZone then 1 else 0),"authorized aperture only prefetch")
    end
    if b==A then assertDraw(expect) end
    if expect~=startZone then
        check(seenLoading,"actual loading lead before zone commit")
        if networkIntegration then
            check(seenOverlay,"real client PortalTravel overlay mounted from server receipt")
            check(not b.p.PlayerGui:FindFirstChild("PortalTravel"),"real client dismissed after actual support arrival")
        end
        check((b.p:GetAttribute("PortalTransition") or ""):find("|arrived|"..expect,1,true)~=nil,"arrival marker")
        local a=M.arrival(expect)
        check(math.abs(b.r.Position.X-a.x)<.3 and math.abs(b.r.Position.Z-a.z)<.3,"exact destination")
    end
end
-- Real walkthrough requires a valid progression proof. Near the aperture is
-- not the same as crossing, even when all numeric progress is sufficient.
local mainGate=gate("main2_gate")
local mainApproach=if math.abs(mainGate.z)>100 then 1 else -1
approach(B,mainGate,mainApproach);cross(B,mainGate,mainApproach,0,"starter")
eq(Transit.zone(B.p),"starter","other player without valid certificates cannot enter")
-- Return the still-locked peer to the near side before later granting its
-- lawful imported proof, so a later approach never accidentally crosses.
if mainApproach==1 then cross(B,mainGate,-1,0,"starter") end
approach(A,mainGate,mainApproach);wait(.4)
eq(Transit.zone(A.p),"starter","near but not through")
local oldWallet,oldToken,oldSaved=credits(A),tokens(A),saved(A)
cross(A,mainGate,mainApproach,0,"stormglass")
eq(credits(A),oldWallet,"no portal credit");eq(tokens(A),oldToken,"no portal token");eq(saved(A),oldSaved,"no portal physical")
local function state(id)
    for _,d in ipairs(Transit.travelDestinations(A.p)) do if d.id==id then return d end end
end
check(state("stormglass").unlocked and not state("embervault").unlocked and not state("aurora").unlocked,"only successfully entered destination")
-- These are the exact production destination reasons projected through the
-- FastTravel service; the UI fixture verifies their player-facing copy.
check(state("stormglass").reason=="ALREADY_HERE" and state("starter").reason=="OK"
    and state("embervault").reason=="VISIT_BY_PORTAL" and state("aurora").reason=="VISIT_BY_PORTAL",
    "actual current/earned/locked destination reason contract")
-- No skip even if all subsequent numeric thresholds already earned.
local pass=false
local authCalls=0
local delayAuth=false
if networkIntegration then
    -- Explicit isolated simulation of a configured published platform. The
    -- shipped product remains zero; no real purchase or entitlement is made.
    assert(assert(loadstring(SRC.FastTravelProduct))().GamePassId==0)
    local market={PromptGamePassPurchaseFinished=signal()}
    function market:UserOwnsGamePassAsync(uid,id)
        assert(id==999999);return networkOwners[uid]
    end
    function market:PromptGamePassPurchase() error("no purchase prompt in this fixture") end
    game.GameId=123;methods.IsStudio=function() return false end
    local oldGet=game.GetService
    game.GetService=function(self,n) if n=="MarketplaceService" then return market end return oldGet(self,n) end
    server.cache.FastTravelProduct={GamePassId=999999}
    for _,name in ipairs({"FastTravelProduct","FastTravelService"}) do parent[name]={__mod=name,Parent=parent} end
    serve("FastTravelServer")
    networkAction=net.FastTravelAction
    for _,b in ipairs({A,B}) do
        resume(coroutine.create(function()
            net.FastTravelState.OnClientEvent:Connect(function(state)networkState[b.p]=state end)
        end),{player=b.p})
    end
    wait(.8)
else
    Transit.bindFastTravelAuthorizer(function(pl) authCalls+=1;if delayAuth then task.wait(.5) end;return pl==A.p and pass end)
end
local function networkRequest(b,destination)
    wait(.8)
    networkAction.OnServerEvent:Fire(b.p,"travel",destination)
    wait(.8)
    check(networkState[b.p]~=nil,"actual FastTravelState response")
end
local function pos(b)
    local m=E.read(b.p)
    return {x=b.r.Position.X,z=b.r.Position.Z,feetY=C.feet(b.r,b.h),grounded=m and m.supportKind=="deck" and m.supported==true}
end
local function mover(b)
    return function(a)
        b.r.AssemblyLinearVelocity=Vector3.zero
        b.r.AssemblyAngularVelocity=Vector3.zero
        b.r.CFrame=CFrame.new(a.x,9.18,a.z)
        return true
    end
end
if networkIntegration then
    networkOwners[A.p.UserId]=true
    networkRequest(A,"aurora")
    eq(Transit.zone(A.p),"stormglass","owned platform pass cannot skip unvisited map")
    check(networkState[A.p].notice:find("Unlock"),"actual network locked destination notice")
    networkOwners[A.p.UserId]=false
    networkRequest(A,"starter")
    eq(Transit.zone(A.p),"stormglass","unowned platform pass cannot return visited")
    check(networkState[A.p].notice:find("required"),"actual network ownership notice")
else
    pass=true
    eq(Transit.fastTravel(A.p,"aurora",pos(A),mover(A)),false,"pass cannot skip unvisited map")
    eq(authCalls,0,"locked destination needs no authorization")
    pass=false
    eq(Transit.fastTravel(A.p,"starter",pos(A),mover(A)),false,"unowned pass denies visited destination")
    eq(authCalls,1,"one-use authorizer once")
end
-- Numeric eligibility is insufficient: actual Citadel site marks are earned.
local ember=gate("ember_gate")
approach(A,ember,-1,0);cross(A,ember,-1,0,"stormglass")
check(not state("embervault").unlocked,"failed portal cannot unlock")
local function bankLane(b,zoneId,route,lane,start,finish)
    local zone=M.Zones[zoneId]
    local d=zone.routes[lane]
    local base=if zoneId=="stormglass" then 112 elseif zoneId=="embervault" then 116 else 128
    walk(b,zone.x,zone.z)
    walk(b,zone.x+d.dx*base,zone.z+d.dz*base)
    for i=(start or (lane-1)*3+1),(finish or lane*3) do local s=route.Spots[i];walk(b,s.x,s.z) end
    walk(b,zone.x+d.dx*base,zone.z+d.dz*base)
    walk(b,zone.x,zone.z)
end
local beforePhysical,beforeTokens=saved(A),tokens(A)
for lane=1,3 do bankLane(A,"stormglass",Storm,lane) end
eq(saved(A),beforePhysical+9,"nine physical Citadel sites")
eq(saved(A),650,"actually crosses exact 650 physical threshold")
check(server.cache.Mission.level(score(A))>=23,"actually crosses level23 threshold")
eq(tokens(A),beforeTokens+72,"normal token bank")
eq(A.p:GetAttribute("StormBeacons"),"111111111","private route marks only after bank")
eq(B.p:GetAttribute("StormBeacons"),"000000000","peer never gains marks")
-- Cross OUTSIDE the aperture on legal deck: no portal despite proximity.
approach(A,ember,-1,ember.width/2+2)
cross(A,ember,-1,ember.width/2+2,"stormglass")
approach(A,ember,1,ember.width/2+2)
cross(A,ember,1,ember.width/2+2,"stormglass")
approach(A,ember,-1,0)
-- A legitimate airborne crossing may not consume the aperture; landing on
-- the far side is not a second dry-deck crossing.
local power=A.h.JumpPower
for i=1,math.ceil(2*power/196.2*30)+2 do
    local age=i/30
    local side=math.min(4,-4+.6*i)
    A.r.CFrame=CFrame.new(ember.x+ember.nx*side,9+math.max(0,power*age-98.1*age*age),ember.z+ember.nz*side)
    A.r.AssemblyLinearVelocity=Vector3.new(ember.nx*18,power-196.2*age,ember.nz*18)
    step(1/30)
end
wait(.25)
eq(Transit.zone(A.p),"stormglass","airborne crossing cannot travel")
approach(A,ember,1,0)
cross(A,ember,1,0,"embervault")
check(state("embervault").unlocked and not state("aurora").unlocked,"actual sequential unlock")
local ERoute=Storm.Extras.embervault
local firstAurora=gate("aurora_gate")
-- First player's exact 650 threshold was earned; even after nine new sites,
-- their insufficient 659 physical cannot pay or mark their way into Aurora.
for lane=1,3 do bankLane(A,"embervault",ERoute,lane) end
eq(saved(A),659,"first player earned nine more physical")
eq(A.p:GetAttribute("EmberMarks"),"111111111","all first-player Ember sites")
approach(A,firstAurora,-1,0);cross(A,firstAurora,-1,0,"embervault")
check(not state("aurora").unlocked,"physical threshold cannot be skipped by marks")
local first=A
local firstReturn=gate("ember_return");approach(first,firstReturn,-1);cross(first,firstReturn,-1,0,"stormglass")
local firstHome=gate("storm_return");approach(first,firstHome,-1);cross(first,firstHome,-1,0,"starter")
-- Second player's independently lawful 882 numeric baseline is insufficient
-- for Aurora. Their real 9 Citadel + 9 Ember banks must reach exactly 900.
A=B;B=first
if culler then
    culler.Destroying:Fire()
    for part,item in pairs(drawParts) do check(part.LocalTransparencyModifier==item.alpha,"first client teardown left hidden geometry") end
    culler=runScript("PortalZoneRender",{player=A.p})
    assertDraw("starter")
end
proof[A.p]=X.read(exp)
approach(A,mainGate,1,0);cross(A,mainGate,1,0,"stormglass")
eq(saved(A),882,"second player original numeric evidence")
for lane=1,3 do bankLane(A,"stormglass",Storm,lane) end
eq(saved(A),891,"second player actually banked nine Storm sites")
eq(A.p:GetAttribute("StormBeacons"),"111111111","second independent Citadel marks")
approach(A,ember,-1,0);cross(A,ember,-1,0,"embervault")
local AR=Storm.Extras.aurora
local aurora=gate("aurora_gate")
approach(A,aurora,-1,0);cross(A,aurora,-1,0,"embervault")
-- One genuine carried site blocks portal, remains carried and is not marked.
local ez=M.Zones.embervault
local ed=ez.routes[1]
walk(A,ez.x,ez.z);walk(A,ez.x+ed.dx*116,ez.z+ed.dz*116)
local site=ERoute.Spots[1];walk(A,site.x,site.z)
check(#(A.p:GetAttribute("Flock") or "")>0,"actual later pickup")
eq(A.p:GetAttribute("EmberMarks"),"000000000","unbanked site no mark")
-- Bank route then all remaining real sites; duplicate visit never marks peer.
walk(A,ez.x+ed.dx*116,ez.z+ed.dz*116)
walk(A,ez.x+38,ez.z-50)
approach(A,aurora,-1,0)
local carried=A.p:GetAttribute("Flock")
check(#carried>0,"bank bypass route preserves held duck")
cross(A,aurora,-1,0,"embervault")
eq(A.p:GetAttribute("Flock"),carried,"carried aperture denial retains flock")
eq(A.p:GetAttribute("EmberMarks"),"000000000","denied portal cannot mark a carried duck")
walk(A,ez.x,ez.z)
eq(A.p:GetAttribute("EmberMarks"):sub(1,1),"1","one newly banked site")
bankLane(A,"embervault",ERoute,1,2,3)
for lane=2,3 do bankLane(A,"embervault",ERoute,lane) end
eq(saved(A),900,"second player reaches exact 900 physical via actual banks")
check(server.cache.Mission.level(score(A))>=29,"second player earned required level")
eq(A.p:GetAttribute("EmberMarks"),"111111111","nine actual Embervault banked sites")
eq(B.p:GetAttribute("EmberMarks"),"111111111","first player marks remain independent")
approach(A,aurora,-1,0);cross(A,aurora,-1,0,"aurora")
check(state("aurora").unlocked,"actual sequential Aurora unlock")
local phys= saved(A);local tok=tokens(A)
local visual=runScript("LaterRescue",{player=A.p})
wait(.3)
check(workspace:FindFirstChild("LocalLaterRescue"),"current-zone local rescue art exists")
for lane=1,3 do bankLane(A,"aurora",AR,lane) end
eq(saved(A),phys+9,"all actual Aurora physical banked")
eq(tokens(A),tok+72,"ordinary Aurora tokens")
eq(A.p:GetAttribute("AuroraMarks"),"111111111","all 9 Aurora sites")
-- Return portals remain free sequentially, no premium entitlement required.
local ar=gate("aurora_return");approach(A,ar,-1);cross(A,ar,-1,0,"embervault")
local er=gate("ember_return");approach(A,er,-1);cross(A,er,-1,0,"stormglass")
local sr=gate("storm_return");approach(A,sr,-1);cross(A,sr,-1,0,"starter")
check(not workspace:FindFirstChild("LocalLaterRescue"),"local later art destroyed on departure")
visual.Destroying:Fire()
for _,id in ipairs({"starter","stormglass","embervault","aurora"}) do check(state(id).unlocked,"session earned visit retained "..id) end
eq(Transit.zone(B.p),"starter","other player fully isolated")
-- Actual entitled fast travel to visited only; private adapter owns real pass.
if networkIntegration then
    networkOwners[A.p.UserId]=true
    networkRequest(A,"aurora")
    eq(Transit.zone(A.p),"aurora","actual entitled network travel to visited area")
    assertDraw("aurora")
    check(networkState[A.p].notice:find("Arrived"),"actual network arrival notice")
    check(not A.p.PlayerGui:FindFirstChild("PortalTravel"),"fast travel loading dismissed on real deck")
    eq(Transit.zone(B.p),"starter","unentitled peer remained in starter")
    for _,loader in pairs(clientLoaders) do loader.Destroying:Fire() end
    culler.Destroying:Fire()
    for part,item in pairs(drawParts) do check(part.LocalTransparencyModifier==item.alpha,"actual culler teardown left hidden geometry") end
    print("PASS actual FastTravelServer RemoteEvents + canonical real Dock/session movement + platform entitlement fixture + actual PortalLoading client overlay across four physically entered maps")
else
    pass=true
    local done,result=nil,nil
    delayAuth=true
    local ox,oz=A.r.Position.X,A.r.Position.Z
    task.spawn(function() done,result=Transit.fastTravel(A.p,"aurora",pos(A),mover(A)) end)
    walk(A,ox+7.2,oz);wait(.6)
    eq(done,false,"yielding entitlement rejects changed accepted position")
    eq(Transit.zone(A.p),"starter","stale authorization never resets or moves")
    check(math.abs(A.r.Position.X-(ox+7.2))<.3,"legal walking position retained")
    delayAuth=false;done,result=nil,nil
    -- Force the actual portal lead coroutine to overrun. Invoke the real remote
    -- between the deadline and watchdog heartbeat without altering game source.
    local realWait=task.wait
    task.wait=function(t) return realWait(if t==T.PortalLeadSeconds then 1.5 else t) end
    task.spawn(function() done,result=Transit.fastTravel(A.p,"aurora",pos(A),mover(A)) end)
    task.wait=realWait
    check(Transit.isPending(A.p) and Transit.isTransitioning(A.p),"ordinary pending lead")
    clock=Transit.snapshot(A.p).pending.deadline+.01
    check(Transit.isPending(A.p) and not Transit.isTransitioning(A.p),"expired receipt still pending before watchdog")
    context={player=A.p};Rep.Dock.PetAction.OnServerEvent:Fire(A.p,"Preview","jackal","Skill");context=nil
    check(Pet.zoneEvidence(A.p).skillIdle and petState[A.p.Name].message=="Finish travelling first","expired pending lead denies actual preview")
    check(not server.cache.SecretObbySession.canEnter(A.p),"expired pending lead denies obby")
    check(E.read(A.p)==nil,"expired pending lead cannot publish movement")
    wait(.7)
    eq(done,false,"overrun fails original receipt")
    eq(Transit.zone(A.p),"starter","watchdog recovers")
    check(not Transit.isPending(A.p) and (A.p:GetAttribute("PortalTransition") or ""):find("|failed|aurora",1,true)~=nil,"pending clears with failed marker")
    done,result=nil,nil
    task.spawn(function() done,result=Transit.fastTravel(A.p,"aurora",pos(A),mover(A)) end)
    wait(.6)
    eq(done,true,"actual visited fast travel")
    eq(Transit.zone(A.p),"aurora","fast travel exact destination")
    eq(authCalls,4,"exact once authorization per request")
    if PREFETCH_INTEGRATION then
        check((prefetchCounts[A.p] or 0)>=8 and (prefetchCounts[B.p] or 0)>=4,"actual valid gates/returns/visited fast travel prefetched")
        print("PASS actual prepared-only prefetch across earned gates/returns/fast travel",prefetchCounts[A.p],prefetchCounts[B.p])
    end
end
print("PASS actual four-map walk-through sequence, nine banked-site gates, no skip, isolated peer, truthful loading, returns, native-independent client art cleanup and privileged visited fast travel")
