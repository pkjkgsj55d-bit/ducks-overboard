-- Actual generated authored lighthouse + real Beacon LocalScript.
-- Mock is a strict lifecycle simulator, not Roblox native streaming/tween timing.
VERBOSE=false
local function check(ok,why) assert(ok,"BEACON LIFECYCLE: "..why) end
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
local p=addPlayer("BeaconLifecycle",844,390,2)
p:SetAttribute("MapZone","starter")
p:SetAttribute("Saved",0)
local Harbor,tower,auth,byName
local repair={Lantern=1,Foundation=2,Stripe=2,Wall=2,Window=3,PortRim=3,Walk=4,Rim=4,Roof=4,Cap=4,Finial=4,Pennant=4,PennantTip=4}
local function name(o) return o.Name:match("^%a+") end
local function same(a,b) return math.abs(a.R-b.R)<.00001 and math.abs(a.G-b.G)<.00001 and math.abs(a.B-b.B)<.00001 end
local function authored(parent)
 local records,lookup={},{}
 for _,h in ipairs(LIGHTHOUSE) do
  local c=h[4]
  local o=Instance.new(h[2]);o.Name=h[1];o.Size=Vector3.new(unpack(h[3]))
  o.CFrame=CFrame.fromMatrix(Vector3.new(c[1],c[2],c[3]),Vector3.new(c[4],c[7],c[10]),Vector3.new(c[5],c[8],c[11]),Vector3.new(c[6],c[9],c[12]))
  o.Color=Color3.new(unpack(h[8]));o.Material=Enum.Material[h[9]];o.Transparency=h[6];o.CanCollide=h[5];o.LocalTransparencyModifier=.11;o.Parent=parent
  records[o]={color=o.Color,material=o.Material,alpha=o.Transparency,cf=o.CFrame,collide=o.CanCollide,modifier=.11}
  local n=name(o);lookup[n]=lookup[n] or o
 end
 return records,lookup
end
local function createHarbor()
 Harbor=Instance.new("Model");Harbor.Name="Harbor";Harbor.Parent=workspace
 tower=Instance.new("Model");tower.Name="Lighthouse";tower.Parent=Harbor
 auth,byName=authored(tower)
end
local function baseline(records)
 for o,v in pairs(records) do
  check(same(o.Color,v.color) and o.Material==v.material and o.Transparency==v.alpha,"authored look not restored "..o.Name)
  check(o.CFrame==v.cf and o.CanCollide==v.collide and o.LocalTransparencyModifier==v.modifier,"authority/camera modifier changed")
 end
end
local function stage(s)
 for o,v in pairs(auth) do
  if not o:IsDescendantOf(tower) then continue end
  local n=name(o);local need=repair[n];local done=need and s>=need
  local col,mat,alpha=v.color,v.material,v.alpha
  if n=="Lantern" then
   col=if not done then Color3.fromHex("39434B") elseif s>=5 then v.color else Color3.fromHex("C98B35")
   mat=if done then Enum.Material.Neon else Enum.Material.Glass
  elseif n=="Window" then
   col=if done then Color3.fromHex("FFD27A") else Color3.fromHex("39434B")
   mat=if done then Enum.Material.Neon else v.material
  elseif n=="Pennant" or n=="PennantTip" then
   alpha=if done then v.alpha else 1
  elseif need and not done then col=v.color:Lerp(Color3.fromHex("6E6A5E"),.62) end
  check(same(o.Color,col) and o.Material==mat and o.Transparency==alpha,"wrong current stage "..s.." "..o.Name)
  check(o.CFrame==v.cf and o.CanCollide==v.collide and o.LocalTransparencyModifier==v.modifier,"authority/camera modifier changed")
 end
end
local function effects()
 local folder=workspace:FindFirstChild("LocalBeacon")
 local beams,rings={},{}
 if folder then for _,q in ipairs(folder:GetChildren()) do
  check(not q.CanCollide and not q.CanQuery and not q.CanTouch,"glow authority")
  if q.Shape==Enum.PartType.Block then table.insert(beams,q) else table.insert(rings,q) end
 end end
 return folder,beams,rings
