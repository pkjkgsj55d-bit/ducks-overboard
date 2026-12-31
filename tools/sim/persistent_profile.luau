-- Real current catalog and actual reducers through a deliberately fault-injected
-- in-memory UpdateAsync adapter. No data store API exists in this process.
VERBOSE=false
local server={}
runScript("Dock",server);step(1/30)
local Catalog=assert(server.cache.PetCatalog)
local Rules=assert(server.cache.PetRules)
local I=assert(server.cache.PetInventoryPolicy or server.cache.PetRules and server.cache.PetInventoryPolicy)
local parent={}
function parent:WaitForChild(n) return {__mod=n,Parent=self} end
-- Install only this test module handle; production Dock never requires it.
if not shared:FindFirstChild("PersistentProfile") then
 local h=make("Folder");h.Name="PersistentProfile";h.Parent=shared;data[h].mod="PersistentProfile"
end
local f=assert(loadstring(SRC.PersistentProfileAdapter,"PersistentProfileAdapter"))
setfenv(f,envFor(server,"PersistentProfileAdapter",{Parent=parent}))
local Factory=f()
local P=assert(server.cache.PersistentProfile)
assert(Catalog.StarterTokens==40 and Catalog.RescueTokens==8)
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function clone(v)
 if type(v)~="table" then return v end
 local out={};for k,x in pairs(v) do out[k]=clone(x) end;return out
end
local records={}
local store={calls=0,failAfter=0,failBefore=0,retryCallback=true}
function store:UpdateAsync(key,transform)
 self.calls+=1
 if self.failBefore>0 then self.failBefore-=1;error("injected before commit") end
 local prior=clone(records[key])
 if self.retryCallback then transform(clone(prior)) end -- discarded attempt
 if self.inject then local f=self.inject;self.inject=nil;f(key,prior);prior=clone(records[key]) end
 local nextValue=transform(clone(prior))
 if nextValue~=nil then records[key]=clone(nextValue) end
 if self.failAfter>0 then self.failAfter-=1;error("injected response loss") end
 return clone(records[key])
end
-- Test wrapper sets trusted fixture clock; adapter itself does not accept caller time.
store.now=0
local rawApi=Factory.new(store,Catalog,function() return store.now end)
local api={}
api.migrate=rawApi.migrate
function api.acquire(key,owner,epoch,now)
 store.now=now;return rawApi.acquire(key,owner,epoch)
end
function api.commit(key,owner,epoch,revision,request,now)
 store.now=now;return rawApi.commit(key,owner,epoch,revision,request)
end
local snap={legacyFrozen=true,citadelStatus="verified-never",dockChecked=true,petChecked=true,dockPresent=true,petPresent=true,
 dock={v=1,total=800,points=4000,best=6,seen={["1"]=true},receipts={old={7,20,2}},extra="legacy"},
 pet={v=1,tokens=400,owned={sproutling=4,unknown_legacy=true},equipped="sproutling",receipts={old=1},awards={old="sproutling"},creditedDucks=4000,lifetimeCreditedDucks=5000,legacyExtra={keep="yes"}}}
local original=clone(snap)
local record=assert(api.migrate("p",snap))
eq(record.dock.total,800);eq(record.pets.tokens,400);eq(record.pets.owned.unknown_legacy,1);eq(record.pets.lifetimeCreditedDucks,5000)
eq(record.archive.pet.v,1);eq(record.archive.pet.legacyExtra.keep,"yes");eq(record.archive.dock.extra,"legacy")
assert(snap.dock.gold==nil and snap.pet.inventory==nil and snap.pet.v==1)
local revision=record.revision
-- Explicitly checked missing sources only. Wrong/future/corrupt never initialize.
assert(not api.migrate("missing",{legacyFrozen=true,dockChecked=true,petChecked=false,dockPresent=false,petPresent=false}))
assert(records.missing==nil)
local absent={legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=false,petPresent=false}
local fresh=assert(api.migrate("fresh",absent));eq(fresh.dock.total,0);eq(fresh.pets.tokens,40)
local corrupt=clone(record);corrupt.version=2;records.corrupt=corrupt
assert(not api.migrate("corrupt",absent));eq(records.corrupt.version,2)
corrupt=clone(record);corrupt.pets=nil;records.missingPets=corrupt
assert(not api.migrate("missingPets",absent));assert(records.missingPets.pets==nil)
local cyc=clone(absent);cyc.dockPresent=true;cyc.dock={};cyc.dock.cycle=cyc.dock
assert(not api.migrate("cycle",cyc));assert(records.cycle==nil)
for _,field in ipairs({"creditedDucks","lifetimeCreditedDucks","expedition","wearables","dryRare"}) do
 local bad=clone(record);bad.pets[field]=nil;records["missing:"..field]=bad
 assert(not api.migrate("missing:"..field,absent))
 assert(records["missing:"..field].pets[field]==nil)
