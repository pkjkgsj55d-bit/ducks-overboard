local T=require("../src/shared/MapTransitRules")
local Expedition=require("../src/shared/ExpeditionEconomy")
local Mission=require("../src/shared/Mission")
local groups=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function test(name,f) f(); groups+=1; print("PASS",name) end
local function ordinary(zone)
    return {zone=zone,ready=true,movementReady=true,emptyFlock=true,activeObby=false,skillIdle=true,
        physical=0,xp=0,unlockedJumpStage=1,appliedJumpStage=1}
end
local function position(id)
    local g=T.gate(id)
    return {x=g.x,z=g.z,feetY=6,grounded=true}
end
local function request(s,name) return {generation=s.generation,id=tostring(s.generation)..":"..name} end
local function main2Evidence()
    local e={physical=400,xp=Mission.need(10),best=6,gold=0,crewPairs=0}
    local exp,c=Expedition.apply(nil,10000,{id="prestige",kind="prestige",expectedPrestige=0,confirm=true},e)
    exp,c=Expedition.apply(exp,c,{id="outer",kind="buy",key="outer_permit"},e)
    exp,c=Expedition.apply(exp,c,{id="break",kind="buy",key="breakwater_permit"},e)
    exp,c=Expedition.apply(exp,c,{id="tempest",kind="buy",key="tempest_permit"},e)
    local out=ordinary("starter")
    out.physical,out.xp=400,Mission.need(10)
    out.unlockedJumpStage,out.appliedJumpStage=4,4
    out.expedition=exp
    out.credits=0 -- spending wallet is irrelevant to persistent earned upgrade
    return out
