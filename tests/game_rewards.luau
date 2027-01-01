local K=require("../src/shared/PetRules")
local G=require("../src/shared/GameRewards")
local S=require("../src/shared/Secrets")
local M=require("../src/shared/MapExpansionPolicy")
local d=K.read(nil,40)
local function copy(x)
    if type(x)~="table" then return x end
    local out={} for k,v in pairs(x) do out[k]=copy(v) end return out
end
local function serialize(x)
    local kind=type(x)
    if kind=="string" then return string.format("%q",x) end
    if kind=="number" or kind=="boolean" or kind=="nil" then return tostring(x) end
    assert(kind=="table")
    local out={"{"}
    for k,v in pairs(x) do table.insert(out,"["..serialize(k).."]="..serialize(v)..",") end
    table.insert(out,"}")
    return table.concat(out)
end
local function rehydrate(profile)
    local bytes=serialize(profile)
    local plain=assert(loadstring("return "..bytes))()
    assert(plain~=profile and plain.receipts~=profile.receipts and plain.earnedOnce~=profile.earnedOnce)
    return K.read(plain,40)
end
local seq=0
local function award(profile,source,value,want,id)
    seq+=1
    id=id or "test-"..seq
    local before=profile.tokens
    local after,why=K.apply(profile,40,{id=id,time=seq,kind="reward",source=source,value=value})
    assert(after.tokens==before+want,"incorrect reward "..source..":"..tostring(value))
    assert(after.creditedDucks==profile.creditedDucks and after.lifetimeCreditedDucks==profile.lifetimeCreditedDucks and after.carryLevel==profile.carryLevel)
    if want==0 then assert(why=="NO_NEW_REWARD" and not after.receipts[id]) else assert(after.receipts[id]) end
    return after,id
end
d=award(d,"game:dash",60000,10,"race-first")
d=K.read(copy(d),40)
for _,t in ipairs({90000,60000,59001}) do d=award(d,"game:dash",t,0) end
d=award(d,"game:dash",59000,3,"race-improvement")
assert(d.bestTimes["game:dash"]==59000)
local rejoin=rehydrate(d)
local replay=K.apply(rejoin,40,{id="race-improvement",time=100,kind="reward",source="game:dash",value=59000})
assert(replay.tokens==rejoin.tokens)
assert(not pcall(K.apply,rejoin,40,{id="race-improvement",time=100,kind="reward",source="game:dash",value=58000}))
rejoin.receipts={} rejoin.signatures={}
d=award(K.read(copy(rejoin),40),"game:dash",59000,0)
for i=1,7 do d=award(d,"game:dash",59000-i*1000,3) end
d=award(d,"game:dash",51000,2)
d=award(d,"game:dash",50000,0)
assert(d.earnedOnce["game:dash"]==36 and d.bestTimes["game:dash"]==51000)
d=award(d,"game:echo",4,12) d=award(K.read(copy(d),40),"game:echo",4,0)
d=award(d,"game:echo",3,0) d=award(d,"game:echo",5,3) d=award(d,"game:echo",12,21) d=award(d,"game:echo",99,0)
d=award(d,"secrets:all",1,0) d=award(d,"secrets:starter",1,0)
local s=S.new()
for i,b in ipairs(S.List) do
    assert(M.onWalkable(b.zone,b.x,b.z) and S.at(s,b.zone,b.x,b.z)==i)
    d=award(d,S.source(i),1,S.Each)
    d=award(K.read(copy(d),40),S.source(i),1,0)
    assert(S.take(s,i) and not S.take(s,i))
end
assert(#S.sets(s)==3)
d=award(d,"secrets:starter",1,15) d=award(d,"secrets:outer",1,15) d=award(d,"secrets:all",1,40)
d=award(rehydrate(d),"secrets:all",1,0)
assert(d.tokens==40+36+36+15*5+15+15+40)
for _,bad in ipairs({{source="arbitrary",value=1},{source="game:dash",value=0},{source="game:dash",value=10.5},{source="secret:1",value=2},{source="game:echo",value=1,amount=1000}}) do
    bad.id="malformed";bad.time=1;bad.kind="reward";assert(not pcall(K.apply,d,40,bad))
end
for _,bad in ipairs({{earnedOnce={["secret:1"]=6}},{earnedOnce={["secrets:all"]=40}},{earnedOnce={["game:dash"]=10}},{bestTimes={["game:dash"]=9000}},{earnedOnce={["game:echo"]=17}}}) do
    local broken=copy(K.read(nil,40))
    for k,v in pairs(bad) do broken[k]=v end
    assert(not pcall(K.read,broken,40))
end
print("PASS atomic reward caps, exact 1000ms, 999ms/old/replayed denied, profile serialized rejoin, receipt mismatch, set prerequisites, unchanged credits")
