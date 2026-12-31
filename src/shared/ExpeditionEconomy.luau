-- Pure earned-only expedition economy. No Roblox APIs, remote trust or persistence.
-- Duck Credits live in the existing PetRules wallet; XP, rescued ducks and egg tokens are separate.
local M={}
M.MaxPrestige=20
M.MaxOrdinaryMultiplierBps=20000
M.EventMultiplier=250
local MAX=1e13
local function whole(n,min,max)
 return type(n)=="number" and n>=min and n<=max and n%1==0
end
local function id(value)
 return type(value)=="string" and #value>0 and #value<=128
end
local function freezeList(list)
 for _,row in ipairs(list) do table.freeze(row) end
 return table.freeze(list)
end
M.Achievements=freezeList({
 {id="first_light",field="physical",need=3,gems=1},
 {id="fresh_paint",field="physical",need=12,gems=2},
 {id="warm_windows",field="physical",need=30,gems=3},
 {id="new_roof",field="physical",need=60,gems=4},
 {id="great_light",field="physical",need=100,gems=8},
 {id="long_voyage",field="physical",need=200,gems=10},
 {id="deep_water",field="physical",need=400,gems=14},
 {id="storm_veteran",field="physical",need=800,gems=18},
 {id="harbor_legacy",field="physical",need=1600,gems=25},
 {id="full_flock",field="best",need=6,gems=2},
 {id="first_golden",field="gold",need=1,gems=3},
 {id="gold_album",field="gold",need=8,gems=8},
 {id="crew_pair",field="crewPairs",need=1,gems=2},
})
M.Catalog=freezeList({
 {id="signal_pin",name="Signal Pin",kind="gear",currency="credits",cost=15,physical=3,prestige=0,intended="Optional personal compass pulse toward the harbor; standard cues remain free"},
 {id="wave_lantern",name="Wave Lantern",kind="gear",currency="credits",cost=35,physical=12,prestige=0,intended="Optional personal lantern for dusk readability; no hazard advantage"},
 {id="crew_pennant",name="Crew Pennant",kind="gear",currency="credits",cost=70,physical=30,prestige=0,intended="Equip a personal banner visible at the rescue dock"},
 {id="outer_permit",name="Outer Harbor Permit",kind="route",currency="credits",cost=120,physical=100,prestige=0,intended="Stormglass gate certificate 1 of 3; Outer Harbor travel stays free"},
 {id="breakwater_permit",name="Breakwater Permit",kind="route",currency="credits",cost=450,physical=200,prestige=0,requires="outer_permit",intended="Stormglass gate certificate 2 of 3; requires Outer Harbor Permit"},
 {id="tempest_permit",name="Tempest Permit",kind="route",currency="credits",cost=1200,physical=400,prestige=1,requires="breakwater_permit",intended="Stormglass gate certificate 3 of 3; gate also requires earned progression"},
 {id="eclipse_permit",name="Eclipse Permit",kind="route",currency="credits",cost=4000,physical=800,prestige=2,requires="tempest_permit",intended="Unlock final night expedition route once built"},
 {id="copper_trail",name="Copper Trail",kind="cosmetic",currency="gems",cost=5,physical=12,prestige=0},
 {id="cobalt_badge",name="Cobalt Badge",kind="cosmetic",currency="gems",cost=8,physical=30,prestige=0},
 {id="solar_trail",name="Solar Trail",kind="cosmetic",currency="gems",cost=15,physical=100,prestige=0},
 {id="prism_crest",name="Prism Crest",kind="cosmetic",currency="gems",cost=25,physical=400,prestige=2},
})
M.WheelEntitlements=freezeList({{id="voyage_30",physical=30},{id="voyage_100",physical=100},{id="voyage_300",physical=300},{id="voyage_800",physical=800}})
M.WheelAccessory=table.freeze({id="beacon_charm",name="Beacon Charm",kind="accessory",intended="Wearable lighthouse-shaped charm; future cosmetic model"})
M.WheelRewards=freezeList({
 {kind="gems",gems=1,weight=4000},
 {kind="gems",gems=2,weight=3000},
 {kind="accessory",item=M.WheelAccessory.id,fallbackGems=3,weight=2000},
 {kind="pet",species="comet",name="Comet Duck",rarity="Rare",variant="Normal",tier="Normal",count=1,weight=800},
 {kind="pet",species="jackal",name="Redline Jackal",rarity="Mythic",variant="Normal",tier="Normal",count=1,weight=200},
})
local achievementById,catalogById,spinById={},{},{}
for _,a in ipairs(M.Achievements) do achievementById[a.id]=a end
for _,item in ipairs(M.Catalog) do catalogById[item.id]=item end
for _,item in ipairs(M.WheelEntitlements) do spinById[item.id]=item end
function M.wheelPrize(roll)
 assert(whole(roll,1,10000),"Invalid server wheel roll")
 local cumulative=0
 for _,reward in ipairs(M.WheelRewards) do cumulative+=reward.weight; if roll<=cumulative then return reward end end
 error("Invalid wheel table")
