local S=require("../src/shared/SkyLanterns")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local base={}
S.see(base,1,10) S.see(base,2,0) S.see(base,1,99) S.see(base,3,nil)
check("a count starts when someone is first seen",base[1]==10 and base[2]==0 and base[3]==nil)
local list=S.helpers(base,{{id=1,name="A",saved=14},{id=2,name="B",saved=20},{id=3,name="C",saved=7},{id=4,name="D",saved=nil}})
check("only helpers, most ducks first",#list==2 and list[1].name=="B" and list[2].name=="A")
check("the next goal starts from zero",#S.helpers(base,{{id=1,name="A",saved=14},{id=2,name="B",saved=20}})==0)
local many={} for i=1,30 do base[i]=0 many[i]={id=i,name="N",saved=i} end
check("names are capped",#S.helpers(base,many)==S.Named)
local ok,seen=true,0
for n=1,S.Named+S.Extra do for i=1,n do local last=nil for step=0,S.Life*30 do local p=S.place(i,n,step/30)
    if p then seen+=1 local r=math.sqrt(p.x^2+p.z^2) ok=ok and r>17 and r<48 and p.y>1 and p.fade>=0 and p.fade<=1
        if last then ok=ok and math.sqrt((p.x-last.x)^2+(p.y-last.y)^2+(p.z-last.z)^2)<.25 end last=p end end
    ok=ok and last~=nil and last.fade>.95 end end
check("every lantern glides, clears the lighthouse and fades out",ok and seen>0)
check("nothing before the goal or after the end",S.place(1,4,-1)==nil and S.place(1,4,S.Life)==nil)
