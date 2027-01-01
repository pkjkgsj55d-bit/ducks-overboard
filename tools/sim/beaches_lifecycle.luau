-- Actual source waiting duck renderer, authored map/decor and portal LOD.
-- This is a visual fixture; server authority is exercised by multiplayer_supply.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) assert(ok,why) end
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local groups={}
for _,h in HARBOR do
    local g=groups[h[1]]
    if not g then g=Instance.new("Model");g.Name=h[1];g.Parent=harbor;groups[h[1]]=g end
    local p=Instance.new(h[3]);p.Name=h[2];p.Size=Vector3.new(unpack(h[4]))
    p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13];p.Parent=g
end
local C=loadstring(SRC.Config)()
local p,r=addPlayer("BeachLifecycle",844,390,2)
local lane
for _,v in ipairs(C.Lanes) do if v.name=="Honey" then lane=v end end
check(lane~=nil,"missing Honey lane")
r.CFrame=CFrame.new(lane.x*92,9,lane.z*92)
p:SetAttribute("MapZone","starter")
local realBulk=methods.BulkMoveTo
local moved=0
methods.BulkMoveTo=function(w,parts,frames,mode)
 for _,x in ipairs(parts) do
  check(x:IsDescendantOf(workspace),"BulkMoveTo detached member "..x.Name)
  check(x.Anchored and not x.CanCollide and not x.CanTouch and not x.CanQuery,"beach visual changed physical support")
 end
 moved+=#parts
 return realBulk(w,parts,frames,mode)
end
local before=#Run.Heartbeat.list
local obj=runScript("Beaches",{player=p})
local folder=workspace:FindFirstChild("Beaches")
local function advance(seconds) for _=1,math.ceil(seconds*60) do step(1/60) end end
advance(.5)
local m=assert(folder:FindFirstChild("HoneyBeach"))
local flowers=assert(m:FindFirstChild("Flowers"))
check(moved>0 and #flowers:GetChildren()==72,"actual original flowers+bees missing")
-- Flip immediately after the old 0.3-second poll detached flowers. The next
-- update must not BulkMoveTo the old non-Workspace array.
p:SetAttribute("LowFX",true)
for _=1,30 do step(1/60);if not flowers.Parent then break end end
check(flowers.Parent==nil,"LowFX did not detach original flowers")
p:SetAttribute("LowFX",false);advance(.1)
check(flowers.Parent==m,"normal mode did not restore immediately")
local n=moved;advance(.2);check(moved>n,"restored flowers not moving")
local char=r.Parent;r.Parent=nil;advance(.1)
check(m.Parent==nil,"missing root left old visible beach")
n=moved;advance(.3);check(moved==n,"missing root still moved local flowers")
r=Instance.new("Part");r.Name="HumanoidRootPart";r.CFrame=CFrame.new(lane.x*92,9,lane.z*92);r.Parent=char
advance(.1);check(m.Parent==folder and flowers.Parent==m,"replacement root failed to restore same cache")
char.Parent=nil;advance(.1)
check(m.Parent==nil,"detached character retained visible beach")
char.Parent=workspace;advance(.1)
check(m.Parent==folder,"character reentry failed")
p:SetAttribute("MapZone","stormglass");advance(.1)
check(m.Parent==nil,"off-zone retained Main1 beach")
p:SetAttribute("MapZone","starter");advance(.1)
check(m.Parent==folder,"return failed restore cached beach")
-- Controlled local model/flower/part detachment. Source does not hold native
-- Harbor references; these probes test that no stale local member is bulk-moved.
flowers.Parent=nil;advance(.1);advance(.3)
check(flowers.Parent==m,"detached flower cohort not recovered")
local part=flowers:GetChildren()[1];part.Parent=nil;advance(.2);part.Parent=flowers;advance(.1)
-- A live Workspace foreign owner is not the original flower cohort.
local foreign=Instance.new("Folder");foreign.Name="Foreign flower owner";foreign.Parent=workspace
local transferred=flowers:GetChildren()[2]
local snapshot=transferred.CFrame
transferred.Parent=foreign;advance(.2)
check(transferred.CFrame==snapshot,"foreign-owned animated part was moved")
transferred.Parent=flowers;advance(.2)
check(transferred.CFrame~=snapshot,"returned owned flower did not resume motion")
transferred.Parent=foreign
m.Parent=nil;advance(.1);advance(.3);check(m.Parent==folder,"detached local model not recovered")
local restored=moved;advance(.2);check(moved>restored,"normal motion did not resume")
part.Parent=nil
p:SetAttribute("LowFX",true);advance(.05)
obj.Destroying:Fire();advance(.1)
check(raw[part].dead and raw[flowers].dead and raw[m].dead,"teardown retained detached owned cohort")
check(not raw[transferred].dead and transferred.Parent==foreign,"teardown destroyed foreign-owned part")
check(folder.Parent==nil and #folder:GetChildren()==0,"teardown left visible local art")
check(#Run.Heartbeat.list==before,"teardown leaked heartbeat")
print("PASS actual authored Harbor; strict attached BulkMoveTo; LowFX race, root/model/flower/part detach and reentry, zone return/teardown")