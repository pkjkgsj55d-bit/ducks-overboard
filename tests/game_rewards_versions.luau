-- Exact historical PetRules serialized V2 fixture, not a hand-written
-- invented format. Profile V3 migration must preserve all existing values.
local K=require("../src/shared/PetRules")
local G=require("../src/shared/GameRewards")
local Old=require("./fixtures/reward_profiles_v2")
local function copy(x)
    if type(x)~="table" then return x end
    local r={} for k,v in pairs(x) do r[k]=copy(v) end return r
end
local function equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
for _,legacy in pairs(Old) do
    assert(legacy.v==2 and legacy.earnedSetVersions==nil and legacy.inventory.version==2)
    local upgraded=K.read(copy(legacy),40)
    assert(upgraded.v==3 and upgraded.inventory.version==2 and upgraded.earnedSetVersions["secrets:starter"]==1)
    local expected=copy(legacy); expected.v=3; expected.earnedSetVersions=upgraded.earnedSetVersions
    assert(equal(upgraded,expected),"migration altered old profile")
    assert(equal(K.read(copy(upgraded),40),upgraded),"new serialized re-read altered values")
    assert(K.apply(upgraded,40,{id="legacy-1",time=100,kind="reward",source="game:dash",value=60000}).tokens==upgraded.tokens)
    assert(not pcall(K.apply,upgraded,40,{id="legacy-1",time=100,kind="reward",source="game:dash",value=59000}))
    local cleaned=copy(upgraded);cleaned.receipts={};cleaned.signatures={}
    local replay,why=K.apply(cleaned,40,{id="expired-set-replay",time=100,kind="reward",source="secrets:starter",value=1})
    assert(why=="NO_NEW_REWARD" and replay.tokens==cleaned.tokens and not replay.receipts["expired-set-replay"])
end
local full=K.read(copy(Old.full),40)
assert(full.earnedSetVersions["secrets:all"]==1 and full.earnedSetVersions["secrets:outer"]==1 and full.tokens==210)
local partial=K.read(copy(Old.partial),40)
assert(partial.tokens==125 and partial.earnedSetVersions["secrets:outer"]==nil and partial.earnedSetVersions["secrets:all"]==nil)
local bads={
    function(x) x.earnedSetVersions=nil end,
    function(x) x.earnedSetVersions["secrets:all"]=nil end,
    function(x) x.earnedSetVersions["secrets:all"]=2 end,
    function(x) x.earnedSetVersions["secrets:all"]=1.5 end,
    function(x) x.earnedSetVersions["secret:1"]=1 end,
    function(x) x.earnedSetVersions["secrets:unknown"]=1 end,
    function(x) x.earnedOnce["secret:15"]=nil end,
    function(x) x.earnedOnce["secret:15"]=6 end,
    function(x) x.earnedOnce["secrets:all"]=nil end,
    function(x) x.v=2 end,
}
for _,bad in ipairs(bads) do local x=copy(full);bad(x);assert(not pcall(K.read,x,40),"malformed proof accepted") end
local badLegacy=copy(Old.full);badLegacy.earnedOnce["secret:15"]=nil
assert(not pcall(K.read,badLegacy,40),"unproven legacy full accepted")
local noReward=K.read(nil,40);assert(noReward.v==3 and next(noReward.earnedSetVersions)==nil)
for _,field in ipairs({"setVersion","version","earnedSetVersions"}) do
    local op={id="forge",time=1,kind="reward",source="secrets:all",value=1};op[field]=1
    assert(not pcall(K.apply,full,40,op),"caller version accepted")
end
local new=K.read(nil,40)
for i=1,15 do new=K.apply(new,40,{id="new-"..i,time=i,kind="reward",source="secret:"..i,value=1}) end
new=K.apply(new,40,{id="new-set",time=20,kind="reward",source="secrets:all",value=1})
assert(new.earnedSetVersions["secrets:all"]==1 and new.earnedOnce["secrets:all"]==40 and new.tokens==155)
print("PASS exact historical V2 partial/full data, V3 migration/copy/replay, mandatory set versions and new current proof; inventory stays V2")
-- Retained signed success and durable logical ledger are complementary.
-- A deleted/empty V3 paid ledger cannot pay the same physical discovery twice.
local signed=K.apply(K.read(nil,40),40,{id="one-bottle",time=1,kind="reward",source="secret:1",value=1})
assert(signed.tokens==45 and signed.signatures["one-bottle"]=="reward:secret:1:1")
for _,mutate in ipairs({
    function(d) d.earnedOnce=nil end,
    function(d) d.earnedOnce={} end,
    function(d) d.bestTimes=nil end,
    function(d) d.signatures=nil end,
    function(d) d.earnedOnce["secret:1"]=nil end,
    function(d) d.receipts["fake-second"]=2;d.signatures["fake-second"]="reward:secret:1:1" end,
    function(d) d.signatures["one-bottle"]="reward:secret:1:01" end,
}) do
    local bad=copy(signed);mutate(bad)
    assert(not pcall(K.read,bad,40),"contradictory V3 discovery accepted")
    assert(not pcall(K.apply,bad,40,{id="second-op",time=2,kind="reward",source="secret:1",value=1}))
end
for _,mutate in ipairs({
    function(d) d.earnedOnce["secrets:all"]=nil;d.earnedSetVersions["secrets:all"]=nil end,
    function(d) d.earnedOnce["game:dash"]=10 end, -- two retained signed race successes
    function(d) d.bestTimes["game:dash"]=60000 end,
    function(d) d.earnedOnce["game:echo"]=3 end,
    function(d) d.earnedOnce["game:echo"]=nil end,
    function(d) d.receipts["fake-race"]=2;d.signatures["fake-race"]="reward:game:dash:59000" end,
    function(d) d.receipts["fake-level"]=2;d.signatures["fake-level"]="reward:game:echo:4" end,
}) do local broken=copy(full);mutate(broken);assert(not pcall(K.read,broken,40),"retained reward contradiction accepted") end
-- Legacy profiles without any signed reward history may omit these maps.
-- Legacy unsigned operations and legitimate receipt expiry remain valid.
local emptyLegacy={v=1,tokens=40,owned={},equipped="",receipts={}}
assert(K.read(emptyLegacy,40).tokens==40)
local unsigned=copy(Old.full);unsigned.signatures=nil
local upgradedUnsigned=K.read(unsigned,40)
assert(upgradedUnsigned.tokens==210 and next(upgradedUnsigned.signatures)==nil and K.read(upgradedUnsigned,40).tokens==210)
local trimmed=copy(full);trimmed.receipts={};trimmed.signatures={}
assert(K.read(trimmed,40).tokens==210)
local repeatSet,reason=K.apply(trimmed,40,{id="after-old-trim",time=100,kind="reward",source="secrets:all",value=1})
assert(reason=="NO_NEW_REWARD" and repeatSet.tokens==210)
local contradiction=copy(Old.full);contradiction.earnedOnce=nil
assert(not pcall(K.read,contradiction,40),"legacy retained reward receipt missing paid ledger accepted")
print("PASS mandatory current ledgers, retained successful receipt consistency, no duplicate payout; old unsigned and trimmed receipt histories preserved")
