-- Actual native PetVisuals branches, strict source fixture. Seed 1: denied API;
-- seed 2: no compaction, first mesh retains loose owner, premium species fail closed.
VERBOSE=false
FAIL=SEED==1
NOCOMPACT=SEED==2
assert(FAIL or NOCOMPACT or SEED==3)
local me,hrp,human=addPlayer("PremiumFallback",1366,768,2)
raw[me].p.UserId=1
local cam=Instance.new("Camera");cam.CFrame=CFrame.new(0,11,0);raw[workspace].p.CurrentCamera=cam
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end;assert(SRC[n]);return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function()end,play=function()return {update=function()end,stop=function()end}end}}}
local f=assert(loadstring(SRC.PetVisuals,"PetVisuals"));local env=envFor(ctx,"PetVisuals",{Parent=parent})
env.os={clock=function()return clock end};setfenv(f,env)
context=ctx;local visual=f();context=nil
local M=ctx.cache.PetMeshes
local function advance(t) for _=1,math.ceil(t*30) do step(1/30) end end
if NOCOMPACT then
 M.request("leviathan")
 for _=1,200 do if M.get("leviathan") then break end;advance(.1) end
 assert(M.get("leviathan"),"first loose owner absent")
end
local prior=live or 0
local expected={oracle={count=31,spheres=8,markers={OracleEye=1,OracleFin=2,OracleHaloArc=8,OracleHaloGlint=4,OraclePendant=1}},nautilus={count=41,spheres=9,markers={NautilusShell=1,NautilusCrown=3,NautilusSpiral=14,NautilusEye=2,NautilusTendril=6,NautilusTendrilTip=6}}}
local function validate(model,id)
 local count,spheres,markers=0,0,{}
 for _,p in ipairs(model:GetDescendants()) do
  if p:IsA("BasePart") and not p.Name:find("Edition") and p.Name~="TierFacet" and p.Name~="EventGlint" then
   assert(not p:IsA("MeshPart"),"unexpected packed mesh")
   assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
   count+=1;markers[p.Name]=(markers[p.Name] or 0)+1
   local mesh=p:FindFirstChildOfClass("SpecialMesh")
   local unequal=math.abs(p.Size.X-p.Size.Y)>1e-5 or math.abs(p.Size.X-p.Size.Z)>1e-5
   if mesh then
    spheres+=1
    assert(mesh.Name=="PremiumSphere" and mesh.MeshType==Enum.MeshType.Sphere)
    assert(p.Shape==Enum.PartType.Block and unequal)
    assert(mesh.Scale==Vector3.new(1,1,1) and mesh.Offset==Vector3.zero)
    assert(not mesh.MeshId or mesh.MeshId=="")
   elseif p:IsA("Part") and p.Shape==Enum.PartType.Ball then
    assert(not unequal,"nonuniform Ball fallback")
   end
  end
 end
 assert(count==expected[id].count,id..":"..count)
 assert(spheres==expected[id].spheres,id.." built-in spheres:"..spheres)
 for name,n in pairs(expected[id].markers) do assert(markers[name]==n,id..":"..name) end