end
test("ferry no progression barrier but all server trust/physical gates fail closed",function()
    local s=T.new()
    local r=request(s,"ferry")
    local e=ordinary("starter")
    local p=position("main1_ferry")
    local _,tx,why=T.begin(s,"main1_ferry",r,e,p,0,false)
    eq(tx,nil); eq(why,"NOT_BOUND")
    for _,field in ipairs({"ready","movementReady","emptyFlock","skillIdle"}) do
        local bad=table.clone(e); bad[field]=false
        local _,q=T.begin(s,"main1_ferry",r,bad,p,0,true); eq(q,nil)
    end
    local bad=table.clone(e); bad.activeObby=true
    local _,q=T.begin(s,"main1_ferry",r,bad,p,0,true); eq(q,nil)
    bad=table.clone(e); bad.zone="outer"
    _,q=T.begin(s,"main1_ferry",r,bad,p,0,true); eq(q,nil)
    for _,pos in ipairs({{x=p.x,z=p.z,feetY=6,grounded=false},{x=p.x,z=p.z,feetY=40,grounded=true},
        {x=p.x+30,z=p.z,feetY=6,grounded=true},{x=0/0,z=p.z,feetY=6,grounded=true}}) do
        _,q=T.begin(s,"main1_ferry",r,e,pos,0,true); eq(q,nil)
    end
    local pending,receipt=T.begin(s,"main1_ferry",r,e,p,0,true)
    assert(receipt); eq(pending.phase,"transit"); eq(s.phase,"idle")
    eq(receipt.to,"outer")
end)
test("Main2 exact 400 physical, level 10, persistent applied stage 4, verified Tempest chain",function()
    local good=main2Evidence()
    eq(T.main2Eligible(good),true)
    for _,pair in ipairs({{"physical",399},{"xp",Mission.need(10)-1},{"unlockedJumpStage",3},{"appliedJumpStage",3},{"appliedJumpStage",5}}) do
        local e=table.clone(good); e[pair[1]]=pair[2]; eq(T.main2Eligible(e),false)
    end
    local e=table.clone(good); e.expedition=nil; eq(T.main2Eligible(e),false)
    e=table.clone(good); e.expedition=Expedition.read(good.expedition); e.expedition.owned.tempest_permit=nil
    eq(T.main2Eligible(e),false) -- corrupt permit receipts fail closed
    e=table.clone(good); e.physical=0; e.credits=250000000; eq(T.main2Eligible(e),false)
    e=table.clone(good); e.credits=0; eq(T.main2Eligible(e),true)
    local s=T.new()
    local pending,tx=T.begin(s,"main2_gate",request(s,"main2"),good,position("main2_gate"),0,true)
    assert(tx and tx.to=="stormglass")
    local done,ok=T.finish(pending,tx.id,true,.5)
    eq(ok,true); eq(done.zone,"stormglass")
end)
test("every authored gate rejects actual carrying evidence regardless of local prompt copy",function()
    local M=require("../src/shared/MapExpansionPolicy")
    for _,g in ipairs(M.Gates) do
        local state={zone=g.from,generation=0,phase="idle"}
        local e=ordinary(g.from);e.emptyFlock=false
        local same,receipt,why=T.begin(state,g.id,request(state,"carry"),e,position(g.id),0,true)
        eq(same,state);eq(receipt,nil);eq(why,"BANK_FIRST")
    end
end)
test("primary ferry gate and receipt-specific plaza return preserve unrelated arrivals",function()
    local M=require("../src/shared/MapExpansionPolicy")
    local f=M.Ferry
    local gate=T.gate(f.PlazaGateId)
    assert(gate and gate.from=="starter" and gate.to=="outer" and not gate.requiresEarnedUnlock)
    local fresh=T.new()
    local pending,out=T.begin(fresh,f.PlazaGateId,request(fresh,"express"),ordinary("starter"),position(f.PlazaGateId),0,true)
    assert(out);eq(out.arrival.x,M.arrival("outer").x);eq(out.arrival.z,M.arrival("outer").z)
    local arrived,ok=T.finish(pending,out.id,true,.1);eq(ok,true)
    local r,back=T.begin(arrived,f.ReturnGateId,request(arrived,"return"),ordinary("outer"),position(f.ReturnGateId),1,true)
    assert(back);eq(back.arrival.x,f.PlazaArrival.x);eq(back.arrival.z,f.PlazaArrival.z)
    assert(M.firstStarterSupport(back.arrival.x,back.arrival.z));eq(M.arrival("starter").x,0);eq(M.arrival("starter").z,0)
    eq(T.gate(f.SouthGateId).z,101)
end)
test("receipt generation prevents duplicates/out-of-order and expiry, return not progression gated",function()
    local s=T.new()
    local r=request(s,"a")
    local pending,tx=T.begin(s,"main1_ferry",r,ordinary("starter"),position("main1_ferry"),10,true)
    assert(tx); eq(pending.generation,1)
    local _,dup,why=T.begin(pending,"main1_ferry",r,ordinary("starter"),position("main1_ferry"),10,true)
    eq(dup,nil); eq(why,"BUSY")
    local unchanged,ok=T.finish(pending,"unknown",true,10.1); eq(unchanged,pending); eq(ok,false)
    local arrived,success=T.finish(pending,tx.id,true,10.2); eq(success,true); eq(arrived.zone,"outer")
    local _,again=T.finish(arrived,tx.id,true,10.3); eq(again,false)
    local _,stale=T.begin(arrived,"outer_ferry_back",r,ordinary("outer"),position("outer_ferry_back"),10.3,true); eq(stale,nil)
    local _,forged=T.begin(arrived,"outer_ferry_back",{generation=arrived.generation,id=tx.id},ordinary("outer"),position("outer_ferry_back"),10.3,true)
    eq(forged,nil)
    local back,receipt=T.begin(arrived,"outer_ferry_back",request(arrived,"b"),ordinary("outer"),position("outer_ferry_back"),11,true)
    assert(receipt); local home,returned=T.finish(back,receipt.id,true,11.2); eq(returned,true); eq(home.zone,"starter")
    local p2,second=T.begin(home,"main1_ferry",request(home,"c"),ordinary("starter"),position("main1_ferry"),12,true)
    local expired,yes=T.finish(p2,second.id,true,14); eq(yes,false); eq(expired.zone,"starter")
    eq(T.inTransit(p2,14),false)
    local _,backdated=T.finish(p2,second.id,true,11.9); eq(backdated,false)
end)
test("independent player sessions and reset cancel pending receipts; wrong zone never teleports",function()
    local a,b=T.new(),T.new()
    local p,tx=T.begin(a,"main1_ferry",request(a,"a"),ordinary("starter"),position("main1_ferry"),0,true)
    assert(tx); eq(b.zone,"starter"); eq(b.generation,0)
    local _,wrong=T.begin(b,"outer_ferry_back",request(b,"b"),ordinary("starter"),position("outer_ferry_back"),0,true)
    eq(wrong,nil)
    local reset=T.reset(p)
    eq(reset.zone,"starter"); assert(reset.generation>p.generation)
    local _,stale=T.finish(reset,tx.id,true,.1); eq(stale,false)
    local away,committed=T.finish(p,tx.id,true,.2)
    eq(committed,true); eq(away.zone,"outer")
    eq(T.reset(away).zone,"starter")
end)
test("per-zone coarse bounds never accept starter or a foreign remote zone",function()
    eq(T.expandedEnvelope("outer",0,6,420),true)
    eq(T.expandedEnvelope("outer",1680,6,1200),false)
    eq(T.expandedEnvelope("outer",0,6,0),false)
    eq(T.expandedEnvelope("outer",0,79,420),false)
    eq(T.expandedEnvelope("stormglass",1680,6,1200),true)
    eq(T.expandedEnvelope("starter",0,6,0),false)
    eq(T.expandedEnvelope("stormglass",math.huge,6,1200),false)
end)
test("linked walk only crosses fresh adjacent supported seam, never portal/warps/carry",function()
    local a=T.new()
    local before={x=0,z=123.5,feetY=6,t=10,grounded=true}
    local after={x=0,z=124.1,feetY=6,t=10.05,grounded=true}
    local e=ordinary("starter")
    local outer,ok=T.walkAcross(a,"starter","outer",e,before,after)
    eq(ok,true);eq(outer.zone,"outer");eq(outer.generation,a.generation+1)
    local _,again=T.walkAcross(outer,"starter","outer",e,before,after);eq(again,false)
    local back,yes=T.walkAcross(outer,"outer","starter",ordinary("outer"),
        {x=0,z=124.2,feetY=6,t=11,grounded=true},
        {x=0,z=123.6,feetY=6,t=11.05,grounded=true})
    eq(yes,true);eq(back.zone,"starter");eq(back.generation,outer.generation+1)
    for _,key in ipairs({"ready","movementReady","emptyFlock","skillIdle"}) do
        local b=table.clone(e);b[key]=false
        local _,good=T.walkAcross(a,"starter","outer",b,before,after);eq(good,false)
    end
    for _,bad in ipairs({
        {x=0,z=420,feetY=6,t=10.05,grounded=true},
        {x=10,z=124.1,feetY=6,t=10.05,grounded=true},
        {x=0,z=124.1,feetY=6,t=10.4,grounded=true},
        {x=0,z=124.1,feetY=11,t=10.05,grounded=true},
        {x=0,z=124.1,feetY=6,t=10.05,grounded=false},
        {x=0,z=123.8,feetY=6,t=10.05,grounded=true},
    }) do local _,good=T.walkAcross(a,"starter","outer",e,before,bad);eq(good,false) end
    local _,storm=T.walkAcross(a,"starter","stormglass",e,before,after);eq(storm,false)
end)
test("later gates require exact physical, level and private prior nine-site evidence",function()
    local ember=T.gate("ember_gate")
    local aurora=T.gate("aurora_gate")
    local e=ordinary("stormglass")
    e.physical=650;e.xp=Mission.need(23);e.routeMarks={stormglass=9}
    eq(T.laterEligible(ember,e),true)
    for _,change in ipairs({{"physical",649},{"xp",Mission.need(23)-1},{"routeMarks",{stormglass=8}},{"routeMarks",{stormglass=true}}}) do
        local bad=table.clone(e);bad[change[1]]=change[2];eq(T.laterEligible(ember,bad),false)
    end
    local a=ordinary("embervault");a.physical=900;a.xp=Mission.need(29);a.routeMarks={embervault=9}
    eq(T.laterEligible(aurora,a),true)
    a.routeMarks={stormglass=9};eq(T.laterEligible(aurora,a),false)
    local _,skip=T.begin(T.new(),"aurora_gate",request(T.new(),"skip"),a,position("aurora_gate"),10,true)
    eq(skip,nil)
end)
test("exact aperture continuous dry samples reject near-only, edge, air, stale or wrong zone",function()
    local g=T.gate("ember_gate")
    local ident={}
    local function sample(side,lateral,t)
        return {x=g.x+g.nx*side+g.nz*lateral,z=g.z+g.nz*side-g.nx*lateral,feetY=6,
            zone=g.from,supported=true,supportKind="deck",characterIdentity=ident,generation=1,serverTime=t}
    end
    local a=sample(-.6,0,1)
    local b=sample(.6,0,1.05)
    eq(T.crossesAperture(g,a,b),true)
    eq(T.crossesAperture(g,sample(.6,0,1),sample(-.6,0,1.05)),true)
    eq(T.crossesAperture(g,a,sample(-.3,0,1.05)),false)
    eq(T.crossesAperture(g,sample(-.6,12,1),sample(.6,12,1.05)),false)
    for _,change in ipairs({{"supported",false},{"supportKind","air"},{"feetY",9},{"zone","starter"},{"generation",2},{"serverTime",2}}) do
        local bad=table.clone(b);bad[change[1]]=change[2];eq(T.crossesAperture(g,a,bad),false)
    end
end)
test("fast travel requires prior visited target and separate authorization",function()
    local s=T.new()
    local e=ordinary("starter")
    local p={x=0,z=0,feetY=6,grounded=true}
    local visited={starter=true,stormglass=true}
    local _,skip=T.beginTravel(s,"aurora",request(s,"skip"),e,p,1,true,true,visited)
    eq(skip,nil)
    local _,unowned=T.beginTravel(s,"stormglass",request(s,"no"),e,p,1,true,false,visited)
    eq(unowned,nil)
    local carried=table.clone(e);carried.emptyFlock=false
    local _,full=T.beginTravel(s,"stormglass",request(s,"full"),carried,p,1,true,true,visited)
    eq(full,nil)
    local pending,tx=T.beginTravel(s,"stormglass",request(s,"yes"),e,p,1,true,true,visited)
    assert(tx);eq(tx.mode,"fast_travel");local done,ok=T.finish(pending,tx.id,true,1.5)
    eq(ok,true);eq(done.zone,"stormglass")
end)
print("Map transit groups passed:",groups)
