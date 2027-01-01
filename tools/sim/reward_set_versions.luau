-- Actual PetRules source under a hypothetical private catalog extension.
-- This changes only the strict fixture's module context, never shipped S.List,
-- content, locations, client routes, DataStore flag or server configuration.
local function copy(x)
 if type(x)~="table" then return x end
 local out={} for k,v in pairs(x) do out[k]=copy(v) end return out
end
local function wire(x)
 if type(x)=="string" then return string.format("%q",x) end
 if type(x)=="number" or type(x)=="boolean" then return tostring(x) end
 assert(type(x)=="table")
 local out={"{"};for k,v in pairs(x) do table.insert(out,"["..wire(k).."]="..wire(v)..",") end
 table.insert(out,"}");return table.concat(out)
end
local function rejoin(K,d) return K.read(assert(loadstring("return "..wire(d)))(),40) end
local P=assert(loadstring(SRC.GameRewardPolicy))()
local function members(a,b,...)
 local ids={};for i=a,b do table.insert(ids,"secret:"..i) end
 for _,i in ipairs({...}) do table.insert(ids,"secret:"..i) end return ids
end
local function set(amount,needs) return {amount=amount,needs=needs} end
local catalog={};for i=1,21 do catalog["secret:"..i]=5 end
local registry={
 [1]={["secrets:starter"]=set(15,members(1,7)),["secrets:outer"]=set(15,members(8,12)),["secrets:all"]=set(40,members(1,15))},
 [2]={["secrets:starter"]=set(15,members(1,7,16)),["secrets:outer"]=set(15,members(8,12,17)),
      ["secrets:stormglass"]=set(15,members(13,13,18,19)),["secrets:embervault"]=set(15,members(14,14,20)),
      ["secrets:aurora"]=set(15,members(15,15,21)),["secrets:all"]=set(40,members(1,21))},
}
local future=P.build(catalog,registry,2)
-- Factory must clone/freeze historical membership. Corrupt caller-owned tables
-- after construction; the trusted policy cannot silently reinterpret history.
registry[1]["secrets:all"].needs[15]="secret:21";catalog["secret:1"]=999
registry[2]["secrets:all"].needs[21]="secret:1"
local ctx={cache={GameRewards=future}}
local f=assert(loadstring(SRC.PetRules,"PetRules"))
setfenv(f,envFor(ctx,"PetRules",shared.PetRules))
local K=f()
local old=LEGACY_REWARD_PROFILES
local full=K.read(copy(old.full),40)
assert(full.v==3 and full.tokens==210 and full.earnedSetVersions["secrets:all"]==1)
local seq=100
local function pay(d,source,value,amount)
 seq+=1;local tokens=d.tokens
 local op={id="future-"..seq,time=seq,kind="reward",source=source,value=value}
 local result,reason=K.apply(d,40,op)
 assert(result.tokens==tokens+amount,source.." wrong reward")
 assert(result.creditedDucks==d.creditedDucks and result.lifetimeCreditedDucks==d.lifetimeCreditedDucks and result.carryLevel==d.carryLevel)
 if amount==0 then assert(reason=="NO_NEW_REWARD" and not result.receipts[op.id]) else assert(result.receipts[op.id]) end
 return result
end
-- Old full payout is exactly once even after the future catalog grows.
full=pay(rejoin(K,full),"secrets:all",1,0)
for i=16,21 do full=pay(full,"secret:"..i,1,5) end
for _,source in ipairs({"secrets:starter","secrets:outer","secrets:all"}) do full=pay(full,source,1,0);assert(full.earnedSetVersions[source]==1) end
for _,zone in ipairs({"stormglass","embervault","aurora"}) do
 full=pay(full,"secrets:"..zone,1,15);assert(full.earnedSetVersions["secrets:"..zone]==2)
