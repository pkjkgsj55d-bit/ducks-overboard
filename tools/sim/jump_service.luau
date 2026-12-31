-- Actual server service under strict mock, with test-only authoritative Dock
-- callbacks and analytic trajectories. Not native Roblox physics or live rewards.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","JumpProgressionPolicy","JumpWaveRules"}) do
    local h=Instance.new("Folder"); h.Name=n; h.Parent=Rep.Shared; raw[h].mod=n
end
local ctx={}
local f=assert(loadstring(SRC.JumpProgressionService,"JumpProgressionService"))
setfenv(f,envFor(ctx,"JumpProgressionService",{Parent={}}))
local S=f()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local Mission=assert(loadstring(SRC.Mission))()
local I=assert(loadstring(SRC.PetInventoryPolicy))()
local function check(ok,why) if not ok then error("JUMP SERVICE SIM FAILED: "..why) end end
local function eq(a,b,why) check(a==b,(why or "").." "..tostring(a).." ~= "..tostring(b)) end
local a,ar,ah=addPlayer("A",844,390,2)
local b,br,bh=addPlayer("B",844,390,2)
local roots={[a]=ar,[b]=br}
local humans={[a]=ah,[b]=bh}
local function profile(zone,level,lifetime)
    return {ready=true,movementReady=true,zone=zone,activeObby=false,physical=400,xp=Mission.need(level),
        lifetimeCreditedDucks=lifetime,creditedDucks=0,inventory=I.migrate(nil),rarities={m="Mythic"}}
end
local profiles={[a]=profile("outer",1,0),[b]=profile("outer",3,40)}
local samples={}
local ready=true
local function pose(pl,t,x,z,feet,supported,kind)
    clock=t-1000
    roots[pl].CFrame=CFrame.new(x,feet+3,z)
    samples[pl]={character=pl.Character,zone=profiles[pl].zone,t=t,x=x,z=z,feetY=feet,
        accepted=true,supported=supported,supportKind=kind or (if supported then "deck" else "air"),
        supportY=if supported then feet else nil}
