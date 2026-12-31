-- Actual Sprint plus Upgrade safe-area launcher overlap regression.
VERBOSE=false runScript("Dock",{}) step(1/30)
local UIS=svcget("UserInputService") raw[UIS].p.TouchEnabled=true raw[UIS].p.KeyboardEnabled=false raw[UIS].p.MouseBehavior=Enum.MouseBehavior.Default raw[svcget("GuiService")].p.MenuIsOpen=false
local p,r,hu=addPlayer("P",844,332,2) raw[hu].p.MoveDirection=Vector3.zero raw[hu].p.WalkSpeed=20 raw[hu].p.CameraOffset=Vector3.zero Players.PlayerAdded:Fire(p)
local cam=Instance.new("Camera") cam.CFrame=CFrame.lookAt(Vector3.new(0,14,12),Vector3.new(10,9,0)) cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=70 raw[workspace].p.CurrentCamera=cam
for i=1,5 do step(1/30) end local ctx={player=p}
runScript("Sprint",ctx);runScript("UpgradeClient",ctx)
local up=p.PlayerGui.UpgradeGui.UpgradeButton
local function rect(b,w,h)
 local x=b.Position.X.Scale*w+b.Position.X.Offset-b.AnchorPoint.X*b.Size.X.Offset
 local y=b.Position.Y.Scale*h+b.Position.Y.Offset-b.AnchorPoint.Y*b.Size.Y.Offset
 return {x,y,x+b.Size.X.Offset,y+b.Size.Y.Offset}
end
local function overlap(a,b)
 return math.min(a[3],b[3])-math.max(a[1],b[1]),math.min(a[4],b[4])-math.max(a[2],b[2])
end
local failures=0
for _,sz in ipairs({{280,500},{320,568},{390,844},{750,330},{1366,768},{390,500},{400,480},{844,332},{430,520},{430,521}}) do
 local w,h=sz[1],sz[2]
 setSize(p.PlayerGui.Sprint,w,h);setSize(p.PlayerGui.UpgradeGui,w,h);step(.2)
 for _,b in ipairs(p.PlayerGui.Sprint:GetChildren()) do if b:IsA("TextButton") and b.Visible and up.Visible then
  local dx,dy=overlap(rect(up,w,h),rect(b,w,h))
  if dx>0 and dy>0 then print("OVERLAP",w,h,b.Text,dx,dy);failures+=1 end
 end end
end
assert(failures==0,"actual touch controls obscured by Upgrade")
print("PASS actual Upgrade and Sprint touch controls never overlap across ten viewport sizes")
