--!nolint UnknownGlobal
-- Uninstalled factory. No DataStoreService lookup or runtime connection.
-- Tests inject a fake UpdateAsync-compatible store. Live adoption needs review.
local scriptRef=getfenv().script
local P=if scriptRef then require(game:GetService("ReplicatedStorage").Shared.PersistentProfile) else require("../shared/PersistentProfile")
local A={}
function A.new(store,catalog,freshNow)
 assert(type(store)=="table" and type(store.UpdateAsync)=="function","Explicit test adapter required")
 assert(type(freshNow)=="function","Explicit trusted test clock required")
 local api={}
 local function update(key,transform)
  assert(type(key)=="string" and #key>0 and #key<=128)
  for _=1,3 do
   local ok,value=pcall(function() return store:UpdateAsync(key,transform) end)
   if ok and value~=nil then
    local valid,record=pcall(P.read,value,catalog.StarterTokens)
    if valid then return record end
    return nil,"INVALID_PROFILE"
   end
  end
  -- Could have committed before transport failure. Never advance revision or
  -- reissue a fresh operation ID; resolve by exact retry/read under the fence.
  return nil,"AMBIGUOUS"
 end
 function api.migrate(key,snapshot)
  return update(key,function(old)
   if old~=nil then return P.read(old,catalog.StarterTokens) end
   return P.migrate(snapshot,catalog.StarterTokens)
  end)
 end
 function api.acquire(key,owner,expectedEpoch)
  -- Never capture caller time across a network retry; sample trusted time
  -- on every actual transform invocation, then again before returning a lease.
  local d,reason=update(key,function(old) return P.acquire(old,catalog.StarterTokens,owner,expectedEpoch,freshNow()) end)
  if not d then return nil,reason end
  local sampled,current=pcall(freshNow)
  if sampled and type(current)=="number" and current==current and math.abs(current)<1e13 and current%1==0
   and d.epoch==expectedEpoch+1 and d.lease.owner==owner
   and current>=d.lease.at and current<d.lease.expires then return d end
  -- A response on an expired/regressed clock is not admission proof.
  -- It may have committed a lease, but never authorize a release/write
  -- from a response whose ownership time cannot be established.
  return nil,"LEASE_UNAVAILABLE"
 end
 function api.commit(key,owner,epoch,revision,request)
  local d,reason=update(key,function(old) return P.commit(old,catalog,owner,epoch,revision,request,freshNow()) end)
  if not d then return nil,reason end
  local accepted,code=P.ack(d,owner,epoch,revision,request)
  if accepted==nil then return nil,code end
  return d,code,accepted
 end
 return table.freeze(api)
end
return table.freeze(A)
