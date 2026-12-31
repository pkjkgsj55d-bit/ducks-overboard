--!nolint UnknownGlobal
-- Uninstalled persistence candidate. Never reads Roblox services, remotes or attributes.
-- Only trusted server journal requests may enter this reducer; caller owns proof.
local scriptRef=getfenv().script
local Ledger=if scriptRef then require(scriptRef.Parent.Ledger) else require("./Ledger")
local Rules=if scriptRef then require(scriptRef.Parent.PetRules) else require("./PetRules")
local Permit=if scriptRef then require(scriptRef.Parent.RoutePermitPolicy) else require("./RoutePermitPolicy")
local P={}
P.Version=1
P.LeaseSeconds=90
local MAX=1e13-1
local function whole(n,min,max)
 return type(n)=="number" and n>=min and n<=(max or MAX) and n%1==0
end
local function id(x) return type(x)=="string" and #x>=1 and #x<=128 end
-- Canonical bounded DataStore-compatible copy and exact non-cryptographic encoding.
-- Refuse cycles, nonfinite, mixed keys, sparse arrays and oversized candidates.
local function clone(value,limit)
 local seen,nodes,bytes={},0,0
 local function visit(x,depth)
  nodes+=1; assert(nodes<=100000 and depth<=24,"Profile too complex")
  local k=type(x)
  if k=="boolean" then return x,if x then "b1" else "b0" end
  if k=="number" then
   assert(x==x and math.abs(x)<1e15,"Invalid number")
   local s=string.format("%.17g",x); bytes+=#s+2; assert(bytes<=limit,"Profile too large")
   return x,"n"..s..";"
  end
  if k=="string" then
   assert(utf8.len(x)~=nil,"Invalid UTF-8")
   bytes+=#x+16; assert(bytes<=limit,"Profile too large")
   return x,"s"..#x..":"..x
  end
  assert(k=="table" and not seen[x],"Invalid/cyclic profile")
  seen[x]=true
  local keys,numeric={},nil
  for key in pairs(x) do
   local isNum=type(key)=="number"
   assert((isNum and whole(key,1,100000)) or (type(key)=="string" and #key>0 and #key<=512),"Invalid key")
   if numeric==nil then numeric=isNum else assert(numeric==isNum,"Mixed keys") end
   table.insert(keys,key)
  end
  table.sort(keys)
  local out,encoded={},{"{"}
  for i,key in ipairs(keys) do
   if numeric then assert(i==key,"Sparse array") end
   local _,ks=visit(key,depth+1)
   local v,vs=visit(x[key],depth+1)
   out[key]=v; table.insert(encoded,ks); table.insert(encoded,vs)
  end
  table.insert(encoded,"}"); seen[x]=nil
  bytes+=2; assert(bytes<=limit,"Profile too large")
  return out,table.concat(encoded)
 end
 return visit(value,0)
end
local function profileCopy(d) local v=clone(d,1500000); return v end
local function only(t,keys)
 assert(type(t)=="table")
 for key in pairs(t) do assert(keys[key]==true,"Unknown field: "..tostring(key)) end
end
local function validateMarks(m)
 assert(type(m)=="table")
 for k,v in pairs(m) do assert(type(k)=="string" and tonumber(k) and tostring(tonumber(k))==k and whole(tonumber(k),1,9) and v==true,"Invalid Citadel mark") end
end
local function countMarks(m) local n=0;for _ in pairs(m) do n+=1 end;return n end
local function verifyArchive(a)
 only(a,{dockChecked=true,petChecked=true,dockPresent=true,petPresent=true,dock=true,pet=true,citadelStatus=true})
 assert(a.dockChecked==true and a.petChecked==true)
 assert(type(a.dockPresent)=="boolean" and type(a.petPresent)=="boolean")
 assert((a.dock~=nil)==a.dockPresent and (a.pet~=nil)==a.petPresent)
 assert(a.citadelStatus=="verified-never" or a.citadelStatus=="verified-earned" or a.citadelStatus=="unverified","Missing legacy finale decision")
 if not a.dockPresent then assert(a.citadelStatus=="verified-never","Missing legacy source cannot prove finale") end
end
-- Validate the RAW v2 record before the legacy reader can fill defaults.
-- No provenance for incomplete historical v2 was established: quarantine it
-- until a separately verified/versioned migration policy exists.
local function strictPetV2(pet)
 assert(type(pet)=="table" and pet.v==2,"Invalid v2 pet record")
 for _,field in ipairs({"inventory","receipts","awards","awardDetails","signatures","expedition","wearables","owned"}) do
  assert(type(pet[field])=="table","Missing v2 pet field: "..field)
 end
 for _,field in ipairs({"tokens","creditedDucks","lifetimeCreditedDucks","dryRare","dryChase"}) do
  assert(whole(pet[field],0),"Missing v2 pet number: "..field)
 end
 assert(pet.dryRare<=1000 and pet.dryChase<=1000,"Invalid v2 pity counters")
end
local function readLegacyPet(pet,starter)
 assert(type(pet)=="table" and (pet.v==1 or pet.v==2),"Unknown legacy pet version")
 if pet.v==2 then
  strictPetV2(pet)
 else
  -- Known v1 predates wallet/lifetime and wearables; absence of those
  -- historical fields is normal only when dependent evidence is absent.
  assert(pet.lifetimeCreditedDucks==nil or pet.creditedDucks~=nil,"Missing legacy wallet")
  assert(pet.wearables==nil or pet.expedition~=nil,"Missing legacy expedition ledger")
 end
 return Rules.read(profileCopy(pet),starter)
end
function P.read(old,starter)
 assert(type(old)=="table","Missing durable profile: explicit migration required")
 local d=profileCopy(old)
 only(d,{version=true,revision=true,epoch=true,lease=true,last=true,dock=true,pets=true,archive=true,citadel=true,obbyOrdinal=true})
 assert(d.version==P.Version and whole(d.revision,0) and whole(d.epoch,0),"Unknown durable version")
 verifyArchive(d.archive)
 assert(type(d.dock)=="table" and d.dock.v==1 and type(d.pets)=="table" and d.pets.v==2,"Missing active durable state")
 if d.archive.dockPresent then Ledger.read(profileCopy(d.archive.dock)) end
 if d.archive.petPresent then readLegacyPet(d.archive.pet,starter) end
 assert(type(d.dock.gold)=="table","Missing active gold album")
 strictPetV2(d.pets)
 d.dock=Ledger.read(d.dock)
 assert(d.dock.best<=6,"Invalid bank maximum")
 for _,album in ipairs({d.dock.seen,d.dock.gold}) do for k in pairs(album) do assert(whole(tonumber(k),1,8),"Unknown album entry") end end
 d.pets=Rules.read(d.pets,starter)
 assert(d.pets.expedition.baselinePhysical<=d.dock.total,"Inconsistent legacy physical evidence")
 only(d.lease,{owner=true,at=true,expires=true})
 assert(type(d.lease.owner)=="string" and #d.lease.owner<=128 and whole(d.lease.at,0) and whole(d.lease.expires,0))
 if d.lease.owner=="" then assert(d.lease.expires==0) else assert(d.epoch>0 and d.lease.expires==d.lease.at+P.LeaseSeconds) end
 assert(whole(d.obbyOrdinal,0))
 only(d.citadel,{marks=true,awarded=true,eligible=true})
 validateMarks(d.citadel.marks)
 assert(type(d.citadel.awarded)=="boolean" and d.citadel.eligible==(d.archive.citadelStatus=="verified-never"),"Invalid finale policy")
 if d.archive.citadelStatus=="verified-earned" then
  assert(d.citadel.awarded and countMarks(d.citadel.marks)==9)
 elseif d.citadel.eligible then
  assert(d.citadel.awarded==(countMarks(d.citadel.marks)==9),"Invalid finale receipt")
 else assert(not d.citadel.awarded,"Unverified legacy finale cannot grant XP") end
 if d.last~=nil then
  only(d.last,{epoch=true,revision=true,owner=true,signature=true,accepted=true,code=true})
  assert(whole(d.last.epoch,1,d.epoch) and d.last.revision==d.revision and id(d.last.owner)
   and type(d.last.signature)=="string" and #d.last.signature<=16384 and type(d.last.accepted)=="boolean" and id(d.last.code))
 else assert(d.revision==0) end
 -- Revalidate the canonicalized result (migration may add default fields).
 return profileCopy(d)
end
-- A caller must explicitly attest both sources were checked and legacy writers
-- frozen. No assumed DockPets key; no deletion/overwrite of legacy records.
function P.migrate(snapshot,starter)
 assert(type(snapshot)=="table" and snapshot.legacyFrozen==true,"Legacy source freeze not established")
 only(snapshot,{legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=true,petPresent=true,dock=true,pet=true,citadelStatus=true})
 local archive=profileCopy(snapshot); archive.legacyFrozen=nil
 if not archive.dockPresent and archive.citadelStatus==nil then archive.citadelStatus="verified-never" end
 if archive.dockPresent and archive.citadelStatus==nil then archive.citadelStatus="unverified" end
 verifyArchive(archive)
 local marks={}
 if archive.citadelStatus=="verified-earned" then for i=1,9 do marks[tostring(i)]=true end end
 local d={version=P.Version,revision=0,epoch=0,lease={owner="",at=0,expires=0},dock=Ledger.read(if archive.dockPresent then profileCopy(archive.dock) else nil),
  pets=if archive.petPresent then readLegacyPet(archive.pet,starter) else Rules.read(nil,starter),archive=archive,citadel={marks=marks,awarded=archive.citadelStatus=="verified-earned",eligible=archive.citadelStatus=="verified-never"},obbyOrdinal=0}
 d.pets.dryRare=d.pets.dryRare or 0;d.pets.dryChase=d.pets.dryChase or 0
 return P.read(d,starter)
end
function P.acquire(old,starter,owner,expectedEpoch,now)
 assert(id(owner) and whole(expectedEpoch,0) and whole(now,0))
 local d=P.read(old,starter)
 if d.epoch~=expectedEpoch then
  -- Lost acquisition response: same owner, next generation, still active.
  return d
 end
 if d.lease.owner~="" and now<d.lease.expires then return d end
 if now<d.lease.at then return d end
 assert(d.epoch<MAX,"Fence exhausted")
 d.epoch+=1; d.lease={owner=owner,at=now,expires=now+P.LeaseSeconds}; d.obbyOrdinal=0
 return P.read(d,starter)
end
local schemas={
 bank={kind=true,time=true,physical=true,xp=true,seen=true,gold=true,stormMarks=true},
 xp={kind=true,time=true,xp=true},
 hatch={kind=true,time=true,egg=true,roll=true,variantRoll=true,eventTime=true},
 equipSlots={kind=true,time=true,slots=true},
 equip={kind=true,time=true,pet=true},
 fuse={kind=true,time=true,key=true},
 claim={kind=true,time=true,key=true},
 buy={kind=true,time=true,key=true},
 spin={kind=true,time=true,key=true,roll=true},
 prestige={kind=true,time=true,expectedPrestige=true,confirm=true},
 wearable={kind=true,time=true,slot=true,item=true},
 obby={kind=true,time=true,ordinal=true},
 renew={kind=true,time=true},
 release={kind=true,time=true},
}
local function signature(request)
 assert(type(request)=="table" and schemas[request.kind] and whole(request.time,0))
 only(request,schemas[request.kind])
 local _,s=clone(request,8192)
 assert(#s<=16384,"Request too large")
 return s
end
local function evidence(d)
 local gold=0
 for _,v in pairs(d.dock.gold) do if v then gold+=1 end end
 return {physical=d.dock.total,xp=d.dock.points,best=d.dock.best,gold=gold,crewPairs=0}
end
local function flags(dst,src)
 if src==nil then return end
 assert(type(src)=="table")
 for k,v in pairs(src) do
  assert(type(k)=="string" and string.match(k,"^[1-9]%d*$") and v==true,"Invalid bank album")
  dst[k]=true
 end
end
local function apply(d,catalog,req)
 local kind=req.kind
 local op={id="durable:"..d.epoch..":"..(d.revision+1),time=req.time}
 local accepted,code=true,"OK"
 assert(d.pets.receipts[op.id]==nil and d.pets.expedition.receipts[op.id]==nil,"Legacy receipt collision")
 if kind=="bank" then
  assert(whole(req.physical,1,6) and whole(req.xp,0,100000),"Invalid accepted bank")
  local award=Rules.bankAward(d.pets,req.physical,catalog.RescueTokens)
  award.id,award.time,award.kind=op.id,op.time,"earn"
  d.pets=Rules.apply(d.pets,catalog.StarterTokens,award)
  assert(d.pets.receipts[op.id]~=nil,"Bank award rejected")
  d.dock.total+=req.physical; d.dock.best=math.max(d.dock.best,req.physical); d.dock.points+=req.xp
  flags(d.dock.seen,req.seen); flags(d.dock.gold,req.gold)
  if req.stormMarks~=nil then
   assert(Permit.chainCount(d.pets.expedition)==3,"Stormglass permit missing")
   validateMarks(req.stormMarks); assert(countMarks(req.stormMarks)<=req.physical,"Unbanked Citadel marks")
   for i in pairs(req.stormMarks) do d.citadel.marks[i]=true end
   if d.citadel.eligible and not d.citadel.awarded and countMarks(d.citadel.marks)==9 then d.citadel.awarded=true; d.dock.points+=75; code="CITADEL_ONCE" end
  end
 elseif kind=="xp" then
  assert(whole(req.xp,1,100000),"Invalid accepted XP")
  d.dock.points+=req.xp
 elseif kind=="wearable" then
  assert(id(req.slot) and type(req.item)=="string" and #req.item<=128)
  d.pets,accepted=Rules.setWearable(d.pets,catalog.StarterTokens,req.slot,req.item)
  if not accepted then code="WEARABLE_DENIED" end
 elseif kind=="renew" or kind=="release" then
  -- Lease metadata is handled by commit.
 else
  if kind=="obby" then
   assert(whole(req.ordinal,1),"Invalid obby run")
   if req.ordinal<=d.obbyOrdinal then return false,"OBBY_RUN_REPLAY" end
   assert(req.ordinal==d.obbyOrdinal+1,"Out-of-order obby run")
   op.kind="obbyCredit";op.credited=350
  elseif kind=="hatch" then
   local egg
   for _,candidate in ipairs(catalog.Eggs) do if candidate.id==req.egg then egg=candidate;break end end
   assert(egg and whole(req.roll,1,10000) and whole(req.variantRoll,1,10000)
    and type(req.eventTime)=="number" and math.abs(req.eventTime-req.time)<=2,"Invalid trusted hatch")
   op.kind="hatch";op.cost=egg.cost;op.eggId=egg.id;op.roll=req.roll;op.variantRoll=req.variantRoll;op.eventTime=req.eventTime
   op.pool=egg.pool;op.pets=catalog.Pets;op.guarantee=catalog.Guarantee
  elseif kind=="equipSlots" then op.kind=kind;op.slots=req.slots
  elseif kind=="equip" then op.kind=kind;op.pet=req.pet
  elseif kind=="fuse" then op.kind=kind;op.key=req.key
  else
   op.kind="expedition";op.action=kind;op.evidence=evidence(d)
   op.key=req.key;op.roll=req.roll;op.expectedPrestige=req.expectedPrestige;op.confirm=req.confirm;op.pets=catalog.Pets
  end
  local reason
  d.pets,reason=Rules.apply(d.pets,catalog.StarterTokens,op)
  accepted=d.pets.receipts[op.id]~=nil
  if not accepted then code=if id(reason) then reason else "DENIED" end
  if accepted and kind=="obby" then d.obbyOrdinal=req.ordinal end
 end
 return accepted,code
end
-- One expected revision, one immutable operation. Exact immediate replay returns
-- the last committed outcome; older or stale-fenced requests never apply again.
function P.ack(d,owner,epoch,revision,request)
 if d.epoch~=epoch then return nil,"FENCED" end
 local last=d.last
 if last and last.epoch==epoch and last.owner==owner and last.revision==revision+1 then
  if last.signature~=signature(request) then return nil,"RECEIPT_MISMATCH" end
  return last.accepted,last.code
 end
 return nil,if revision+1<d.revision then "STALE_REVISION" else "NOT_COMMITTED"
end
function P.commit(old,catalog,owner,epoch,revision,request,now)
 assert(id(owner) and whole(epoch,1) and whole(revision,0) and whole(now,0))
 local sig=signature(request)
 local d=P.read(old,catalog.StarterTokens)
 if d.epoch~=epoch or d.lease.owner~=owner or now>=d.lease.expires or now<d.lease.at or d.revision~=revision then return d end
 assert(request.time>=d.lease.at and request.time<=now and d.revision<MAX,"Stale/future journal")
 local accepted,code=apply(d,catalog,request)
 -- The previous exact receipt is no longer needed after the next ordered
 -- request. Its full outcome was returned before a new request was allowed.
 -- Never remove finite expedition outcomes or original archived legacy data.
 if d.last then
  local previous="durable:"..d.last.epoch..":"..d.last.revision
  d.pets.receipts[previous]=nil;d.pets.signatures[previous]=nil
  d.pets.awards[previous]=nil;d.pets.awardDetails[previous]=nil
  d.pets.inventory.receipts[previous]=nil
 end
 d.revision+=1
 d.last={epoch=epoch,revision=d.revision,owner=owner,signature=sig,accepted=accepted,code=code}
 d.lease=if request.kind=="release" then {owner="",at=now,expires=0} else {owner=owner,at=now,expires=now+P.LeaseSeconds}
 return P.read(d,catalog.StarterTokens)
end
return table.freeze(P)
