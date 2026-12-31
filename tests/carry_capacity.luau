local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local Carry=require("../src/shared/CarryCapacity")
local I=require("../src/shared/PetInventoryPolicy")
local X=require("../src/shared/ExpeditionEconomy")
local O=require("../src/shared/OuterRescueRoute")
local S=require("../src/shared/StormglassRescueRoute")
local n=0
local function eq(a,b,label) n+=1; assert(a==b,label..": "..tostring(a).." ~= "..tostring(b)) end
local rarities={common="Common",uncommon="Uncommon",rare="Rare",epic="Epic",legendary="Legendary",mythic="Mythic",secret="Secret"}
local function proof(rows)
    local v={ready=true,inventory={version=2,stacks={},slots={}},rarities=rarities}
    for _,row in ipairs(rows) do
        local key=I.key(row[1],row[3] or "Normal",row[2])
        local stack=v.inventory.stacks[key] or {species=row[1],variant=row[3] or "Normal",tier=row[2],count=0}
        stack.count+=1
        v.inventory.stacks[key]=stack
        table.insert(v.inventory.slots,key)
    end
    return v
end
eq(Carry.limit(nil,C.Limit),6,"missing private proof")
eq(Carry.limit(proof({}),6),6,"no equipped pets")
for _,row in ipairs({{"common",1},{"uncommon",1},{"rare",1},{"epic",2},{"legendary",2},{"mythic",3},{"secret",3}}) do
    for _,tier in ipairs({{"Normal",0},{"Gold",1},{"Diamond",2},{"Prismatic",3}}) do
        eq(Carry.limit(proof({{row[1],tier[1]}}),6),6+row[2]+tier[2],row[1]..tier[1])
    end
end
eq(Carry.limit(proof({{"secret","Prismatic"},{"secret","Prismatic"},{"secret","Prismatic"},{"secret","Prismatic"}}),6),24,"max four-slot cap")
eq(Carry.limit(proof({{"common","Normal","crimson"}}),6),7,"event variant independent")
local bad=proof({{"common","Normal"},{"common","Normal"}})
bad.inventory.stacks[bad.inventory.slots[1]].count=1
eq(Carry.limit(bad,6),6,"forged duplicate count")
local hole=proof({{"common","Normal"},{"rare","Normal"}})
hole.inventory.slots[1]=nil
eq(Carry.limit(hole,6),6,"sparse slots")
local unowned=proof({{"common","Gold"}})
unowned.inventory.stacks[unowned.inventory.slots[1]]=nil
eq(Carry.limit(unowned,6),6,"not owned")
local badTier=proof({{"common","Normal"}})
badTier.inventory.stacks[badTier.inventory.slots[1]].tier="Fake"
eq(Carry.limit(badTier,6),6,"tier malformed")
local badKey=proof({{"common","Normal"}})
badKey.inventory.slots[1]="fake"
eq(Carry.limit(badKey,6),6,"key malformed")
local tooMany=proof({{"common","Normal"},{"common","Normal"},{"common","Normal"},{"common","Normal"},{"common","Normal"}})
eq(Carry.limit(tooMany,6),6,"five slots not allowed")
local p=R.new()
local crew={golden=nil,goldNumber=0,count=0,untilTime=0}
local active=6
p.readCarryLimit=function() return active end
for i=1,6 do assert(R.capture(p,C,crew,i));eq(R.worth(p,C),i*(i+1)/2,"exact old XP") end
eq(R.capture(p,C,crew,7),nil,"ordinary cap")
active=24
for i=7,24 do assert(R.capture(p,C,crew,i));eq(R.worth(p,C),21+(i-6)*6,"linear marginal XP") end
eq(#p.flock,24,"physical max")
active=6
eq(#p.flock,24,"over cap kept")
eq(R.capture(p,C,crew,7),nil,"overcap refuses new capture")
local event,physical,xp=R.step(p,C,crew,0,0,9,0,0)
eq(event,"Home","ordinary bank")
eq(physical,24,"physical exactly 24")
eq(xp,129,"max ordinary unboosted XP")
eq(p.total,24,"exact physical lifetime")
eq(#p.flock,0,"cleared real flock")
eq(p.taken[24],C.Refill,"normal personal refill")
eq(R.capacity({readCarryLimit=function() return math.huge end},C),6,"infinite callback rejected")
eq(R.capacity({readCarryLimit=function() return 25 end},C),6,"out of bound callback rejected")
eq(R.capacity({carryLimit=24},C),6,"raw capacity property ignored")
local x,bank,receipt=X.apply(nil,0,{id="carry-proof",kind="claim",key="full_flock"},{physical=24,xp=129,best=24,gold=0,crewPairs=0})
eq(bank,0,"existing milestone does not invent credits")
eq(x.gems,2,"existing six-flock milestone unchanged")
eq(receipt.amount,2,"old achievement reward")
local badOk=pcall(function() X.voyage(X.read(nil),{physical=25,xp=129,best=25,gold=0,crewPairs=0}) end)
eq(badOk,false,"impossible best proof rejected")
local function route(r)
    local q=R.new()
    q.readCarryLimit=function() return 8 end
    local team={count=0,untilTime=0}
    local ids=r==O and O.StartId or S.StartId
    for i=1,8 do
        local s=r.Spots[i]
        eq(r.step(q,team,0,s.x,s.z,true),"Found","remote >6 capture")
    end
    local s=r.Spots[9]
    eq(r.step(q,team,0,s.x,s.z,true),nil,"remote cap")
    eq(#q.flock,8,"remote count")
    eq(q.flock[8],ids+8,"authentic global id")
end
route(O);route(S)
print("Carry capacity pure checks",n)
