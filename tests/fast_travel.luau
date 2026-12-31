-- Exact production entitlement/request adapter under two-player private fixture.
-- Canonical session gate spy is explicit: not a substitute for integrated movement QA.
local F=require("../src/server/FastTravelService")
local clock=0
local A={UserId=101,Parent=true}
local B={UserId=202,Parent=true}
local players={[A]={zone="starter",generation=0,phase="idle",unlocked={starter=true,outer=true,stormglass=true}},[B]={zone="starter",generation=0,phase="idle",unlocked={starter=true}}}
local auth
local called={}
local send={}
local owned={[A]=true,[B]=false}
local movement={[A]=true,[B]=true}
local held={[A]=false,[B]=false}
local active={[A]=false,[B]=false}
local S={}
function S.ready() return true end
function S.bindFastTravelAuthorizer(f) assert(not auth);auth=f end
function S.snapshot(pl) return players[pl] end
function S.travelDestinations(pl)
    local s=players[pl]
    local out={}
    for _,row in ipairs({{"starter","Harbor"},{"outer","Outer Harbor"},{"stormglass","Stormglass"},{"embervault","Embervault"},{"aurora","Aurora"}}) do
        local id=row[1]
        table.insert(out,{id=id,name=row[2],unlocked=s.unlocked[id]==true,current=s.zone==id,reason="Earn sequentially"})
    end
    return out
end
function S.fastTravel(pl,target,position,mover)
    if not auth(pl) then return false,"NOT_OWNED" end
    assert(not auth(pl),"permission must be one use")
    table.insert(called,{pl=pl,target=target})
    local s=players[pl]
    if held[pl] then return false,"BANK_FIRST" end
    if active[pl] then return false,"ACTIVE_ACTIVITY" end
    if not s.unlocked[target] then return false,"LOCKED_DESTINATION" end
    assert(position.grounded and type(mover)=="function")
    s.zone=target;s.generation+=1
    return true,"OK"
end
local opts={session=S,productId=0,isStudio=true,gameId=0,practiceOwners=function(pl) return owned[pl] end,
    clock=function() return clock end,send=function(pl,st) send[pl]=st end,
    movement=function(pl) if movement[pl] then return {grounded=true},function() return true end end end}
local api=F.new(opts)
local function req(pl,a,b,...)
    clock+=.8
    return api.handle(pl,a,b,...)
