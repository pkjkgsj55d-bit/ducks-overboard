-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
-- Deterministic legitimate hatch roll fixture; all funding comes from actual gameplay.
Random.new=function() return {NextInteger=function(_,a,b) return b end} end
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
local sea=Instance.new("Part");sea.Name="Mock Harbor seabed";sea.Size=Vector3.new(300,1,300);sea.Anchored=true;sea.CanQuery=true;sea.CanCollide=true;sea.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        if math.abs(from.X)<=150 and math.abs(from.Z)<=150 and from.Y>=1.6 and from.Y+ray.Y<=1.6 then
            return {Instance=sea,Position=Vector3.new(from.X,1.6,from.Z)}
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
local function goBank(b)
    if b.r.Position.Z<-125 then
        local points=require("./FirstTrail").path(C,b.r.Position.X,b.r.Position.Z,0,0,M)
        for _,q in ipairs(points) do walk(b,q[1],q[2]) end
    end
end
local function getFerry(b)
    goBank(b)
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

local function power()
    return Jump.snapshot(A.p).power
end
local function eq(a,b,why) check(a==b,why.." "..tostring(a).." ~= "..tostring(b)) end
local function near(a,b,why) check(math.abs(a-b)<.001,why) end
local function assertStage(n,p)
    local j=Jump.snapshot(A.p)
    eq(j.zone,"starter","private starter zone")
    eq(j.appliedStage,n,"earned stage")
    near(j.power,p,"private power")
    near(A.h.JumpPower,p,"actual Humanoid power")
    check(not j.flightActive,"settled")
end
-- Use actual authoritative starter crest timing, not a mocked hit claim.
local function starterLeap(expectedPower)
    local now=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
    local at=nil
    for cycle=math.floor(now/48)-1,math.floor(now/48)+3 do
        for _,phase in ipairs({0,15,28}) do
            local q=10+48*cycle+phase+(115-29-3.2)/14
            if q>=now+4 and (not at or q<at) then at=q end
        end
    end
    check(at,"next legacy crest")
    local epoch=Rep.Dock:GetAttribute("Epoch")
    untilTime(epoch+at-3)
    walk(A,0,-29)
    local old=eventCount(A,"Leap")
    local before=credits(A)
    local priorSaved,priorXP,priorTokens=saved(A),score(A),tokens(A)
    check(A.p:GetAttribute("Flock")=="" and A.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"retired Starter site has no duck")
    local relative=14+16
    local launch=epoch+at-(expectedPower/196.2*relative-3.2)/14
    untilTime(launch)
    local peak=0
    for i=1,math.ceil(2*expectedPower/196.2*30)+2 do
        local t=i/30
        local y=math.max(0,expectedPower*t-98.1*t*t)
        peak=math.max(peak,y)
        A.r.CFrame=CFrame.new(0,9+y,-29-16*t)
        A.r.AssemblyLinearVelocity=Vector3.new(0,expectedPower-196.2*t,-16)
        step(1/30)
        check(A.r.Position.Z<-20,"legitimate leap not reset")
    end
    eq(eventCount(A,"Leap"),old+1,"one actual legacy crest")
    eq(credits(A),before,"no instant currency")
    check(not Jump.snapshot(A.p).flightActive,"actual deck landing")
    walk(A,0,0)
    eq(saved(A),priorSaved,"no starter physical payout")
    eq(credits(A),before,"no starter credit payout")
    eq(score(A),priorXP,"no passengerless wave XP")
    eq(tokens(A),priorTokens,"no starter tokens")
    print("STARTER LEAP",expectedPower,"peak",peak,"XP",score(A),"lifetime",petState.A.lifetimeCreditedDucks)
