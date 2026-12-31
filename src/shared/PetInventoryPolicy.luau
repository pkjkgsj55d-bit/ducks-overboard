-- Pure inventory policy. Persistence/server hooks intentionally separate.
local M={}
M.MaxSlots=4
M.FusionCost=3
M.DefaultVariant="Normal"
local tiers={"Normal","Gold","Diamond","Prismatic"}
local nextTier={Normal="Gold",Gold="Diamond",Diamond="Prismatic"}
local validTier={Normal=true,Gold=true,Diamond=true,Prismatic=true}
local function identifier(value)
 return type(value)=="string" and #value>0 and #value<=128
end
local function count(value)
 return type(value)=="number" and value>=1 and value<1e13 and value%1==0
end
function M.key(species,variant,tier)
 assert(identifier(species) and identifier(variant) and validTier[tier],"Invalid stack identity")
 -- Length prefixes distinguish arbitrary identifiers, including separators.
 return tostring(#species)..":"..species..tostring(#variant)..":"..variant..tier
end
local function slotsValid(stacks,slots)
 if type(slots)~="table" then return false,"INVALID_SLOTS" end
 local n=0
 for i in pairs(slots) do
  if type(i)~="number" or i%1~=0 or i<1 or i>M.MaxSlots then return false,"INVALID_SLOTS" end
  n+=1
 end
 if n>M.MaxSlots then return false,"INVALID_SLOTS" end
 local equipped={}
 for i=1,n do
  local key=slots[i]
  if type(key)~="string" or not stacks[key] then return false,"NOT_OWNED" end
  equipped[key]=(equipped[key] or 0)+1
  if equipped[key]>stacks[key].count then return false,"NOT_ENOUGH_COPIES" end
 end
 return true
end
function M.validate(state)
 assert(type(state)=="table" and state.version==2 and type(state.stacks)=="table" and type(state.receipts)=="table","Invalid inventory")
 for key,stack in pairs(state.stacks) do
  assert(type(stack)=="table" and count(stack.count) and key==M.key(stack.species,stack.variant,stack.tier),"Invalid stack")
 end
 assert(slotsValid(state.stacks,state.slots))
 for id,receipt in pairs(state.receipts) do
  assert(identifier(id) and type(receipt)=="table" and receipt.kind=="fusion","Invalid receipt")
  assert(identifier(receipt.species) and identifier(receipt.variant) and nextTier[receipt.fromTier]==receipt.toTier and receipt.toTier~=nil,"Invalid receipt tiers")
  assert(receipt.inputKey==M.key(receipt.species,receipt.variant,receipt.fromTier) and receipt.outputKey==M.key(receipt.species,receipt.variant,receipt.toTier),"Invalid receipt keys")
  assert(receipt.consumed==M.FusionCost and receipt.produced==1,"Invalid receipt amounts")
 end
 return true
end
local function copy(state)
 local result={version=2,stacks={},slots=table.clone(state.slots),receipts={}}
 for key,stack in pairs(state.stacks) do result.stacks[key]=table.clone(stack) end
 for key,receipt in pairs(state.receipts) do result.receipts[key]=table.clone(receipt) end
 return result
end
function M.migrate(legacy)
 local result={version=2,stacks={},slots={},receipts={}}
 if legacy==nil then return result end
 if legacy.version==2 then M.validate(legacy); return copy(legacy) end
 assert(type(legacy)=="table" and type(legacy.owned)=="table" and type(legacy.equipped)=="string","Invalid legacy inventory")
 for species,value in pairs(legacy.owned) do
  assert(identifier(species),"Invalid legacy species")
  local n=if value==true then 1 elseif value==false then 0 else value
  assert(n==0 or count(n),"Invalid legacy count")
  if n>0 then
   result.stacks[M.key(species,M.DefaultVariant,"Normal")]={species=species,variant=M.DefaultVariant,tier="Normal",count=n}
  end
 end
 if legacy.equipped~="" then
  local key=M.key(legacy.equipped,M.DefaultVariant,"Normal")
  assert(result.stacks[key],"Legacy equipment is not owned")
  result.slots={key}
 end
 return result
end
function M.equippedCount(state,key)
 local n=0
 for _,slot in ipairs(state.slots) do if slot==key then n+=1 end end
 return n
end
function M.freeCount(state,key)
 local stack=state.stacks[key]
 return if stack then stack.count-M.equippedCount(state,key) else 0
end
-- Atomic whole-loadout replacement, no duplication or consumption.
function M.equip(state,slots)
 M.validate(state)
 local ok,reason=slotsValid(state.stacks,slots)
 if not ok then return state,false,reason end
 local result=copy(state)
 result.slots=table.clone(slots)
 return result,true,nil
end
-- Server generates opId; input key must be validated against current durable state.
-- An exact replay returns the original receipt without consuming again.
function M.fuse(state,inputKey,opId)
 M.validate(state)
 assert(identifier(opId) and type(inputKey)=="string","Invalid fusion operation")
 local prior=state.receipts[opId]
 if prior then
  if prior.inputKey~=inputKey then return state,nil,"RECEIPT_MISMATCH" end
  return state,table.clone(prior),nil
 end
 local source=state.stacks[inputKey]
 if not source then return state,nil,"NOT_OWNED" end
 local targetTier=nextTier[source.tier]
 if not targetTier then return state,nil,"MAX_TIER" end
 if M.freeCount(state,inputKey)<M.FusionCost then return state,nil,"NOT_ENOUGH_UNEQUIPPED" end
 local outputKey=M.key(source.species,source.variant,targetTier)
 local target=state.stacks[outputKey]
 if target and not count(target.count+1) then return state,nil,"STACK_LIMIT" end
 local result=copy(state)
 local input=result.stacks[inputKey]
 input.count-=M.FusionCost
 if input.count==0 then result.stacks[inputKey]=nil end
 if target then result.stacks[outputKey].count+=1 else
  result.stacks[outputKey]={species=source.species,variant=source.variant,tier=targetTier,count=1}
 end
 local receipt={kind="fusion",species=source.species,variant=source.variant,fromTier=source.tier,toTier=targetTier,
  inputKey=inputKey,outputKey=outputKey,consumed=M.FusionCost,produced=1}
 result.receipts[opId]=table.clone(receipt)
 M.validate(result)
 return result,receipt,nil
end
function M.tiers() return table.clone(tiers) end
return M