end
pose(a,1153,0,1000,6,true)
eq(S.step(a),false,"unbound")
check(not pcall(S.bind,{ready=function() return true end}),"incomplete binding")
S.bind({ready=function() return ready end,inspect=function(pl) return profiles[pl] end,motion=function(pl) return samples[pl] end})
a:SetAttribute("JumpAppliedPower",160) -- debug mirror never authorizes
eq(S.step(a),true)
eq(ah.JumpPower,58,"beginner power")
pose(b,1153,0,1000,6,true)
eq(S.step(b),true)
eq(bh.JumpPower,82,"earned stage2 at zero wallet")
eq(S.snapshot(a).unlockedStage,1); eq(S.snapshot(b).unlockedStage,2)
-- Ballistic trajectory running outward 20 studs/s toward a giant crest.
local function cross(pl,t0,power,upgradeMidair)
    S.reset(pl)
    local w=assert(M.waveAt("outer",1,t0))
    eq(w.id,"giant")
    local centerAge=power/196.2
    local startAlong=w.front-(20+w.speed)*centerAge
    pose(pl,t0,0,1200-startAlong,6,true)
    local ok,why=S.step(pl); check(ok,why)
    local airtime=2*power/196.2
    local n=math.ceil(airtime/.04)
    local hits,awards=0,{}
    for i=1,n do
        local age=math.min(i*.04,airtime)
        local supported=i==n
        local feet=if supported then 6 else 6+power*age-.5*196.2*age*age
        pose(pl,t0+age,0,1200-(startAlong+20*age),feet,supported)
        if upgradeMidair and i==5 then
            profiles[pl].xp=Mission.need(15)
            profiles[pl].lifetimeCreditedDucks=1500
            local key=I.key("m","eclipse","Prismatic")
            profiles[pl].inventory.stacks[key]={species="m",variant="eclipse",tier="Prismatic",count=1}
            profiles[pl].inventory.slots={key}
            humans[pl].JumpPower=160 -- correction must freeze launch power
        end
        local yes,reason,out=S.step(pl)
        check(yes,"legal ballistic sample "..i.." "..tostring(reason))
        if not supported then
            eq(#out.receipts,0,"no midair reward")
            eq(humans[pl].JumpPower,power,"frozen applied power")
        end
        for _,h in ipairs(out.contacts) do if h.fullCrossing then hits+=1 end end
        for _,r in ipairs(out.receipts) do table.insert(awards,r) end
    end
    check(not S.snapshot(pl).flightActive,"flight after landing")
    return awards,hits
end
local beginner=cross(a,1154,58,false)
eq(#beginner,0,"baseline fails giant")
local first,hits=cross(b,1154,82,false)
check(hits>0 and #first==1 and first[1].wave=="giant","earned giant full receipt")
local replay=cross(b,1156,82,false)
eq(#replay,0,"same wave after reset cannot replay")
-- Next cycle of giant class after three 64-second periods. Midair equip and
-- earned progress changes only affect landing/next launch.
local upgraded,hits2=cross(b,1346,82,true)
check(hits2>0 and #upgraded==1,"second giant new cycle")
eq(bh.JumpPower,160,"new level+pet applied on land")
eq(S.snapshot(b).unlockedStage,5)
-- Spendable wallet changes do not reduce unlocked stage.
pose(b,1347.5,0,1000,6,true)
profiles[b].creditedDucks=0
eq(S.step(b),true)
eq(bh.JumpPower,160)
-- Obby baseline ignores higher earned entitlements; resume on verified deck.
profiles[b].zone="obby"; profiles[b].activeObby=true; b:SetAttribute("SecretObbyActive",true)
pose(b,1348,720,0,80,true,"obby")
eq(S.step(b),true); eq(bh.JumpPower,58); eq(S.snapshot(b).appliedStage,1)
profiles[b].zone="outer"; profiles[b].activeObby=false; b:SetAttribute("SecretObbyActive",false)
pose(b,1348.5,0,1000,6,true)
eq(S.step(b),true); eq(bh.JumpPower,160)
-- Wrong zone and stale sample cannot change jump authority.
pose(a,1350,0,1000,6,true); samples[a].zone="starter"
eq(S.step(a),false)
pose(a,1351,0,1000,6,true); samples[a].t=1350
eq(S.step(a),false)
S.reset(a); pose(a,1352,0,1000,8,false)
eq(S.step(a),false,"no verified launch")
pose(a,1353,0,1000,6,true); eq(S.step(a),true)
eq(S.step(a),false,"duplicate timestamp")
-- Hover at a plausible height: reject before prolonged artificial flight.
S.reset(b)
pose(b,1354,0,1000,6,true); eq(S.step(b),true)
local held
for i=1,6 do
    local dt=i*.04
    held=6+160*dt-.5*196.2*dt*dt
    pose(b,1354+dt,0,1000,held,false)
    eq(S.step(b),true)
end
local denied=false
for i=7,19 do
    pose(b,1354+i*.04,0,1000,held,false)
    local ok,reason=S.step(b)
    if not ok then denied=true; check(reason=="HOVER" or reason=="FLIGHT_ENVELOPE","hover guard"); break end
end
check(denied,"hover accepted")
-- Unsupported artificial sudden descent cannot fake a landing.
S.reset(b)
pose(b,1356,0,1000,6,true); eq(S.step(b),true)
for i=1,8 do
    local dt=i*.04
    pose(b,1356+dt,0,1000,6+160*dt-.5*196.2*dt*dt,false)
    eq(S.step(b),true)
end
pose(b,1356+.36,0,1000,6,true)
local ok,why,out=S.step(b)
eq(ok,false); eq(why,"VERTICAL_BURST"); eq(#out.receipts,0)
-- Verified seabed launch permits ordinary wade recovery, never giant credit.
S.reset(b)
pose(b,1357,0,950,1.6,true,"water")
eq(S.step(b),true); eq(bh.JumpPower,58)
for i=1,5 do
    local dt=i*.04
    pose(b,1357+dt,0,950,1.6+58*dt-.5*196.2*dt*dt,false)
    local yes,_,evidence=S.step(b)
    eq(yes,true); eq(#evidence.receipts,0); eq(bh.JumpPower,58)
end
-- A second upward burst after established descent is not a new flight.
S.reset(b)
pose(b,1360,0,1000,6,true); eq(S.step(b),true)
local lastFeet
for i=1,25 do
    local dt=i*.04
    lastFeet=6+160*dt-.5*196.2*dt*dt
    pose(b,1360+dt,0,1000,lastFeet,false)
    eq(S.step(b),true)
end
pose(b,1361.04,0,1000,lastFeet+1.1,false)
local relaunch,reason,evidence=S.step(b)
eq(relaunch,false); check(reason=="AIRBORNE_RELAUNCH" or reason=="FLIGHT_ENVELOPE","relaunch guard")
eq(#evidence.receipts,0)
-- A trusted persisted unlock also survives a zero-wallet legacy migration.
profiles[a].xp=Mission.need(10)
profiles[a].persistedUnlockedStage=4
profiles[a].lifetimeCreditedDucks=0
S.reset(a)
pose(a,1362,0,1000,6,true)
eq(S.step(a),true); eq(ah.JumpPower,128)

ready=false
pose(a,1363,0,1000,6,true)
eq(S.step(a),false)
print("PASS actual jump service: two players, forged mirrors, baseline giant miss, earned swept clear+landing, per-wave replay, frozen midair power, obby baseline, stale/wrong zone/hover/vertical burst")
