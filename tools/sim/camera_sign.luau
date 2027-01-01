-- Strict actual CameraReadability client, with actual generated current tower and labels.
VERBOSE=false
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace
local tower=Instance.new("Model") tower.Name="Lighthouse" tower.Parent=harbor
local function part(name,cf,size,alpha)
 local q=Instance.new("Part") q.Name=name q.CFrame=cf q.Size=size q.LocalTransparencyModifier=alpha or 0
 q.Transparency=0 q.CanCollide=false q.Parent=tower return q
end
local plaques={}
local lamp,stilt
local ordinary={}
for _,h in ipairs(LIGHTHOUSE) do
 local c=h[4]
 local cf=CFrame.fromMatrix(Vector3.new(c[1],c[2],c[3]),Vector3.new(c[4],c[7],c[10]),Vector3.new(c[5],c[8],c[11]),Vector3.new(c[6],c[9],c[12]))
 local q=Instance.new(h[2]);q.Name=h[1];q.CFrame=cf;q.Size=Vector3.new(unpack(h[3]))
 q.LocalTransparencyModifier=0;q.Transparency=h[6];q.CanCollide=h[5];q.Parent=tower
 if q.Name:match("^Lantern_") then lamp=q end
 if q.Name:match("^Stilt_") then stilt=q end
 if h[7]=="" and not q.Name:match("^Frame_") then ordinary[q]=q.LocalTransparencyModifier end
 if h[7]~="" then
  local paint=Instance.new("SurfaceGui");paint.Name="Paint";paint.Enabled=true;paint.Parent=q
  local word=Instance.new("TextLabel");word.Name="Word";word.Text=h[7];word.TextTransparency=0;word.Parent=paint
  local index=assert(tonumber(q.Name:match("^Enamel_(%d+)$")))
  local frame=assert(tower:FindFirstChild(string.format("Frame_%03d",index-1)))
  table.insert(plaques,{frame,q,word,paint})
 end
