local R=require("../src/client/HarborRail")
local H=require("../src/client/HudLayout")
local function hit(a,b) return math.min(a.x+a.w,b.x+b.w)>math.max(a.x,b.x) and math.min(a.y+a.h,b.y+b.h)>math.max(a.y,b.y) end
local n=0
for _,s in ipairs({{280,500},{320,568},{390,500},{390,844},{400,480},{430,521},{620,304},{644,304},{750,330},{844,390},{844,500},{1024,768},{1366,768},{1920,1080},{3840,2160}}) do
 for _,touch in ipairs({false,true}) do
  local w,h=s[1],s[2];local q=R.layout(w,h,touch);local a=H.top(w,h,6)
  local top={x=(w-a.width*a.scale)/2,y=5,w=a.width*a.scale,h=a.height*a.scale}
  local toast={x=(w-a.toastWidth*a.scale)/2,y=a.toastY,w=a.toastWidth*a.scale,h=32*a.scale}
  local e=H.eventCard(w,h);local event={x=e.left,y=e.y,w=e.width,h=e.height}
  local boxes={q.wallet}
  local reserved={}
  if touch then
   local sx,sy=106,22
   if math.min(w,h)>500 then sx,sy=190,100 elseif w<h then sx,sy=26,142 end
   local lx,ly=if w<h and w<=500 then sx+78 else sx+16,if w<h and w<=500 then sy+8 else sy+76
   reserved={{x=w-sx-66,y=h-sy-66,w=66,h=66},{x=w-lx-50,y=h-ly-50,w=50,h=50}}
  end
  for _,k in ipairs({"shop","pets","upgrades","travel"}) do local b=q.nav[k];assert(b.w>=44 and b.h>=44);table.insert(boxes,b) end
  for i,b in ipairs(boxes) do
   assert(b.x>=0 and b.y>=0 and b.x+b.w<=w and b.y+b.h<=h,("out of bounds %dx%d"):format(w,h))
   assert(not hit(b,top) and not hit(b,toast),("central HUD overlap %dx%d"):format(w,h))
   assert(not e.visible or not hit(b,event),("event overlap %dx%d"):format(w,h))
   for _,r in ipairs(reserved) do assert(not hit(b,r),("Sprint reserved overlap %dx%d"):format(w,h)) end
   for j=i+1,#boxes do assert(not hit(b,boxes[j]),("rail overlap %dx%d"):format(w,h)) end
  end
  n+=1
 end
end
assert(R.format(nil)=="--" and R.format(0)=="0" and R.format(4)=="4" and R.format(91234)=="91,234")
assert(R.format(123456789)=="123.4M" and R.format(1e12)=="1.0T")
assert(R.format(-1)=="--" and R.format(0/0)=="--" and R.format(1e13)=="--" and R.format(1.2)=="--")
print("PASS Harbor rail 44px+ input surfaces, currency, objective/event/toast/Sprint clearance",n)
