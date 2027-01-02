-- Server-private jump entitlement and flight lifecycle. No remotes or rewards.
-- Dock must bind actual accepted motion and profile/zone evidence before use.
local Rep=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local J=require(Rep.Shared.JumpProgressionPolicy)
local W=require(Rep.Shared.JumpWaveRules)
local M=require(Rep.Shared.MapExpansionPolicy)
local Mission=require(Rep.Shared.Mission)
local C=require(Rep.Shared.Config)
local S={}
local states={}
local binding=nil
local baseline=table.freeze({stage=1,basePower=58,petBoostBps=0,power=58})
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1e13 end
local function whole(n,lo,hi) return finite(n) and n%1==0 and n>=lo and n<=hi end
local function call(fn,...)
    local ok,result=pcall(fn,...)
    if ok then return result end
    warn("[Ducks] Jump authority callback unavailable")
    return nil
end
function S.bind(callbacks)
    assert(binding==nil,"jump authority already bound")
    assert(type(callbacks)=="table")
    for _,k in ipairs({"ready","inspect","motion"}) do assert(type(callbacks[k])=="function","missing jump callback "..k) end
    binding=table.freeze(table.clone(callbacks))
end
function S.ready() return binding~=nil and call(binding.ready)==true end
local function get(pl)
    local s=states[pl]
    if not s then
        s={unlocked=1,lifetime=0,cleared={},character=nil,zone=nil,applied=nil,last=nil,flight=nil}
        states[pl]=s
    end
    return s
end
local function mirror(pl,s)
    if not pl.Parent then return end
    -- Debug/UI only; never accept these values back from clients.
    pl:SetAttribute("JumpUnlockedStage",s.unlocked)
    pl:SetAttribute("JumpAppliedStage",if s.applied then s.applied.stage else 1)
    pl:SetAttribute("JumpAppliedPower",if s.applied then s.applied.power else 58)
    pl:SetAttribute("JumpFlightActive",s.flight~=nil)
end
local function clearMotion(s)
    s.last,s.flight,s.applied=nil,nil,nil
end
function S.reset(pl)
    local s=get(pl)
    clearMotion(s)
    s.character,s.zone=nil,nil
    mirror(pl,s)
end
function S.leave(pl) states[pl]=nil end
function S.snapshot(pl)
    local s=get(pl)
    return table.freeze({zone=s.zone,unlockedStage=s.unlocked,appliedStage=if s.applied then s.applied.stage else 1,
        power=if s.applied then s.applied.power else 58,flightActive=s.flight~=nil,flightId=if s.flight then s.flight.id else nil})