end
assert(full.tokens==285)
full=rejoin(K,full)
-- An earned new world set is not allowed to masquerade as a V1 set.
local forgedWorld=copy(full);forgedWorld.earnedSetVersions["secrets:stormglass"]=1
assert(not pcall(K.read,forgedWorld,40),"unknown historical world set accepted")
forgedWorld=copy(full);forgedWorld.earnedOnce["secret:18"]=nil
assert(not pcall(K.read,forgedWorld,40),"new world set missing exact member")
local invalidCatalog={}
for i=1,15 do invalidCatalog["secret:"..i]=5 end
local invalidRegistry={[1]={["secrets:all"]={amount=40,needs=members(1,14,14)}}}
assert(not pcall(P.build,invalidCatalog,invalidRegistry,1),"duplicate historical member accepted")

-- Legacy partial cannot claim an old unearned set with too few current
-- members, even after finding every one of the original fifteen bottles.
local partial=K.read(copy(old.partial),40)
for i=10,15 do partial=pay(partial,"secret:"..i,1,5) end
partial=pay(partial,"secrets:starter",1,0)
partial=pay(partial,"secrets:outer",1,0)
partial=pay(partial,"secrets:all",1,0)
assert(partial.earnedSetVersions["secrets:all"]==nil)
for i=16,20 do partial=pay(partial,"secret:"..i,1,5) end
partial=pay(partial,"secrets:outer",1,15)
assert(partial.earnedSetVersions["secrets:outer"]==2)
partial=pay(partial,"secrets:all",1,0)
partial=pay(partial,"secret:21",1,5)
partial=pay(partial,"secrets:all",1,40)
assert(partial.earnedSetVersions["secrets:all"]==2)
partial=rejoin(K,partial)
local before=partial.tokens
partial=pay(partial,"secrets:all",1,0);assert(partial.tokens==before)
-- V3 proof at version2 necessarily includes the extension member receipts.
for _,mutate in ipairs({
 function(d) d.earnedOnce["secret:21"]=nil end,
 function(d) d.earnedSetVersions["secrets:all"]=nil end,
 function(d) d.earnedSetVersions["secrets:all"]=3 end,
 function(d) d.earnedSetVersions["secrets:stormglass"]=1 end,
}) do local bad=copy(partial);mutate(bad);assert(not pcall(K.read,bad,40),"forged version accepted") end
local bad=copy(old.full);bad.earnedOnce["secret:16"]=5
assert(not pcall(K.read,bad,40),"future bottle cannot be legacy receipt")
bad=copy(old.full);bad.earnedOnce["secret:15"]=nil
assert(not pcall(K.read,bad,40),"legacy full missing old member")
local fake={id="forged",time=1,kind="reward",source="secrets:all",value=1,setVersion=1}
assert(not pcall(K.apply,partial,40,fake),"operation chose stale version")
-- Old game rewards and signatures are unchanged.
assert(partial.earnedOnce["game:dash"]==13 and partial.bestTimes["game:dash"]==59000 and partial.earnedOnce["game:echo"]==12)
partial=pay(partial,"game:dash",58001,0);partial=pay(partial,"game:dash",58000,3)
partial=pay(partial,"game:echo",4,0);partial=pay(partial,"game:echo",5,3)
assert(partial.bestTimes["game:dash"]==58000 and partial.earnedOnce["game:echo"]==15)
print("PASS hypothetical 15-to-21 actual PetRules: old full/partial preserve V1 set proof, new V2 requires 21, no duplicate payout, missing/unknown/stale selection denied, race/level unchanged")
local expandedCatalog={};for i=1,21 do expandedCatalog["secret:"..i]=5 end
local historic={["secrets:all"]=set(40,members(1,15)),["secrets:starter"]=set(15,members(1,7))}
local shrinking={["secrets:all"]=set(40,members(1,21)),["secrets:starter"]=set(15,members(1,2))}
assert(not pcall(P.build,expandedCatalog,{[1]=historic,[2]=shrinking},2),"later version shrank historical set")
local removed={["secrets:all"]=set(40,members(1,21))}
local restored={["secrets:all"]=set(40,members(1,21)),["secrets:starter"]=set(15,members(1,7,16))}
assert(not pcall(P.build,expandedCatalog,{[1]=historic,[2]=removed,[3]=restored},3),"intermediate removed historical set")
print("PASS additive membership rejects shrink and intermediate removal")
