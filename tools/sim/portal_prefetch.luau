-- Actual MapExpansionSession+MapTransitRules with isolated trusted Dock callback
-- fixture. Engine request/scheduler behavior is controlled, not native streaming.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","ExpeditionEconomy"}) do
 if not shared:FindFirstChild(n) then local h=Instance.new("Folder");h.Name=n;h.Parent=shared;raw[h].mod=n end
end
local ctx={}
local deferred={}
local deferWorker=false
local failSchedule=false
local f=assert(loadstring(SRC.MapExpansionSession,"MapExpansionSession"))
local env=envFor(ctx,"MapExpansionSession",{Parent={}})
env.os=table.clone(os);env.os.clock=function() return clock end
env.task=table.clone(task)
env.task.spawn=function(fn)
 if failSchedule then error("scheduler unavailable") end
 if deferWorker then table.insert(deferred,fn) else task.spawn(fn) end
end
setfenv(f,env)
local S=f()
local T=ctx.cache.MapTransitRules
local M=ctx.cache.MapExpansionPolicy
local X=assert(loadstring(SRC.ExpeditionEconomy))()
local Mission=assert(loadstring(SRC.Mission))()
local function check(ok,why) assert(ok,"PREFETCH "..why.." @"..clock) end
local function eq(a,b,why) check(a==b,why..": "..tostring(a).." != "..tostring(b)) end
local proof={physical=400,xp=Mission.need(10),best=6,gold=0,crewPairs=0}
local exp,c=X.apply(nil,10000,{id="prestige",kind="prestige",expectedPrestige=0,confirm=true},proof)
for _,row in ipairs({{"o","outer_permit"},{"b","breakwater_permit"},{"t","tempest_permit"}}) do
 exp,c=X.apply(exp,c,{id=row[1],kind="buy",key=row[2]},proof)
end
local function new(name)
 local p,r=addPlayer(name,844,390,2)
 return {p=p,r=r,zone="starter",empty=true,ready=true,commits=0,moves=0}
end
local A,B=new("A"),new("B")
local players={[A.p]=A,[B.p]=B}
local function evidence(b)
 return {zone=b.zone,ready=b.ready,movementReady=true,emptyFlock=b.empty,activeObby=false,skillIdle=true,
  physical=400,xp=Mission.need(10),unlockedJumpStage=4,appliedJumpStage=4,expedition=exp}
end
S.bind({ready=function()return true end,inspect=function(p)return evidence(players[p]) end,
 acceptPosition=function()return true end,prepare=function(p,r)return S.isPending(p) end,
 commit=function(p,r)local b=players[p];b.zone=r.to;b.commits+=1;return true end,
 recover=function(p)local b=players[p];b.zone="starter";return true end})
local mode={}
local calls={}
local inFlight={}
local hung={}
local peak={}
function methods.RequestStreamAroundAsync(p,target,timeout)
 local b=players[p]
 local state=S.snapshot(p)
 local a=M.arrival(state.pending.to)
 -- Record any bad assertion outside the pcall swallowed by the optional API.
 local ok=state.phase=="transit" and S.isTransitioning(p) and state.pending.walkthrough
  and target.X==a.x and target.Y==M.Floor and target.Z==a.z and timeout>0 and timeout<T.PortalLeadSeconds
 calls[p]=(calls[p] or 0)+1; b.bad=b.bad or not ok
 inFlight[p]=(inFlight[p] or 0)+1;peak[p]=math.max(peak[p] or 0,inFlight[p])
 local modeNow=mode[p]
 if modeNow=="error" then inFlight[p]-=1;error("engine error") end
 if modeNow=="never" then
  hung[p]=coroutine.running();coroutine.yield()
 elseif modeNow=="late" then task.wait(.8) else task.wait(.08) end
 inFlight[p]-=1
end
local function advance(s)for _=1,math.ceil(s*60) do step(1/60) end end
local function start(b,id)
 local g=T.gate(id)
 local char=b.p.Character
 local result={}
 task.spawn(function()
  result.ok,result.why=S.tryTransit(b.p,id,{x=g.x,z=g.z,feetY=6,grounded=true},function(a)
   if b.p.Character~=char then return false end
   b.moves+=1;b.r.CFrame=CFrame.new(a.x,9,a.z);return true
  end,true)
 end)
 return result
