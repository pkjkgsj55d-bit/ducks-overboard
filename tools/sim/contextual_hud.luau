-- Actual contextual UI source, layout rects, replicated presentation mirrors only.
-- Real activity/award authority remains tested in pier_dash, firefly_glade,
-- weather, earned_rewards and obby_epoch; this does not mint any rewards.
VERBOSE=false
os=table.clone(os);os.clock=function() return clock end
runScript("Dock",{});step(1/30)
local p,r,h=addPlayer("Context",844,390,2);raw[h].p.MaxHealth=100
Players.PlayerAdded:Fire(p)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.4)
local ctx={player=p}
local ob=runScript("SecretObbyStatus",ctx)
local gui=p.PlayerGui.SecretObbyStatus
local card=gui:FindFirstChildOfClass("Frame")
local head,detail
for _,x in ipairs(card:GetChildren()) do if x:IsA("TextLabel") then if x.TextSize==13 then head=x else detail=x end end end
assert(head and detail and head.Font==Enum.Font.FredokaOne and head.TextStrokeTransparency<1)
local U=ctx.cache.ContextualHud
local R=ctx.cache.HarborRail
local H=ctx.cache.HudLayout
local function hits(a,b) return a.x<a.x+a.w and a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h end
local function rect(o) return {x=o.Position.X.Offset,y=o.Position.Y.Offset,w=o.Size.X.Offset,h=o.Size.Y.Offset} end
local Input=svcget("UserInputService")
for _,d in ipairs({{750,330},{844,390},{844,410},{940,410},{1024,445},{1200,545},{1100,545},{939,545},{1100,549},{1100,550},{390,844},{320,568},{1024,768},{1366,768},{1920,1080},{3840,2160}}) do
 local w,h=d[1],d[2]
 for _,touch in ipairs({false,true}) do
  raw[Input].p.TouchEnabled=touch
  setSize(gui,w,h);wait(.1)
  -- Pure exact bounds for each distinct card size against actual shared rail.
  local rail=R.layout(w,h,touch)
  local top=H.top(w,h,6)
  local objective={x=(w-top.width*top.scale)/2,y=5,w=top.width*top.scale,h=top.height*top.scale}
  local toast={x=(w-top.toastWidth*top.scale)/2,y=top.toastY,w=top.toastWidth*top.scale,h=32*top.scale}
  local activity=U.layout(w,h,touch,246,54)
  local weather=U.layout(w,h,touch,238,36)
  assert(activity.visible and weather.visible,"missing activity at "..w.."x"..h)
  for _,q in ipairs({activity,weather}) do
   assert(q.x>=0 and q.y>=0 and q.x+q.w<=w and q.y+q.h<=h,"activity outside viewport")
   assert(not hits(q,objective) and not hits(q,toast),"activity overlaps primary objective")
   for _,b in pairs(rail.nav) do assert(not hits(q,b),"activity overlaps rail") end
   assert(not hits(q,rail.wallet),"activity overlaps wallet "..w.."x"..h.." touch "..tostring(touch))
  end
  if w>=940 and h>=410 then
   assert(rail.wallet.x+rail.wallet.w<=w*.30 or rail.wallet.x>=w*.70,"wallet obscures central desktop play")
   assert(weather.x>=w*.70,"weather obscures central desktop play")
  end
  local note=U.layout(w,h,touch,math.min(350,w-16),118,true)
  assert(note.visible and note.w>=44 and note.h>=44,"note outside accessible region")
  assert(not hits(note,objective) and not hits(note,toast),"note overlaps primary")
  for _,b in pairs(rail.nav) do assert(not hits(note,b),"note overlaps rail") end
  assert(not hits(note,rail.wallet),"note overlaps wallet")
  if w>=372 then assert(not hits(note,activity),"note overlaps activity") end
  local actual=rect(card)
  assert(actual.x==activity.x and actual.y==activity.y and actual.w==activity.w and actual.h==activity.h,"actual obby layout differs")
 end
end
p:SetAttribute("SecretObbyCheckpoint",3);p:SetAttribute("SecretObbyTotal",7);p:SetAttribute("SecretObbyActive",true);wait(.2)
assert(card.Visible and head.Text=="TIDE STEPS  3/7","real obby projection")
p:SetAttribute("SecretObbyMessage","Checkpoint reached");p:SetAttribute("SecretObbyNotice",1);wait(.1)
assert(detail.Text=="Checkpoint reached")
p:SetAttribute("LocalUpgradeOpen",true);wait(.2);assert(not card.Visible,"modal not blocked")
p:SetAttribute("LocalUpgradeOpen",false);wait(.2);assert(card.Visible)
local cinema=Instance.new("ScreenGui");cinema.Name="HatchCinema";cinema.Parent=p.PlayerGui
wait(.2);assert(not card.Visible,"cinema not blocked");cinema:Destroy();wait(.2);assert(card.Visible)
p:SetAttribute("SecretObbyActive",false);wait(4.2);assert(not card.Visible,"notice expiry")
ob.Destroying:Fire();wait(.1);assert(not p.PlayerGui:FindFirstChild("SecretObbyStatus"))
print("PASS actual contextual checkpoint/status, 16 viewports x desktop/touch, no primary/rail/wallet overlap, modal/cinema and teardown")