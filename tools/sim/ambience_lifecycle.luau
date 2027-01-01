-- Actual current authored Harbor geometry + real Ambience source, with strict
-- lifecycle/ownership probes. Mock does not emulate native streaming or audio.
VERBOSE=false
local function check(ok,why) assert(ok,"AMBIENCE LIFECYCLE: "..why) end
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
local p=addPlayer("AmbienceLifecycle",844,390,2)
local dock=assert(Rep:FindFirstChild("Dock"))
p:SetAttribute("MapZone","starter")
local Harbor=Instance.new("Model");Harbor.Name="Harbor"
local groups,auth={},{}
for _,h in ipairs(HARBOR) do
 local g=groups[h[1]]
 if not g then g=Instance.new("Model");g.Name=h[1];g.Parent=Harbor;groups[h[1]]=g end
 local o=Instance.new(h[3]);o.Name=h[2];o.Size=Vector3.new(unpack(h[4]))
 local c=h[5]
 o.CFrame=CFrame.fromMatrix(Vector3.new(c[1],c[2],c[3]),Vector3.new(c[4],c[7],c[10]),Vector3.new(c[5],c[8],c[11]),Vector3.new(c[6],c[9],c[12]))
 o.Color=Color3.new(unpack(h[6]));o.Material=Enum.Material[h[7]]
 if h[3]=="Part" then o.Shape=Enum.PartType[h[8]] end
 o.Transparency=h[9];o.CanCollide=h[10];o.CanQuery=h[11];o.CanTouch=h[12];o.Anchored=h[13];o.Parent=g
 auth[o]={cf=o.CFrame,collide=o.CanCollide,query=o.CanQuery,touch=o.CanTouch}
end
local C=assert(loadstring(SRC.Config))()
local function find(group,pattern)
 for _,o in ipairs(group:GetChildren()) do if o:IsA("BasePart") and o.Name:match(pattern) then return o end end
end
local frond=assert(find(groups.Poppy,"^Frond_"))
local bark=assert(find(groups.Poppy,"^Bark_"))
local shade=assert(find(groups.Poppy,"^Parasol_"))
local ripple=assert(find(groups.OpenSea,"^Ripple_"))
local function noAuthority()
 for o,v in pairs(auth) do
  check(o.CanCollide==v.collide and o.CanQuery==v.query and o.CanTouch==v.touch,"authority flags changed "..o.Name)
  if v.collide or v.query or v.touch then check(o.CFrame==v.cf,"physical/query support moved "..o.Name) end
 end
end
local function allRest()
 for o,v in pairs(auth) do check(o.CFrame==v.cf,"authored transform not restored "..o.Name) end
 noAuthority()
end
-- Track actual calls to Play/Stop and reject duplicate/stale BulkMoveTo input.
local playing,plays,stops={},0,0
local oldPlay,oldStop=methods.Play,methods.Stop
methods.Play=function(o)
 if o:IsA("Sound") then check(not playing[o],"duplicate sound Play");playing[o]=true;plays+=1 end
 return oldPlay(o)
end
methods.Stop=function(o)
 if o:IsA("Sound") then if playing[o] then stops+=1 end;playing[o]=nil end
 return oldStop(o)
end
local oldBulk=methods.BulkMoveTo
local calls,total,peak=0,0,0
methods.BulkMoveTo=function(w,parts,frames,mode)
 local seen={}
 for _,o in ipairs(parts) do
  check(not seen[o],"duplicate moving part "..o.Name);seen[o]=true
  check(o:IsDescendantOf(Harbor) and Harbor.Parent==workspace,"stale moving wrapper "..o.Name)
  check(not o.CanCollide and not o.CanQuery and not o.CanTouch,"physical support in motion")
 end
 calls+=1;total+=#parts;peak=math.max(peak,#parts)
 return oldBulk(w,parts,frames,mode)