end
assertStage(1,58)
eq(Jump.snapshot(B.p).appliedStage,1,"B starts baseline")
A.p:SetAttribute("JumpAppliedPower",160);A.h.JumpPower=160
wait(.14);assertStage(1,58)
starterLeap(58)
-- Hostile jumps and teleports cannot gain anything.
local c0,s0=credits(A),saved(A)
local splash=eventCount(A,"Splash")
A.r.CFrame=CFrame.new(0,60,0);wait(.5)
check(eventCount(A,"Splash")==splash+1 and credits(A)==c0 and saved(A)==s0,"vertical forgery recovery")
wait(.1)
A.r.CFrame=CFrame.new(126,9,0);wait(.6)
check(A.r.Position.X==0 and credits(A)==c0,"old +-125 bound")
A.r.CFrame=CFrame.new(0/0,9,0);wait(.6)
check(A.r.Position.X==0 and credits(A)==c0,"nonfinite position denied before raycast")
A.r.CFrame=CFrame.new(0,0/0,0);wait(.6)
check(A.r.Position.Y<10 and credits(A)==c0,"nonfinite Y safe supported recovery")
-- Actual dry->water fall, legitimate seabed baseline jump back to deck.
walk(A,16.8,16.8)
local start=A.r.Position
for i=1,8 do
    local t=i/30
    local y=math.max(1.6,6-98.1*t*t)
    A.r.CFrame=CFrame.new(start.X+12*t,y+3,start.Z+12*t)
    step(1/30)
end
wait(.12)
check(math.abs(A.r.Position.Y-4.6)<.1 and A.h.JumpPower==58,"actual seabed baseline")
check(A.h.Health<100,"legacy water soak")
local water=A.r.Position
for i=1,18 do
    local t=i/30
    local px=water.X-11*t
    local pz=water.Z-11*t
    local y=1.6+58*t-98.1*t*t
    if M.onWalkable("starter",px,pz) then y=math.max(6,y) end
    A.r.CFrame=CFrame.new(px,y+3,pz)
    step(1/30)
end
walk(A,0,0)
assertStage(1,58)
-- Actual repeatable obby supplies lifetime credits independently of XP.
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
obby();obby()
assertStage(1,58)
local function fullTrip()
    walk(A,0,322)
    for i=1,3 do local s=O.Spots[i];walk(A,s.x,s.z) end
    walk(A,0,322);walk(A,0,380);walk(A,40,420);walk(A,98,420)
    for i=4,6 do local s=O.Spots[i];walk(A,s.x,s.z) end
    check(A.p:GetAttribute("OuterTaken"):sub(1,6)=="222222","full physical flock")
    walk(A,98,420);walk(A,0,420)
end
local function earn(stage,target,expected)
    getFerry(A)
    for i=1,40 do
        if score(A)>=target then break end
        wait(12)
        fullTrip()
    end
    check(score(A)>=target,"actual XP threshold")
    check(petState.A.lifetimeCreditedDucks>=({0,40,150,500})[stage],"actual lifetime threshold")
    walk(A,-22,420);trigger(A,back)
    wait(.2)
    assertStage(stage,expected)
    goBank(A)
    starterLeap(expected)
    assertStage(stage,expected)
end

-- Real larger wave tests on actual server-supported earned stages. The
-- analytic path is a strict simulator fixture, not a native physics claim.
local function nextWave(id,delay)
    local after=workspace:GetServerTimeNow()+delay
    local cycle=math.ceil((after-18)/64)
    for _=1,4 do
        local at=18+64*cycle
        local w=M.waveAt("outer",3,at)
        if w and w.id==id then return at,w end
        cycle+=1
    end
    error("no class rotation")
