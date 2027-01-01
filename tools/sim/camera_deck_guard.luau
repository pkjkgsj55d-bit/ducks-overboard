-- Deliberately inject a possible native default-camera output, not a native
-- PopperCam reproduction. Every collision plane/footprint is generated art.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy"}) do if not shared:FindFirstChild(n) then local x=make("Folder");x.Name=n;x.Parent=shared;data[x].mod=n end end
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local hub=Instance.new("Model");hub.Name="MainSpawnHub";hub.Parent=harbor
for _,a in ipairs(HARBOR) do
 if a[1]=="MainSpawnHub" then
  local o=Instance.new(a[3]);o.Name=a[2];o.Size=Vector3.new(unpack(a[4]));local f=a[5]
  o.CFrame=CFrame.fromMatrix(Vector3.new(f[1],f[2],f[3]),Vector3.new(f[4],f[7],f[10]),Vector3.new(f[5],f[8],f[11]),Vector3.new(f[6],f[9],f[12]))
  if a[3]=="Part" then o.Shape=Enum.PartType[a[8]] end
  o.Transparency=a[9];o.CanCollide=a[10];o.CanQuery=a[11];o.CanTouch=a[12];o.Anchored=a[13];o.Parent=hub
 end
end
local support=assert(hub:FindFirstChild("GrandWalkable_003"))
assert(support.Transparency==1 and support.CanCollide and support.CanQuery and support.Shape==Enum.PartType.Cylinder)
local calls=0
RaycastParams={new=function() return {} end}
-- Exact analytic top-plane hit along the oblique camera ray; the actual
-- transparent cylinder geometry supplies the radius, top and transform.
function methods.Raycast(_,from,ray,params)
 calls+=1
 if ray.Y>=0 then return nil end
 local result,nearest=nil,math.huge
 for _,m in ipairs(params.FilterDescendantsInstances) do for _,p in ipairs(m:GetDescendants()) do
  if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
   local top,inside
   if p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then top=p.Position.Y+p.Size.X/2 else top=p.Position.Y+p.Size.Y/2 end
   local t=(top-from.Y)/ray.Y
   if t>=0 and t<=1 and t<nearest then
    local point=from+ray*t;local dx,dz=point.X-p.Position.X,point.Z-p.Position.Z
    if p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then inside=dx^2+dz^2<=(p.Size.Y/2)^2 else inside=math.abs(dx)<=p.Size.X/2 and math.abs(dz)<=p.Size.Z/2 end
    if inside then nearest=t;result={Instance=p,Position=point,Normal=Vector3.new(0,1,0)} end
   end
  end
 end end
 return result
end
local p,r,h=addPlayer("DeckView",844,390,2)
local camera=Instance.new("Camera");camera.Parent=workspace;workspace.CurrentCamera=camera
camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=h;p.CameraMode=Enum.CameraMode.Classic
r.CFrame=CFrame.new(0,9,-192);r.AssemblyLinearVelocity=Vector3.zero
local focus=Vector3.new(0,11,-192)
local eye=Vector3.new(0,3,-206)
local function look(e,f)
 camera.CFrame=CFrame.lookAt(e,f or focus);camera.Focus=CFrame.new(f or focus)
end
local function unchanged(label)
 look(eye);local old=camera.CFrame;step(1/30)
 assert((camera.CFrame.Position-old.Position).Magnitude<1e-6,label)
end
look(eye)
local gui=p.PlayerGui
local client=runScript("CameraDeckGuard",{player=p})
local original=camera.CFrame
step(1/30)
assert(camera.CFrame.Position.Y>=6.45 and camera.CFrame.Position.Y<focus.Y,"authored deck did not shorten obstructed orbit")
assert((camera.CFrame.LookVector-original.LookVector).Magnitude<1e-6 and camera.Focus.Position==focus,"camera aim or focus changed")
assert((camera.CFrame.Position-focus).Unit:Dot((eye-focus).Unit)>.99999,"camera did not stay on original orbit ray")
assert(r.Position==Vector3.new(0,9,-192) and support.Transparency==1 and support.CanCollide,"geometry/body changed")
-- A Custom camera can deliberately aim away from Focus (e.g. over shoulder).
-- Do not translate a tangent or materially off-axis composition.
for _,dot in ipairs({.01,.90,.979}) do
 local towards=(focus-eye).Unit
 local aim=towards*dot+Vector3.new(math.sqrt(1-dot*dot),0,0)
 camera.CFrame=CFrame.lookAt(eye,eye+aim);camera.Focus=CFrame.new(focus)
 local old=camera.CFrame; local before=calls
 step(1/30)
 assert(camera.CFrame.Position==old.Position and camera.CFrame.LookVector==old.LookVector and calls==before,"off-axis Custom camera changed "..dot)
