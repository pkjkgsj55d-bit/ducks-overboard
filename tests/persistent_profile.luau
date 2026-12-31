-- Pure stress test: no Roblox or DataStore. Runtime test uses actual catalog.
local P=require("../src/shared/PersistentProfile")
local A=require("../src/server/PersistentProfileAdapter")
local catalog={StarterTokens=40,RescueTokens=8,Eggs={},Pets={},Guarantee={rare=5,chase=25}}
local store={record=nil}
function store:UpdateAsync(_,callback)
 self.record=callback(self.record)
 return self.record
end
-- Test wrapper sets trusted fixture clock; adapter itself does not accept caller time.
store.now=0
local rawApi=A.new(store,catalog,function() return store.now end)
local api={}
api.migrate=rawApi.migrate
function api.acquire(key,owner,epoch,now)
 store.now=now;return rawApi.acquire(key,owner,epoch)
end
function api.commit(key,owner,epoch,revision,request,now)
 store.now=now;return rawApi.commit(key,owner,epoch,revision,request)
end
local absent={legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=false,petPresent=false}
local d=assert(api.migrate("p",absent))
assert(d.pets.tokens==40 and d.dock.total==0)
d=assert(api.acquire("p","run",0,0))
local first={kind="bank",time=1,physical=1,xp=2,seen={["1"]=true}}
for i=1,250 do
 local request={kind="bank",time=i,physical=1,xp=2,seen={["1"]=true}}
 local before=d.revision
 local nextRecord,reason,ok=api.commit("p","run",1,before,request,i)
 assert(ok,reason);d=nextRecord
 local same,_,accepted=api.commit("p","run",1,before,request,i)
 assert(accepted and same.revision==d.revision and same.pets.tokens==40+i*8)
 assert(d.dock.total==i and d.dock.points==i*2 and d.pets.creditedDucks==i)
 local n=0;for _ in pairs(d.pets.receipts) do n+=1 end
 assert(n==1,"Transient receipts are unbounded")
end
local stale,reason=api.commit("p","run",1,0,first,250)
assert(not stale and reason=="STALE_REVISION")
assert(store.record.dock.total==250)
assert(not pcall(P.migrate,{legacyFrozen=true,dockPresent=false,petPresent=false},40))
local invalid=table.clone(absent);invalid.dockChecked="yes"
assert(not pcall(P.migrate,invalid,40))
invalid=table.clone(absent);invalid.dockPresent=true
invalid.dock={v=1,total=0,points=0,best=0,seen={},gold={},receipts={},big=string.rep("x",1500001)}
assert(not pcall(P.migrate,invalid,40))
invalid.dock.big=nil;invalid.dock.bad={a=1,[1]=2}
assert(not pcall(P.migrate,invalid,40))
invalid.dock.bad={[2]=true}
assert(not pcall(P.migrate,invalid,40))
invalid.dock.bad=0/0
assert(not pcall(P.migrate,invalid,40))
local original=store.record
local copy=P.read(original,40);copy.pets.tokens=0;assert(original.pets.tokens==2040)
print("PASS bounded 250 ordered bank/replay operations, no transient receipt growth, stale revision, explicit migration, malformed/oversized data, isolated copy")