end
local Hazard=server.cache.Main1HazardRules
local camera=Instance.new("Camera")
camera.CameraType=Enum.CameraType.Custom
camera.CFrame=CFrame.new(0,20,565)
camera.Parent=workspace
raw[workspace].p.CurrentCamera=camera
A.p:SetAttribute("LowFX",true)
local waveClient=runScript("MapExpansionWaves",{player=A.p})
local function challenge(id,power,wantClear,interruptAfterCross,quarantineAfterCross)
    getFerry(A)
    eq(Transit.zone(A.p),"outer","real outer tenancy")
    near(A.h.JumpPower,power,"actual applied stage before wave")
    local start,crest=nextWave(id,16)
    untilTime(start-12)
    walk(A,0,518)
    for i=7,8 do local q=O.Spots[i];walk(A,q.x,q.z) end
    walk(A,0,565)
    local fl=A.p:GetAttribute("Flock") or ""
    local carried=0
    for _ in string.gmatch(fl,"[^,]+") do carried+=1 end
    check(carried==2,"exact two physical ducks before challenge")
    local beforeLeap=eventCount(A,"Leap")
    local beforeWave=eventCount(A,"Wave")
    local beforeSplash=eventCount(A,"Splash")
    local beforeCredits,beforeSaved,beforeTokens,beforeXP=credits(A),saved(A),tokens(A),score(A)
    local worth=A.p:GetAttribute("Worth")
    local speed=20
    local relative=speed+crest.speed
    -- Center the full moving band around the actual ballistic apex.
    local entry=power/196.2-(M.WaveBand/2)/relative
    local launch=start+(270-145-(M.WaveBand/2+relative*entry))/crest.speed
    untilTime(launch)
    local prediction=Hazard.forecast(workspace:GetServerTimeNow(),0,565,power,speed)
    check(prediction and prediction.active and prediction.wave==id,"same actual forecast class")
    eq(prediction.canClear,wantClear,"truthful current power/speed forecast")
    if wantClear then check(prediction.jumpNow,"actual predicted launch window") end
    local visual=workspace:FindFirstChild("LocalLargeWaveScalePreview")
    check(visual and #visual:GetChildren()==4,"one essential live lane")
    local count=0
    for _,part in ipairs(visual:GetChildren()) do
        check(not part.CanCollide and not part.CanQuery and not part.CanTouch,"presentation only")
        if part.Transparency<1 then
            count+=1
            near(part.Size.Z,6.4,"exact visual band")
            near(part.Size.X,104,"exact live span")
            near(part.Position.Y+part.Size.Y/2,6+crest.height,"exact larger crest top")
        end
    end
    eq(count,2,"essential LowFX body and crest")
    local at=A.r.Position.Z
    local frames=math.ceil(2*power/196.2*30)+2
    local peak=0
    local quarantineSeen=false
    for i=1,frames do
        local t=i/30
        local y=math.max(0,power*t-98.1*t*t)
        if quarantineAfterCross and t>=power/196.2-.05 then
            y+=3.5*math.clamp((2*power/196.2-t)/.25,0,1)
        end
        if quarantineAfterCross and SEED==3 and quarantineSeen and y>6 then y=crest.height-1 end
        peak=math.max(peak,y)
        A.r.CFrame=CFrame.new(0,9+y,at+speed*t)
        A.r.AssemblyLinearVelocity=Vector3.new(0,0,speed)
        step(1/30)
        if A.r.Position.Z<520 then break end
        if quarantineAfterCross and y>6 and not Jump.snapshot(A.p).flightActive then
            quarantineSeen=true
            eq(server.cache.AcceptedMovementEvidence.read(A.p),nil,"no invalid high crossing evidence")
            eq(eventCount(A,"Leap"),beforeLeap,"no invalid high crossing reward")
        end
        if interruptAfterCross and t>=entry+M.WaveBand/relative+.07 then
            -- Actual verified crossing is airborne, not landed. A server
            -- hitch cannot clear pending contact or award the missing landing.
            check(Jump.snapshot(A.p).flightActive and A.r.Position.Z>565,"accepted flight before interrupted landing")
            eq(eventCount(A,"Leap"),beforeLeap,"no receipt before landing")
            local u=t+.3
            A.r.CFrame=CFrame.new(0,9+math.max(0,power*u-98.1*u*u),at+speed*u)
            step(.3)
            break
        end
    end
    if interruptAfterCross then
        eq(eventCount(A,"Leap"),beforeLeap,"no receipt from interrupted pending crest")
        eq(server.cache.AcceptedMovementEvidence.read(A.p),nil,"interrupted crest no accepted sample")
        eq(eventCount(A,"Splash"),beforeSplash+1,"pending contact fails closed on hitch")
        eq(A.p:GetAttribute("Flock"),"","pending crest hitch cannot preserve flock")
        eq(credits(A),beforeCredits,"no hitch credits")
        eq(saved(A),beforeSaved,"no hitch physical")
        eq(tokens(A),beforeTokens,"no hitch tokens")
        eq(score(A),beforeXP,"no hitch XP")
        wait(.3);eq(eventCount(A,"Leap"),beforeLeap,"no interrupted receipt replay")
    elseif quarantineAfterCross and SEED==3 then
        check(quarantineSeen,"actual invalid motion entered quarantine")
        eq(eventCount(A,"Wave"),beforeWave+1,"true crest contact during quarantine still loses")
        eq(eventCount(A,"Splash"),beforeSplash,"physical contact is Wave, not height reset")
        eq(eventCount(A,"Leap"),beforeLeap,"no receipt")
        eq(A.p:GetAttribute("Flock"),"","flock lost")
        eq(credits(A),beforeCredits,"no credits");eq(saved(A),beforeSaved,"no saved")
        eq(tokens(A),beforeTokens,"no tokens");eq(score(A),beforeXP,"no XP")
    elseif quarantineAfterCross then
        wait(.18)
        check(quarantineSeen,"actual outer motion disagreement did not enter quarantine")
        eq(eventCount(A,"Wave"),beforeWave,"physically clear crest is not collision")
        eq(eventCount(A,"Splash"),beforeSplash,"no dry quarantine reset")
        eq(eventCount(A,"Leap"),beforeLeap,"invalid flight cannot earn receipt")
        eq(A.p:GetAttribute("Flock"),fl,"actual flock retained")
        eq(credits(A),beforeCredits,"no credits")
        eq(saved(A),beforeSaved,"no synthetic bank")
        eq(tokens(A),beforeTokens,"no tokens")
        eq(score(A),beforeXP,"no XP")
        check(server.cache.AcceptedMovementEvidence.read(A.p) and server.cache.AcceptedMovementEvidence.read(A.p).supportKind=="deck",
            "actual dry deck revalidated after natural landing")
        untilTime(start+12);walk(A,0,518);walk(A,0,420)
        eq(saved(A),beforeSaved+carried,"real following bank retains ordinary reward")
        eq(eventCount(A,"Leap"),beforeLeap,"later bank cannot replay invalid crossing")
    elseif wantClear then
        eq(eventCount(A,"Wave"),beforeWave,"no false wave loss")
        eq(eventCount(A,"Splash"),beforeSplash,"no invalid flight reset")
        eq(eventCount(A,"Leap"),beforeLeap+1,"full sweep and deck landing receipt once")
        check(math.abs(A.r.Position.Z-(at+speed*frames/30))<1,"actual flight completed")
        check(not Jump.snapshot(A.p).flightActive,"actual supported landing")
        eq(A.p:GetAttribute("Worth"),worth+carried,"exact carried daring increment")
        eq(credits(A),beforeCredits,"no instant credits")
        eq(saved(A),beforeSaved,"no instant physical")
        eq(tokens(A),beforeTokens,"no instant tokens")
        wait(.3)
        eq(eventCount(A,"Leap"),beforeLeap+1,"landing cannot replay")
        eq(A.p:GetAttribute("Worth"),worth+carried,"no duplicated daring")
        untilTime(start+12)
        walk(A,0,518);walk(A,0,420)
        eq(saved(A),beforeSaved+carried,"ordinary actual physical bank")
        eq(credits(A),beforeCredits+carried,"ordinary actual credit bank")
        eq(tokens(A),beforeTokens+8*carried,"ordinary actual token bank")
        check(score(A)>beforeXP,"bank and ordinary XP")
        wait(.3)
        eq(credits(A),beforeCredits+carried,"bank replay denied")
    else
        eq(eventCount(A,"Wave"),beforeWave+1,"below-tier real crest loss")
        eq(eventCount(A,"Splash"),beforeSplash,"valid jump but failed crest, not generic movement reject")
        eq(eventCount(A,"Leap"),beforeLeap,"no false receipt")
        check(math.abs(A.r.Position.Z-420)<1,"safe outer hub recovery")
        eq(A.p:GetAttribute("Flock"),"","flock released")
        eq(credits(A),beforeCredits,"no failure credits")
        eq(saved(A),beforeSaved,"no failure physical")
        eq(tokens(A),beforeTokens,"no failure tokens")
        eq(score(A),beforeXP,"no failure XP")
    end
    print("ACTUAL CHALLENGE",id,power,if interruptAfterCross then "INTERRUPTED NO RECEIPT" elseif quarantineAfterCross and SEED==3 then "TRUE CONTACT DURING QUARANTINE" elseif quarantineAfterCross then "PHYSICALLY CLEAR, QUARANTINED, NO RECEIPT" elseif wantClear then "CLEARED+LANDED+BANKED" else "BELOW-TIER LOST", "peak",peak,"cycle",crest.cycle)
    walk(A,-22,420);trigger(A,back);wait(.2)
    eq(Transit.zone(A.p),"starter","safe return")
    near(A.h.JumpPower,power,"earned power restored after return")
    check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"live visual cleanup")
