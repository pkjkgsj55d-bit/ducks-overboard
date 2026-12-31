-- Run actual server session module against strict Roblox mock players and
-- test-only trusted Dock callbacks. Not real prompt/raycast/physics integration.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","ExpeditionEconomy"}) do
    local h=Instance.new("Folder"); h.Name=n; h.Parent=Rep.Shared; raw[h].mod=n
end
local ctx={}
local f=assert(loadstring(SRC.MapExpansionSession,"MapExpansionSession"))
setfenv(f,envFor(ctx,"MapExpansionSession",{Parent={}}))
local S=f()
local E=assert(loadstring(SRC.ExpeditionEconomy))()
local Mission=assert(loadstring(SRC.Mission))()
local p1,r1=addPlayer("A",844,390,2)
local p2,r2=addPlayer("B",844,390,2)
local roots={[p1]=r1,[p2]=r2}
local function check(ok,why) if not ok then error("TRANSIT SIM FAILED: "..why) end end
local function eq(a,b,why) check(a==b,(why or "").." "..tostring(a).." ~= "..tostring(b)) end
local function evidence(zone)
    return {zone=zone,ready=true,movementReady=true,emptyFlock=true,activeObby=false,skillIdle=true,
        physical=0,xp=0,unlockedJumpStage=1,appliedJumpStage=1}
end
local states={[p1]=evidence("starter"),[p2]=evidence("starter")}
local positions={main1_ferry={x=-5,z=101,feetY=6,grounded=true},outer_ferry_back={x=-22,z=420,feetY=6,grounded=true},
    main2_gate={x=12.6,z=-12.6,feetY=6,grounded=true},storm_return={x=1680,z=1228,feetY=6,grounded=true}}
local M=assert(loadstring(SRC.MapExpansionPolicy))()
for _,g in ipairs(M.Gates) do positions[g.id]={x=g.x,z=g.z,feetY=6,grounded=true} end
local moved,commits,recovered=0,0,0
local function mover(p)
    return function(at)
        moved+=1
        roots[p].CFrame=CFrame.new(at.x,9,at.z)
        return true
    end
end
local ready,accept,failCommit,cancelPrepare=true,true,false,false
S.ensure(p1); S.ensure(p2)
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false,"unbound")
eq(moved,0)
check(not pcall(S.bind,{ready=function() return true end}),"incomplete binding rejected")
S.bind({
    ready=function() return ready end,
    inspect=function(p,zone) return states[p] end,
    acceptPosition=function(p,zone,pos) return accept end,
    prepare=function(p,receipt)
        check(S.isTransitioning(p),"private lock not active")
        if cancelPrepare then S.reset(p,"test_respawn") end
        return true
    end,
    commit=function(p,receipt)
        if failCommit then return false end
        commits+=1
        states[p].zone=receipt.to
        return true
    end,
    recover=function(p,why) states[p].zone="starter"; recovered+=1; return true end,
})
p1:SetAttribute("MapZone","stormglass") -- server mirror cannot authorize state
eq(S.zone(p1),"starter")
eq(S.tryTransit(p1,"storm_return",positions.storm_return,mover(p1)),false)
ready=false; eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false); ready=true
accept=false; eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false); accept=true
p1:SetAttribute("SecretObbyActive",true)
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false)
p1:SetAttribute("SecretObbyActive",false)
states[p1].emptyFlock=false
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false)
states[p1].emptyFlock=true
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),true,"legitimate ferry")
eq(S.zone(p1),"outer"); eq(S.zone(p2),"starter"); eq(r1.Position.Z,420); eq(moved,1); eq(commits,1)
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false,"replayed old source")
eq(S.tryTransit(p2,"outer_ferry_back",positions.outer_ferry_back,mover(p2)),false,"foreign zone")
eq(S.tryTransit(p1,"outer_ferry_back",positions.outer_ferry_back,mover(p1)),true)
eq(S.zone(p1),"starter"); eq(r1.Position.Z,0)
-- Main2 has no wallet check after persisted earned jump stage and permit.
local proof={physical=400,xp=Mission.need(10),best=6,gold=0,crewPairs=0}
local exp,c=E.apply(nil,10000,{id="prestige",kind="prestige",expectedPrestige=0,confirm=true},proof)
for _,row in ipairs({{"o","outer_permit"},{"b","breakwater_permit"},{"t","tempest_permit"}}) do
    exp,c=E.apply(exp,c,{id=row[1],kind="buy",key=row[2]},proof)
end
states[p2].physical,states[p2].xp=400,Mission.need(10)
states[p2].unlockedJumpStage,states[p2].appliedJumpStage=4,4
states[p2].expedition=exp
states[p2].credits=0
eq(S.tryTransit(p2,"main2_gate",positions.main2_gate,mover(p2)),true)
eq(S.zone(p2),"stormglass"); eq(S.zone(p1),"starter"); eq(r2.Position.X,1680)
-- Return doesn't ask for progression again.
states[p2]=evidence("stormglass")
eq(S.tryTransit(p2,"storm_return",positions.storm_return,mover(p2)),true)
eq(S.zone(p2),"starter")
-- Commit failure after actual move returns to starter, no stale tenancy.
failCommit=true
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false)
eq(S.zone(p1),"starter"); eq(r1.Position.Z,0); check(recovered>=1,"recover callback")
failCommit=false
-- Concurrent reset invalidates pending receipt before mover can run.
cancelPrepare=true
local before=moved
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),false)
eq(moved,before); eq(S.zone(p1),"starter")
cancelPrepare=false
eq(S.tryTransit(p1,"main1_ferry",positions.main1_ferry,mover(p1)),true)
ready=false
eq(S.reset(p1,"authority_lost",mover(p1)),true)
eq(S.zone(p1),"starter"); eq(r1.Position.Z,0)
S.leave(p1); eq(S.snapshot(p1).generation,0)
print("PASS actual server session: unbound, hostile entry, two players, legitimate ferry and storm gate, replay, failure recovery, respawn and lost readiness")
