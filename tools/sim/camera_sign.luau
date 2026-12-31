-- Strict actual CameraReadability client. Uses exact authored plaque dimensions and positions.
VERBOSE=false
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace
local tower=Instance.new("Model") tower.Name="Lighthouse" tower.Parent=harbor
local function part(name,cf,size,alpha)
 local q=Instance.new("Part") q.Name=name q.CFrame=cf q.Size=size q.LocalTransparencyModifier=alpha or 0
 q.Transparency=0 q.CanCollide=false q.Parent=tower return q
end
local plaques={}
for i=0,3 do
 local a=i*math.pi/2
 local x,z=math.sin(a)*6.6,-math.cos(a)*6.6
 local f=part(string.format("Frame_%03d",4+i*5),CFrame.new(x,18.55,z)*CFrame.Angles(0,-a,0),Vector3.new(11.02,3.3,.56))
 local e=part(string.format("Enamel_%03d",5+i*5),CFrame.new(math.sin(a)*6.92,18.55,-math.cos(a)*6.92)*CFrame.Angles(0,-a,0),Vector3.new(10.6,2.88,.25))
 local paint=Instance.new("SurfaceGui") paint.Name="Paint" paint.Enabled=true paint.Parent=e
 local word=Instance.new("TextLabel") word.Name="Word" word.Text="DROP OFF" word.TextTransparency=0 word.Parent=paint
 plaques[i+1]={f,e,word,paint}
end
local lamp=part("Lantern_001",CFrame.new(0,43,0),Vector3.new(8,4,8))
local stilt=part("Stilt_001",CFrame.new(0,12,0),Vector3.new(1,15,1))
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
runScript("CameraReadability",{player=p}) step(1/30) assertState(1)
tower.Parent=nil step(1/30) assertState(nil)
check(binds.DucksRescuePlaqueReadability==nil,"tower removal did not unbind")
print("Camera plaque readability regression OK; all four sides; no near fade, center lamp retained, cleanup")