end
api.join(A);api.join(B)
assert(req(A,"state") and send[A].owned and send[A].practice and not send[A].canPurchase)
assert(req(B,"state") and not send[B].owned and send[B].status=="locked")
assert(not req(B,"travel","starter") and not req(B,"travel","outer") and #called==0)
assert(not req(A,"travel","aurora") and #called==0 and not players[A].unlocked.aurora)
assert(not req(A,"travel","embervault") and #called==0)
assert(not req(A,"travel","outer",true) and not req(A,"ownership",true) and not req(A,"travel",{}) and #called==0)
assert(not req(A,"purchase") and not send[A].canPurchase)
movement[A]=false
assert(not req(A,"travel","outer") and #called==0 and send[A].notice:find("solid ground"))
movement[A]=true;held[A]=true
assert(not req(A,"travel","stormglass") and #called==1 and send[A].notice:find("Bank"))
held[A]=false;active[A]=true
assert(not req(A,"travel","stormglass") and #called==2 and send[A].notice:find("activity"))
active[A]=false
assert(req(A,"travel","stormglass") and players[A].zone=="stormglass" and players[B].zone=="starter")
assert(req(A,"travel","starter") and players[A].zone=="starter")
assert(not players[A].unlocked.embervault and not players[A].unlocked.aurora)
owned[A]=false -- recheck at point of use, not stale ownership display
assert(not req(A,"travel","stormglass") and #called==4)
owned[A]=true
api.leave(A)
assert(not auth(A))
api.join(A); assert(req(A,"state") and send[A].owned)
-- Even an owned player cannot resume an old request after traversing a portal
-- during an asynchronous ownership lookup.
owned[A]=true
opts.practiceOwners=function() return true end -- constructor captures original opts; verify new callback explicitly
local original=opts.practiceOwners
opts.practiceOwners=function(pl)
    players[pl].generation+=1
    return original(pl)
end
local previous=#called
assert(not req(A,"travel","stormglass") and #called==previous and send[A].notice:find("changed"))
opts.practiceOwners=function(pl) error("lookup offline") end
assert(not req(A,"travel","stormglass") and send[A].status=="error" and #called==previous)
opts.practiceOwners=function(pl) return owned[pl] end
assert(not pcall(F.new,{session=S,productId=0,isStudio=true,gameId=123,practiceOwners=function() return true end}))
print("FAST_TRAVEL practice adapter two players, own/revoke, forged/locked/carry/activity/motion/stale/leave passed")
-- Future configured product path under fake platform (no real payment/API).
local D={UserId=303,Parent=true}
local d={zone="starter",generation=0,phase="idle",unlocked={starter=true,outer=true}}
local q={};local authorizer
local promptCount=0 local lookupCount=0 local platformOwns=false local fail=false
local market={}
local dropDuringCheck=nil
function market:UserOwnsGamePassAsync(uid,id)
    assert(uid==303 and id==999999)
    lookupCount+=1; if dropDuringCheck then dropDuringCheck() end; if fail then error("market down") end; return platformOwns
end
function market:PromptGamePassPurchase(pl,id)
    assert(pl==D and id==999999);promptCount+=1
end
local online=true
local S2={
    ready=function() return online end,
    bindFastTravelAuthorizer=function(f) authorizer=f end,
    snapshot=function() return d end,
    travelDestinations=function() return {{id="starter",name="Harbor",unlocked=true,current=d.zone=="starter"},{id="outer",name="Outer",unlocked=true,current=d.zone=="outer"},{id="aurora",name="Aurora",unlocked=false,current=false}} end,
    fastTravel=function(pl,id,p,m) assert(authorizer(pl));d.zone=id;d.generation+=1;return true,"OK" end,
}
local opt2={session=S2,market=market,productId=999999,movement=function()return {grounded=true},function()return true end end,clock=function()return clock end,send=function(_,s) q=s end}
local live=F.new(opt2)
local function req2(a,b,...) clock+=.8;return live.handle(D,a,b,...) end
live.join(D)
assert(req2("state") and q.canPurchase and not q.owned and lookupCount==1)
assert(not req2("purchase",12345) and promptCount==0)
assert(req2("purchase") and promptCount==1 and q.promptPending and not q.canPurchase)
assert(not req2("purchase") and promptCount==1)
assert(not live.purchaseFinished(D,999998,true) and not q.owned)
assert(not live.purchaseFinished(D,999999,true) and not q.owned) -- event is not ownership
platformOwns=true
assert(live.purchaseFinished(D,999999,true) and q.owned)
assert(req2("travel","outer") and d.zone=="outer")
assert(not req2("travel","aurora"))
fail=true
assert(not req2("travel","starter") and q.status=="error")
fail=false;platformOwns=false
assert(not req2("travel","starter") and not q.owned and d.zone=="outer")
-- A positively configured pass still cannot be sold without ready canonical transit.
local beforePrompt=promptCount
local beforeLookup=lookupCount
online=false
assert(not req2("purchase") and promptCount==beforePrompt and lookupCount==beforeLookup)
assert(req2("state") and not q.canPurchase and not q.owned and q.status=="unavailable" and lookupCount==beforeLookup)
assert(not req2("travel","starter") and lookupCount==beforeLookup)
online=true
assert(req2("state") and q.canPurchase)
dropDuringCheck=function() online=false end
assert(not req2("purchase") and promptCount==beforePrompt and not q.canPurchase and q.status=="unavailable")
dropDuringCheck=nil;online=true
assert(req2("state") and q.canPurchase)
local noRoute=F.new({session={snapshot=S2.snapshot,travelDestinations=S2.travelDestinations,ready=function()return true end},
    market=market,productId=999999,movement=function()error("cannot move")end,clock=function()return clock end,send=function(_,s)q=s end})
local nLookup=lookupCount
noRoute.join(D);clock+=1
assert(noRoute.handle(D,"state") and q.status=="unavailable" and not q.canPurchase)
clock+=1;assert(not noRoute.handle(D,"purchase") and lookupCount==nLookup and promptCount==beforePrompt)
-- Production config ID=0 must never call either platform or travel.
assert(require("../src/server/FastTravelProduct").GamePassId==0)
local unconfigured=F.new({session={snapshot=S2.snapshot,travelDestinations=S2.travelDestinations},productId=0,
    movement=function()error("cannot move")end,clock=function() return clock end,send=function(_,s) q=s end})
unconfigured.join(D);clock+=1
assert(not unconfigured.handle(D,"purchase") and q.status=="unavailable")
clock+=1;assert(not unconfigured.handle(D,"travel","outer") and not q.owned and promptCount==1)
print("FAST_TRAVEL configured market mock explicit prompt, event+fresh check, revoked/error and ID0 fail-closed passed")