end
assert(#plaques==4 and lamp and stilt,"current actual authored lighthouse missing plaques or lamp")
-- Preserve the actual authored order (north, east, south, west).
table.sort(plaques,function(a,b) return a[2].Name<b[2].Name end)
local decoy=part("Enamel_099",CFrame.new(0,18.55,-6.6),Vector3.new(11,3,.5))
local p,r=addPlayer("P",844,332,2)
local avatar=p.Character
r.CFrame=CFrame.new(0,9,0)
avatar.Head.CFrame=CFrame.new(0,11,0)
local cam=Instance.new("Camera") cam.Parent=workspace
workspace.CurrentCamera=cam
local function look(x,y,z,tx,ty,tz)
 cam.CFrame=CFrame.lookAt(Vector3.new(x,y,z),Vector3.new(tx,ty,tz))
 step(1/30)
end
local function check(ok,why) assert(ok,"SIM FAILED: "..why) end
local function assertState(idx)
 for i,q in ipairs(plaques) do
  local a=if idx==i then .8 else 0
  check(q[1].LocalTransparencyModifier==a and q[2].LocalTransparencyModifier==a and q[3].TextTransparency==a,"plaque "..i.." expected "..a)
  check(q[4].Enabled and q[1].Transparency==0 and q[2].Transparency==0 and not q[1].CanCollide and not q[2].CanCollide,"authored geometry or label changed")
 end
 check(lamp.LocalTransparencyModifier==0 and stilt.LocalTransparencyModifier==0 and decoy.LocalTransparencyModifier==0,"non-plaque faded")
 for object,alpha in pairs(ordinary) do check(object.LocalTransparencyModifier==alpha,"actual non-plaque faded "..object.Name) end
end
cam.CFrame=CFrame.lookAt(Vector3.new(0,10,-9),r.Position)
local client=runScript("CameraReadability",{player=p})
step(1/30)
assertState(nil)
-- Close elevated north camera: exact sightline intersects north plaque.
look(0,23,-10,0,9,0) assertState(1)
-- Close orbit ray intersects the east plaque, not the previous north.
look(10,23,0,0,9,0) assertState(2)
-- Camera inside south sign must also clear the avatar, then restore promptly.
look(0,18.55,6.6,0,9,0) assertState(3)
look(-10,23,0,0,9,0) assertState(4)
-- Walking through/near when the camera ray is beneath the panel never dims.
look(0,10,-9,0,9,0) assertState(nil)
-- Behind-looking camera and nonintersecting elevated ray do not dim.
look(0,23,-10,0,23,-20) assertState(nil)
look(0,30,-10,0,9,0) assertState(nil)
-- LowFX remains readable without animation; away/camera loss/respawn restore.
p:SetAttribute("LowFX",true)
look(0,23,-10,0,9,0) assertState(1)
look(0,40,-80,0,9,0) assertState(nil)
look(0,23,-10,0,9,0) assertState(1)
workspace.CurrentCamera=nil step(1/30) assertState(nil)
workspace.CurrentCamera=cam step(1/30) assertState(1)
p.Character=nil step(1/30) assertState(nil)
p.Character=avatar step(1/30) assertState(1)
client.Destroying:Fire() step(1/30) assertState(nil)
check(binds.DucksRescuePlaqueReadability==nil,"render callback not removed")
-- Same running script must survive complete or partial stream-out. Fixture
-- removes actual instances, not a fake readiness attribute.
local rebound=runScript("CameraReadability",{player=p})
step(1/30) assertState(1)
local binding=binds.DucksRescuePlaqueReadability
local function bound() check(binds.DucksRescuePlaqueReadability==binding,"render callback replaced or removed") end
local oldFrame=plaques[1][1]
oldFrame.Parent=nil; step(1/30); assertState(nil); bound()
oldFrame.Parent=tower; step(1/30); assertState(1); bound()
-- Replace the member, not merely reparent it; retain the replacement baseline.
oldFrame.Parent=nil; step(1/30); assertState(nil)
local newFrame=part(oldFrame.Name,oldFrame.CFrame,oldFrame.Size,.35)
step(1/30);check(newFrame.LocalTransparencyModifier==.8,"replacement frame not dimmed");bound()
look(0,10,-9,0,9,0);check(newFrame.LocalTransparencyModifier==.35,"replacement frame baseline lost")
newFrame.Parent=nil;oldFrame.Parent=tower;look(0,23,-10,0,9,0);assertState(1);bound()
-- Property-only invalidation, with no ancestry signal, restores promptly and
-- the bounded periodic reconcile regains a newly valid plaque.
oldFrame.CanCollide=true;step(1/30);check(oldFrame.LocalTransparencyModifier==0 and plaques[1][2].LocalTransparencyModifier==0,"invalid plaque not restored");bound()
oldFrame.CanCollide=false
for _=1,9 do step(1/30) end
assertState(1);bound()
local oldPaint=plaques[1][4]
oldPaint.Parent=nil; step(1/30); assertState(nil); bound()
oldPaint.Parent=plaques[1][2]; step(1/30); assertState(1); bound()
-- Replaced member restores authored nonzero baseline rather than dimmed alpha.
local oldWord=plaques[1][3]
oldWord.Parent=nil; step(1/30); assertState(nil); bound()
local replacement=Instance.new("TextLabel")
replacement.Name="Word"; replacement.Text="DROP OFF"; replacement.TextTransparency=.2
replacement.Parent=oldPaint; step(1/30)
check(replacement.TextTransparency==.8,"new label not dimmed")
look(0,10,-9,0,9,0)
check(replacement.TextTransparency==.2,"new label baseline lost")
replacement.Parent=nil; oldWord.Parent=oldPaint
look(0,23,-10,0,9,0); assertState(1); bound()
-- Whole Harbor disappears (tower still parented to detached Harbor).
harbor.Parent=nil; step(1/30); assertState(nil); bound()
harbor.Parent=workspace; step(1/30); assertState(1); bound()
tower.Parent=nil; step(1/30); assertState(nil); bound()
-- New tower instance with no plaques yet: then exact authored members arrive.
local oldTower=tower
check(#oldTower.DescendantAdded.list==0 and #oldTower.DescendantRemoving.list==0,"detached tower signals retained")
tower=Instance.new("Model");tower.Name="Lighthouse";tower.Parent=harbor
step(1/30);assertState(nil);bound()
for _,q in ipairs(plaques) do q[1].Parent=tower;q[2].Parent=tower end
step(1/30);assertState(1);bound()
check(#tower.DescendantAdded.list==1 and #tower.DescendantRemoving.list==1,"replacement duplicated lifecycle subscriptions")
-- Old tree cannot trigger changes; teardown restores new tree and one callback.
lamp.Parent=tower;stilt.Parent=tower;decoy.Parent=tower
rebound.Destroying:Fire();step(1/30);assertState(nil)
check(binds.DucksRescuePlaqueReadability==nil,"teardown did not unbind")
check(#tower.DescendantAdded.list==0 and #tower.DescendantRemoving.list==0,"teardown retained lifecycle subscriptions")
-- Script may start before any Harbor model exists.
harbor.Parent=nil
local late=runScript("CameraReadability",{player=p})
step(1/30);assertState(nil)
harbor.Parent=workspace;step(1/30);assertState(1)
late.Destroying:Fire();step(1/30);assertState(nil)
print("Camera plaque readability regression OK; four sides, center lamp retained, complete/partial stream-out and late replacement, one callback and cleanup")