end
-- Seed3: optional packed assets actually available, but remote LOD deliberately
-- selects native art. This is distinct from the two allocator failure modes.
if SEED==3 then
 M.request("oracle");M.request("nautilus")
 for _=1,300 do if M.get("oracle") and M.get("nautilus") then break end;advance(.1) end
 assert(M.get("oracle") and M.get("nautilus"))
 local remote,r=addPlayer("Remote",844,390,2);raw[remote].p.UserId=8
 local slots={{key="oracle:Normal:Normal",species="oracle",variant="Normal",tier="Normal"},{key="nautilus:Normal:Normal",species="nautilus",variant="Normal",tier="Normal"}}
 local payload=methods.JSONEncode(nil,slots)
 function methods.JSONDecode(_,s) assert(s==payload);return slots end
 remote:SetAttribute("EquippedPetSlots",payload);r.CFrame=CFrame.new(80,9,0)
 visual.follow(remote,"oracle",false);advance(.5)
 local folder=workspace.PetPresentation.Followers
 assert(#folder:GetChildren()==2)
 for i,sl in ipairs(slots) do validate(assert(folder:FindFirstChild("Slot"..i.."_"..sl.species.."_Normal_Normal")),sl.species) end
 r.CFrame=CFrame.new(200,9,0);advance(2);assert(#folder:GetChildren()==0)
 Players.PlayerRemoving:Fire(remote);remote.Parent=nil;advance(.2)
 print("PASS remote LOD intentionally uses premium native Oracle31/Nautilus41 despite ready packed content")
 return
end
local gui=Instance.new("ScreenGui");gui.Parent=me.PlayerGui
for _,id in ipairs({"oracle","nautilus"}) do
 local v=Instance.new("ViewportFrame");v.Size=UDim2.fromOffset(100,100);v.Parent=gui;setSize(v,100,100)
 local stop=visual.mountPreview(v,id,true,1);advance(21)
 assert(not M.get(id),id.." unexpectedly acquired loose mesh")
 local m=assert(v.PetPreviewWorld:FindFirstChild(id));validate(m,id)
 local name=if id=="oracle" then "OracleHaloArc" else "NautilusTendril"
 local a=m[name].CFrame;advance(.5);assert(m[name].CFrame~=a,"motion absent")
 setSize(v,96,132);advance(.2);validate(m,id)
 local Framing=ctx.cache.PetPreviewFraming
 for _,size in ipairs({{100,100},{80,125},{88,43}}) do
  setSize(v,size[1],size[2])
  for _=1,24 do
   advance(.25)
   local cam=v.CurrentCamera
   local back=-cam.CFrame.LookVector;local right=cam.CFrame.RightVector;local up=back:Cross(right)
   local pts={}
   for _,part in ipairs(m:GetDescendants()) do
    if part:IsA("BasePart") and part.Transparency<.98 then
     local h=part.Size*.5
     for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
      local d=(part.CFrame*CFrame.new(h.X*x,h.Y*y,h.Z*z)).Position-cam.CFrame.Position
      table.insert(pts,Vector3.new(d:Dot(right),d:Dot(up),d:Dot(back)))
     end end end
    end
   end
   local box=assert(Framing.project(pts,{x=0,y=0,z=0,distance=0,aspect=size[1]/size[2],fov=cam.FieldOfView}))
   assert(math.max(math.abs(box.minX),math.abs(box.maxX),math.abs(box.minY),math.abs(box.maxY))<.995,id.." premium native crop")
  end
 end
 stop();assert(not v:FindFirstChild("PetPreviewWorld") and not v.CurrentCamera)
 v:Destroy()
end
assert((live or 0)==prior,"failed mesh request leaked live editable geometry")
local slots={}
for i=1,4 do local id=if i%2==1 then "oracle" else "nautilus";slots[i]={key=id..":Normal:Normal",species=id,variant="Normal",tier="Normal"} end
local snapshots={}
function methods.JSONDecode(_,s) return assert(snapshots[s]) end
local function publish(p,value)
 local js=methods.JSONEncode(nil,value);snapshots[js]=value;p:SetAttribute("EquippedPetSlots",js)
end
publish(me,slots);visual.follow(me,"oracle",false);advance(.4)
local folder=workspace.PetPresentation.Followers
assert(#folder:GetChildren()==4)
for i,sl in ipairs(slots) do validate(assert(folder:FindFirstChild("Slot"..i.."_"..sl.species.."_Normal_Normal")),sl.species) end
local before=created;advance(2);assert(created==before,"stable native follower allocation")
me:SetAttribute("LowFX",true);hrp.CFrame=CFrame.new(9,9,0);advance(.5)
assert(#folder:GetChildren()==4)
for i,sl in ipairs(slots) do validate(assert(folder:FindFirstChild("Slot"..i.."_"..sl.species.."_Normal_Normal")),sl.species) end
-- Optional hatch world reveal under denied API: same real fallback, stable camera.
local effects=workspace.PetPresentation.Effects
for _,id in ipairs({"oracle","nautilus"}) do
 local priorCF=cam.CFrame
 local cancel,duration=visual.hatch(id,Vector3.new(9,9,0),false,true,me)
 assert(duration==.9);advance(.76)
 local group=assert(effects:FindFirstChild("Hatch_"..id))
 validate(assert(group:FindFirstChild(id)),id)
 assert(cam.CFrame==priorCF);cancel();assert(not effects:FindFirstChild("Hatch_"..id))
end
-- Worst bounded visible crowd: four local + twelve nearest remote slots,
-- even though twenty remote slots requested. Every rendered native model is capped.
local remotes={}
for i=1,5 do
 local remote,r=addPlayer("Crowd"..i,844,390,2);raw[remote].p.UserId=10+i
 r.CFrame=CFrame.new(i*8,9,0);publish(remote,slots)
 visual.follow(remote,"oracle",false);remotes[i]={p=remote,r=r}
end
advance(.5);assert(#folder:GetChildren()==16)
local total=0
for _,model in ipairs(folder:GetChildren()) do
 local id=if model.Name:find("_oracle_") then "oracle" else "nautilus"
 validate(model,id);total+=expected[id].count
end
assert(total<=16*41)
local stable=created;advance(1);assert(created==stable)
for _,rec in ipairs(remotes) do rec.r.CFrame=CFrame.new(210,9,0) end
advance(2);assert(#folder:GetChildren()==4)
for _,rec in ipairs(remotes) do Players.PlayerRemoving:Fire(rec.p);rec.p.Parent=nil end
advance(.2)
human.Health=0;advance(.4);assert(#folder:GetChildren()==0)
visual.cleanup(me)
print("PASS premium native",if FAIL then "denied" else "no compaction", "Oracle31/Nautilus41, motion/portrait/hatch, four-slot bounded Part budget, LowFX, stable allocation, no leaked editable meshes, cleanup")
