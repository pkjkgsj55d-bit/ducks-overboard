local M=require("../src/loading/LoadingPolicy")
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
eq(M.evaluate(0,false,false,false,false).phase,"ENGINE")
eq(M.evaluate(.1,true,false,false,false).phase,"HARBOR")
eq(M.evaluate(.5,true,true,false,false).phase,"CREW")
eq(M.evaluate(.6,true,true,true,false).reason,"ready")
eq(M.evaluate(2,false,true,true,false).ready,false)
eq(M.evaluate(7.99,false,false,false,true).reason,nil)
eq(M.evaluate(8,false,false,false,true).reason,"skip")
eq(M.evaluate(8,true,false,true,false).canSkip,true)
eq(M.evaluate(17.99,true,true,false,false).reason,nil)
eq(M.evaluate(18,true,true,false,false).reason,"timeout")
eq(M.evaluate(18,true,true,true,false).reason,"ready")
for _,v in ipairs({{1920,1080},{1404,900},{1280,720},{844,390},{720,300},{390,844},{320,568},{280,300},{320,180},{280,150}}) do
 local w,h=v[1],v[2]
 local a=M.layout(w,h)
 assert(a.x>=0 and a.y>=0 and a.x+a.w<=w and a.y+a.h<=h,"content outside screen")
 assert(a.skipY>=a.statusY+54 and a.skipY+44<=a.h,"status/skip overlap")
 if a.titleVisible then assert(a.titleY+a.titleH<=a.statusY,"title overlaps status") end
 if a.subtitle then assert(a.subtitleY+30<=a.statusY,"subtitle overlap") end
 if a.tip then assert(a.tipY+32<=a.statusY,"tip overlap") end
 if a.artW>0 then
  assert(a.artX>=0 and a.artY>=0 and a.artX+a.artW<=w and a.artY+a.artH<=h)
  assert(a.artX>=a.x+a.w or a.artY+a.artH<=a.y,"art overlaps controls")
 end
 print(w,h,"layout",a.w,a.h,"art",a.artW,a.artH)
end
print("Loading policy: real stages, no forced delay, skip/timeout and responsive layouts passed")
