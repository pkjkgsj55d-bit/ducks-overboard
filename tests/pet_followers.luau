local M=require("../src/client/PetFollowerPolicy")
local pets={a={},b={}}
local function entry(id,variant,tier)
 return {key=id..":"..variant..":"..tier,species=id,variant=variant,tier=tier}
end
local a=entry("a","crimson","Gold")
local b=entry("b","Normal","Diamond")
local slots,v2=M.normalize({a,a,b,a},"b",pets)
assert(v2 and #slots==4 and M.same(slots[1],slots[2]) and slots[1]~=slots[2])
assert(slots[1].variant=="crimson" and slots[3].tier=="Diamond")
slots,v2=M.normalize({},"a",pets); assert(v2 and #slots==0,"authoritative empty must override legacy")
for _,bad in ipairs({{a,a,a,a,a},{[2]=a},{{key="x",species="z",variant="Normal",tier="Normal"}},{{key="x",species="a",variant="alien",tier="Normal"}}}) do
 slots,v2=M.normalize(bad,"b",pets); assert(not v2 and #slots==1 and slots[1].species=="b")
end
slots,v2=M.decode("bad","a",pets,function() error("bad JSON") end); assert(not v2 and #slots==1)
slots,v2=M.decode("valid",nil,pets,function() return {a,b} end); assert(v2 and #slots==2)
slots,v2=M.decode(nil,nil,pets,function() error("not called") end); assert(not v2 and #slots==0)
for i=1,4 do
 local x,y,z=M.offset(i)
 assert(math.abs(x)>=3.5 and z>=3.3 and y==-1.5)
 for j=i+1,4 do
  local ox,_,oz=M.offset(j); assert(math.sqrt((x-ox)^2+(z-oz)^2)>4,"followers intersect")
 end
end
assert(M.remoteCount(4,30,12)==4 and M.remoteCount(4,90,8)==2 and M.remoteCount(4,100,8)==1)
assert(M.remoteCount(4,120,8)==0 and M.remoteCount(4,30,1)==1 and M.remoteCount(4,30,0)==0)
assert(M.remoteMeshes(4,30,2)==2 and M.remoteMeshes(4,80,4)==0)
local budget=M.RemoteVisibleBudget; local mesh=M.RemoteMeshBudget
for _=1,20 do
 local n=M.remoteCount(4,10,budget); budget-=n
 local m=M.remoteMeshes(n,10,mesh); mesh-=m
end
assert(budget==0 and mesh==0 and M.RemoteCacheBudget==4)
print("Follower policy passed: duplicate stacks, v2/legacy fallbacks, formation separation, budgets")
