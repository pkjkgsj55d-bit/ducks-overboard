-- Controlled yielding fake service: actual Dock/PetAction/load/close lifecycle.
-- adapter. No server grant fixture: every bank comes from accepted movement.
VERBOSE=false
clock=800
local randomCalls=0
local rolls={1,2000,1,2000}
Random.new=function() return {NextInteger=function(_,a,b)
 assert(a==1 and b==10000);randomCalls+=1;return assert(rolls[randomCalls],"unexpected extra roll")
end} end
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
local server={cache={}}
local parent={}
for _,n in ipairs({"Profiles","PetService","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
function parent:WaitForChild(n) assert(SRC[n]);return parent[n] or {__mod=n,Parent=self} end
if not shared:FindFirstChild("PersistentProfile") then
 local h=make("Folder");h.Name="PersistentProfile";h.Parent=shared;data[h].mod="PersistentProfile"
end
local function module(name)
 local f=assert(loadstring(SRC[name],name));setfenv(f,envFor(server,name,{Parent=parent}))
 local result=f();server.cache[name]=result;return result
end
local Profiles=module("Profiles")
local Factory=module("PersistentProfileAdapter")
local Catalog=assert(loadstring(SRC.PetCatalog))()
local P=assert(server.cache.PersistentProfile)
local trustedOffset=0
local function now() return math.floor(workspace:GetServerTimeNow())+trustedOffset end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function clone(x)
 if type(x)~="table" then return x end
 local out={};for k,v in pairs(x) do out[k]=clone(v) end;return out
end
local records={}
local store={bankWrites=0,hatchWrites=0,delay=nil,waiting=nil}
local function tag(prior,nextRecord)
 if not prior then return "migrate" end
 if nextRecord.epoch~=prior.epoch then return "acquire" end
 if nextRecord.revision<=prior.revision or not nextRecord.last then return "none" end
 for _,kind in ipairs({"bank","hatch","release","renew","equipSlots"}) do
  if string.find(nextRecord.last.signature,"s4:kinds"..#kind..":"..kind,1,true) then return kind end
 end
 return "other"
end
function store:UpdateAsync(key,transform)
 local prior=clone(records[key]);local preview=transform(clone(prior))
 local kind=tag(prior,preview)
 local delay=self.delay
 if delay and delay.kind==kind then self.delay=nil else delay=nil end
 if delay and delay.when=="before" then
  self.waiting={key=key,kind=kind,when="before"}
  task.wait(delay.seconds);self.waiting=nil
 end
 -- Re-run transform against latest committed record after the simulated wait.
 prior=clone(records[key]);local result=transform(clone(prior))
 local committedKind=tag(prior,result)
 if committedKind=="bank" then self.bankWrites+=1 end
 if committedKind=="hatch" then self.hatchWrites+=1 end
 records[key]=clone(result)
 if delay and delay.when=="after" then
  self.waiting={key=key,kind=kind,when="after"}
  task.wait(delay.seconds);self.waiting=nil
 end
 return clone(result)
end
local api=Factory.new(store,Catalog,now)
local absent={legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=false,petPresent=false}
Profiles.configureShadowForTest(api,now,function() return absent end)
local function serve(n)
 local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
step(1/30)
local function advance(t) for _=1,math.ceil(t*30) do step(1/30) end end
local function join(name,id,wait)
 local p,r,h=addPlayer(name,844,390,2);raw[p].p.UserId=id
 Players.PlayerAdded:Fire(p);advance(wait or .8);return p,r,h
end
local function leave(p)
 Players.PlayerRemoving:Fire(p);p.Parent=nil;advance(.1)
end
local function state(p) return assert(petState and petState[p.Name],"missing actual PetState") end
local function action(p,kind,arg)
 context={player=p};Rep.Dock.PetAction:FireServer(kind,arg);context=nil
end
local function walk(p,root,x,z,stopWaiting)
 local ox,oz=root.Position.X,root.Position.Z
 local dx,dz=x-ox,z-oz;local distance=math.sqrt(dx*dx+dz*dz)
 local steps=math.max(1,math.ceil(distance/(17/30)))
 for i=1,steps do
  root.CFrame=CFrame.new(ox+dx*i/steps,9,oz+dz*i/steps)
  root.AssemblyLinearVelocity=Vector3.new(dx/steps*30,0,dz/steps*30)
  step(1/30)
  if stopWaiting and store.waiting then break end
 end
 root.AssemblyLinearVelocity=Vector3.zero;advance(.1)
end
local function homeCount(p)
 local n=0;for _,event in ipairs(events) do if event.to==p.Name and event[1]=="Home" then n+=1 end end;return n
end
-- Actual successful bank has committed to the fake store, but the response is
-- delayed. Disconnect must not strand the lease or publish stale Home later.
local p,r=join("AsyncBankA",401)
eq(state(p).tokens,40);assert(server.cache.MapExpansionSession.ready())
walk(p,r,29,0);assert(#p:GetAttribute("Flock")>0)
store.delay={kind="bank",when="after",seconds=2}
walk(p,r,0,0,true);assert(store.waiting and store.waiting.kind=="bank")
eq(records.p401.dock.total,1);eq(p:GetAttribute("Saved"),0);eq(store.bankWrites,1)
local rev=records.p401.revision
action(p,"Hatch","harbor");advance(.1);eq(records.p401.revision,rev);eq(randomCalls,0)
leave(p)
assert(store.waiting,"old operation must still be in flight")
local blocked,blockedRoot=join("AsyncDuringClose",499,.1)
eq(blocked:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
assert(blockedRoot.Anchored and records.p499==nil,"active slot released before pending close")
leave(blocked);advance(2.4)
eq(homeCount(p),0);eq(store.bankWrites,1)
assert(records.p401.lease.owner=="","healthy delayed bank close stranded lease")
local q,qr=join("AsyncBankB",401)
eq(q:GetAttribute("Storage"),"Shadow QA (test only)");eq(q:GetAttribute("Saved"),1);eq(state(q).tokens,48);leave(q)
-- Disconnect during delayed migration before acquire: no orphan lease.
store.delay={kind="migrate",when="before",seconds=2}
local m,mr=join("AsyncLoadBefore",402,.1)
assert(store.waiting and store.waiting.kind=="migrate")
leave(m);advance(2.4)
assert(records.p402 and records.p402.lease.owner=="","canceled migration acquired orphan lease")
assert(not petState.AsyncLoadBefore)
m,mr=join("AsyncLoadRetry",402);eq(state(m).tokens,40);leave(m)
-- Disconnect after acquisition committed but before response: confirmed lease
-- must release once when the canceled load resumes.
store.delay={kind="acquire",when="after",seconds=2}
local a,ar=join("AsyncAcquireBefore",403,.1)
assert(store.waiting and store.waiting.kind=="acquire")
assert(records.p403.lease.owner~="")
leave(a);advance(2.4)
assert(records.p403.lease.owner=="","canceled acquisition stranded lease")
assert(not petState.AsyncAcquireBefore)
a,ar=join("AsyncAcquireRetry",403);eq(state(a).tokens,40);leave(a)
-- Actual hatch started while active, delayed before callback, then disconnect.
-- It may commit once under its valid lease, but must not send old hatch success;
-- next session recovers exact fixed roll and debit, no extra RNG.
local h,hr=join("AsyncHatchA",404)
store.delay={kind="hatch",when="before",seconds=2}
action(h,"Hatch","harbor");advance(.1)
assert(store.waiting and store.waiting.kind=="hatch");eq(randomCalls,2)
eq(records.p404.pets.tokens,40)
-- Roblox PlayerRemoving can precede Parent becoming nil. Preserve that
-- ordering in this test: closing flag, not just Parent, suppresses old UI.
Players.PlayerRemoving:Fire(h);advance(2.4)
eq(state(h).tokens,40);h.Parent=nil
eq(records.p404.pets.tokens,0);eq(records.p404.pets.owned.sproutling,1)
eq(store.hatchWrites,1);assert(records.p404.lease.owner=="")
local h2,h2r=join("AsyncHatchB",404)
eq(state(h2).tokens,0);eq(state(h2).owned.sproutling,1);eq(randomCalls,2);leave(h2)
-- Delay before the real callback. A competing owner takes over at expiry
-- before the old callback resumes; it cannot bank or change the new record.
local stale,sr=join("AsyncStaleBefore",405)
-- Select any actually available first duckling; no position injection.
walk(stale,sr,29,0)
if #(stale:GetAttribute("Flock") or "")==0 then walk(stale,sr,0,0);walk(stale,sr,-29,0) end
assert(#(stale:GetAttribute("Flock") or "")>0)
store.delay={kind="bank",when="before",seconds=2}
walk(stale,sr,0,0,true);assert(store.waiting and store.waiting.kind=="bank")
eq(records.p405.dock.total,0)
local oldEpoch=records.p405.epoch
clock+=91
local takeover=assert(api.acquire("p405","competing-before",oldEpoch))
advance(.2)
eq(takeover.epoch,oldEpoch+1);eq(records.p405.lease.owner,"competing-before")
eq(records.p405.dock.total,0);eq(records.p405.pets.tokens,40)
eq(stale:GetAttribute("Saved"),0);eq(homeCount(stale),0)
eq(stale:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");leave(stale)
-- The old bank actually committed before delay, but its response arrives
-- after lease expiry and a new owner. Preserve the durable bank, suppress
-- stale client Home, and never release or overwrite the other owner's lease.
local late,lr=join("AsyncStaleAfter",406)
walk(late,lr,29,0)
if #(late:GetAttribute("Flock") or "")==0 then walk(late,lr,0,0);walk(late,lr,-29,0) end
assert(#(late:GetAttribute("Flock") or "")>0)
store.delay={kind="bank",when="after",seconds=2}
walk(late,lr,0,0,true);assert(store.waiting and store.waiting.kind=="bank")
eq(records.p406.dock.total,1);eq(late:GetAttribute("Saved"),0)
oldEpoch=records.p406.epoch;clock+=91
takeover=assert(api.acquire("p406","competing-after",oldEpoch))
advance(.2)
eq(records.p406.lease.owner,"competing-after");eq(records.p406.dock.total,1);eq(records.p406.pets.tokens,48)
eq(late:GetAttribute("Saved"),0);eq(homeCount(late),0);eq(late:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
leave(late);eq(records.p406.lease.owner,"competing-after")
-- Clean release itself may yield after commit. Keep local admission closed
-- until response settles, even though the underlying lease is already free.
local closing,cr=join("AsyncReleaseA",407)
store.delay={kind="release",when="after",seconds=2}
leave(closing)
assert(store.waiting and store.waiting.kind=="release" and records.p407.lease.owner=="")
local deniedRelease=join("AsyncReleaseDuring",407,.1)
eq(deniedRelease:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");leave(deniedRelease)
advance(2.4)
closing,cr=join("AsyncReleaseRetry",407)
eq(state(closing).tokens,40);leave(closing)
-- Acquisition response itself can be delayed. Expiry/takeover during that
-- wait cannot hydrate or publish old PetState, nor release the new owner's lease.
store.delay={kind="acquire",when="after",seconds=2}
local expired,er=join("AsyncExpiredAcquire",408,.1)
assert(store.waiting and records.p408.lease.owner~="")
oldEpoch=records.p408.epoch;clock+=91
takeover=assert(api.acquire("p408","competing-acquire",oldEpoch))
advance(.2)
eq(expired:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
assert(not petState.AsyncExpiredAcquire);eq(records.p408.lease.owner,"competing-acquire");leave(expired)
-- A fresh clock regressing below the recorded lease start was a real
-- independent reproduced admission bug: no state/ready, no release based
-- on a regressed response. After recovery, wait for the original lease.
store.delay={kind="acquire",when="after",seconds=2}
local rg,rgr=join("AsyncRegressedAcquire",409,.1)
assert(store.waiting and records.p409.lease.owner~="")
local regressedOwner=records.p409.lease.owner
trustedOffset=-50;advance(2.4)
eq(rg:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
assert(not petState.AsyncRegressedAcquire and rgr.Anchored)
eq(records.p409.lease.owner,regressedOwner);leave(rg)
trustedOffset=0
assert(not api.acquire("p409","too-early",records.p409.epoch),"cannot steal unexpired lease")
clock+=91
rg,rgr=join("AsyncRegressedRetry",409)
eq(state(rg).tokens,40);leave(rg)
-- Close waiter bound does not force admission or abandon callback owner.
-- A 14s fake release response crosses the 10s waiter; pending local admission
-- still refuses a new profile until actual response settles.
local long,lor=join("AsyncLongRelease",410)
store.delay={kind="release",when="after",seconds=14};leave(long);advance(10.5)
assert(store.waiting and store.waiting.kind=="release")
local lateJoin=join("AsyncLongDuring",498,.1)
eq(lateJoin:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");assert(records.p498==nil);leave(lateJoin)
advance(4.2)
long,lor=join("AsyncLongRetry",410);eq(state(long).tokens,40);leave(long)
print("PASS delayed acquire expiry and regressed-clock lower bound; no stale load or release")
print("PASS actual delayed-before/after callback stale lease fencing and no stale Home")
print("PASS real yielding Dock shadow: delayed bank disconnect, canceled migrate/acquire, delayed hatch, immediate rejoin and no duplicate reward")