end
local function counts(b,r)
 local _,beams,rings=effects()
 check(#beams==b and #rings==r,"expected "..b.." beams and "..r.." rings, got "..#beams.." and "..#rings)
 return beams
end
-- Provide cancellable mock tweens and a delayed final-write attempt; cancelled
-- handles cannot overwrite restored/detached parts later. Existing sim Tween
-- applies immediately; this extra hook specifically tests lifecycle cancellation.
local origCreate=methods.Create
local createdTweens,canceledTweens=0,0
methods.Create=function(self,obj,info,goals)
 local t=origCreate(self,obj,info,goals)
 local cancelled=false
 createdTweens+=1
 return {Play=function()
  t.Play()
  task.delay(.8,function()
   if not cancelled and not data[obj].dead then t.Play() end
  end)
 end,Cancel=function()
  if not cancelled then canceledTweens+=1;cancelled=true end
 end}
end
-- Seed 2 begins with existing geometry; seed1 deliberately starts before it.
if SEED==2 then createHarbor() end
local ctx={player=p}
local client=runScript("Beacon",ctx)
if SEED~=2 then
 advance(.5);check(not workspace:FindFirstChild("LocalBeacon"),"missing Harbor created effects")
 createHarbor()
end
advance(.3)
stage(0);counts(0,0)
local lantern=assert(byName.Lantern);local authLantern=auth[lantern]
-- Remove a live repair part while stage is unchanged; restore old baseline and
-- reapply current state to newly arriving instance/part identity.
lantern.Parent=nil;advance(.3)
check(lantern.Material==authLantern.material and same(lantern.Color,authLantern.color),"detached early lamp baseline lost")
lantern.Parent=tower;advance(.3);stage(0)
p:SetAttribute("Saved",3);stage(1);counts(0,1)
p:SetAttribute("Saved",4);counts(0,1)
advance(1.5);counts(0,0)
p:SetAttribute("Saved",12);stage(2)
local wall=assert(byName.Wall);local wallBase=auth[wall]
wall.Parent=nil;advance(.3)
check(same(wall.Color,wallBase.color) and wall.Material==wallBase.material,"removed repair original baseline lost")
advance(1)
check(same(wall.Color,wallBase.color),"late tween rewrote detached wall")
check(canceledTweens>0,"removed part tweens were not canceled")
wall.Parent=tower;advance(.3);stage(2);counts(0,0)
p:SetAttribute("Saved",30);stage(3);advance(1.5)
p:SetAttribute("Saved",60);stage(4);advance(1.5)
p:SetAttribute("Saved",100);stage(5);counts(2,1)
advance(1.5);local beams=counts(2,0)
local first=beams[1].CFrame
advance(.2);check(beams[1].CFrame~=first,"normal beacon did not animate")
p:SetAttribute("LowFX",true);stage(5)
beams=counts(2,0);local low=beams[1].CFrame
advance(.8);check(beams[1].CFrame==low,"LowFX rewrote motion")
p:SetAttribute("LowFX",false);advance(.2);check(beams[1].CFrame~=low,"normal motion did not resume")
-- Complete repair with missing lantern: beams stop until actual lamp returns.
lantern.Parent=nil;advance(.3);counts(0,0)
check(lantern.Material==authLantern.material,"finished lamp detached baseline not restored")
lantern.Parent=tower;advance(.3);stage(5);counts(2,0)
-- Same stage replacement authored color/alpha independent of previous wrapper.
lantern.Parent=nil;advance(.3)
local fresh=Instance.new("Part");fresh.Name=lantern.Name;fresh.Color=Color3.fromHex("80DFFF");fresh.Material=Enum.Material.Metal;fresh.Transparency=.28;fresh.LocalTransparencyModifier=.11;fresh.CanCollide=false;fresh.CFrame=lantern.CFrame;fresh.Parent=tower
local freshBase={color=fresh.Color,material=fresh.Material,alpha=.28,modifier=.11,cf=fresh.CFrame,collide=false}
auth[fresh]=freshBase
advance(.3);stage(5);counts(2,0)
check(fresh.Material==Enum.Material.Neon and same(fresh.Color,freshBase.color) and fresh.Transparency==.28,"replacement stage/author baseline lost")
-- Physical map is shared starter/outer; any other world drops all local effects.
p:SetAttribute("MapZone","outer");stage(5);counts(2,0)
p:SetAttribute("MapZone","stormglass");advance(.3)
baseline(auth);check(not workspace:FindFirstChild("LocalBeacon"),"inactive world retained effects")
check(#tower.DescendantAdded.list==0 and #tower.DescendantRemoving.list==0,"inactive tower retained subscriptions")
p:SetAttribute("Saved",60);p:SetAttribute("Saved",100);advance(.5)
check(not workspace:FindFirstChild("LocalBeacon"),"inactive progress replayed effects")
p:SetAttribute("MapZone","starter");advance(.3);stage(5);counts(2,0)
-- Whole Harbor disappears/reappears with lighthouse pointer unchanged.
Harbor.Parent=nil;advance(.3);baseline(auth);check(not workspace:FindFirstChild("LocalBeacon"),"detached Harbor retained effects")
Harbor.Parent=workspace;advance(.3);stage(5);counts(2,0)
-- Whole tower replacement may arrive empty, then actual members stream back.
local oldTower,oldRecords=tower,auth
tower.Parent=nil;advance(.3);baseline(oldRecords)
check(#oldTower.DescendantAdded.list==0 and #oldTower.DescendantRemoving.list==0,"old tower subscriptions retained")
tower=Instance.new("Model");tower.Name="Lighthouse";tower.Parent=Harbor;advance(.3);counts(0,0)
auth,byName=authored(tower);advance(.3);stage(5);counts(2,0)
check(#tower.DescendantAdded.list==1 and #tower.DescendantRemoving.list==1,"duplicate new tower subscriptions")
client.Destroying:Fire();advance(.3);baseline(auth)
check(not workspace:FindFirstChild("LocalBeacon"),"teardown effects leaked")
check(#tower.DescendantAdded.list==0 and #tower.DescendantRemoving.list==0,"teardown subscriptions leaked")
p:SetAttribute("Saved",0);p:SetAttribute("MapZone","outer");advance(.5);baseline(auth)
-- Delayed initial profile replication is not a newly earned repair.
p:SetAttribute("Saved",nil)
local newClient=runScript("Beacon",{player=p});advance(.3);stage(0)
p:SetAttribute("Saved",100);advance(.3);stage(5);counts(2,0)
newClient.Destroying:Fire();advance(.3);baseline(auth)
print("PASS authored lighthouse all five saved stages, delayed tween cancellation, late replacement, unchanged-stage no replay, LowFX static, zone/root lifecycle and cleanup",createdTweens,canceledTweens)