end
function M.prestigeGemReward(nextPrestige)
 assert(whole(nextPrestige,1,M.MaxPrestige))
 return 5+2*nextPrestige
end
function M.voyageRequirement(prestige)
 assert(whole(prestige,0,M.MaxPrestige))
 return if prestige==M.MaxPrestige then nil else 100+50*prestige
end
function M.ordinaryMultiplierBps(prestige)
 assert(whole(prestige,0,M.MaxPrestige))
 return math.min(M.MaxOrdinaryMultiplierBps,10000+1000*prestige)
end
local function validateEvidence(e)
 -- This evidence must be produced by the server from accepted physical rescues, not a remote payload.
 assert(type(e)=="table" and whole(e.physical,0,MAX-1) and whole(e.xp,0,MAX-1)
  and whole(e.best,0,120) and whole(e.gold,0,8) and whole(e.crewPairs,0,MAX-1),"Invalid server evidence")
end
function M.read(old)
 if old==nil then return {version=1,prestige=0,baselinePhysical=0,gems=0,creditCarryBps=0,claimed={},owned={},accessories={},spun={},receipts={}} end
 assert(type(old)=="table" and old.version==1 and whole(old.prestige,0,M.MaxPrestige)
  and whole(old.baselinePhysical,0,MAX-1) and whole(old.gems,0,MAX-1)
  and whole(old.creditCarryBps,0,9999) and type(old.claimed)=="table" and type(old.owned)=="table" and type(old.accessories)=="table" and type(old.spun)=="table" and type(old.receipts)=="table","Invalid expedition profile")
 local minimumBaseline=0
 for p=0,old.prestige-1 do minimumBaseline+=M.voyageRequirement(p) end
 assert(old.baselinePhysical>=minimumBaseline and (old.prestige>0 or old.baselinePhysical==0),"Invalid voyage baseline")
 local earned,spent=0,0
 for index=1,old.prestige do earned+=M.prestigeGemReward(index) end
 for name,value in pairs(old.claimed) do
  assert(value==true and achievementById[name],"Invalid achievement")
  earned+=achievementById[name].gems
 end
 for name,value in pairs(old.owned) do
  local o=catalogById[name]
  assert(value==true and o and (not o.requires or old.owned[o.requires]) and old.prestige>=o.prestige,"Invalid item")
  if o.currency=="gems" then spent+=o.cost end
 end
 local accessoryHits=0
 for key,roll in pairs(old.spun) do
  assert(spinById[key],"Invalid spin")
  local prize=M.wheelPrize(roll)
  if prize.kind=="gems" then earned+=prize.gems
  elseif prize.kind=="accessory" then accessoryHits+=1 end
 end
 for key,value in pairs(old.accessories) do assert(key==M.WheelAccessory.id and value==true,"Invalid accessory") end
 assert((old.accessories[M.WheelAccessory.id]==true)==(accessoryHits>0),"Accessory ledger mismatch")
 earned+=math.max(0,accessoryHits-1)*3
 assert(earned-spent==old.gems,"Gem ledger mismatch")
 local receipts={}
 local count=0
 local outcomes={}
 local accessoryGrants,accessoryFallbacks=0,0
 for opId,receipt in pairs(old.receipts) do
  count+=1
  assert(count<=#M.Catalog+#M.Achievements+#M.WheelEntitlements+M.MaxPrestige and id(opId) and type(receipt)=="table","Invalid receipts")
  local key=receipt.key
  assert(type(receipt.kind)=="string" and type(key)=="string" and type(receipt.signature)=="string" and not outcomes[receipt.signature],"Invalid receipt")
  if receipt.kind=="claim" then
   assert(achievementById[key] and old.claimed[key] and receipt.currency=="gems" and receipt.amount==achievementById[key].gems and receipt.signature=="claim:"..key)
  elseif receipt.kind=="buy" then
   assert(catalogById[key] and old.owned[key] and receipt.currency==catalogById[key].currency and receipt.amount==catalogById[key].cost and receipt.signature=="buy:"..key)
  elseif receipt.kind=="spin" then
   assert(spinById[key] and old.spun[key]==receipt.roll and receipt.signature=="spin:"..key..":"..tostring(receipt.roll))
   local prize=M.wheelPrize(receipt.roll)
   if prize.kind=="gems" then
    assert(receipt.currency=="gems" and receipt.amount==prize.gems and receipt.item==nil and receipt.species==nil)
   elseif prize.kind=="accessory" then
    assert(receipt.item==prize.item)
    if receipt.currency=="accessory" then
     assert(receipt.amount==1 and receipt.fallback==nil); accessoryGrants+=1
    else
     assert(receipt.currency=="gems" and receipt.amount==prize.fallbackGems and receipt.fallback==true); accessoryFallbacks+=1
    end
   else
    assert(receipt.currency=="pet" and receipt.amount==prize.count and receipt.species==prize.species and receipt.variant==prize.variant and receipt.tier==prize.tier)
   end
  elseif receipt.kind=="prestige" then
   local n=tonumber(key)
   assert(whole(n,1,old.prestige) and tostring(n)==key and receipt.currency=="gems" and receipt.amount==M.prestigeGemReward(n) and receipt.signature=="prestige:"..tostring(n-1))
  else error("Unknown receipt") end
  outcomes[receipt.signature]=true
  receipts[opId]=table.clone(receipt)
 end
 -- Only finite one-time purchases, claims and prestige can succeed. Require one receipt per result.
 local expected=old.prestige
 for name in pairs(old.claimed) do expected+=1; assert(outcomes["claim:"..name],"Missing achievement receipt") end
 for name in pairs(old.owned) do expected+=1; assert(outcomes["buy:"..name],"Missing purchase receipt") end
 for name,roll in pairs(old.spun) do expected+=1; assert(outcomes["spin:"..name..":"..tostring(roll)],"Missing spin receipt") end
 for i=0,old.prestige-1 do assert(outcomes["prestige:"..tostring(i)],"Missing prestige receipt") end
 assert(count==expected)
 assert(accessoryGrants==(if accessoryHits>0 then 1 else 0) and accessoryFallbacks==math.max(0,accessoryHits-1),"Accessory receipt mismatch")
 return {version=1,prestige=old.prestige,baselinePhysical=old.baselinePhysical,gems=old.gems,creditCarryBps=old.creditCarryBps,
  claimed=table.clone(old.claimed),owned=table.clone(old.owned),accessories=table.clone(old.accessories),spun=table.clone(old.spun),receipts=receipts}
end
function M.voyage(state,evidence)
 validateEvidence(evidence)
 assert(evidence.physical>=state.baselinePhysical,"Regressing physical total")
 local required=M.voyageRequirement(state.prestige)
 local banked=evidence.physical-state.baselinePhysical
 return {prestige=state.prestige,banked=banked,required=required,
  remaining=if required then math.max(0,required-banked) else 0,
  eligible=required~=nil and banked>=required, capped=required==nil,
  nextGems=if required then M.prestigeGemReward(state.prestige+1) else 0,
  multiplierBps=M.ordinaryMultiplierBps(state.prestige)}
end
-- Do not call as a standalone grant; apply delta and returned carry with the existing PetRules bank receipt.
-- Exact basis-point carry preserves fractional credit across all banks. An event perk applies x250 once and overrides ordinary prestige.
function M.creditAward(state,physical,eventMultiplier,speciesBps)
 assert(whole(physical,1,1000000) and (eventMultiplier==1 or eventMultiplier==M.EventMultiplier),"Invalid bank")
 assert(whole(state.creditCarryBps,0,9999))
 -- Legacy pure callers omit speciesBps. New bank receipts use bounded exact basis points.
 speciesBps=speciesBps or 10000
 assert(whole(speciesBps,10000,1200000000) and speciesBps%500==0 and (speciesBps==10000 or physical<=120),"Invalid species snapshot")
 local factor=if eventMultiplier==M.EventMultiplier then speciesBps*M.EventMultiplier else speciesBps*M.ordinaryMultiplierBps(state.prestige)/10000
 local units=physical*factor+state.creditCarryBps
 assert(units<9e15 and units%1==0,"Unsafe credited duck arithmetic")
 return math.floor(units/10000),units%10000
end
-- The external duck wallet and expedition state must commit together in ONE existing pet-profile transaction.
-- Request operation IDs come from the server; amounts, prices and evidence never come from a client.
-- Fifth return value: true only for NEW accepted receipt, false for an exact replay. Apply external pet intent only when true, atomically.
function M.apply(old,credits,request,evidence)
 assert(whole(credits,0,MAX-1) and type(request)=="table" and id(request.id),"Invalid expedition operation")
 validateEvidence(evidence)
 local d=M.read(old)
 assert(evidence.physical>=d.baselinePhysical,"Regressing physical total")
 local kind,key,signature=request.kind,request.key,nil
 if kind=="claim" or kind=="buy" then
  assert(id(key),"Invalid selection")
  if (kind=="claim" and not achievementById[key]) or (kind=="buy" and not catalogById[key]) then return d,credits,nil,"UNKNOWN_SELECTION" end
  signature=kind..":"..key
 elseif kind=="spin" then
  if not id(key) or not spinById[key] or not whole(request.roll,1,10000) then return d,credits,nil,"INVALID_SPIN" end
  signature="spin:"..key..":"..tostring(request.roll)
 elseif kind=="prestige" then
  if request.confirm~=true or not whole(request.expectedPrestige,0,M.MaxPrestige) then return d,credits,nil,"CONFIRM_REQUIRED" end
  signature="prestige:"..tostring(request.expectedPrestige)
 else return d,credits,nil,"UNKNOWN_OPERATION" end
 local previous=d.receipts[request.id]
 if previous then
  if previous.signature~=signature then return d,credits,nil,"RECEIPT_MISMATCH" end
  return d,credits,table.clone(previous),nil,false
 end
 local receipt
 if kind=="claim" then
  local a=achievementById[key]
  if d.claimed[key] then return d,credits,nil,"ALREADY_CLAIMED" end
  if evidence[a.field]<a.need then return d,credits,nil,"NOT_EARNED" end
  d.claimed[key]=true; d.gems+=a.gems
  receipt={kind=kind,key=key,signature=signature,currency="gems",amount=a.gems}
 elseif kind=="buy" then
  local item=catalogById[key]
  if d.owned[key] then return d,credits,nil,"ALREADY_OWNED" end
  if evidence.physical<item.physical or d.prestige<item.prestige or (item.requires and not d.owned[item.requires]) then return d,credits,nil,"LOCKED" end
  local balance=if item.currency=="credits" then credits else d.gems
  if balance<item.cost then return d,credits,nil,"INSUFFICIENT" end
  if item.currency=="credits" then credits-=item.cost else d.gems-=item.cost end
  d.owned[key]=true
  receipt={kind=kind,key=key,signature=signature,currency=item.currency,amount=item.cost}
 elseif kind=="spin" then
  if d.spun[key] then return d,credits,nil,"ALREADY_SPUN" end
  if evidence.physical<spinById[key].physical then return d,credits,nil,"NOT_EARNED" end
  local reward=M.wheelPrize(request.roll)
  d.spun[key]=request.roll
  receipt={kind=kind,key=key,signature=signature,roll=request.roll}
  if reward.kind=="gems" then
   d.gems+=reward.gems; receipt.currency="gems"; receipt.amount=reward.gems
  elseif reward.kind=="accessory" then
   receipt.item=reward.item
   if d.accessories[reward.item] then
    d.gems+=reward.fallbackGems; receipt.currency="gems"; receipt.amount=reward.fallbackGems; receipt.fallback=true
   else
    d.accessories[reward.item]=true; receipt.currency="accessory"; receipt.amount=1
   end
  else
   -- Intent only. Apply exactly once with PetInventory inside the same future transaction, or abort both.
   receipt.currency="pet"; receipt.amount=reward.count; receipt.species=reward.species; receipt.variant=reward.variant; receipt.tier=reward.tier
  end
 else
  if request.expectedPrestige~=d.prestige then return d,credits,nil,"STALE_PRESTIGE" end
  local quote=M.voyage(d,evidence)
  if not quote.eligible then return d,credits,nil,if quote.capped then "MAX_PRESTIGE" else "NOT_EARNED" end
  d.prestige+=1; d.baselinePhysical=evidence.physical
  local reward=M.prestigeGemReward(d.prestige)
  d.gems+=reward
  receipt={kind="prestige",key=tostring(d.prestige),signature=signature,currency="gems",amount=reward}
 end
 d.receipts[request.id]=table.clone(receipt)
 return M.read(d),credits,receipt,nil,true
end
return table.freeze(M)
