-- Actual generated map + Dock, real spawn walk and two genuine water/deck
-- sectors. Analytic 58-power contact and held jump are replication models,
-- not native Roblox physics. Never inject a support sample or profile.
local A,B=once("QA"),once("Peer")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for i=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local g=workspace.MapExpansionPreview
local all={workspace.Harbor,g.StarterLink}
local function hitAt(x,z)
    return methods.Raycast(workspace,Vector3.new(x,20,z),Vector3.new(0,-22,0),{FilterDescendantsInstances=all})
end
local function floorAt(x,z) local hit=hitAt(x,z);return hit and hit.Position.Y or nil end
local E=server.cache.AcceptedMovementEvidence
local J=server.cache.JumpProgressionService
local function snapshot(P)
    return {P.p:GetAttribute("Flock"),P.p:GetAttribute("Saved"),P.p:GetAttribute("Score"),petState[P.p.Name].creditedDucks,petState[P.p.Name].tokens,P.h.Health}
end
local function same(a,b,label,first)
    for k=first or 1,6 do check(a[k]==b[k],label.." field "..k) end
end
local function sample(x,z,fy,vy,dt)
    local at=A.r.Position
    A.r.CFrame=CFrame.new(x,fy+3,z)
    A.r.AssemblyLinearVelocity=Vector3.new((x-at.X)/dt,vy,(z-at.Z)/dt)
    step(dt)
    local p=A.r.Position
    return math.abs(p.X-x)<.1 and math.abs(p.Z-z)<.1 and math.abs(p.Y-3-fy)<.1
end
local function walk(x,z)
    for _=1,4000 do
        local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
        if d<.03 then A.r.AssemblyLinearVelocity=Vector3.zero;wait(.15);return end
        local s=math.min(d,16/30);local nx,nz=at.X+dx/d*s,at.Z+dz/d*s
        check(floorAt(nx,nz)==6,"route deck absent")
        check(sample(nx,nz,6,0,1/30),"walk reset")
    end
    error("walk")
end
local legacy=SEED==10 or SEED==11 or SEED==12
local siteX=if legacy then -80 else -110
local site=if SEED==2 or SEED==4 or SEED==8 or legacy then 7 else -54
local function petAction(action,arg)
    context={player=A.p};Rep.Dock.PetAction:FireServer(action,arg);context=nil
end
if legacy then
    walk(106,-192);walk(106,-182)
    math.randomseed(3)
    local tokens=petState[A.p.Name].tokens
    petAction("Hatch","harbor");wait(1.5)
    check(A.p:GetAttribute("HasPet")==true and petState[A.p.Name].tokens==tokens-40
        and petState[A.p.Name].owned.sproutling,"real owned legacy scoop pet")
    petAction("Equip","sproutling");wait(.3)
    check(petState[A.p.Name].equipped=="sproutling","real equipped legacy scoop pet")
    walk(106,-192);walk(0,-192)
end
walk(-32,-192)
if site==-54 then
    walk(-32,-160);walk(siteX,-160);walk(siteX,-54)
else
    walk(-32,-20);walk(-8,-20);walk(0,0)
    for _=1,1800 do local w,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4);if not w and eta>=10 then break end;step(1/30) end
    walk(0,7)
    if SEED==12 then
        -- Narrow dry path between actual center/side pickups.
        walk(-48,7);walk(-48,5);walk(-66,5);walk(-66,7)
    end
    walk(siteX,7)
end
check(J.snapshot(A.p).power==58,"baseline no pet power")
local Obby=server.cache.SecretObbySession
if SEED==12 then
    check(A.p:GetAttribute("Flock")=="" and Obby.canEnter(A.p),"real empty harbor ready before correction")
end
local peer=snapshot(B)
local peerPos=B.r.Position
-- Outcome: an observed normal landing stays ordinary; a missed contact
-- corrects downward once; a false/blocked contact falls back to original loss.
local function hazardNear()
    local front,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4)
    return front and math.abs(front-110)<30 or not front and eta<=.15
