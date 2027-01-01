local F=require("../src/shared/FireflyGlade")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local far,near=0,math.huge
for i,s in ipairs(F.Spots) do
    local r=math.sqrt((s.x-F.Center.x)^2+(s.z-F.Center.z)^2) far=math.max(far,r) near=math.min(near,r)
    for j,q in ipairs(F.Spots) do assert(i==j or (s.x-q.x)^2+(s.z-q.z)^2>F.Reach^2*4,"spots "..i.." and "..j.." touch") end
    assert(not F.onPad(s.x,s.z) and not F.away(s.x,s.z))
end
check("fireflies stay on the island and outside the bank",far+F.Reach<44 and near-F.Reach>18 and #F.Spots>=F.Most*2)
local n=0 local function pick(k) n+=7 return n%k+1 end
local function count(g) local c=0 for _ in pairs(g.flies) do c+=1 end return c end
local g=F.new(1,0,pick) check("a solo game starts with three",count(g)==3 and g.level==1)
check("nothing is caught from the pad",F.touch(g,F.Pad.x,F.Pad.z,1,pick)==nil)
local function catch(t) local i=next(g.flies) return F.touch(g,F.Spots[i].x,F.Spots[i].z,t,pick) end
for i=1,F.need(1,1)-1 do assert(catch(1)=="catch" and count(g)==3 and g.caught==i) end
check("the last one finishes the level and refills the time",catch(5)=="level" and g.level==2 and g.caught==0 and g.ends==5+F.Time)
check("time is up at the end",catch(g.ends)==nil and g.level==2)
check("levels and teams ask for more",F.need(2,1)>F.need(1,1) and F.need(1,3)>F.need(1,2) and F.need(1,3)<3*F.need(1,1))
check("a full server still has room",count(F.new(20,0,pick))==F.Most)
local back=F.unpack(F.pack(g.flies)) local same=true for i in pairs(g.flies) do same=same and back[i] end
check("the list survives the trip to the players",same and next(F.unpack(""))==nil and next(F.unpack("99"))==nil)