end
-- Studio inspection only: bounded, pre-reset snapshots of the actual server
-- body and accepted samples. Never used by any movement/reward decision.
local function diagnostic(pl,s,why,m,hum,frameDt)
    if not Run:IsStudio() then return end
    pcall(function()
        local now=workspace:GetServerTimeNow()
        if not s.diagAt or now-s.diagAt>=20 then s.diagAt,s.diagCount=now,0 end
        if s.diagCount>=12 then return end
        s.diagCount+=1
        local function n(v) return if finite(v) then string.format("%.3f",v) else "-" end
        local function v3(v) return if v then n(v.X)..","..n(v.Y)..","..n(v.Z) else "-" end
        local function sample(a)
            if type(a)~="table" then return "-" end
            return n(a.x)..","..n(a.feetY)..","..n(a.z).."/"..tostring(a.supportKind)..":"..n(a.supportY)
        end
        local char=pl.Character
        hum=hum or (char and char:FindFirstChildOfClass("Humanoid"))
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local f=s.flight
        local entitlementPolicy=f and f.policy
        local policy=f and (f.physics or f.policy)
        local dt=if s.last and m then m.t-s.last.t else nil
        local age=if policy and m then m.t-policy.earliest else nil
        local window=if policy then policy.latest-policy.earliest else nil
        local upper,lower,delta
        if policy and m and finite(age) and finite(m.feetY) then
            local minAge=math.max(0,m.t-policy.latest-J.SampleSlop)
            local hiAge=age+J.SampleSlop
            if hiAge>=minAge then
                local peakAge=math.clamp(policy.power/J.Gravity,minAge,hiAge)
                upper=math.min(J.apex(policy.power),policy.power*peakAge-.5*J.Gravity*peakAge*peakAge)+J.HeightSlop
                lower=math.max(-32,-.5*J.Gravity*hiAge*hiAge-J.HeightSlop)
                delta=m.feetY-policy.ground
            end
        end
        local hstate="-"
        if hum then
            local ok,state=pcall(function() return hum:GetState() end)
            if ok then hstate=tostring(state) end
        end
        warn("[Ducks] JumpDiag "..tostring(why).." zone="..tostring(m and m.zone)
            .." current="..sample(m).." prior="..sample(s.last).." prior2="..sample(f and f.prior)
            .." dt="..n(dt).." frame="..n(frameDt).." age="..n(age).." launchWindow="..n(window)
            .." ground="..n(policy and policy.ground).." power="..n(entitlementPolicy and entitlementPolicy.power or s.applied and s.applied.power)
            .." physicalPower="..n(policy and policy.power)
            .." dy="..n(delta).." bounds="..n(lower)..","..n(upper)
            .." descending="..tostring(f and f.descending==true).." trace="..n(f and f.dryTrace and #f.dryTrace)
            .." body="..v3(root and root.Position).." velocity="..v3(root and root.AssemblyLinearVelocity)
            .." rootSize="..v3(root and root.Size).." hip="..n(hum and hum.HipHeight)
            .." rig="..tostring(hum and hum.RigType).." state="..hstate.." material="..tostring(hum and hum.FloorMaterial)
            .." JP="..n(hum and hum.JumpPower).." JH="..n(hum and hum.JumpHeight)
            .." useJP="..tostring(hum and hum.UseJumpPower).." gravity="..n(workspace.Gravity)
            .." policyG="..n(J.Gravity))
    end)
end
local function reject(pl,s,why,m,hum,frameDt)
    diagnostic(pl,s,why,m,hum,frameDt)
    s.last,s.flight=nil,nil
    mirror(pl,s)
    return false,why,{contacts={},receipts={}}
end
local function desired(s,e)
    if not whole(e.physical,0,1e12) or not whole(e.xp,0,1e12) or not whole(e.lifetimeCreditedDucks,0,1e13-1) then
        return nil,"BAD_PROGRESS"
    end
    if e.lifetimeCreditedDucks<s.lifetime then return nil,"REGRESSING_LIFETIME" end
    local level=Mission.level(e.xp)
    local persist=e.persistedUnlockedStage
    if persist~=nil and (not whole(persist,1,#J.Stage) or level<J.Stage[persist].level) then
        return nil,"BAD_PERSISTED_STAGE"
    end
    -- Current spendable wallet is never read. Persisted earned unlock is
    -- accepted only from trusted server profile; spending cannot downgrade.
    local credits=math.min(e.lifetimeCreditedDucks,1e12)
    if persist then credits=math.max(credits,J.Stage[persist].credits) end
    local entitlement,why=J.entitlement(math.min(level,1e6),credits,e.inventory,e.rarities)
    if not entitlement then return nil,why end
    if entitlement.stage<s.unlocked then return nil,"REGRESSING_UNLOCK" end
    s.unlocked,s.lifetime=entitlement.stage,e.lifetimeCreditedDucks
    return entitlement
end
local function apply(hum,s,ent)
    -- Only called for verified supported feet, never a client jump request.
    if hum.UseJumpPower~=true then hum.UseJumpPower=true end
    if hum.JumpPower~=ent.power then hum.JumpPower=ent.power end
    s.applied=ent
end
local function validBody(pl,m,e)
    if type(m)~="table" or type(e)~="table" or e.ready~=true or e.movementReady~=true or type(e.activeObby)~="boolean" or m.accepted~=true or m.zone~=e.zone then return nil,"AUTHORITY_NOT_READY" end
    local char=pl.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not (char and m.character==char and hum and root and hum.Health>0 and not root.Anchored) then return nil,"BAD_CHARACTER" end
    if not(finite(m.x) and finite(m.z) and finite(m.feetY) and finite(m.t) and type(m.supported)=="boolean") then return nil,"BAD_SAMPLE" end
    local p=root.Position
    local feet=C.feet(root,hum)
    if math.abs(p.X-m.x)>.25 or math.abs(p.Z-m.z)>.25 or math.abs(feet-m.feetY)>.25 or math.abs(workspace:GetServerTimeNow()-m.t)>.25 then
        return nil,"STALE_OR_FORGED_SAMPLE"
    end
    local zone=m.zone
    local obby=e.activeObby==true
    if obby~=(zone=="obby") or (pl:GetAttribute("SecretObbyActive")==true and not obby) then return nil,"WRONG_ZONE" end
    if zone=="starter" then
        if not M.starterEnvelope(m.x,m.z) or m.feetY< -2 or m.feetY>78 then return nil,"BAD_REGION" end
    elseif M.Zones[zone] then
        local b=M.Zones[zone].sea
        if m.x<b.minX or m.x>b.maxX or m.z<b.minZ or m.z>b.maxZ or m.feetY< -2 or m.feetY>78 then return nil,"BAD_REGION" end
    elseif zone~="obby" then return nil,"WRONG_ZONE" end
    if m.supported then
        if not finite(m.supportY) or math.abs(m.feetY-m.supportY)>.85 then return nil,"BAD_SUPPORT" end
        if zone=="obby" then
            if m.supportKind~="obby" then return nil,"BAD_SUPPORT" end
        elseif m.supportKind=="deck" then
            if math.abs(m.supportY-M.Floor)>.15 or not M.onFooting(zone,m.x,m.z) then return nil,"BAD_SUPPORT" end
        elseif m.supportKind=="water" then
            if math.abs(m.supportY-1.6)>.4 then return nil,"BAD_SUPPORT" end
        else return nil,"BAD_SUPPORT" end
    elseif m.supportKind~="air" then return nil,"BAD_SUPPORT" end
    return hum
end
local function copySample(m)
    return {x=m.x,z=m.z,feetY=m.feetY,t=m.t,supported=m.supported,supportKind=m.supportKind,supportY=m.supportY}
end
local function flightSample(f,last,m,observedVy)
    if not last or m.t<=last.t or m.t-last.t>.25 then return false,"BAD_ORDER" end
    -- Entitled JumpPower is not a ballistic initial velocity on native R15.
    -- Separate bounded native physical envelope; never alter entitlement or
    -- forward the physical calibration to wave receipts/clearance.
    local physics=f.physics or f.policy
    local ok,why=J.sampleFlight(physics,m.feetY,m.t)
    if not ok then return false,why end
    local dy=m.feetY-last.feetY
    local age=m.t-f.policy.earliest
    local dt=m.t-last.t
    local speed=math.max(physics.power,math.abs(physics.power-J.Gravity*age))+15
    local burst=speed*dt+1.25
    -- In the native first airborne packet, client-owned body motion may have
    -- already traveled before the first replicated pose. This one allowance
    -- needs real prior support and a bounded observed ascending velocity.
    if f.physics and last.supported and not m.supported and dt<=.085 and dy>0
        and finite(observedVy) and observedVy>0 and observedVy<=physics.power+5 then
        burst+=2
    end
    if math.abs(dy)>burst then return false,"VERTICAL_BURST" end
    if not m.supported then
        if math.abs(dy)<.035 then
            f.stationarySince=f.stationarySince or last.t
            if m.t-f.stationarySince>.35 then return false,"HOVER" end
        else f.stationarySince=nil end
        if dy<-.7 then f.descending=true end
        if f.descending and dy>.7 then return false,"AIRBORNE_RELAUNCH" end
    end
    if m.supported and m.supportKind=="deck" and m.t-f.policy.earliest>J.airtime(physics.power)+.35 then
        return false,"LATE_LANDING"
    end
    return true
end
-- An unobserved very brief deck contact can occur between ordinary horizontal
-- samples when the player holds jump while returning from the seabed. This is
-- NOT accepted as a new flight: the owner may correct down to verified deck.
local function missedDeck(f,last,m)
    if not f.waterOrigin or f.policy.power~=58 or m.zone~="starter" or m.supported
        or not last or last.supported or not f.prior or f.prior.supported
        or not f.descending or last.feetY<M.Floor+.65 or last.feetY>M.Floor+2
        or m.feetY<M.Floor+.65 or m.feetY>M.Floor+4 then return nil end
    local prior=f.prior
    local dt,span=m.t-last.t,last.t-prior.t
    if dt<.02 or dt>.085 or span<.02 or span>.085 or prior.feetY-last.feetY<.7 then return nil end
    local vx=(last.feetY-prior.feetY)/span-.5*J.Gravity*span
    if vx>=-10 or vx< -58 then return nil end
    local drop=last.feetY-M.Floor
    local contact=(vx+math.sqrt(vx*vx+2*J.Gravity*drop))/J.Gravity
    if contact<=.004 or contact>=dt-.004 then return nil end
    local age=dt-contact
    local predicted=M.Floor+58*age-.5*J.Gravity*age*age
    if math.abs(m.feetY-predicted)>.3 then return nil end
    -- Position interpolation must lie along already budgeted horizontal motion.
    local k=contact/dt
    local x,z=last.x+(m.x-last.x)*k,last.z+(m.z-last.z)*k
    if not M.onWalkable("starter",x,z) then return nil end
    return {x=x,z=z,t=last.t+contact}
end
local function collect(s,receipts)
    local result={}
    for _,r in ipairs(receipts) do
        local key=r.zone..":"..r.lane
        if r.cycle>(s.cleared[key] or -1) then
            s.cleared[key]=r.cycle
            table.insert(result,r)
        end
    end
    return result
end
-- Called exactly once per verified accepted-motion sample by Dock. No
-- self-running update loop and no RemoteEvent. Returns evidence only:
-- {contacts, receipts}; owner decides actual hazard/reward/ledger separately.
function S.step(pl,frameDt)
    local s=get(pl)
    if not S.ready() then return reject(pl,s,"NOT_BOUND") end
    local e=call(binding.inspect,pl)
    local m=call(binding.motion,pl)
    local hum,why=validBody(pl,m,e)
    if not hum then return reject(pl,s,why,m,nil,frameDt) end
    if s.character~=m.character or s.zone~=m.zone then
        clearMotion(s)
        s.character,s.zone=m.character,m.zone
    end
    if s.last and m.t<=s.last.t then return reject(pl,s,"BAD_ORDER",m,hum,frameDt) end
    if m.zone=="obby" then
        s.flight=nil
        if m.supported then apply(hum,s,baseline) end
        s.last=copySample(m); mirror(pl,s)
        return true,"OBBY_BASELINE",{contacts={},receipts={}}
    end
    local contacts,receipts={},{}
    local gapFlight=false
    if m.supported and not s.flight then
        if m.supportKind=="deck" then
            local ent,reason=desired(s,e)
            if not ent then return reject(pl,s,reason,m,hum,frameDt) end
            apply(hum,s,ent)
        else apply(hum,s,baseline) end -- verified seabed recovery uses baseline, no giant receipt
    else
        if not s.flight then
            if not s.last or s.last.supported~=true or (s.last.supportKind~="deck" and s.last.supportKind~="water") or not s.applied then
                return reject(pl,s,"NO_VERIFIED_LAUNCH",m,hum,frameDt)
            end
            local policy,reason=J.beginFlight(s.applied.power,s.last.feetY,s.last.t,m.t)
            if not policy then return reject(pl,s,reason,m,hum,frameDt) end
            local id=Http:GenerateGUID(false)
            s.flight={id=id,policy=policy,waterOrigin=s.last.supportKind=="water",tracker=if s.last.supportKind=="deck" and M.Zones[m.zone] then W.new(m.zone,id) else nil}
            -- Verified baseline R15, standard gravity, dry starter deck.
            -- Native Studio diagnostics measured effective ~69-71 studs/s
            -- from actual height/velocity at configured JumpPower 58.
            -- Calibrated 72 is a conservative upper physical bound, not an
            -- entitlement upgrade; other rigs/powers/regions remain unchanged.
            if s.last.supportKind=="deck" and m.zone=="starter" and s.applied.stage==1 and policy.power==58
                and hum.RigType==Enum.HumanoidRigType.R15 and hum.UseJumpPower==true and hum.JumpPower==58
                and finite(workspace.Gravity) and math.abs(workspace.Gravity-J.Gravity)<=.005
                and M.onWalkable("starter",s.last.x,s.last.z)
                and binding.probeDeck and call(binding.probeDeck,pl,s.last)==true then
                s.flight.physics=J.beginFlight(72,s.last.feetY,s.last.t,m.t)
            end
            -- Baseline starter dry hops only: bounded historical XY trace for
            -- a local downward correction, never another flight or receipt.
            if s.last.supportKind=="deck" and (m.zone=="starter" or m.zone=="outer") then
                s.flight.dryTrace={s.last}
            end
        end
        local f=s.flight
        local impact=missedDeck(f,s.last,m)
        if impact and binding.probeDeck and call(binding.probeDeck,pl,impact)==true then
            local prior=s.last
            reject(pl,s,"MISSED_DECK_CONTACT",m,hum,frameDt)
            return false,"MISSED_DECK_CONTACT",{contacts={},receipts={},impact=impact,prior=prior}
        end
        if f.physics then
            -- A genuine calibrated launch remains an airborne flight even
            -- when its XY projection crosses an actual gap. Such a gap is
            -- NOT dry ground: discard the local dry-correction trace and
            -- every progression tracker; Dock grants no movement evidence,
            -- capture, clearance, or portal authority until fresh support.
            local a=s.last
            local dx,dz=m.x-a.x,m.z-a.z
            local n=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/.5))
            if n>8 then f.physics=nil;f.dryTrace=nil
            else
                for i=1,n do
                    local p={x=a.x+dx*i/n,z=a.z+dz*i/n}
                    if not M.onWalkable("starter",p.x,p.z) or call(binding.probeDeck,pl,p)~=true then
                        f.crossedGap=true
                        f.dryTrace=nil
                        f.tracker=nil
                        break
                    end
                end
            end
            -- Real water contact ends the dry-launch calibration. Do not
            -- promote a water-origin or submerged body into a dry flight.
            if m.supportKind=="water" or m.feetY<=C.WaterLine then f.physics=nil end
        end
        gapFlight=f.crossedGap==true
        local observedVy=if f.physics then m.character:FindFirstChild("HumanoidRootPart").AssemblyLinearVelocity.Y else nil
        local ok,reason=flightSample(f,s.last,m,observedVy)
        if not ok then
            local trace=f.dryTrace
            local age=m.t-f.policy.earliest
            -- A rejected rebound near the ordinary landing window can
            -- request a local stop on actual deck, not acceptance of the
            -- purported second jump. Only a low upward late-envelope rebound
            -- matching the same shape is eligible; never generic envelope errors.
            if (reason=="AIRBORNE_RELAUNCH" or reason=="FLIGHT_ENVELOPE") and m.zone=="starter" and f.policy.power==58 and trace and #trace>=2 and #trace<32
                and not m.supported and s.last and not s.last.supported
                and f.descending and age>=.50 and age<=(if f.physics then .88 else .82)
                and s.last.feetY>=M.Floor and s.last.feetY<=M.Floor+2.35
                and m.feetY>=M.Floor and m.feetY<=M.Floor+5.5
                and m.feetY-s.last.feetY>.7
                and m.t-s.last.t>=.02 and m.t-s.last.t<=.085
                and m.feetY-s.last.feetY<=(math.max(f.policy.power,math.abs(f.policy.power-J.Gravity*age))+15)*(m.t-s.last.t)+1.25 then
                table.insert(trace,copySample(m))
                reject(pl,s,reason,m,hum,frameDt)
                return false,reason,{contacts={},receipts={},dryTrace=trace,dryPhysicalPower=(f.physics or f.policy).power}
            end
            -- Ordinary timing/height disagreement does not authorize a
            -- lighthouse reset on verified dry, wave-free motion. Return
            -- private trace only; Dock must physically verify every segment,
            -- stop the body, invalidate evidence and await actual deck.
            -- Hover, gross burst and wrong body/zone/warp remain rejected.
            local last=s.last
            local physical=(f.physics or f.policy).power
            local p=f.policy.power*1.25
            local ageLimit=math.min(2.35,2*p/J.Gravity+.25)
            local dt=last and m.t-last.t or 0
            local dy=last and m.feetY-last.feetY or math.huge
            local highest=p*p/(2*J.Gravity)+2
            local speed=math.max(p,math.abs(p-J.Gravity*age))+15
            local ordinary=(reason=="FLIGHT_ENVELOPE" or reason=="LATE_LANDING")
                and (reason=="LATE_LANDING" or not f.stationarySince or m.t-f.stationarySince<=.10)
            local rebound=reason=="AIRBORNE_RELAUNCH" and f.descending and age>=J.airtime(f.policy.power)*.60
                and last and last.feetY<=M.Floor+4 and m.feetY<=M.Floor+7
            local root=m.character:FindFirstChild("HumanoidRootPart")
            local vy=root and root.AssemblyLinearVelocity.Y
            local firstBurst=reason=="VERTICAL_BURST" and last and last.supported and dt<=.085
                and finite(vy) and vy>0 and vy<=p+5 and dy>0 and dy<=p*(dt+.035)+1.25
            -- Late native R15 descent can arrive in one delayed packet after
            -- an earlier stale pose. This is ONLY a non-granting dry trace
            -- request, never a relaxed accepted flight or wave receipt.
            -- Require the already calibrated same-body baseline dry launch,
            -- established descending phase, near-deck height, and arrival
            -- velocity consistent with the bounded extra replication interval.
            local descendingBurst=reason=="VERTICAL_BURST" and m.zone=="starter"
                and f.physics and physical==72 and f.policy.power==58
                and f.descending and last and not last.supported
                and age>=J.airtime(f.policy.power)*.65 and dt<=.085
                and last.feetY>=M.Floor and last.feetY<=M.Floor+6
                and m.feetY>=M.Floor-.65 and m.feetY<=M.Floor+2.5
                and finite(vy) and vy<=-10 and -vy<=physical+5
                and dy<-.7 and -dy<=-vy*math.min(.085,dt+.04)+.65
            if trace and #trace>=1 and #trace<96 and last and not f.waterOrigin
                and age>=.016 and age<=ageLimit and dt>=.016 and dt<=.125
                and m.feetY>=M.Floor-.65 and m.feetY-f.policy.ground<=highest
                and (ordinary or rebound or firstBurst or descendingBurst)
                and (firstBurst or descendingBurst or math.abs(dy)<=speed*dt+1.25) then
                table.insert(trace,copySample(m))
                reject(pl,s,reason,m,hum,frameDt)
                return false,reason,{contacts={},receipts={},dryTrace=trace,dryPhysicalPower=physical,
                    dryGeneral=true,dryStaleHeight=f.policy.ground+highest}
            end
            return reject(pl,s,reason,m,hum,frameDt)
        end
        if f.dryTrace then
            if #f.dryTrace>=96 then f.dryTrace=nil
            else table.insert(f.dryTrace,copySample(m)) end
        end
        f.prior=s.last
        -- Correct only to the already verified launch power; never calculate
        -- or apply a new entitlement while airborne.
        if hum.UseJumpPower~=true then hum.UseJumpPower=true end
        if hum.JumpPower~=f.policy.power then hum.JumpPower=f.policy.power end
        if f.tracker then
            local valid
            contacts,valid=W.observe(f.tracker,s.last,m,f.policy.power)
            if not valid then return reject(pl,s,"BAD_SWEEP",m,hum,frameDt) end
        end
        if m.supported then
            local deck=m.supportKind=="deck"
            if deck then
                local ent,reason=desired(s,e)
                if not ent then return reject(pl,s,reason,m,hum,frameDt) end
                apply(hum,s,ent)
                receipts=collect(s,W.landed(f.tracker,true))
            else apply(hum,s,baseline) end
            s.flight=nil
        end
    end
    s.last=copySample(m)
    mirror(pl,s)
    return true,"OK",{contacts=contacts,receipts=receipts,gapFlight=gapFlight}
end
return table.freeze(S)