end
local function attempt(mode,dt)
    check(math.abs(A.r.Position.X-siteX)<.1 and math.abs(A.r.Position.Z-site)<.1,"real attempt starts at sector")
    local y,vy,z=6,0,site
    for _=1,30 do
        z+=16/30;local f=floorAt(siteX,z)
        if f==6 and y<=6 then y,vy=6,0
        else vy-=196.2/30;y+=vy/30;if y<=f then y,vy=f,0 end end
        if not sample(siteX,z,y,vy,1/30) then
            check(mode=="hazard" and hazardNear(),"walk-off reset without real nearby hazard")
            return "hazard"
        end
        if f==1.6 and y==1.6 and z>=site+8 then break end
    end
    local ev=E.read(A.p)
    check(ev and ev.supportKind=="water","genuine water support")
    local start=A.r.Position.Z
    local impact=(58+math.sqrt(58^2-2*196.2*(6-1.6)))/196.2
    local before=snapshot(A)
    if SEED==12 then check(before[1]=="","genuine empty flock")
    else check(#before[1]>0,"genuine carried ducks before jump") end
    local removed={}
    local function restore() for _,item in ipairs(removed) do item[1].Parent=item[2] end end
    for i=1,28 do
        local t=i*dt;local nz=math.max(site,start-16*t);local fy,v
        if t<impact then fy=1.6+58*t-98.1*t*t;v=58-196.2*t
        else local u=t-impact;fy=6+58*u-98.1*u*u;v=58-196.2*u end
        if t>=impact and fy<6 then fy,v=6,0 end
        check(t<impact or floorAt(siteX,nz)==6 or #removed>0,"actual landing deck")
        if mode=="missing" and i==13 then
            local zhit=start-16*impact
            local hit=hitAt(siteX,zhit)
            while hit and hit.Position.Y==6 do
                table.insert(removed,{hit.Instance,hit.Instance.Parent});hit.Instance.Parent=nil
                hit=hitAt(siteX,zhit)
            end
            check(#removed>0 and floorAt(siteX,zhit)~=6,"actual support removed")
        end
        local sx=if mode=="warp" and i==13 then siteX+40 else siteX
        if not sample(sx,nz,fy,v,dt) then
            local p=A.r.Position
            restore()
            if mode=="correct" or mode=="stale" then
                check(dt==.04 and i==13,"unexpected correction timing")
                check(math.abs(p.X-siteX)<.1 and math.abs(p.Y-9)<.1 and math.abs(p.Z-nz)<1,"not local supported downward correction")
                check(floorAt(p.X,p.Z)==6 and E.read(A.p)==nil and not J.snapshot(A.p).flightActive,"correction exposed synthetic evidence")
                same(snapshot(A),before,"correction")
                print("CORRECTED",site,p.X,p.Z,"flock preserved",before[1])
                if legacy then
                    check(M.onLegacyStarter(p.X,p.Z),"genuine old pier/water edge")
                    check(before[1]==(if SEED==12 then "" else "6"),"expected real flock before legacy action")
                    local aim=Vector3.new(-94,9,0)
                    if SEED==12 then
                        check(not Obby.canEnter(A.p) and not Obby.begin(A.p,{}),"pending empty harbor cannot authorize obby")
                    elseif SEED==10 then
                        petAction("Skill",aim)
                        same(snapshot(A),before,"pending legacy capture denied")
                    else
                        petAction("Equip","")
                        check(petState[A.p.Name].equipped=="sproutling","pending equip denied")
                    end
                    wait(.25)
                    local fresh=E.read(A.p)
                    check(fresh and fresh.supportKind=="deck","normal real deck evidence")
                    if SEED==12 then
                        check(Obby.canEnter(A.p),"confirmed actual empty deck restores obby readiness")
                    elseif SEED==10 then
                        petAction("Skill",aim)
                        check(A.p:GetAttribute("Flock")=="6,8","confirmed real legacy scoop captures old site")
                    else
                        petAction("Equip","")
                        check(petState[A.p.Name].equipped=="","confirmed equip succeeds")
                    end
                    print("PASS LEGACY ACTION",SEED,A.p:GetAttribute("Flock"))
                    return "corrected"
                end
                if mode=="stale" then
                    local old=t+dt-impact
                    local staleY=6+58*old-98.1*old*old
                    check(not sample(siteX,math.max(site,start-16*(t+dt)),staleY,58-196.2*old,dt),"stale airborne packet accepted")
                    check(math.abs(A.r.Position.X-siteX)>2 and E.read(A.p)==nil,"stale packet got local authority")
                    local denied=snapshot(A)
                    for k=2,5 do check(denied[k]==before[k],"stale packet changed progress") end
                    return "stale"
                end
                wait(.12);local fresh=E.read(A.p)
                check(fresh and fresh.supportKind=="deck","ordinary accepted evidence did not resume")
                return "corrected"
            end
            check(mode~="ordinary","ordinary landing put back")
            check(math.abs(p.X-siteX)>2,"denied sample was locally accepted")
            if mode=="hazard" then check(hazardNear(),"denial without actual nearby hazard") end
            local after=snapshot(A)
            for k=2,5 do check(after[k]==before[k],"denial granted progress") end
            return "denied"
        end
    end
    restore()
    check(mode=="ordinary","invalid or missed contact accepted without correction")
    return "ordinary"
end
if SEED==3 or SEED==4 then check(attempt("ordinary",.05)=="ordinary","seen landing")
elseif SEED==5 then
    check(attempt("correct",.04)=="corrected","initial correction")
    walk(siteX,site)
    check(attempt("repeat",.04)=="denied","same-character rapid repeat")
elseif SEED==6 then check(attempt("missing",.04)=="denied","missing deck denied")
elseif SEED==7 then check(attempt("warp",.04)=="denied","horizontal warp denied")
elseif SEED==9 then check(attempt("stale",.04)=="stale","pre-correction airborne replay denied")
elseif SEED==8 then
    -- Start close enough to the next real crest that a 1.1s edge trip
    -- encounters its approach; the old hazard policy must win.
    for _=1,1800 do
        local w,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4)
        if not w and eta<1.05 and eta>.95 then break end
        step(1/30)
    end
    local result=attempt("hazard",.04)
    check(result=="hazard" or result=="denied","active wave bypass")
else check(attempt("correct",.04)=="corrected","missed landing") end
same(snapshot(B),peer,"peer");check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
print("PASS EDGE HOP",SEED,site)