end
local function audio(expected)
 local folders=0;local f
 for _,o in ipairs(workspace:GetChildren()) do if o.Name=="Ambience" then folders+=1;f=o end end
 local active=0
 for o in pairs(playing) do active+=1;check(f and o:IsDescendantOf(f),"playing detached sound") end
 if not expected then check(folders==0 and active==0,"inactive audio folder/loops");return nil end
 check(folders==1 and active==2+#C.Lanes,"exact one audio folder and loop set")
 local surf,wind,roar=0,0,0
 for _,o in ipairs(f:GetDescendants()) do if o:IsA("Sound") then
  check(o.Looped and o:FindFirstChildOfClass("EqualizerSoundEffect"),"sound loop/EQ changed")
  if o.PlaybackSpeed==.42 then surf+=1;check(o.SoundId=="rbxasset://sounds/action_swim.mp3","surf asset changed")
  elseif o.PlaybackSpeed==.34 then wind+=1;check(o.SoundId=="rbxasset://sounds/action_falling.mp3","wind asset changed")
  elseif o.PlaybackSpeed==.62 then roar+=1;check(o.SoundId=="rbxasset://sounds/action_falling.mp3" and o.RollOffMinDistance==14 and o.RollOffMaxDistance==95,"roar sound changed")
  else error("unexpected sound speed") end
 end end
 check(surf==1 and wind==1 and roar==#C.Lanes,"audio mix counts")
 return f
end
local function moving(o)
 local before=o.CFrame
 advance(.6)
 check(o.CFrame~=before,"motion absent "..o.Name)
end
if SEED==2 then Harbor.Parent=workspace;dock:SetAttribute("Epoch",0) else dock:SetAttribute("Epoch",nil) end
local client=runScript("Ambience",{player=p})
if SEED~=2 then
 advance(.3);audio(false)
 dock:SetAttribute("Epoch",0);advance(.3);audio(false)
 -- Partial arrival: no OpenSea or three of the four named lanes.
 for key,g in pairs(groups) do if key~="Poppy" then g.Parent=nil end end
 Harbor.Parent=workspace;advance(.6);audio(true);moving(frond)
 for key,g in pairs(groups) do if key~="Poppy" then g.Parent=Harbor end end
end
advance(.8)
local originalAudio=audio(true)
moving(frond);moving(bark);moving(shade);moving(ripple);noAuthority()
-- Sound mix remains the original generic assets and actual clock-based
-- wave sound; wait for a real wave near the pier and verify volume.
local heard=false
for _=1,1200 do
 advance(.1)
 for _,s in ipairs(originalAudio:GetDescendants()) do if s:IsA("Sound") and s.PlaybackSpeed==.62 and s.Volume>0 then heard=true end end
 if heard then break end
end
check(heard,"actual breaker roar never audible")
p:SetAttribute("LowFX",true)
local static=frond.CFrame;local prev=calls;advance(.8)
check(frond.CFrame==static and calls==prev,"LowFX continued motion")
p:SetAttribute("SoundOff",true);advance(.2)
for _,s in ipairs(originalAudio:GetDescendants()) do if s:IsA("Sound") then check(s.Volume==0,"SoundOff ignored") end end
p:SetAttribute("SoundOff",false);p:SetAttribute("LowFX",false);moving(frond)
-- Mock removal signal may not fire, so require the production stale guard
-- and bounded reconciliation to drop and restore the actual wrapper.
frond.Parent=nil;advance(.65)
check(frond.CFrame==auth[frond].cf,"detached frond not restored")
frond.Parent=groups.Poppy;advance(.65);moving(frond)
check(audio(true)==originalAudio,"partial arrival duplicated audio")
-- When LowFX stops all motion, the periodic lifecycle fallback still
-- restores/drops a detached wrapper, then accepts it without animation.
p:SetAttribute("LowFX",true);local lowCalls=calls
frond.Parent=nil;advance(.65)
check(frond.CFrame==auth[frond].cf and calls==lowCalls,"LowFX removal retained stale pose or writes")
frond.Parent=groups.Poppy;advance(.65)
check(frond.CFrame==auth[frond].cf and calls==lowCalls,"LowFX reentry animated")
p:SetAttribute("LowFX",false);moving(frond)

groups.OpenSea.Parent=nil;advance(.65)
for o,v in pairs(auth) do if o:IsDescendantOf(groups.OpenSea) then check(o.CFrame==v.cf,"detached sea not restored") end end
groups.OpenSea.Parent=Harbor;advance(.65);moving(ripple)
-- New generic plant and overlapping nested Sway ownership; one part also
-- has a real solid/query flag and must never enter the cosmetic registry.
local plant=Instance.new("Model");plant.Name="Late Sway plant";plant:SetAttribute("Sway",1)
local nested=Instance.new("Model");nested.Name="Nested Sway";nested:SetAttribute("Sway",2);nested.Parent=plant
local function makePlant(parent,solid,x)
 local o=Instance.new("Part");o.Name="Late leaf";o.Size=Vector3.new(1,1,1);o.CFrame=CFrame.new(30,7+x,30)
 o.CanCollide=solid;o.CanQuery=solid;o.CanTouch=solid;o.Anchored=true;o.Parent=parent
 auth[o]={cf=o.CFrame,collide=solid,query=solid,touch=solid};return o
end
local bush=makePlant(nested,false,2);local floor=makePlant(nested,true,0)
plant.Parent=Harbor
frond:SetAttribute("Sway",1) -- already claimed by the authored palm; no duplicate
advance(.8);moving(bush);check(floor.CFrame==auth[floor].cf,"generic Sway moved actual support");noAuthority()
local replacement=makePlant(nested,false,4);advance(.8);moving(replacement)
replacement:Destroy();advance(.8)
check(replacement.Parent==nil,"destroyed leaf reappeared");auth[replacement]=nil
-- A standalone tagged cosmetic can become a real physical/query support
-- before it is removed. It must be dropped without stalling unrelated palms.
local guarded=makePlant(nested,false,5);guarded:SetAttribute("Sway",2)
advance(.7);moving(guarded)
guarded.CanCollide,guarded.CanQuery,guarded.CanTouch=true,true,true
local locked=guarded.CFrame
auth[guarded]={cf=locked,collide=true,query=true,touch=true}
advance(.7)
check(guarded.CFrame==locked,"newly authoritative support moved")
moving(frond)
-- When the part becomes decorative again, the newly authored rest is used.
guarded.CanCollide,guarded.CanQuery,guarded.CanTouch=false,false,false
guarded.CFrame=CFrame.new(31,12,30)
auth[guarded]={cf=guarded.CFrame,collide=false,query=false,touch=false}
advance(.7);moving(guarded)

-- Zone leave must immediately restore authored transforms and destroy
-- the actual sound cohort, not merely mute loops still running.
for _,id in ipairs({"stormglass","embervault","aurora"}) do
 p:SetAttribute("MapZone",id);advance(.3);audio(false);allRest()
 local off=calls;advance(.8);check(calls==off,"inactive world wrote movement")
 p:SetAttribute("MapZone","starter");advance(.7);audio(true);moving(frond)
end
p:SetAttribute("MapZone","outer");advance(.3);audio(true);moving(frond)
-- Whole Harbor stream-out and replacement with same existing wrappers.
local oldHarbor=Harbor;oldHarbor.Parent=nil;advance(.3);allRest();audio(false)
check(#oldHarbor.DescendantAdded.list==0 and #oldHarbor.DescendantRemoving.list==0,"old root retained lifecycle subscriptions")
Harbor=Instance.new("Model");Harbor.Name="Harbor";Harbor.Parent=workspace
advance(.3);audio(true)
for _,g in pairs(groups) do g.Parent=Harbor end
plant.Parent=Harbor
advance(.7);moving(frond);moving(ripple);moving(bush)
check(#Harbor.DescendantAdded.list==1 and #Harbor.DescendantRemoving.list==1,"duplicate new root subscriptions")
client.Destroying:Fire();advance(.3);allRest();audio(false)
check(#Harbor.DescendantAdded.list==0 and #Harbor.DescendantRemoving.list==0,"teardown subscriptions leaked")
local stoppedCalls=calls;p:SetAttribute("MapZone","starter");advance(.8)
check(calls==stoppedCalls and plays==stops,"teardown retained motion or audio")
print("PASS actual authored Ambience partial/whole root lifecycle, unique audio loops, real wave roar, LowFX, generic nested Sway/safe authority, cleanup",plays,stops,peak,total)