end
local bad=clone(record);bad.dock.gold=nil;records.missingGold=bad
assert(not api.migrate("missingGold",absent))
local malformed=clone(absent);malformed.dockPresent=true
malformed.dock=clone(snap.dock);malformed.dock.extra=string.char(255)
assert(not api.migrate("badUtf8",malformed));assert(records.badUtf8==nil)

-- Concurrent acquire only first owner; retry lost acquisition does not increment again.
store.failAfter=1
record=assert(api.acquire("p","server-A",0,1800));eq(record.epoch,1)
assert(not api.acquire("p","server-B",0,1800));assert(not api.acquire("p","server-B",1,1800))
local now,owner,epoch=1800,"server-A",1
local function req(kind,fields)
 local out={kind=kind,time=now}
 for k,v in pairs(fields or {}) do out[k]=v end
 return out
end
local function commit(q,approved)
 local before=record.revision
 local d,code,ok=api.commit("p",owner,epoch,before,q,now)
 assert(d,code)
 eq(ok,approved~=false);eq(d.revision,before+1)
 record=d
 return code,before
end
-- Actual migration retains equipped legacy Normal and unknown species.
local normal=I.key("sproutling","Normal","Normal")
local gold=I.key("sproutling","Normal","Gold")
store.failBefore=1;commit(req("fuse",{key=normal}));eq(record.pets.inventory.stacks[normal].count,1);eq(record.pets.inventory.stacks[gold].count,1)
commit(req("equipSlots",{slots={normal,gold}}));eq(#record.pets.inventory.slots,2)
-- Active event hatch server roll fixed in immutable request. Simulated commit
-- then lost response twice; exact retry returns same counted variant and debit.
local hatch=req("hatch",{egg="harbor",roll=1,variantRoll=2000,eventTime=1800})
store.failAfter=2;local _,before=commit(hatch)
eq(record.pets.tokens,360)
local variant=I.key("sproutling","eclipse","Normal") -- UTC cycle 1 rotates to Eclipse
assert(record.pets.inventory.stacks[variant],"actual 20 percent variant boundary")
local same,_,ok=api.commit("p",owner,epoch,before,hatch,now);assert(same and ok);eq(same.pets.tokens,360)
local changed=clone(hatch);changed.roll=10000
local bad,code=api.commit("p",owner,epoch,before,changed,now);assert(not bad and code=="RECEIPT_MISMATCH")
commit(req("equipSlots",{slots={variant,normal,gold}}));eq(Rules.stats(record.pets).duckMultiplier,250)
-- One accepted bank atomically updates physical, XP, albums, credits/tokens,
-- snapshot strongest and fractional carry; response loss after all attempts.
local bank=req("bank",{physical=3,xp=19,seen={["2"]=true},gold={["2"]=true}})
local rev=record.revision;store.failAfter=3
local unknown,why=api.commit("p",owner,epoch,rev,bank,now)
assert(not unknown and why=="AMBIGUOUS")
eq(records.p.dock.total,803);eq(records.p.dock.points,4019);eq(records.p.pets.creditedDucks,4750);eq(records.p.pets.tokens,384)
record=assert(api.commit("p",owner,epoch,rev,bank,now));eq(record.pets.lifetimeCreditedDucks,5750);eq(record.revision,rev+1)
assert(record.dock.seen["2"] and record.dock.gold["2"])
local stale,msg=api.commit("p",owner,epoch,before,hatch,now);assert(not stale and msg=="STALE_REVISION")
-- Real committed expenditure, retries cannot refund or duplicate pet/gem awards.
commit(req("claim",{key="first_light"}));eq(record.pets.expedition.gems,1)
commit(req("prestige",{expectedPrestige=0,confirm=true}));eq(record.pets.expedition.prestige,1);eq(record.pets.expedition.gems,8)
commit(req("spin",{key="voyage_30",roll=7001}));assert(record.pets.expedition.accessories.beacon_charm)
commit(req("wearable",{slot="charm",item="beacon_charm"}));eq(record.pets.wearables.charm,"beacon_charm")
commit(req("spin",{key="voyage_100",roll=9801}));eq(record.pets.owned.jackal,1)
commit(req("buy",{key="copper_trail"}));eq(record.pets.expedition.gems,3)
commit(req("wearable",{slot="trail",item="copper_trail"}));eq(record.pets.wearables.trail,"copper_trail")
local wallet=record.pets.creditedDucks
for _,item in ipairs({"outer_permit","breakwater_permit","tempest_permit"}) do
 store.failAfter=1;commit(req("buy",{key=item}));assert(record.pets.expedition.owned[item])
end
eq(record.pets.creditedDucks,wallet-1770);eq(record.pets.lifetimeCreditedDucks,5750)
commit(req("buy",{key="outer_permit"}),false);eq(record.pets.creditedDucks,wallet-1770)
commit(req("obby",{ordinal=1}));eq(record.pets.creditedDucks,wallet-1770+350)
commit(req("obby",{ordinal=1}),false);eq(record.pets.creditedDucks,wallet-1770+350)
-- Persist all site marks and award exactly once, across release/reentry.
commit(req("bank",{physical=6,xp=6,stormMarks={["1"]=true,["2"]=true,["3"]=true,["4"]=true,["5"]=true,["6"]=true}}))
assert(not record.citadel.awarded)
local xp=record.dock.points;commit(req("release"))
record=assert(api.acquire("p","server-B",1,1801));owner,epoch,now="server-B",2,1801
local fenced,why=api.commit("p","server-A",1,record.revision,req("xp",{xp=999}),now)
assert(not fenced and why=="FENCED")
eq(commit(req("bank",{physical=3,xp=3,stormMarks={["7"]=true,["8"]=true,["9"]=true}})),"CITADEL_ONCE")
eq(record.dock.points,xp+78);assert(record.citadel.awarded)
commit(req("release"));record=assert(api.acquire("p","server-C",2,1802));owner,epoch,now="server-C",3,1802
xp=record.dock.points
commit(req("bank",{physical=3,xp=3,stormMarks={["7"]=true,["8"]=true,["9"]=true}}));eq(record.dock.points,xp+3)
eq(record.pets.wearables.charm,"beacon_charm");eq(record.pets.wearables.trail,"copper_trail");eq(record.pets.expedition.prestige,1)
-- A verified v2 source keeps all current balances/receipts/variants/tiers
-- and equipment. Unverified historical Citadel must not mint a second +75.
local v2snap={legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=true,petPresent=true,dock=clone(record.dock),pet=clone(record.pets)}
-- Present raw v2 missing monetary/nested fields is corruption or unknown
-- schema, not explicit absence. Reject BEFORE Rules.read can reset defaults.
for _,field in ipairs({"creditedDucks","lifetimeCreditedDucks","expedition","wearables","dryRare","tokens","awardDetails"}) do
 local damaged=clone(v2snap);damaged.pet[field]=nil
 local key="rawV2Missing:"..field
 assert(not api.migrate(key,damaged),"raw v2 missing "..field.." silently imported")
 assert(records[key]==nil and damaged.pet[field]==nil)
end
local brokenV1=clone(snap);brokenV1.pet.creditedDucks=nil
assert(not api.migrate("rawV1MissingWallet",brokenV1));assert(records.rawV1MissingWallet==nil)
local imported=assert(api.migrate("v2",v2snap))
eq(imported.pets.creditedDucks,record.pets.creditedDucks);eq(imported.pets.tokens,record.pets.tokens)
eq(imported.pets.wearables.charm,"beacon_charm");eq(imported.pets.expedition.prestige,1)
assert(imported.pets.inventory.stacks[variant] and imported.pets.inventory.stacks[gold])
assert(not imported.citadel.eligible and not imported.citadel.awarded)
imported=assert(api.acquire("v2","old-player",0,now))
local bank6={kind="bank",time=now,physical=6,xp=6,stormMarks={["1"]=true,["2"]=true,["3"]=true,["4"]=true,["5"]=true,["6"]=true}}
local bank3={kind="bank",time=now,physical=3,xp=3,stormMarks={["7"]=true,["8"]=true,["9"]=true}}
local priorXP=imported.dock.points
imported=assert(api.commit("v2","old-player",1,imported.revision,bank6,now))
imported=assert(api.commit("v2","old-player",1,imported.revision,bank3,now))
eq(imported.dock.points,priorXP+9);assert(not imported.citadel.awarded)
v2snap.citadelStatus="verified-earned"
local earned=assert(api.migrate("old-earned",v2snap));assert(earned.citadel.awarded and not earned.citadel.eligible);eq(earned.dock.points,v2snap.dock.points)
-- Expired lease takeover; stale writer cannot overwrite spent balance.
local oldRev=record.revision;local old=clone(record);now=1893
record=assert(api.acquire("p","server-D",3,now));owner,epoch="server-D",4
local failed,reason=api.commit("p","server-C",3,oldRev,{kind="xp",time=1802,xp=100},now)
assert(not failed and reason=="FENCED")
eq(record.pets.creditedDucks,old.pets.creditedDucks);eq(record.pets.tokens,old.pets.tokens)
-- Invalid request, stale time, malformed and future versions fail closed.
local saved=record.revision
assert(not api.commit("p",owner,epoch,saved,{kind="bank",time=now,physical=99,xp=1},now))
eq(records.p.revision,saved)
assert(not api.commit("p",owner,epoch,saved,{kind="hatch",time=now,egg="harbor",roll=1,variantRoll=1,eventTime=now,cost=0},now));eq(records.p.revision,saved)
assert(not api.commit("p",owner,epoch,saved,{kind="xp",time=now+1,xp=1},now));eq(records.p.revision,saved)
assert(not api.commit("p",owner,epoch,saved,{kind="xp",time=now-1,xp=1},now));eq(records.p.revision,saved)
-- Simulate UpdateAsync retry over a competing committed revision, not just
-- duplicate callback execution with unchanged state.
local race=assert(api.migrate("race",snap))
race=assert(api.acquire("race","race-A",0,now))
local raceRev=race.revision
store.inject=function(key,prior)
 records[key]=P.commit(prior,Catalog,"race-A",1,raceRev,{kind="buy",time=now,key="signal_pin"},now)
end
local loser,rejection=api.commit("race","race-A",1,raceRev,{kind="hatch",time=now,egg="harbor",roll=1,variantRoll=10000,eventTime=now},now)
assert(not loser and rejection=="RECEIPT_MISMATCH")
eq(records.race.pets.tokens,400);eq(records.race.pets.creditedDucks,3985);assert(records.race.pets.expedition.owned.signal_pin)
store.inject=function(key,prior) records[key]=P.acquire(prior,Catalog.StarterTokens,"race-B",1,now+91) end
assert(not api.acquire("race","race-C",1,now+91));eq(records.race.lease.owner,"race-B")
-- A delayed callback must use current trusted time, not original caller
-- time. First transform is discarded; second occurs at exact lease expiry.
local delayed=assert(api.migrate("delay",absent))
delayed=assert(api.acquire("delay","delay-A",0,2000))
store.inject=function(_,_) store.now=2090 end
local delayedReq={kind="bank",time=2001,physical=1,xp=1}
local late,lateWhy=api.commit("delay","delay-A",1,delayed.revision,delayedReq,2001)
assert(not late and lateWhy=="NOT_COMMITTED")
eq(records.delay.dock.total,0);eq(records.delay.pets.tokens,40)
local nextLease=assert(api.acquire("delay","delay-B",1,2091))
eq(nextLease.epoch,2)
local rejected,fence=api.commit("delay","delay-A",1,delayed.revision,delayedReq,2091)
assert(not rejected and fence=="FENCED")
-- The current exact receipt plus independently finite expedition receipts
-- remain; new generic historical operation receipts are compacted.
local currentId="durable:"..record.last.epoch..":"..record.revision
for id in pairs(record.pets.receipts) do if string.sub(id,1,8)=="durable:" then eq(id,currentId) end end
assert(next(record.pets.expedition.receipts)~=nil)
eq(records.p.archive.dock.total,original.dock.total);eq(records.p.archive.pet.tokens,original.pet.tokens)
assert(snap.dock.gold==nil and snap.pet.inventory==nil)
print("PASS actual catalog + durable reducer/adapter: explicit v1 migration/archive, concurrent leases, retry-before/after, atomic bank, variant/fusion, spent credits/gems, wardrobe/prestige/wheel/certificates, obby replay, reconnect Citadel once, corrupt/future fail closed. No live storage.")
