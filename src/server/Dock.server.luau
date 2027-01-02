local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Analytics=game:GetService("AnalyticsService")
local C=require(Rep.Shared.Config)
local R=require(Rep.Shared.Rescue)
local S=require(Rep.Shared.Stamina)
local Mission=require(Rep.Shared.Mission)
local Profiles=require(script.Parent.Profiles)
local Pet=require(script.Parent.PetService)
-- Old isolated harnesses without this module keep base-six behavior.
local hasCarry,Carry=pcall(function() return require(Rep.Shared.CarryCapacity) end)
-- Optional side course. Without its module the harbor simply runs as normal.
local hasObby,Obby=pcall(function() return require(script.Parent.SecretObbySession) end)
-- Optional only for old isolated sim fixtures that lack the map modules.
local hasMap,Transit,Outer,Map,JPolicy,Jump,Hazard,Storm,StarterWave=pcall(function()
    return require(script.Parent.MapExpansionSession),require(Rep.Shared.OuterRescueRoute),
        require(Rep.Shared.MapExpansionPolicy),require(Rep.Shared.JumpProgressionPolicy),require(script.Parent.JumpProgressionService),require(Rep.Shared.Main1HazardRules),require(Rep.Shared.StormglassRescueRoute),require(Rep.Shared.StarterWaveGeometry)
end)
-- Optional for historical strict fixtures; actual Rojo server has the module.
local hasEvidence,Evidence=pcall(function() return require(script.Parent.AcceptedMovementEvidence) end)
local evidenceWriter=nil
local All=if hasMap then (Storm.AllMaps or Storm.All) else C
local StarterMovementBounds=if hasMap then Map.StarterMovementBounds else table.freeze({minX=-125,maxX=125,minZ=-125,maxZ=125})
local function zone(player) return if hasMap then Transit.zone(player) else "starter" end
local function remoteRoute(current)
    return if current=="outer" then Outer elseif current=="stormglass" then Storm else Storm and Storm.Extras and Storm.Extras[current]
end
local Net=Rep.Dock
local epoch=workspace:GetServerTimeNow()
local crew={count=0,untilTime=0}
local roster={}
if hasObby then
    Obby.bindHarbor(function(player)
        local p=roster[player]
        return p~=nil and p.ready==true and (not hasMap or p.character==player.Character) and not p.spawnLanding and not p.plazaHitchAwait and not p.edgeAwaitDeck and not p.gapFlight and #p.flock==0 and zone(player)=="starter" and (not hasMap or not Transit.isPending(player))
    end)
end
local Physics=game:GetService("PhysicsService")
local group="Rescuers"
if not Physics:IsCollisionGroupRegistered(group) then Physics:RegisterCollisionGroup(group) end
Physics:CollisionGroupSetCollidable(group,group,false)
local function noShoving(obj)
    if obj:IsA("BasePart") then obj.CollisionGroup=group end
end
local function now() return workspace:GetServerTimeNow()-epoch end
if hasMap and hasEvidence then
    evidenceWriter=Evidence.bind(function(player)
        local p=roster[player]
        local char=player.Character
        if not player.Parent or not p or not p.ready or p.faultCharacter or not p.last or p.spawnLanding or p.plazaHitchAwait or p.edgeAwaitDeck or p.gapFlight
            or not char or p.character~=char or now()<p.waitUntil
            or (hasObby and Obby.shouldSuspendHarbor(player)) or Transit.isPending(player) then return nil end
        local hum=char:FindFirstChildOfClass("Humanoid")
        local root=char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or hum.Health<=0 or root.Anchored then return nil end
        local current=zone(player)
        if current=="starter" or remoteRoute(current) then
            return {characterIdentity=char,zone=current}
        end
        return nil
    end)
end
local function invalidateEvidence(player)
    if evidenceWriter then evidenceWriter.invalidate(player) end
end
local function publishEvidence(player,p,root,human)
    if not evidenceWriter or not p.motion or p.gapFlight then return end
    local m=p.motion
    local at=root.Position
    -- Must run only AFTER Jump/hazard and recovery logic accepted this pose;
    -- ensure a concurrent server move hasn't changed it in the meantime.
    if math.abs(at.X-m.x)>.25 or math.abs(at.Z-m.z)>.25 or math.abs(C.feet(root,human)-m.feetY)>.25 then
        invalidateEvidence(player)
        return
    end
    if evidenceWriter.publish(player,{characterIdentity=m.character,zone=m.zone,serverTime=m.t,
        x=m.x,z=m.z,feetY=m.feetY,supported=m.supported,supportKind=m.supportKind}) then
        p.lastPublishedMotion=m
    end
end
local function publishCrew()
    Net:SetAttribute("Tally",crew.count)
    Net:SetAttribute("Bright",crew.untilTime)
end
publishCrew()
Net:SetAttribute("HazardsWired",false)
Net:SetAttribute("Epoch",epoch)
local function signal(player,p,key)
    if p.logged[key] then return end
    p.logged[key]=true
    if Run:IsStudio() then print("[Ducks] "..key) end
    if C.AnalyticsEnabled and game.GameId~=0 and not Run:IsStudio() then
        task.spawn(function()
            local ok=pcall(function() Analytics:LogCustomEvent(player,key,1) end)
            if not ok then warn("[Ducks] Analytics unavailable") end
        end)
    end
end
local function rankTag(player,p)
    local head=p.character and p.character:FindFirstChild("Head")
    if not head then return end
    local tag=head:FindFirstChild("CrewRank")
    if not tag then
        tag=Instance.new("BillboardGui")
        tag.Name="CrewRank"
        tag.Size=UDim2.fromScale(5,.9)
        tag.StudsOffsetWorldSpace=Vector3.new(0,3.1,0)
        tag.MaxDistance=60
        tag.PlayerToHideFrom=player
        local word=Instance.new("TextLabel")
        word.Name="Word"
        word.Size=UDim2.fromScale(1,1)
        word.BackgroundTransparency=1
        word.TextScaled=true
        word.Font=Enum.Font.FredokaOne
        word.TextStrokeTransparency=.12
        word.TextStrokeColor3=Color3.fromHex("291B24")
        word.Parent=tag
        tag.Parent=head
    end
    local rank=C.Ranks[p.rank]
    tag.Word.Text=rank.name
    tag.Word.TextColor3=Color3.fromHex(rank.color)
end
local function scoreboard(player,p)
    local board=player:FindFirstChild("leaderstats")
    if not board then
        board=Instance.new("Folder")
        board.Name="leaderstats"
        for _,name in ipairs({"Rescued","Level"}) do
            local value=Instance.new("IntValue")
            value.Name=name
            value.Parent=board
        end
        board.Parent=player
    end
    board.Rescued.Value,board.Level.Value=p.total,Mission.level(p.points)
end
local function bits(data,count)
    local t={}
    for i=1,count do t[i]=if data[i] then "1" else "0" end
    return table.concat(t)
end
local function publishCarry(player,p)
    local limit=R.capacity(p,C)
    if player:GetAttribute("CarryLimit")~=limit then player:SetAttribute("CarryLimit",limit) end