end
-- A small legitimate camera aim asymmetry remains eligible.
local towards=(focus-eye).Unit
local aim=towards*.99+Vector3.new(math.sqrt(1-.99*.99),0,0)
camera.CFrame=CFrame.lookAt(eye,eye+aim);camera.Focus=CFrame.new(focus)
local mild=camera.CFrame;step(1/30)
assert(camera.CFrame.Position.Y>=6.45 and camera.CFrame.LookVector==mild.LookVector,"ordinary slight aim asymmetry lost")
-- Low focus can make a safe third-person radius impossible. Do not force
-- first person (or alter the focus), even though native clipping may remain.
look(Vector3.new(0,3,-193),Vector3.new(0,6.7,-192))
local low=camera.CFrame;step(1/30)
assert(camera.CFrame.Position==low.Position,"low-focus orbit forced into first person")
local c0=calls
look(Vector3.new(0,8,-206));local clear=camera.CFrame;step(1/30)
assert(camera.CFrame.Position==clear.Position and calls==c0,"clear orbit or common-frame cost changed")
-- Default-mode first person / unrelated camera subject / scripted camera.
p.CameraMode=Enum.CameraMode.LockFirstPerson;unchanged("locked first person changed");p.CameraMode=Enum.CameraMode.Classic
look(focus+Vector3.new(0,-1,0));clear=camera.CFrame;step(1/30);assert(camera.CFrame.Position==clear.Position,"close first person changed")
camera.CameraSubject=r;unchanged("foreign subject changed");camera.CameraSubject=h
camera.CameraType=Enum.CameraType.Scriptable;unchanged("cinematic camera changed");camera.CameraType=Enum.CameraType.Custom
for _,a in ipairs({"MapTransitActive","SecretObbyActive"}) do p:SetAttribute(a,true);unchanged(a.." changed");p:SetAttribute(a,false) end
p:SetAttribute("PortalTransition","7|loading|outer");unchanged("portal loading changed");p:SetAttribute("PortalTransition",nil)
p:SetAttribute("MapZone","outer");unchanged("remote zone changed");p:SetAttribute("MapZone","starter")
for _,n in ipairs({"HarborLoading","PortalTravel","HatchCinema"}) do local overlay=Instance.new("ScreenGui");overlay.Name=n;overlay.Parent=gui;unchanged(n.." changed");overlay:Destroy() end
r.CFrame=CFrame.new(0,4.6,-192);unchanged("water/unsupported avatar changed");r.CFrame=CFrame.new(0,9,-192)
r.AssemblyLinearVelocity=Vector3.new(0,20,0);unchanged("jump changed");r.AssemblyLinearVelocity=Vector3.zero
h.Health=0;unchanged("dead avatar changed");h.Health=100
-- Support identity and streaming: a missing deck, disabled query, detached
-- hub, or unrelated support cannot be used to synthesize a camera plane.
support.Parent=nil;unchanged("absent support changed");support.Parent=hub
support.CanQuery=false;unchanged("unqueryable support changed");support.CanQuery=true
hub.Parent=nil;unchanged("detached hub changed");hub.Parent=harbor
harbor.Parent=nil;unchanged("streamed Harbor changed");harbor.Parent=workspace
look(eye);step(1/30);assert(camera.CFrame.Position.Y>=6.45,"rearrival did not rebind")
-- Real R6 foot offset, same exact authored support ray.
h.RigType=Enum.HumanoidRigType.R6;h.HipHeight=0;look(eye);step(1/30);assert(camera.CFrame.Position.Y>=6.45,"R6 support clearance")
-- Not an authored spawn district (egg/portal/rescue bridge, ferry, ordinary bank).
r.CFrame=CFrame.new(63,9,-192);unchanged("bridge orbit changed")
r.CFrame=CFrame.new(0,9,-192)
client.Destroying:Fire();assert(binds.DucksSpawnDeckCameraClearance==nil);unchanged("teardown still active")
print("PASS actual spawn deck camera guard, 3rd-person orbit/aim, ordinary clear/water/remote/bridge/cinematic/streaming/R6 and teardown")