end
local function finish(b,id,dest)
 local before=b.commits;local result=start(b,id)
 advance(.3)
 eq(result.ok,true,id.." finished on original .25 lead")
 eq(S.zone(b.p),dest,id.." exact zone")
 eq(b.commits,before+1,id.." exactly one commit")
 check(not b.bad,"invalid prefetch request")
 return result
end
-- Disabled path identical, no engine calls.
raw[workspace].p.StreamingEnabled=false
finish(A,"main2_gate","stormglass");eq(calls[A.p],nil,"disabled no request")
raw[workspace].p.StreamingEnabled=true
finish(A,"storm_return","starter");eq(calls[A.p],1,"normal exactly one")
A.empty=false
local held=start(A,"main2_gate");eq(held.ok,false,"held denies")
eq(calls[A.p],1,"held never prefetched");A.empty=true
mode[A.p]="error";finish(A,"main2_gate","stormglass");eq(calls[A.p],2,"error cannot alter travel")
mode[A.p]="late"
finish(A,"storm_return","starter");eq(calls[A.p],3,"late request launched")
eq(inFlight[A.p],1,"late request still in flight after commit")
finish(A,"main2_gate","stormglass");eq(calls[A.p],3,"new receipt cannot pile on pending request")
advance(.6);eq(inFlight[A.p],0,"late call completed")
mode[A.p]="never"
finish(A,"storm_return","starter");eq(calls[A.p],4,"nonreturn call starts once")
finish(A,"main2_gate","stormglass");eq(calls[A.p],4,"nonreturn latch prevents pileup")
mode[B.p]="ok";finish(B,"main2_gate","stormglass");eq(calls[B.p],1,"peer independent")
eq(peak[A.p],1,"peak one in flight")
-- Scheduler failure itself is optional too, and must release its token.
failSchedule=true
finish(B,"storm_return","starter");eq(calls[B.p],1,"schedule failure made no request")
failSchedule=false
finish(B,"main2_gate","stormglass");eq(calls[B.p],2,"schedule failure cleared latch")
-- Deferred worker scheduling: no request after reset/expiry/identity/leave.
deferWorker=true
local function popWorker()
 check(#deferred>0,"missing queued worker");task.spawn(table.remove(deferred,1))
end
local result=start(B,"storm_return");check(S.isPending(B.p),"pending queued worker")
S.reset(B.p,"respawn");popWorker();advance(.3)
eq(calls[B.p],2,"reset prevents queued stale request");eq(result.ok,false,"reset invalidates pending")
result=start(B,"main2_gate");check(S.isPending(B.p),"identity pending")
local old=B.p.Character
local newChar=Instance.new("Model");newChar.Parent=workspace;raw[B.p].p.Character=newChar
popWorker();advance(.3)
eq(calls[B.p],2,"new character no stale prefetch");eq(result.ok,false,"old mover rejects new char")
raw[B.p].p.Character=old
result=start(B,"main2_gate");check(S.isPending(B.p),"expiry pending")
clock=S.snapshot(B.p).pending.deadline+.01
popWorker();advance(.3)
eq(calls[B.p],2,"expired no queued request");eq(result.ok,false,"original expiry unchanged")
result=start(B,"main2_gate");check(S.isPending(B.p),"leave pending")
S.leave(B.p);B.zone="starter"
-- Same mock player identity has a fresh session; late old worker cannot clear
-- its successor token. Real rejoin creates a different Player instance.
local fresh=start(B,"main2_gate");popWorker();popWorker();advance(.3)
eq(result.ok,false,"left pending invalidated")
eq(fresh.ok,true,"fresh session retains successor token")
eq(calls[B.p],3,"only successor request")
eq(peak[B.p],1,"peer peak one")
local commitsBeforeLeave=A.commits
S.leave(A.p)
-- Hung mock engine resumes after leave. Its completion cannot recreate or
-- mutate the private session; no second request was issued while hung.
local co=hung[A.p];check(co~=nil,"nonreturn fixture missing")
check(coroutine.resume(co),"late hung completion")
eq(A.commits,commitsBeforeLeave,"no stale callback commit")
eq(S.snapshot(A.p).generation,0,"late completion no old session")
print("PASS bounded optional actual session prefetch, disabled/success/error/late/nonreturn, one in-flight/peer, held/reset/character/expiry/leave, exact nearby destination")