end
local function sync(player,p)
    publishCarry(player,p)
    local flock={}
    for i,id in ipairs(p.flock) do
        flock[i]=tostring(All.Spots[id].kind)..(if p.carriedGold[id] then "g" else "")
    end
    -- 0 waiting, 1 refilling, 2 in this player's flock
    local spots={}
    for i=1,#C.Spots do spots[i]=if p.taken[i]==math.huge then "2" elseif p.taken[i] then "1" else "0" end
    player:SetAttribute("Flock",table.concat(flock,","))
    player:SetAttribute("Taken",table.concat(spots))
    if hasMap then
        local remote={}
        for i=1,#Outer.Spots do
            local id=Outer.StartId+i
            remote[i]=if p.taken[id]==math.huge then "2" elseif p.taken[id] then "1" else "0"
        end
        player:SetAttribute("OuterTaken",table.concat(remote))
        local storm={}
        for i=1,#Storm.Spots do
            local id=Storm.StartId+i
            storm[i]=if p.taken[id]==math.huge then "2" elseif p.taken[id] then "1" else "0"
        end
        player:SetAttribute("StormTaken",table.concat(storm))
        player:SetAttribute("StormBeacons",Storm.beaconBits(p))
        if Storm.Extras then
            for _,id in ipairs({"embervault","aurora"}) do
                local route=Storm.Extras[id]
                local extra={}
                for i=1,#route.Spots do
                    local spot=route.StartId+i
                    extra[i]=if p.taken[spot]==math.huge then "2" elseif p.taken[spot] then "1" else "0"
                end
                local prefix=if id=="embervault" then "Ember" else "Aurora"
                player:SetAttribute(prefix.."Taken",table.concat(extra))
                player:SetAttribute(prefix.."Marks",route.markBits(p))
            end
        end
    end
    player:SetAttribute("Album",bits(p.seen,#C.Birds))
    player:SetAttribute("Saved",p.total)
    player:SetAttribute("Score",p.points)
    player:SetAttribute("Best",p.best)
    player:SetAttribute("Trim",p.trim)
    player:SetAttribute("GoldAlbum",bits(p.gold,#C.Birds))
    player:SetAttribute("GoldDone",p.lastGold)
    player:SetAttribute("Worth",(R.worth(p,C)))
    player:SetAttribute("Order",p.order)
    player:SetAttribute("OrderCount",p.orderCount)
    scoreboard(player,p)
end
local function tellNews(player,p)
    if #p.news==0 then return end
    for _,item in ipairs(p.news) do
        if item[1]=="Rank" then rankTag(player,p) end
        signal(player,p,item[1])
        Net.Feedback:FireClient(player,item[1],item[2])
    end
    table.clear(p.news)
    sync(player,p)
end
local function dock(player,p,root,human,t)
    p.spawnLanding=nil
    p.plazaHitchAwait,p.lastPublishedMotion=nil,nil
    p.waveTraversals=nil
    p.edgeAwaitDeck,p.dryAwaitDeck,p.gapFlight=nil,nil,nil
    invalidateEvidence(player)
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    local y=10
    if hasMap then
        local offset=root.Size.Y/2+human.HipHeight+(if human.RigType.Name=="R6" then 2 else 0)
        if offset==offset and offset>=1 and offset<=8 then y=C.Floor+offset+.18 end
        -- The recovery grants no flight. Only a fresh supported starter
        -- sample after normal grace can re-apply an earned stage.
        Jump.reset(player)
        human.UseJumpPower=true
        human.JumpPower=58
    end
    root.CFrame=CFrame.new(0,y,0)
    p.last,p.inAirSince,p.ground=nil,nil,nil
    p.motion=nil
    p.safeDeck=nil
    p.waitUntil=t+.42
end
local function prepare(player,p,model)
    local human=model:FindFirstChildOfClass("Humanoid")
    local root=model:FindFirstChild("HumanoidRootPart")
    if not human or not root or human.Health<=0 then return end
    if p.character~=model then
        invalidateEvidence(player)
        Pet.cancel(player)
        p.character=model
        p.plazaHitchAwait,p.lastPublishedMotion=nil,nil
        p.spawnLanding=if hasMap then true else nil
        p.lastEdgeCorrection,p.edgeAwaitDeck,p.dryAwaitDeck,p.lastDryCorrection,p.gapFlight=nil,nil,nil,nil,nil
        if p.onPart then p.onPart:Disconnect() end
        if p.evidenceDeath then p.evidenceDeath:Disconnect();p.evidenceDeath=nil end
        if evidenceWriter then
            p.evidenceDeath=human.Died:Connect(function() invalidateEvidence(player) end)
        end
        p.onPart=model.DescendantAdded:Connect(noShoving)
        for _,obj in model:GetDescendants() do noShoving(obj) end
        p.last,p.inAirSince=nil,nil
        p.ground=nil
        p.motion=nil
        p.safeDeck=nil
        p.challengeContact=nil
        if hasMap then
            if zone(player)~="starter" then Transit.reset(player,"new_character") end
            Jump.reset(player)
        end
        human.WalkSpeed=C.Speed
        p.stamina,p.sprinted,p.tired,p.pace=S.new(),nil,nil,0
        human.UseJumpPower=true
        human.JumpPower=58
        R.release(p,All,now(),false)
        sync(player,p)
        signal(player,p,"Spawn")
        rankTag(player,p)
    end
    return root,human
end
-- Fatigue is decided here. A client can only ask to sprint.
local function exert(player,p,human,t,x,z,previous)
    local s=p.stamina
    local dt=if previous then t-previous.time else 0
    local pace=if previous and dt>0 then math.sqrt((x-previous.x)^2+(z-previous.z)^2)/dt else 0
    local moving=pace>3
    -- Smoothed real speed. Anyone moving at sprint pace pays for it, whatever their client says.
    p.pace=(p.pace or 0)+(pace-(p.pace or 0))*(1-math.exp(-dt/.25))
    local wants=p.wantsSprint or p.pace>(S.Walk+S.Sprint)/2
    local wading=C.feet(player.Character.HumanoidRootPart,human)<C.WaterLine
    local route=if hasMap then remoteRoute(zone(player)) else nil
    if S.step(s,dt,wants and not wading,moving,#p.flock,if route then route.home(x,z) else C.onBank(x,z)) then p.sprinted=t end
    human.WalkSpeed=S.speed(s,wading,C.Wade)
    if p.tired~=s.winded then
        p.tired=s.winded
        player:SetAttribute("Winded",s.winded)
    end
    if t>=(p.nextStamina or 0) then
        p.nextStamina=t+.3
        player:SetAttribute("Stamina",math.floor(s.value+.5))
    end
end
-- Only a real raycast against the current zone's authored collision may
-- establish deck/water support. The policy's circle/bridge envelope is also
-- checked independently. No broad Y or region bypass for either zone.
local supportCasts={}
local function supportAt(at,feet,current)
    local geometry=workspace:FindFirstChild("MapExpansionPreview")
    local model=if current=="starter" then workspace:FindFirstChild("Harbor") else geometry and geometry:FindFirstChild(current)
    if not model then return false,"air",nil end
    if not (feet==feet and feet>=0 and feet<=7 and math.abs(at.X)<1e6 and math.abs(at.Y)<1e6 and math.abs(at.Z)<1e6) then return false,"air",nil end
    local linked=if current=="starter" and geometry then geometry:FindFirstChild("StarterLink") else nil
    local cast=supportCasts[current]
    if not cast or cast.model~=model or cast.linked~=linked then
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances=if linked then {model,linked} else {model}
        cast={model=model,linked=linked,params=params}
        supportCasts[current]=cast
    end
    local down=Vector3.new(0,-math.max(.25,at.Y-feet+.85),0)
    local hit=workspace:Raycast(at,down,cast.params)
    -- The root center may sit just outside a deck while a real foot is still
    -- on it. Accept only a bounded lateral ray at the SAME observed height.
    -- No inferred landing, extended vertical dip or arbitrary air support.
    if math.abs(feet-Map.Floor)<=.65 and not Map.onWalkable(current,at.X,at.Z) then
        for _,o in ipairs(Map.FootOffsets) do
            local x,z=at.X+o.x,at.Z+o.z
            if Map.onWalkable(current,x,z) then
                local edge=workspace:Raycast(Vector3.new(x,at.Y,z),down,cast.params)
                if edge and edge.Instance.CanCollide and math.abs(edge.Position.Y-Map.Floor)<=.15
                    and math.abs(feet-edge.Position.Y)<=.65 then return true,"deck",edge.Position.Y end
            end
        end
    end
    if not hit or not hit.Instance.CanCollide or math.abs(feet-hit.Position.Y)>.65 then return false,"air",nil end
    local y=hit.Position.Y
    if math.abs(y-Map.Floor)<=.15 and Map.onWalkable(current,at.X,at.Z) then return true,"deck",y end
    if math.abs(y-1.6)<=.15 then return true,"water",y end
    return false,"air",nil
end
local function support(root,human,current)
    return supportAt(root.Position,C.feet(root,human),current)
end
local function rememberDeck(p,root,current,t)
    local at=root.Position
    -- The hitch rollback target remains a real body-center deck point.
    if not Map.onWalkable(current,at.X,at.Z) then return end
    local safe=p.safeDeck or {}
    safe.x,safe.z,safe.time,safe.zone,safe.character=at.X,at.Z,t,current,p.character
    p.safeDeck=safe
end
-- Server Heartbeat duration is not client-controlled. A missing replicated
-- pose on ordinary Heartbeats is deliberately NOT a server hitch.
-- Bound every possible intervening path, not just the claimed endpoints.
local function hitchHazardFree(current,previous,safe,gap)
    if current=="stormglass" or (Storm.Extras and Storm.Extras[current]) then return true end -- currently calm
    local radius=11+S.Allowance*gap+math.sqrt((safe.x-previous.x)^2+(safe.z-previous.z)^2)
    local steps=math.ceil((gap+.1)/.04)
    for i=0,steps do
        local at=previous.time+i*(gap+.1)/steps
        if current=="starter" then
            for lane,dir in ipairs(C.Lanes) do
                local front=C.wave(at,lane)
                local along=previous.x*dir.x+previous.z*dir.z
                local side=math.abs(previous.x*dir.z-previous.z*dir.x)
                if front and math.abs(along-front)<=radius+3.2+2 and side<=radius+19 then return false end
            end
        elseif current=="outer" then
            local w=Map.waveAt("outer",Hazard.Lane,epoch+at)
            local z=previous.z-Map.Zones.outer.z
            if w and math.abs(z-w.front)<=radius+Map.WaveBand/2+2 and math.abs(previous.x-Map.Zones.outer.x)<=radius+w.span/2 then return false end
        else return false end
    end
    return true
end
-- Local dry correction is a server stop on a real deck, not another
-- accepted flight. Verify all historical accepted XY samples and every short
-- segment between them at the same physical deck height.
local function starterExposedSweep(a,b)
    local function protected(u)
        local ax,az=a.x+(b.x-a.x)*u,a.z+(b.z-a.z)*u
        return C.onBank(ax,az) or Map.onHubSafe(ax,az)
    end
    local function sampleAt(u)
        return {x=a.x+(b.x-a.x)*u,z=a.z+(b.z-a.z)*u,feetY=a.feetY+(b.feetY-a.feetY)*u,
            time=a.time+(b.time-a.time)*u,bodyHeight=b.bodyHeight,bodyRadius=b.bodyRadius}
    end
    local endsSafe=protected(1)
    local whole,good=StarterWave.sweep(C,a,b)
    if not good then return {},false,false end
    local starterHits,clipped={},false
    if #whole>0 then
        -- Only near a real wave, split along the designated safety
        -- footprint. Preserve exposed contact before entering a bank,
        -- but never collide on the protected portion or award a clip.
        local distance=math.sqrt((b.x-a.x)^2+(b.z-a.z)^2)
        local steps=math.max(1,math.ceil(distance/.05))
        local spans={}
        local oldSafe=protected(0)
        local anySafe=oldSafe
        local start=if oldSafe then nil else 0
        for i=1,steps do
            local u=i/steps
            local safe=protected(u)
            anySafe=anySafe or safe
            if safe~=oldSafe then
                local lo,hi=(i-1)/steps,u
                for _=1,14 do
                    local mid=(lo+hi)/2
                    if protected(mid)==oldSafe then lo=mid else hi=mid end
                end
                if safe then
                    if start and lo>start then table.insert(spans,{start,lo}) end
                    start=nil
                else start=hi end
            end
            oldSafe=safe
        end
        if start and start<1 then table.insert(spans,{start,1}) end
        if not anySafe then starterHits=whole
        else
            for _,span in ipairs(spans) do
                local first,last=sampleAt(span[1]),sampleAt(span[2])
                if last.time>first.time then
                    local hits,ok=StarterWave.sweep(C,first,last)
                    if not ok then return {},false,false end
                    for _,hit in ipairs(hits) do
                        hit.phaseEdge=true -- clipped movement never earns a leap
                        table.insert(starterHits,hit)
                    end
                end
            end
            clipped=true
        end
    end
    return starterHits,true,clipped,endsSafe
end
local function dryDeckSegment(a,b,offset,zone)
    zone=zone or "starter"
    local dx,dz=b.x-a.x,b.z-a.z
    local n=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/.5))
    if n>8 then return false end
    for i=0,n do
        local x,z=a.x+dx*i/n,a.z+dz*i/n
        if not Map.onWalkable(zone,x,z) then return false end
        local grounded,kind=supportAt(Vector3.new(x,Map.Floor+offset,z),Map.Floor,zone)
        if not grounded or kind~="deck" then return false end
    end
    return true
end
local function actualDryWaveFree(zone,a,b,radius,height)
    local hits,ok
    if zone=="starter" then
        hits,ok=starterExposedSweep(
            {x=a.x,z=a.z,feetY=a.feetY,time=a.t-epoch,bodyRadius=radius,bodyHeight=height},
            {x=b.x,z=b.z,feetY=b.feetY,time=b.t-epoch,bodyRadius=radius,bodyHeight=height})
    elseif zone=="outer" then
        hits,ok=Hazard.sweep(
            {x=a.x,z=a.z,feetY=a.feetY,t=a.t,bodyRadius=radius,bodyHeight=height},
            {x=b.x,z=b.z,feetY=b.feetY,t=b.t,bodyRadius=radius,bodyHeight=height})
    elseif zone=="stormglass" or (Storm.Extras and Storm.Extras[zone]) then return true
    else return false end
    if not ok then return false end
    for _,h in ipairs(hits) do if h.contact then return false,hits,true end end
    return true
end
local function dryRecoveryTarget(player,p,trace,x,z,t,offset,physicalPower,general,zone,radius,height)
    zone=zone or "starter"
    local safe=p.safeDeck
    if not safe or safe.character~=player.Character or safe.zone~=zone
        or t<(p.lastDryCorrection or -100)+.45
        or type(trace)~="table" or #trace<2 or #trace>(if general then 96 else 32)
        or offset~=offset or offset<1 or offset>8 then return nil end
    local origin,last=trace[1],trace[#trace]
    local gap=t-safe.time
    if not origin.supported or origin.supportKind~="deck"
        or math.abs(origin.feetY-Map.Floor)>.65
        or math.abs(origin.t-(epoch+safe.time))>.035
        or math.abs(origin.x-safe.x)>.1 or math.abs(origin.z-safe.z)>.1
        or math.abs(last.x-x)>.1 or math.abs(last.z-z)>.1
        or (if general then gap<.016 or gap>2.35 else gap<.50 or gap>(if physicalPower==72 then .91 else .85)) then return nil end
    -- Ordinary walking hops can cover more than two studs. Every
    -- historical horizontal segment was already budgeted by Dock. Also bound
    -- accumulated path length to walking speed and verify actual center deck
    -- all the way; correction itself never grants horizontal travel.
    local path=0
    for i,q in ipairs(trace) do
        if i>1 then
            local a=trace[i-1]
            path+=math.sqrt((q.x-a.x)^2+(q.z-a.z)^2)
            if not dryDeckSegment(a,q,offset,zone)
                or not actualDryWaveFree(zone,a,q,radius,height) then return nil end
        end
    end
    if path>S.WalkAllowance*gap+.5 then return nil end
    return Vector3.new(x,Map.Floor+offset,z)
end
-- A measured long server freeze can leave an exactly stationary, already
-- verified spawn-plaza body in place for seconds. Discard that stale interval,
-- never manufacture a sweep or a new supported sample. Keep the normal
-- sweep limit and every exposed/moving/airborne route fail-closed.
local function discardStationarySpawnHitch(player,p,root,human,t,current,frameDt)
    local previous,m,safe=p.last,p.motion,p.safeDeck
    local pending=p.plazaHitchAwait
    local model=player.Character
    -- One more directly observed stationary freeze can be discarded before a
    -- normal sample arrives. It retains the original published anchor only
    -- as a deny-only reference, never as new motion/skill/portal evidence.
    local repeated=pending~=nil
    -- The sampled interval, not Heartbeat alone, determines whether the
    -- ordinary sweep may proceed. A server frame slightly below .25 can
    -- correspond to a sampled gap just above .25; the matched-clock check
    -- and actual stationary deck proof below still apply in full.
    if repeated then
        if pending.count~=1 or pending.character~=model or not previous
            or pending.time~=previous.time then return false end
        m,safe=pending.motion,pending.safe
    end
    if current~="starter" or not model or model~=p.character or root.Anchored
        or p.spawnLanding or p.edgeAwaitDeck or p.dryAwaitDeck or p.gapFlight or p.challengeContact~=nil
        or p.wasObby or Transit.isPending(player) or (hasObby and Obby.shouldSuspendHarbor(player))
        or type(frameDt)~="number" or not(frameDt>0 and frameDt<=6.1)
        or not(previous and m and safe and (repeated or m==p.lastPublishedMotion)
            and m.accepted and m.supported and m.supportKind=="deck")
        or m.character~=model or safe.character~=model or m.zone~=current or safe.zone~=current
        or not Jump.ready() then return false end
    local gap=t-previous.time
    local anchorTime=if repeated then pending.originTime else previous.time
    if not(gap>.25 and gap<=6.18 and math.abs(gap-frameDt)<=.08
        and t-anchorTime<=8
        and math.abs(m.t-(epoch+anchorTime))<=.02 and math.abs(safe.time-anchorTime)<=.02
        and math.abs(previous.x-m.x)<=.02 and math.abs(previous.z-m.z)<=.02
        and math.abs(safe.x-m.x)<=.02 and math.abs(safe.z-m.z)<=.02
        and previous.credit>=0 and previous.credit<=11) then return false end
    local jump=Jump.snapshot(player)
    local pet=Pet.zoneEvidence(player)
    if not pet or not pet.skillIdle or jump.flightActive or (not repeated and jump.zone~=current)
        or (repeated and jump.zone~=nil) then return false end
    local at=root.Position
    local feet=C.feet(root,human)
    local v,w=root.AssemblyLinearVelocity,root.AssemblyAngularVelocity
    if typeof(v)~="Vector3" or typeof(w)~="Vector3" then return false end
    if not(math.abs(at.X)<1e4 and math.abs(at.Y)<1e4 and math.abs(at.Z)<1e4
        and math.abs(at.Y-previous.y)<=.08 and math.abs(feet-m.feetY)<=.08
        and math.abs(feet-Map.Floor)<=.15 and math.abs(m.supportY-Map.Floor)<=.15
        and (at.X-m.x)^2+(at.Z-m.z)^2<=.08^2
        and v.Magnitude<=.10 and w.Magnitude<=.10) then return false end
    -- Limit to the actual central GrandSpawn disk (not the whole hub,
    -- lighthouse bank, ferry, shores, or any exposed rescue deck). Both body
    -- centers are well inside it; no uncertain path or edge support.
    local spawn=Map.Hub.spawn
    if (m.x-spawn.x)^2+(m.z-spawn.z)^2>10^2
        or (at.X-spawn.x)^2+(at.Z-spawn.z)^2>10^2
        or Map.hubDistrict(m.x,m.z)~="spawn" or Map.hubDistrict(at.X,at.Z)~="spawn"
        or not Map.onHubSafe(m.x,m.z) or not Map.onHubSafe(at.X,at.Z)
        or not Map.onWalkable(current,at.X,at.Z) then return false end
    local grounded,kind,y=supportAt(at,feet,current)
    if not grounded or kind~="deck" or math.abs(y-Map.Floor)>.15 then return false end
    -- Preserve the observed body exactly, the old horizontal credit and all
    -- existing reward ledgers. No evidence, flight, skill or receipt on this
    -- discarded sample; fresh support must pass normal authority next tick.
    invalidateEvidence(player)
    p.last={x=previous.x,y=previous.y,z=previous.z,time=t,credit=previous.credit}
    p.plazaHitchAwait={motion=m,safe=safe,character=model,originTime=anchorTime,time=t,count=if repeated then 2 else 1}
    p.motion,p.safeDeck,p.lastPublishedMotion=nil,nil,nil
    p.waveTraversals,p.inAirSince,p.ground=nil,nil,nil
    Jump.reset(player)
    return true
end
local function recoverHitch(player,p,root,human,t,current,frameDt)
    local previous,safe,motion=p.last,p.safeDeck,p.motion
    if p.gapFlight or type(frameDt)~="number" or frameDt<=.25 or frameDt>.65 or not previous or not safe or not motion
        or safe.zone~=current or safe.character~=player.Character or motion.zone~=current or motion.character~=player.Character
        or motion.supportKind=="water" or motion.feetY<5.5
        or p.challengeContact~=nil or not Jump.ready() or (current~="starter" and not Transit.ready()) then return false end
    local gap=t-previous.time
    if gap<=.25 or gap>.70 or math.abs(gap-frameDt)>.08 or math.abs(motion.t-(epoch+previous.time))>.02 then return false end
    local at=root.Position
    local feet=C.feet(root,human)
    local jump=Jump.snapshot(player)
    if jump.zone~=current or t-safe.time>JPolicy.airtime(jump.power)+.8
        or not (feet==feet and feet>=5.5 and feet<=Map.Floor+JPolicy.apex(jump.power)+JPolicy.HeightSlop)
        or not (math.abs(at.X)<1e6 and math.abs(at.Z)<1e6 and math.abs(at.Y)<1e6) then return false end
    local bounds=if current=="starter" then StarterMovementBounds else Map.Zones[current].sea
    local allowance=if p.sprinted and t-p.sprinted<S.Grace then S.Allowance else S.WalkAllowance
    local ok,credit=JPolicy.horizontal(previous,at.X,at.Z,t,allowance,bounds)
    if not ok then return false end
    -- Only a short rollback to a recently supported deck, never a distant
    -- island/route jump. No water, invalid Y, new zone or nearby live crest.
    if (at.X-safe.x)^2+(at.Z-safe.z)^2>8^2 or (previous.x-safe.x)^2+(previous.z-safe.z)^2>8^2 then return false end
    if not Map.onWalkable(current,at.X,at.Z) or not hitchHazardFree(current,previous,safe,gap) then return false end
    local offset=at.Y-feet
    if not (offset>=1 and offset<=8) then return false end
    local restoreFeet=Map.Floor+.18
    local target=Vector3.new(safe.x,restoreFeet+offset,safe.z)
    local grounded,kind,y=supportAt(target,restoreFeet,current)
    if not grounded or kind~="deck" then return false end
    -- No blind settling window and no credit refill. Discard incomplete
    -- flight only after safe no-crest proof; existing cleared cycles remain.
    invalidateEvidence(player)
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    root.CFrame=CFrame.new(target)
    p.last={x=safe.x,y=target.Y,z=safe.z,time=t,credit=math.min(previous.credit,credit)}
    p.motion={accepted=true,character=player.Character,zone=current,x=safe.x,z=safe.z,feetY=restoreFeet,
        t=workspace:GetServerTimeNow(),supported=true,supportKind="deck",supportY=y}
    Jump.reset(player)
    if not Jump.step(player) then return "authority_failed" end
    rememberDeck(p,root,current,t)
    -- No Pet.tick, rescue, bank, XP, skill, wave contact or landing receipt
    -- on the rejected sample. Next ordinary sample receives full checks.
    return true
end
local function seedRemote(player,p,root,human,t,current)
    p.edgeAwaitDeck,p.dryAwaitDeck,p.gapFlight=nil,nil,nil
    invalidateEvidence(player)
    local arrival=if remoteRoute(current) then Map.arrival(current) else nil
    if not arrival then return false end
    local offset=root.Position.Y-C.feet(root,human)
    if not (offset==offset and offset>=1 and offset<=8) then return false end
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    root.CFrame=CFrame.new(arrival.x,Map.Floor+offset+.18,arrival.z)
    human.UseJumpPower=true
    human.JumpPower=58
    p.last={x=arrival.x,y=root.Position.Y,z=arrival.z,time=t,credit=3}
    p.motion=nil
    p.safeDeck=nil
    p.challengeContact=nil
    p.waitUntil=t+.1
    p.inAirSince,p.ground=nil,nil
    p.stamina,p.sprinted,p.pace=S.new(),nil,0
    Jump.reset(player)
    return true
end
local function remoteFail(player,p,root,human,t,current,reason,forceHarbor)
    invalidateEvidence(player)
    Pet.cancel(player)
    local lost=R.release(p,All,t,false)
    -- If the private profile/authority itself is unavailable, do not
    -- strand a player behind a remote return gate requiring readiness.
    if forceHarbor or not seedRemote(player,p,root,human,t,current) then
        Transit.reset(player,if forceHarbor then "authority_lost" else "bad_body")
        dock(player,p,root,human,t)
        human.JumpPower=58
    end
    sync(player,p)
    local event=reason or "Splash"
    if event=="Wave" then signal(player,p,event) end
    Net.Feedback:FireClient(player,event,lost)
end
local function updateRemote(player,p,root,human,t,current,frameDt,seamCredit)
    local route=remoteRoute(current)
    if not route then return end
    local corrected=recoverHitch(player,p,root,human,t,current,frameDt)
    if corrected=="authority_failed" then remoteFail(player,p,root,human,t,current,nil,true);return end
    if corrected then return end
    local at=root.Position
    local feet=C.feet(root,human)
    local previous=p.last
    local max=if p.sprinted and t-p.sprinted<S.Grace then S.Allowance else S.WalkAllowance
    local ok,credit=JPolicy.horizontal(previous,at.X,at.Z,t,max,Map.Zones[current].sea)
    if ok and seamCredit~=nil then credit=math.min(credit,seamCredit) end
    if not ok or not (feet==feet and feet>=-2 and feet<=78) or not previous
        or t-previous.time>.25 then
        remoteFail(player,p,root,human,t,current); return
    end
    -- An unsupported sample only remains acceptable under the frozen
    -- per-flight envelope, never from arbitrary air/teleport location.
    local grounded,kind,y=support(root,human,current)
    local priorMotion=p.motion
    p.last={x=at.X,y=at.Y,z=at.Z,time=t,credit=credit}
    local dry=p.dryAwaitDeck
    if dry then
        local sample={x=at.X,z=at.Z,feetY=feet,t=epoch+t}
        local moved=math.sqrt((sample.x-dry.x)^2+(sample.z-dry.z)^2)
        local offset=at.Y-feet
        if dry.zone~=current or dry.character~=player.Character or offset~=offset or offset<1 or offset>8
            or (not dry.natural and t>dry.deadline) or feet<Map.Floor-.65 or feet>dry.staleHeight
            or dry.path+moved>S.WalkAllowance*(t-dry.time)+.5
            or not dryDeckSegment(dry,sample,offset,current) then
            remoteFail(player,p,root,human,t,current);return
        end
        local clear,hits,geometryOK=actualDryWaveFree(current,
            {x=dry.x,z=dry.z,feetY=dry.feetY,t=epoch+dry.lastTime},sample,dry.bodyRadius,dry.bodyHeight)
        if not clear then
            remoteFail(player,p,root,human,t,current,if geometryOK and hits then "Wave" else nil);return
        end
        dry.x,dry.z,dry.feetY,dry.path,dry.lastTime=sample.x,sample.z,feet,dry.path+moved,t
        if dry.natural and t>dry.deadline then
            dry.natural=false;dry.deadline=t+.38;dry.confirmSince=nil
        end
        if not grounded or kind~="deck" then
            dry.confirmSince=nil;p.motion=nil
            if not dry.natural then
                if not actualDryWaveFree(current,sample,{x=sample.x,z=sample.z,feetY=Map.Floor,t=epoch+t+.0001},
                    dry.bodyRadius,dry.bodyHeight) then remoteFail(player,p,root,human,t,current);return end
                root.CFrame=CFrame.new(sample.x,Map.Floor+offset,sample.z)
                root.AssemblyLinearVelocity=Vector3.zero
                p.last={x=sample.x,y=root.Position.Y,z=sample.z,time=t,credit=credit}
                dry.feetY=Map.Floor
            end
            return
        end
        dry.confirmSince=dry.confirmSince or t
        if t-dry.time<.10 or t-dry.confirmSince<.06 then p.motion=nil;return end
        p.dryAwaitDeck,p.edgeAwaitDeck=nil,nil
    end
    p.motion={accepted=true,character=player.Character,zone=current,x=at.X,z=at.Z,feetY=feet,
        t=workspace:GetServerTimeNow(),supported=grounded,supportKind=kind,supportY=y,
        bodyHeight=math.clamp(2*(at.Y-feet),2,10),bodyRadius=math.clamp(math.max(root.Size.X,root.Size.Z)/2,.25,3)}
    local outerHits={}
    if current=="outer" and priorMotion then
        local good
        outerHits,good=Hazard.sweep(priorMotion,p.motion)
        if not good then remoteFail(player,p,root,human,t,current);return end
        for _,hit in ipairs(outerHits) do
            if hit.contact then remoteFail(player,p,root,human,t,current,"Wave");return end
        end
    end
    local valid,why,waveResult=Jump.step(player,frameDt)
    if not valid then
        if current=="outer" and waveResult and waveResult.dryTrace and waveResult.dryGeneral then
            local radius,height=p.motion.bodyRadius,p.motion.bodyHeight
            local target=dryRecoveryTarget(player,p,waveResult.dryTrace,at.X,at.Z,t,at.Y-feet,
                waveResult.dryPhysicalPower,true,current,radius,height)
            if target then
                invalidateEvidence(player);Pet.cancel(player)
                p.challengeContact=nil
                p.motion,p.safeDeck=nil,nil
                p.edgeAwaitDeck=true;p.lastDryCorrection=t
                p.dryAwaitDeck={x=at.X,z=at.Z,feetY=feet,path=0,time=t,lastTime=t,zone=current,
                    natural=true,deadline=t+math.min(1.5,2*waveResult.dryPhysicalPower/JPolicy.Gravity+.3),
                    character=player.Character,bodyRadius=radius,bodyHeight=height,
                    staleHeight=math.min(78,waveResult.dryStaleHeight)}
                Jump.reset(player)
                return
            end
        end
        remoteFail(player,p,root,human,t,current,nil,why=="AUTHORITY_NOT_READY" or why=="NOT_BOUND")
        return
    end
    if current=="outer" then
        -- Contact and reward are deliberately independent: the actual swept body
        -- already survived; only trusted clearance receipts can earn progression.
        for _,hit in ipairs(outerHits) do
            if Hazard.clear(hit,waveResult.contacts) then p.challengeContact=hit.cycle end
        end
        for _,receipt in ipairs(waveResult.receipts) do
            if receipt.zone=="outer" and receipt.lane==Hazard.Lane and receipt.cycle==p.challengeContact
                and receipt.cycle>(p.challengeRewardCycle or -1) and grounded and kind=="deck" then
                p.challengeRewardCycle=receipt.cycle
                p.jumps+=1
                -- Existing capped physical-bank XP bonus; no synthesized duck,
                -- token, credit, hatch roll or repeatable direct wallet grant.
                local gain=math.min(#p.flock,C.DaringCap-p.daring)
                p.daring+=gain
                R.progress(p,C,"Leap",#p.flock)
                signal(player,p,"Leap")
                sync(player,p)
                Net.Feedback:FireClient(player,"Leap",gain,#p.flock)
            end
        end
        if grounded then p.challengeContact=nil end
    end
    if grounded and kind=="deck" then rememberDeck(p,root,current,t) end
    exert(player,p,human,t,at.X,at.Z,previous)
    -- Same ordinary water/soak policy in either expanded zone; Stormglass
    -- is a calm route foundation until its own real hazards are implemented.
    if feet<C.WaterLine and t>=(p.nextSoak or 0) then
        p.nextSoak=t+C.SoakEvery
        local left=human.Health-human.MaxHealth*C.SoakShare
        if left<=human.MaxHealth*.12 then
            human.Health=human.MaxHealth
            remoteFail(player,p,root,human,t,current); return
        end
        human.Health=left
        Net.Feedback:FireClient(player,"Soak",math.floor(100*left/human.MaxHealth+.5))
    end
    local event,value,score,finale=route.step(p,crew,t,at.X,at.Z,grounded and kind=="deck")
    if event==nil or event=="Found" then Pet.passiveTick(player,p,sync,route,current,supportAt) end
    if not event then publishEvidence(player,p,root,human);return end
    if event=="Home" then
        publishCrew()
        Pet.bank(player,value)
        p.trips+=1
        if p.trips==2 then signal(player,p,"SecondBank") end
        if value>=R.capacity(p,C) then signal(player,p,"FullFlock") end
    end
    if event=="Found" and p.trips>0 then signal(player,p,"SecondTrip") end
    signal(player,p,event)
    R.progress(p,C,event,0)
    sync(player,p)
    Net.Feedback:FireClient(player,event,value,score)
    if current=="stormglass" and finale then
        Net.Feedback:FireClient(player,"CitadelKeeper",Storm.FinaleXP)
    end
    publishEvidence(player,p,root,human)
end
if hasMap then
    Pet.bindZone(zone)
    local function ready()
        local g=workspace:FindFirstChild("MapExpansionPreview")
        local built=g~=nil and type(g:GetAttribute("GeometryParts"))=="number"
            and g:FindFirstChild("outer")~=nil and g:FindFirstChild("stormglass")~=nil
            and g:FindFirstChild("StarterLink")~=nil
        if built and Storm.Extras then
            for id in pairs(Storm.Extras) do if not g:FindFirstChild(id) then built=false;break end end
        end
        if built then
            for _,spec in ipairs(Map.Gates) do
                local gate=g:FindFirstChild(spec.id)
                local anchor=gate and gate:FindFirstChild("Server transit prompt anchor")
                local prompt=anchor and anchor:FindFirstChild("VerifiedTransit")
                if not prompt or not prompt:IsA("ProximityPrompt") then built=false;break end
            end
        end
        -- Nonspatial presentation mirror: only this existing server readiness
        -- proof sets it; streamed client Models cannot hide live warnings.
        if g and g:GetAttribute("HazardsWired")~=built then g:SetAttribute("HazardsWired",built) end
        if Net:GetAttribute("HazardsWired")~=built then Net:SetAttribute("HazardsWired",built) end
        return built
    end
    local function inspect(player)
        local p=roster[player]
        local e=Pet.zoneEvidence(player)
        if not p or not p.ready or not e then return nil end
        local current=zone(player)
        local j=Jump.snapshot(player)
        local m=p.motion
        local freshDeck=not p.gapFlight and m~=nil and m.character==player.Character and m.zone==current
            and m.supported==true and m.supportKind=="deck" and Map.onWalkable(current,m.x,m.z) and j.zone==current
            and not j.flightActive and math.abs(workspace:GetServerTimeNow()-m.t)<=.16
        return {ready=true,movementReady=p.last~=nil and not p.plazaHitchAwait and now()>=p.waitUntil,zone=current,
            emptyFlock=#p.flock==0,activeObby=hasObby and Obby.shouldSuspendHarbor(player) or false,
            skillIdle=e.skillIdle,physical=p.total,xp=p.points,lifetimeCreditedDucks=e.lifetimeCreditedDucks,
            inventory=e.inventory,rarities=e.rarities,unlockedJumpStage=j.unlockedStage,
            appliedJumpStage=if freshDeck then j.appliedStage else 1,
            expedition=e.expedition,routeMarks={stormglass=Storm.beaconCount(Storm.beaconBits(p)),
                embervault=if Storm.Extras then Storm.Extras.embervault.markCount(p) else 0}}
        -- Validated immutable private PetService proof; no client grant.
        -- MapTransitRules independently validates it; nil remains locked.
    end
    Jump.bind({ready=function() return workspace:FindFirstChild("Harbor")~=nil end,inspect=inspect,motion=function(player)
        local p=roster[player]
        return p and p.motion
    end,probeDeck=function(player,impact)
        local p=roster[player]
        if not p or zone(player)~="starter" or not p.motion or p.motion.character~=player.Character
            or not Map.onWalkable("starter",impact.x,impact.z) then return false end
        local grounded,kind=supportAt(Vector3.new(impact.x,Map.Floor+3,impact.z),Map.Floor,"starter")
        return grounded and kind=="deck"
    end})
    Transit.bind({ready=ready,inspect=inspect,
        acceptPosition=function(player,source,e)
            local p=roster[player]
            if not p or not p.ready or not p.last or p.plazaHitchAwait or p.gapFlight or now()<p.waitUntil or not e.grounded
                or zone(player)~=source or now()-p.last.time>.16 then return false end
            local char=player.Character
            local r=char and char:FindFirstChild("HumanoidRootPart")
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            if not r or not hum or char~=p.character or hum.Health<=0 or r.Anchored then return false end
            local grounded,kind=support(r,hum,source)
            local m=p.motion
            if not grounded or kind~="deck" or not Map.onWalkable(source,r.Position.X,r.Position.Z)
                or not m or m.character~=char or m.zone~=source or not Map.onWalkable(source,m.x,m.z)
                or m.supported~=true or m.supportKind~="deck" or math.abs(workspace:GetServerTimeNow()-m.t)>.16 then return false end
            return math.abs(e.x-r.Position.X)<=.25 and math.abs(e.z-r.Position.Z)<=.25
                and math.abs(e.feetY-C.feet(r,hum))<=.25 and math.abs(e.x-p.last.x)<=1.5
                and math.abs(e.z-p.last.z)<=1.5 and math.abs(r.Position.Y-p.last.y)<=1.5
        end,
        prepare=function(player,receipt)
            local p=roster[player]
            if not p or p.plazaHitchAwait or #p.flock~=0 or (receipt.to~="starter" and not remoteRoute(receipt.to)) then return false end
            if receipt.mode~="fast_travel" then
                local known=false
                for _,gate in ipairs(Map.Gates) do
                    if gate.id==receipt.gateId and gate.from==receipt.from and gate.to==receipt.to then known=true;break end
                end
                if not known then return false end
            end
            -- The receipt is generated only inside private MapExpansionSession
            -- after T.main2Eligible and actual support/proximity proof. No
            -- separate debug teleport, permit grant, or client request here.
            invalidateEvidence(player)
            Pet.cancel(player)
            p.motion=nil
            p.safeDeck=nil
            p.challengeContact=nil
            Jump.reset(player)
            return true
        end,
        commit=function(player,receipt)
            local p=roster[player]
            local char=player.Character
            local r=char and char:FindFirstChild("HumanoidRootPart")
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            if not p or not r or not hum or p.character~=char or hum.Health<=0 or #p.flock~=0 then return false end
            local e=Pet.zoneEvidence(player)
            if not e or not e.skillIdle or (hasObby and Obby.shouldSuspendHarbor(player)) then return false end
            if math.abs(r.Position.X-receipt.arrival.x)>.25 or math.abs(r.Position.Z-receipt.arrival.z)>.25
                or math.abs(C.feet(r,hum)-Map.Floor)>.5 then return false end
            local supported,kind=support(r,hum,receipt.to)
            if not supported or kind~="deck" then return false end
            if remoteRoute(receipt.to) then return seedRemote(player,p,r,hum,now(),receipt.to) end
            if receipt.to~="starter" then return false end
            hum.JumpPower=58
            p.last,p.motion,p.ground,p.inAirSince=nil,nil,nil,nil
            p.safeDeck=nil
            p.challengeContact=nil
            p.waitUntil=now()+.1
            return true
        end,
        recover=function(player)
            local p=roster[player]
            if not p then return false end
            invalidateEvidence(player)
            Pet.cancel(player)
            R.release(p,All,now(),false)
            p.last,p.motion,p.ground,p.inAirSince=nil,nil,nil,nil
            p.safeDeck=nil
            p.challengeContact=nil
            p.waitUntil=now()+.1
            Jump.reset(player)
            local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.JumpPower=58 end
            sync(player,p)
            return true
        end,
    })
end
local function starterFail(player,p,root,human,t)
    p.edgeAwaitDeck,p.dryAwaitDeck,p.gapFlight=nil,nil,nil
    Pet.cancel(player)
    local lost=R.release(p,All,t,false)
    dock(player,p,root,human,t)
    sync(player,p)
    Net.Feedback:FireClient(player,"Splash",lost)
end
-- A contiguous grounded crossing preserves the actual position and earned
-- horizontal credit. Two adjacent halves never authorize a free remote warp.
-- Keep the existing bank-first/empty-flock contract for both directions.
local function linkedCross(player,p,root,human,t,current)
    if p.gapFlight or (current~="starter" and current~="outer") then return false end
    local previous,m=p.last,p.motion
    local at=root.Position
    local to=Map.linkSide(at.X,at.Z)
    if not to or to==current then return false end
    if not(previous and m and m.character==player.Character and m.zone==current
        and previous.time<t and t-previous.time<=.16
        and math.abs(m.t-(epoch+previous.time))<=.02
        and math.abs(m.x-previous.x)<=.02 and math.abs(m.z-previous.z)<=.02
        and Map.linkSide(previous.x,previous.z)==current) then return false end
    local allowance=if p.sprinted and t-p.sprinted<S.Grace then S.Allowance else S.WalkAllowance
    local linkBounds={minX=-Map.Link.halfWidth,maxX=Map.Link.halfWidth,minZ=Map.Link.startZ,maxZ=Map.Link.endZ}
    local ok,credit=JPolicy.horizontal(previous,at.X,at.Z,t,allowance,linkBounds)
    local d=math.sqrt((at.X-previous.x)^2+(at.Z-previous.z)^2)
    if not ok or d>math.min(5,allowance*(t-previous.time)+1.2) then return false end
    local feet=C.feet(root,human)
    local supported,kind,y=support(root,human,to)
    local inFlight=Jump.snapshot(player).flightActive
    if not (m.supported and m.supportKind=="deck" and supported and kind=="deck" and not inFlight) then
        -- Normal jump input at the seam must not scatter or teleport a
        -- legitimate player. Keep its current vertical physics in the old
        -- zone, stop only crossing Z, then run the ordinary full validator.
        -- No destination authority or synthetic ground/flight is granted.
        if not ((m.supported and m.supportKind=="deck") or inFlight)
            or math.abs(previous.z-Map.Link.seamZ)>5 or math.abs(at.Z-Map.Link.seamZ)>5 then return false end
        local stopZ=Map.Link.seamZ+(if current=="starter" then -.18 else .18)
        root.CFrame=root.CFrame+Vector3.new(0,0,stopZ-at.Z)
        local v=root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity=Vector3.new(v.X,v.Y,0)
        return false
    end
    local before={x=m.x,z=m.z,feetY=m.feetY,t=m.t,grounded=true}
    local after={x=at.X,z=at.Z,feetY=feet,t=workspace:GetServerTimeNow(),grounded=true}
    local crossed,why=Transit.walkAcross(player,current,to,before,after)
    if not crossed then
        if why~="BANK_FIRST" and why~="ACTIVE_ACTIVITY" then return false end
        -- Valid movement but blocked district change: stop at the last
        -- verified source-side deck, keeping the flock and spent credit.
        local offset=at.Y-feet
        if offset<1 or offset>8 then return false end
        local targetFeet=Map.Floor+.18
        local target=Vector3.new(previous.x,targetFeet+offset,previous.z)
        local good,sourceKind,sourceY=supportAt(target,targetFeet,current)
        if not good or sourceKind~="deck" then return false end
        invalidateEvidence(player)
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=CFrame.new(target)
        p.last={x=target.X,y=target.Y,z=target.Z,time=t,credit=credit}
        p.motion={accepted=true,character=player.Character,zone=current,x=target.X,z=target.Z,feetY=targetFeet,
            t=workspace:GetServerTimeNow(),supported=true,supportKind="deck",supportY=sourceY}
        if not Jump.step(player) then
            if current=="starter" then starterFail(player,p,root,human,t)
            else remoteFail(player,p,root,human,t,current) end
            return true
        end
        rememberDeck(p,root,current,t)
        if t>=(p.nextLinkNotice or 0) then
            p.nextLinkNotice=t+2
            player:SetAttribute("MapTransitMessage",if why=="BANK_FIRST" then "Bank your flock before crossing the boardwalk." else "Finish your current activity before crossing.")
            player:SetAttribute("MapTransitNotice",(player:GetAttribute("MapTransitNotice") or 0)+1)
        end
        return true
    end
    invalidateEvidence(player)
    p.last={x=at.X,y=at.Y,z=at.Z,time=t,credit=credit}
    p.motion={accepted=true,character=player.Character,zone=to,x=at.X,z=at.Z,feetY=feet,
        t=workspace:GetServerTimeNow(),supported=true,supportKind="deck",supportY=y}
    p.safeDeck=nil
    p.challengeContact=nil
    Jump.reset(player)
    if not Jump.step(player) then
        if to=="starter" then starterFail(player,p,root,human,t)
        else remoteFail(player,p,root,human,t,to,nil,true) end
        return true
    end
    rememberDeck(p,root,to,t)
    -- No capture, bank, XP, token, receipt, stamina reset or new movement
    -- allowance on the seam. Ordinary next sample owns all route gameplay.
    publishEvidence(player,p,root,human)
    player:SetAttribute("MapTransitMessage",if to=="outer" then "Outer Harbor: follow Coral Watch to the exchange." else "Starter Harbor: follow the pier to the lighthouse.")
    player:SetAttribute("MapTransitNotice",(player:GetAttribute("MapTransitNotice") or 0)+1)
    return true
end
-- At the narrow edges of the physical promenade, both authored seabeds
-- overlap the tenancy seam. A genuine adjacent side-step may otherwise
-- fall into the foreign movement envelope and scatter the entire flock.
-- This validation-only probe is NOT an extension of either zone.
local seamProbeBounds=table.freeze({minX=-16,maxX=16,minZ=hasMap and Map.Link.seamZ-5 or 119,maxZ=hasMap and Map.Link.seamZ+5 or 129})
local function stopAtSeamEdge(player,p,root,human,t,current)
    if current~="starter" and current~="outer" then return nil end
    local previous,m=p.last,p.motion
    local at=root.Position
    local seam=Map.Link.seamZ
    if not(previous and m and m.accepted==true and m.character==player.Character
        and p.character==player.Character and m.zone==current
        and previous.time<t and t-previous.time<=.16
        and math.abs(m.t-(epoch+previous.time))<=.02
        and math.abs(m.x-previous.x)<=.02 and math.abs(m.z-previous.z)<=.02
        and math.abs(previous.x)<=16 and math.abs(previous.z-seam)<=5) then return nil end
    if not(math.abs(at.X)>Map.Link.halfWidth and math.abs(at.X)<=16 and math.abs(at.Z-seam)<=5) then return nil end
    -- A verified source-side predecessor is mandatory; never disguise a
    -- distant warp or change tenancy outside the existing linkedCross path.
    if current=="starter" then
        if previous.z>=seam or at.Z<seam then return nil end
    elseif previous.z<seam or at.Z>=seam then return nil end
    local jump=Jump.snapshot(player)
    if jump.zone~=current or not ((m.supported and (m.supportKind=="deck" or m.supportKind=="water"))
        or (not m.supported and m.supportKind=="air" and jump.flightActive)) then return nil end
    local feet=C.feet(root,human)
    local offset=at.Y-feet
    if not(feet==feet and feet>=-2 and feet<=78 and offset>=1 and offset<=8) then return nil end
    local allowance=if p.sprinted and t-p.sprinted<S.Grace then S.Allowance else S.WalkAllowance
    local ok,credit=JPolicy.horizontal(previous,at.X,at.Z,t,allowance,seamProbeBounds)
    local d=math.sqrt((at.X-previous.x)^2+(at.Z-previous.z)^2)
    if not ok or d>math.min(5,allowance*(t-previous.time)+1.2) then return nil end
    -- Refuse only the crossing Z; keep the observed X and all vertical
    -- physics. The previous accepted Z is already on this source side,
    -- so projection never needs a larger movement than the raw attempt.
    local target=Vector3.new(at.X,at.Y,previous.z)
    if current=="starter" and not Map.starterEnvelope(target.X,target.Z) then return nil end
    local grounded=supportAt(target,feet,current)
    if not grounded then
        -- A legitimate fall remains airborne and must pass Jump.step.
        -- Require a real same-zone deck/seabed beneath its projected
        -- horizontal point; these probes never fabricate actual contact.
        local deck=supportAt(Vector3.new(target.X,Map.Floor+offset,target.Z),Map.Floor,current)
        local water=supportAt(Vector3.new(target.X,1.6+offset,target.Z),1.6,current)
        if not (deck or water) then return nil end
    end
    root.CFrame=root.CFrame+Vector3.new(0,0,target.Z-at.Z)
    local v=root.AssemblyLinearVelocity
    local way=if current=="starter" then 1 else -1
    root.AssemblyLinearVelocity=Vector3.new(v.X,v.Y,if v.Z*way>0 then 0 else v.Z)
    -- Ordinary source validator, full flight/soak/wave/gameplay path still
    -- runs exactly once. Charge raw credit, never refund the refused Z.
    return credit
end
local function update(player,p,t,frameDt)
    -- UI only: ordinary capture always checks current proof independently.
    -- Poll lightly when a carry upgrade changes without a rescue sync.
    if not p.nextCarryUI or t>=p.nextCarryUI then
        p.nextCarryUI=t+.1
        publishCarry(player,p)
    end
    if R.refresh(p,t) then sync(player,p) end
    if not player.Character then invalidateEvidence(player);Pet.cancel(player); return end
    if t<p.waitUntil then invalidateEvidence(player);return end
    local root,human=prepare(player,p,player.Character)
    if not root then invalidateEvidence(player);Pet.cancel(player); return end
    -- The course server owns this player until it hands them back. Forget old movement so the return is not a teleport.
    if hasObby and Obby.shouldSuspendHarbor(player) then
        invalidateEvidence(player)
        p.last,p.inAirSince,p.ground=nil,nil,nil
        p.motion=nil
        p.safeDeck=nil
        if hasMap and not p.wasObby then Jump.reset(player) end
        p.wasObby=true
        p.spawnLanding=nil
        if not human.UseJumpPower then human.UseJumpPower=true end
        if human.JumpPower~=58 then human.JumpPower=58 end
        Pet.cancel(player)
        return
    end
    if p.wasObby then p.wasObby=nil end
    local seamCredit=nil
    if hasMap then
        if Transit.isPending(player) then invalidateEvidence(player);return end
        local current=zone(player)
        if linkedCross(player,p,root,human,t,current) then return end
        seamCredit=stopAtSeamEdge(player,p,root,human,t,current)
        if remoteRoute(current) then updateRemote(player,p,root,human,t,current,frameDt,seamCredit); return end
        if zone(player)~="starter" then Transit.reset(player,"unexpected_zone"); dock(player,p,root,human,t); return end
        if discardStationarySpawnHitch(player,p,root,human,t,"starter",frameDt) then return end
        if p.plazaHitchAwait then
            -- A fresh ordinary observation must independently establish
            -- support; a third frozen frame or mismatched/long timing cannot
            -- use an absent prior motion sample to skip the sweep.
            if not p.last or t-p.last.time>.25 then starterFail(player,p,root,human,t);return end
            p.plazaHitchAwait=nil
        end
        local corrected=recoverHitch(player,p,root,human,t,"starter",frameDt)
        if corrected=="authority_failed" then starterFail(player,p,root,human,t);return end
        if corrected then return end
    end
    local pos=root.Position
    local x,y,z=pos.X,pos.Y,pos.Z
    local allowance=if p.sprinted and t-p.sprinted<S.Grace then S.Allowance else S.WalkAllowance
    local previous=p.last
    local feet=C.feet(root,human)
    local ok,credit
    local grounded,kind,supportY
    if hasMap then
        -- New authoritative footprint extends north to the actual spawn plaza.
        -- Horizontal burst, raycast, jump envelope and finite checks unchanged.
        if not (Map.starterEnvelope(x,z)
            and math.abs(y)<1e4 and feet==feet and feet>=-2 and feet<=78) then
            starterFail(player,p,root,human,t);return
        end
        grounded,kind,supportY=support(root,human,"starter")
        if previous then
            ok,credit=JPolicy.horizontal(previous,x,z,t,allowance,StarterMovementBounds)
            if ok and seamCredit~=nil then credit=math.min(credit,seamCredit) end
        else
            -- First native spawn may replicate above the invisible SpawnLocation.
            -- This is a short, non-authoritative falling quarantine only for
            -- the authored plaza, never a bank/respawn recovery or arbitrary pose.
            local landing=p.spawnLanding
            if landing and (landing~=true or not grounded) then
                local offset=y-feet
                local dx,dz=x-Map.Hub.spawn.x,z-Map.Hub.spawn.z
                local valid=feet>=Map.Floor-.65 and feet<=40 and offset>=1 and offset<=8
                    and dx*dx+dz*dz<=100 and Map.onWalkable("starter",x,z)
                if valid then
                    local floor=Map.Floor+.18
                    local projected,projectKind=supportAt(Vector3.new(x,floor+offset,z),floor,"starter")
                    valid=projected and projectKind=="deck"
                end
                if landing==true then
                    valid=valid and math.abs(dx)<=7 and math.abs(dz)<=7
                    if valid then
                        landing={x=x,z=z,originX=x,originZ=z,feet=feet,minFeet=feet,time=t,age=0,path=0}
                        p.spawnLanding=landing
                    end
                else
                    local moved=math.sqrt((x-landing.x)^2+(z-landing.z)^2)
                    -- The server can freeze for seconds while a player joins. One late frame is not two seconds of hanging.
                    landing.age+=math.min(t-landing.time,.1)
                    valid=valid and landing.age<=1.5
                        and moved<=S.WalkAllowance*(t-landing.time)+.75
                        and landing.path+moved<=5
                        and (x-landing.originX)^2+(z-landing.originZ)^2<=25
                        and feet<=landing.minFeet+1
                    if valid then
                        landing.x,landing.z,landing.feet,landing.time=x,z,feet,t
                        landing.minFeet=math.min(landing.minFeet,feet)
                        landing.path+=moved
                    end
                end
                if not valid or (grounded and kind~="deck") then starterFail(player,p,root,human,t);return end
                if not grounded then invalidateEvidence(player);return end
            end
            p.spawnLanding=nil
            ok=x==x and z==z and Map.firstStarterSupport(x,z) and grounded and kind=="deck"
            credit=11
        end
        ok=ok and feet==feet and feet>=-2 and feet<=78
    else
        -- Historical isolated fixtures with no map module still exercise the
        -- legacy starter source path. Actual combined candidate uses above.
        ok,credit=R.validStep(previous,x,y,z,t,allowance)
        ok=ok and y<=23
    end
    if not ok then starterFail(player,p,root,human,t);return end
    p.last={x=x,y=y,z=z,time=t,credit=credit or 11}
    local starterHits=if hasMap then {} else nil
    if hasMap then
        -- A server correction is not independent post-correction evidence.
        -- A delayed pre-correction airborne packet must not launch/score.
        if p.edgeAwaitDeck then
            local dry=p.dryAwaitDeck
            if dry then
                local at={x=x,z=z,feetY=feet,t=epoch+t}
                local moved=math.sqrt((x-dry.x)^2+(z-dry.z)^2)
                local offset=y-feet
                if offset~=offset or offset<1 or offset>8
                    or dry.character~=player.Character or (not dry.natural and t>dry.deadline)
                    or dry.path+moved>S.WalkAllowance*(t-dry.time)+.5
                    or not dryDeckSegment(dry,at,y-feet) then
                    if Run:IsStudio() then warn("[Ducks] Dry jump confirmation denied",math.round(x*10)/10,math.round(z*10)/10,math.round((t-dry.time)*100)/100) end
                    starterFail(player,p,root,human,t);return
                end
                local clear,hits,geometryOK=actualDryWaveFree("starter",
                    {x=dry.x,z=dry.z,feetY=dry.feetY,t=epoch+dry.lastTime},at,dry.bodyRadius,dry.bodyHeight)
                if not clear then
                    if geometryOK and hits then
                        local event,lost=R.waveContact(p,C,t,hits,function() return Pet.shield(player,p) end)
                        if event=="Wave" then
                            Pet.cancel(player);dock(player,p,root,human,t);signal(player,p,"Wave")
                            sync(player,p);Net.Feedback:FireClient(player,"Wave",lost);return
                        elseif event=="Shield" then signal(player,p,"Shield");sync(player,p);Net.Feedback:FireClient(player,"Shield",lost) end
                    else starterFail(player,p,root,human,t);return end
                end
                dry.x,dry.z,dry.path,dry.lastTime,dry.feetY=x,z,dry.path+moved,t,feet
                if dry.natural and t>dry.deadline then
                    -- No evidence was granted during quarantine. A body
                    -- still airborne after the bounded wait is stopped
                    -- locally on verified dry deck, never a synthetic grant.
                    dry.natural=false
                    dry.deadline=t+.38
                    dry.confirmSince=nil
                end
                if not grounded or kind~="deck" then
                    -- Briefly stop old, nearby airborne replication until the
                    -- corrected body returns actual grounded evidence. No
                    -- accepted sample, motion/capture/skill/receipt or credit refund.
                    if feet<Map.Floor or feet>dry.staleHeight then
                        if Run:IsStudio() then warn("[Ducks] Dry jump stale height denied",math.round(feet*100)/100) end
                        starterFail(player,p,root,human,t);return
                    end
                    dry.confirmSince=nil
                    if dry.natural then
                        p.motion=nil
                        return -- let the ordinary jump land naturally, no authority
                    end
                    if not actualDryWaveFree("starter",at,{x=x,z=z,feetY=Map.Floor,t=epoch+t+.0001},dry.bodyRadius,dry.bodyHeight) then
                        starterFail(player,p,root,human,t);return
                    end
                    local target=Vector3.new(dry.x,Map.Floor+y-feet,dry.z)
                    root.CFrame=CFrame.new(target)
                    root.AssemblyLinearVelocity=Vector3.zero
                    p.last={x=dry.x,y=target.Y,z=dry.z,time=t,credit=credit or 0}
                    dry.feetY=Map.Floor
                    p.motion=nil
                    return
                end
                dry.confirmSince=dry.confirmSince or t
                if t-dry.time<.10 or t-dry.confirmSince<.06 then
                    -- One frame containing our own placed body is not enough.
                    -- Await a short genuinely ray-supported observation window.
                    p.motion=nil
                    return
                end
                p.dryAwaitDeck=nil
            elseif not grounded or kind~="deck" then starterFail(player,p,root,human,t);return end
            p.edgeAwaitDeck=nil
        end
        local priorMotion=p.motion
        p.motion={accepted=true,character=player.Character,zone="starter",x=x,z=z,feetY=feet,
            t=workspace:GetServerTimeNow(),supported=grounded,supportKind=kind,supportY=supportY,
            bodyHeight=math.clamp(2*(y-feet),2,10),bodyRadius=math.clamp(math.max(root.Size.X,root.Size.Z)/2,.25,3)}
        local boundaryShield=false
        if priorMotion and priorMotion.zone=="starter" then
            local a={x=priorMotion.x,z=priorMotion.z,feetY=priorMotion.feetY,time=priorMotion.t-epoch,
                bodyHeight=priorMotion.bodyHeight,bodyRadius=priorMotion.bodyRadius}
            local b={x=x,z=z,feetY=feet,time=p.motion.t-epoch,bodyHeight=p.motion.bodyHeight,bodyRadius=p.motion.bodyRadius}
            local good,clipped,endsSafe
            starterHits,good,clipped,endsSafe=starterExposedSweep(a,b)
            if not good then starterFail(player,p,root,human,t);return end
            if clipped then p.waveTraversals=nil end
            if #starterHits>0 then
                -- R.step's safe-bank early return must not swallow exposed
                -- contact proven before this body entered the protected deck.
                if endsSafe then
                    local hitEvent,hitValue=R.waveContact(p,C,t,starterHits,function() return Pet.shield(player,p) end)
                    if hitEvent=="Wave" then
                        Pet.cancel(player);dock(player,p,root,human,t);signal(player,p,"Wave")
                        sync(player,p);Net.Feedback:FireClient(player,"Wave",hitValue);return
                    elseif hitEvent=="Shield" then
                        boundaryShield=true
                        signal(player,p,"Shield");sync(player,p);Net.Feedback:FireClient(player,"Shield",hitValue)
                    end
                end
            end
        end
        local valid,why,out=Jump.step(player,frameDt)
        if not valid then
            p.waveTraversals=nil
            -- Real core contact is authoritative even when height validation was
            -- inconclusive; no leap or pickup is granted on this rejected pose.
            local hitEvent,hitValue=R.waveContact(p,C,t,starterHits or {},function() return Pet.shield(player,p) end)
            if hitEvent=="Wave" then
                Pet.cancel(player);dock(player,p,root,human,t);signal(player,p,"Wave")
                sync(player,p);Net.Feedback:FireClient(player,"Wave",hitValue);return
            end
            if out and out.dryTrace and (out.dryGeneral or why=="AIRBORNE_RELAUNCH" or why=="FLIGHT_ENVELOPE") then
                local target=dryRecoveryTarget(player,p,out.dryTrace,x,z,t,y-feet,out.dryPhysicalPower,out.dryGeneral,"starter",p.motion.bodyRadius,p.motion.bodyHeight)
                if target then
                    invalidateEvidence(player)
                    Pet.cancel(player)
                    local radius,height=p.motion.bodyRadius,p.motion.bodyHeight
                    local natural=out.dryGeneral==true or not actualDryWaveFree("starter",
                        {x=x,z=z,feetY=feet,t=epoch+t},{x=x,z=z,feetY=Map.Floor,t=epoch+t+.0001},radius,height)
                    if not natural then
                        root.CFrame=CFrame.new(target)
                        root.AssemblyLinearVelocity=Vector3.zero
                        p.last={x=x,y=target.Y,z=z,time=t,credit=credit or 0}
                    end
                    p.waveTraversals=nil
                    p.motion,p.safeDeck=nil,nil
                    p.edgeAwaitDeck=true
                    p.lastDryCorrection=t
                    p.dryAwaitDeck={x=x,z=z,path=0,time=t,lastTime=t,
                        zone="starter",feetY=if natural then feet else Map.Floor,bodyRadius=radius,bodyHeight=height,
                        natural=natural,deadline=t+(if natural then math.min(1.5,2*out.dryPhysicalPower/JPolicy.Gravity+.3)
                            elseif out.dryPhysicalPower==72 then .32 else .24),character=player.Character,
                        staleHeight=math.min(78,out.dryStaleHeight or Map.Floor+JPolicy.apex(out.dryPhysicalPower or 58)+.65)}
                    Jump.reset(player)
                    if Run:IsStudio() then print(if natural then "[Ducks] Dry jump quarantine" else "[Ducks] Dry jump local correction",why,math.round(x*10)/10,math.round(z*10)/10,math.round(feet*100)/100) end
                    return
                end
            end
            -- No synthetic launch, no proximity grants, and no rollback past a
            -- hazard. Correct only down to an actual dry center-deck hit.
            local impact=out and out.impact
            if why=="MISSED_DECK_CONTACT" and impact and previous and out.prior
                and t>=(p.lastEdgeCorrection or -100)+3 and t-previous.time<=.085
                and hitchHazardFree("starter",previous,{x=impact.x,z=impact.z},t-previous.time) then
                local offset=y-feet
                local target=Vector3.new(impact.x,Map.Floor+offset,impact.z)
                local supported,sk,sy=supportAt(target,Map.Floor,"starter")
                if supported and sk=="deck" and Map.onWalkable("starter",impact.x,impact.z)
                    and math.abs(x-impact.x)<=2 and math.abs(z-impact.z)<=2 then
                    invalidateEvidence(player)
                    Pet.cancel(player)
                    root.CFrame=CFrame.new(target)
                    root.AssemblyLinearVelocity=Vector3.zero
                    p.last={x=impact.x,y=target.Y,z=impact.z,time=t,credit=credit or 0}
                    p.motion={accepted=true,character=player.Character,zone="starter",x=impact.x,z=impact.z,feetY=Map.Floor,
                        t=workspace:GetServerTimeNow(),supported=true,supportKind="deck",supportY=sy}
                    Jump.reset(player)
                    if Jump.step(player) then
                        p.lastEdgeCorrection=t
                        p.edgeAwaitDeck=true
                        p.safeDeck=nil
                        p.motion=nil -- no private portal or reward proof until next actual sample
                        -- Invalidate rather than report a synthetic accepted pose;
                        -- next actual sample must independently revalidate.
                        return
                    end
                end
            end
            if Run:IsStudio() then warn("[Ducks] Jump rejected",why,math.round(x*10)/10,math.round(z*10)/10,math.round(feet*100)/100) end
            starterFail(player,p,root,human,t);return
        end
        p.gapFlight=out and out.gapFlight==true or nil
        if p.gapFlight then
            -- Keep the internal body sample for the next physical sweep,
            -- but it is not a grantable accepted movement/skill/portal pose.
            p.motion.accepted=false
            p.waveTraversals=nil
            invalidateEvidence(player)
        end
        if grounded and kind=="deck" then rememberDeck(p,root,"starter",t) end
        if boundaryShield then publishEvidence(player,p,root,human);return end
    end
    exert(player,p,human,t,x,z,previous)
    local jump=feet-C.Floor
    if not hasMap then
        if human.FloorMaterial~=Enum.Material.Air and y>=7 and y<11 then p.ground=y end
        jump=y-(p.ground or C.Floor+y-feet)
        if jump>1 then
            p.inAirSince=p.inAirSince or t
            if t-p.inAirSince>.95 then starterFail(player,p,root,human,t);return end
        else p.inAirSince=nil end
    end
    if not p.gapFlight then Pet.tick(player,p,sync) end
    local shield=function() return Pet.shield(player,p) end
    local _,along,side=C.locate(x,z)
    local event,value,score
    -- A player on the exact new safe deck (or valid jump directly above it)
    -- is only traversing to another district. Never run capture, bank or
    -- breaker receipts there. Older overlap remains original rescue logic.
    if p.gapFlight then
        -- Genuine solid contact is still authoritative. No Leap, capture,
        -- bank, passive action, or other grant on the widened physical arc.
        event,value=R.waveContact(p,C,t,starterHits or {},shield)
        if not event and feet<C.WaterLine then
            event,value,score=R.swim(p,C,t,x,z,true,jump,previous,nil,{})
        end
    elseif hasMap and feet>=C.WaterLine and Map.onHubSafe(x,z) then
        publishEvidence(player,p,root,human);return
    elseif feet<C.WaterLine or not C.onPath(along,side,x,z) then
        event,value,score=R.swim(p,C,t,x,z,feet<C.WaterLine,jump,previous,shield,starterHits)
    else
        event,value,score=R.step(p,C,crew,t,x,y,z,jump,previous,shield,starterHits)
        if hasMap and (event==nil or event=="Found") then Pet.passiveTick(player,p,sync,nil,"starter",supportAt) end
    end
    if event=="Soak" then
        -- A fifth of full health each time. The fifth soak ends the trip like a wave would.
        local left=human.Health-human.MaxHealth*C.SoakShare
        if left>human.MaxHealth*.12 then
            human.Health=left
            value=math.floor(100*left/human.MaxHealth+.5)
        else
            human.Health=human.MaxHealth
            event,value="Splash",R.release(p,All,t,false)
        end
    end
    if not event then publishEvidence(player,p,root,human);return end
    if event=="Splash" or event=="Wave" then Pet.cancel(player); dock(player,p,root,human,t) end
    if event=="Home" then
        publishCrew()
        Pet.bank(player,value)
        p.trips+=1
        if p.trips==2 then signal(player,p,"SecondBank") end
        if value>=R.capacity(p,C) then signal(player,p,"FullFlock") end
    end
    if event=="Found" and p.trips>0 then signal(player,p,"SecondTrip") end
    signal(player,p,event)
    R.progress(p,C,event,if event=="Leap" then score else 0)
    if event=="Home" then R.buddy(p,C,crew,t,value) end
    sync(player,p)
    Net.Feedback:FireClient(player,event,value,score)
    if event~="Splash" and event~="Wave" then publishEvidence(player,p,root,human) end
end
Net.Trim.OnServerEvent:Connect(function(player,index)
    local p=roster[player]
    if not p or not p.ready or (hasMap and p.character~=player.Character) or p.spawnLanding or p.plazaHitchAwait or p.dryAwaitDeck or p.gapFlight or now()<p.nextTrim then return end
    p.nextTrim=now()+.4
    if typeof(index)=="number" and R.setTrim(p,index) then player:SetAttribute("Trim",p.trim) end
end)
Net.Swap.OnServerEvent:Connect(function(player)
    local p=roster[player]
    if not p or not p.ready or (hasMap and p.character~=player.Character) or p.spawnLanding or p.plazaHitchAwait or p.dryAwaitDeck or p.gapFlight or now()<p.nextSwap then return end
    p.nextSwap=now()+.6
    R.skip(p)
    sync(player,p)
end)
Net.Sprint.OnServerEvent:Connect(function(player,wants)
    local p=roster[player]
    if not p or type(wants)~="boolean" then return end
    -- Normal play sends a few of these. Drop floods without losing an honest key release.
    local t=now()
    if t-(p.sprintWindow or -1)>1 then p.sprintWindow,p.sprintCalls=t,0 end
    p.sprintCalls+=1
    if p.sprintCalls<=20 then p.wantsSprint=wants elseif not wants then p.wantsSprint=false end
end)
local function join(player)
    if roster[player] then return end
    local p=R.new()
    p.spawnLanding=if hasMap then true else nil
    if hasCarry then
        -- Capacity derives from validated private purchased carry level, never
        -- equipped pets, client attributes or previews.
        p.readCarryLimit=function() return Carry.limit(Pet.zoneEvidence(player),C.Limit) end
    end
    p.waitUntil,p.nextTrim,p.nextSwap,p.trips,p.logged=0,0,0,0,{}
    roster[player]=p
    -- Hold a newly spawned character only for the duration of a live profile load.
    local held
    local function hold(model)
        local root=model:WaitForChild("HumanoidRootPart",5)
        if root and not p.ready and roster[player]==p and not root.Anchored then
            root.Anchored=true
            held=root
        end
    end
    local holdConnection=player.CharacterAdded:Connect(hold)
    if player.Character then task.spawn(hold,player.Character) end
    Profiles.load(player,p)
    Pet.join(player,p)
    holdConnection:Disconnect()
    if held and held.Parent then held.Anchored=false end
    if not player.Parent or roster[player]~=p then return end
    sync(player,p)
    Mission.start(p)
    p.ready=true
end
Pet.install(roster,sync,crew)
Players.PlayerAdded:Connect(join)
for _,pl in ipairs(Players:GetPlayers()) do task.spawn(join,pl) end
local pending=0
Players.PlayerRemoving:Connect(function(player)
    local p=roster[player]
    roster[player]=nil
    if evidenceWriter then evidenceWriter.leave(player) end
    if hasMap then Transit.leave(player); Jump.leave(player) end
    if p then
        if crew.last and crew.last.p==p then crew.last=nil end
        if p.onPart then p.onPart:Disconnect() end
        if p.evidenceDeath then p.evidenceDeath:Disconnect() end
        pending+=1
        Pet.leave(player)
        Profiles.flush(player,p)
        pending-=1
    end
end)
game:BindToClose(function()
    for pl,p in pairs(roster) do
        pending+=1
        task.spawn(function()
            Pet.leave(pl)
            Profiles.flush(pl,p)
            pending-=1
        end)
    end
    local deadline=os.clock()+25
    while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
task.spawn(function()
    while true do
        task.wait(75)
        for pl,p in pairs(roster) do task.spawn(Profiles.flush,pl,p) end
    end
end)
local last=0
Run.Heartbeat:Connect(function(frameDt)
    local t=now()
    if t-last<1/30 then return end
    last=t
    local spot,_,number=C.golden(t)
    crew.golden,crew.goldNumber=spot,number
    -- A personal duck is never stolen by another player. Speed subsequent
    -- successful-bank refills only, based on authoritative living ready crew
    -- in this zone. Snapshot before any player moves for this heartbeat:
    -- departure/order/iteration cannot re-time an already-banked duck.
    local counts={}
    local eligible={}
    for pl,p in pairs(roster) do
        local char=pl.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if pl.Parent and p.ready and hum and root and hum.Health>0 and not root.Anchored
            and p.faultCharacter~=char and (not hasObby or not Obby.shouldSuspendHarbor(pl))
            and (not hasMap or not Transit.isPending(pl)) then
            local current=zone(pl)
            if type(current)=="string" and current~="" then eligible[pl]=current;counts[current]=(counts[current] or 0)+1 end
        end
    end
    for pl,p in pairs(roster) do
        local active=eligible[pl] and counts[eligible[pl]] or 1
        local refill=R.refillFor(C,active)
        if p.refillSeconds~=refill then
            p.refillSeconds=refill
            pl:SetAttribute("DuckRefillSeconds",refill)
        end
    end
    for pl,p in pairs(roster) do
        if p.ready and (not p.faultCharacter or p.faultCharacter~=pl.Character) then
            local ok,why=pcall(update,pl,p,t,frameDt)
            if not ok then
                -- Quarantine this character, not every other player; fail
                -- closed without retrying a partially accepted pose.
                p.faultCharacter=pl.Character
                invalidateEvidence(pl)
                p.last,p.motion,p.safeDeck=nil,nil,nil
                p.challengeContact=nil
                pcall(Pet.cancel,pl)
                pcall(R.release,p,All,t,false)
                if hasMap then pcall(Jump.reset,pl) end
                pcall(sync,pl,p)
                warn("[Ducks] Player movement quarantined",why)
            else p.faultCharacter=nil end
        end
    end
    -- After every player has moved, so a shared bonus reaches both screens together.
    for pl,p in pairs(roster) do
        if p.ready then
            Mission.advance(p,C)
            tellNews(pl,p)
        end
    end
end)
print("[Ducks] Server ready",#C.Spots)