end
earn(2,40,82)
challenge("breaker",82,false)
earn(3,175,104)
if SEED==2 or SEED==3 then challenge("breaker",104,true,false,true);print(if SEED==2 then "PASS REAL OUTER CLEAR NO-GRANT QUARANTINE" else "PASS TRUE OUTER CONTACT DURING QUARANTINE");return end
challenge("breaker",104,true)
challenge("tsunami",104,false)
earn(4,495,128)
challenge("tsunami",128,true)
challenge("tsunami",128,true,true)
waveClient.Destroying:Fire()
-- Beginner second player takes an explicitly calm north route while the
-- actual southern tsunami is active. No fake hazard or award across lanes.
local aBefore=saved(A)
getFerry(B)
near(B.h.JumpPower,58,"beginner independent baseline")
local t,w=nextWave("tsunami",10)
untilTime(t-3)
local bWave,bLeap,bCredits,bTokens,bSaved=eventCount(B,"Wave"),eventCount(B,"Leap"),credits(B),tokens(B),saved(B)
walk(B,0,322)
local s=O.Spots[1]
walk(B,s.x,s.z)
local active=M.waveAt("outer",3,workspace:GetServerTimeNow())
check(active and active.id=="tsunami","north pickup while real southern tsunami active")
eq(B.p:GetAttribute("OuterTaken"):sub(1,1),"2","actual calm pickup")
walk(B,0,322);walk(B,0,420)
eq(eventCount(B,"Wave"),bWave,"north route no giant loss")
eq(eventCount(B,"Leap"),bLeap,"no fake clearance receipt north")
eq(credits(B),bCredits+1,"ordinary calm route credit")
eq(tokens(B),bTokens+8,"ordinary calm route token")
eq(saved(B),bSaved+1,"ordinary calm route physical")
eq(saved(A),aBefore,"no cross-player reward")
walk(B,-22,420);trigger(B,back)
eq(Transit.zone(B.p),"starter","beginner safe return")
print("PASS actual earned stage3 breaker and stage4 tsunami, below-tier real losses, full sweep/landing one-time reward, actual ordinary banks, beginner calm route while tsunami active")
