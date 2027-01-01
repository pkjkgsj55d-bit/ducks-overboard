-- Strict visual wardrobe lifecycle with read-only server attribute mirrors.
VERBOSE=false
local p,r=addPlayer("A",844,390,2)
local b,br=addPlayer("B",844,390,2)
local function check(ok,why) assert(ok,"SIM FAILED: "..why) end
local function set(who,slot,id) who:SetAttribute("ExpeditionWearable_"..slot,id) end
local function folder(who,slot) return who.Character:FindFirstChild("ExpeditionWearable_"..slot) end
local function steps(n) for _=1,n do step(1/30) end end
local function count(parent,class)
 local n=0
 for _,x in ipairs(parent:GetDescendants()) do if x:IsA(class) then n+=1 end end
 return n
end
local function validate(who)
 for _,slot in ipairs({"trail","charm","badge","crest","signal"}) do
  local f=folder(who,slot)
  if f then for _,x in ipairs(f:GetDescendants()) do if x:IsA("BasePart") then
   check(x.Massless and not x.Anchored and not x.CanCollide and not x.CanTouch and not x.CanQuery and not x.CastShadow,"visual part changed physics")
   check(x:FindFirstChildOfClass("WeldConstraint")~=nil,"unwelded cosmetic")
  end end end
 end
end
set(p,"charm","beacon_charm")
set(p,"trail","copper_trail")
set(p,"badge","cobalt_badge")
set(p,"crest","prism_crest")
set(p,"signal","signal_pin")
set(b,"signal","signal_pin")
set(b,"trail","solar_trail")
local cam=Instance.new("Camera") cam.CFrame=CFrame.lookAt(Vector3.new(35,10,0),Vector3.new(0,10,0)) cam.Parent=workspace
workspace.CurrentCamera=cam
r.CFrame=CFrame.new(30,9,0)
local client=runScript("WardrobeVisuals",{player=p})
steps(4)
validate(p); validate(b)
check(count(folder(p,"charm"),"BasePart")==5,"Beacon Charm actual lighthouse model")
check(count(folder(p,"badge"),"BasePart")==2 and count(folder(p,"crest"),"BasePart")==4,"badge/crest missing")
check(count(folder(p,"trail"),"Trail")==1 and count(folder(b,"trail"),"Trail")==1,"trail effect missing")
local gui=folder(p,"signal"):FindFirstChild("PersonalHarborCompass")
check(gui and gui.Enabled and gui:FindFirstChildOfClass("TextLabel").Text=="HARBOR  \u{2191}","Signal Pin direction wrong")
check(folder(b,"signal"):FindFirstChild("PersonalHarborCompass")==nil,"personal compass exposed to other players")
local compassLabel=gui:FindFirstChildOfClass("TextLabel")
local compassRim=assert(compassLabel:FindFirstChild("HarborLabelRim"))
check(compassLabel.Font==Enum.Font.FredokaOne and compassLabel.TextStrokeTransparency==.12 and compassRim.Thickness==2 and compassRim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border,"actual compass style")
local before=created
steps(60)
check(created==before,"per-frame new instances")
cam.CFrame=CFrame.lookAt(Vector3.new(35,10,0),Vector3.new(70,10,0))
steps(4)
check(gui:FindFirstChildOfClass("TextLabel").Text=="HARBOR  \u{2193}","camera turn compass direction wrong")
p:SetAttribute("SecretObbyActive",true); steps(4); check(not gui.Enabled,"compass visible in obby")
p:SetAttribute("SecretObbyActive",false); steps(4); check(gui.Enabled,"compass did not restore")
p:SetAttribute("LowFX",true)
check(count(folder(p,"trail"),"Trail")==0 and count(folder(b,"trail"),"Trail")==0,"LowFX ribbons retained")
check(r:FindFirstChild("ExpeditionTrailA")==nil,"old trail attachment leaked")
steps(4)
check(gui:FindFirstChildOfClass("TextLabel").BackgroundTransparency==.24,"LowFX compass still pulses")
p:SetAttribute("LowFX",false); check(count(folder(p,"trail"),"Trail")==1,"normal ribbon missing")
local old=folder(p,"trail")
set(p,"trail","solar_trail")
check(old.Parent==nil and count(folder(p,"trail"),"Trail")==1,"replace trail leaked")
set(p,"badge","beacon_charm"); check(not folder(p,"badge"),"wrong slot accepted")
set(p,"trail",""); check(not folder(p,"trail") and not r:FindFirstChild("ExpeditionTrailA"),"unequip failed")
local oldChar=p.Character
local oldCharm=folder(p,"charm")
local new=Instance.new("Model") new.Name="RespawnAvatar" new.Parent=workspace
local torso=Instance.new("Part") torso.Name="Torso" torso.Size=Vector3.new(2,2,1) torso.Parent=new
local head=Instance.new("Part") head.Name="Head" head.Size=Vector3.new(1.2,1.2,1.2) head.Parent=new
local root=Instance.new("Part") root.Name="HumanoidRootPart" root.Size=Vector3.new(2,2,1) root.Parent=new
p.Character=new
check(oldCharm.Parent==nil and folder(p,"charm")~=nil and folder(p,"crest")~=nil,"respawn cleanup/rebuild failed")
local remote=folder(b,"trail")
Players.PlayerRemoving:Fire(b); b.Parent=nil
check(remote.Parent==nil and not br:FindFirstChild("ExpeditionTrailA"),"remote leave leaked")
client.Destroying:Fire()
check(not folder(p,"charm") and not folder(p,"signal") and not folder(p,"crest"),"destroy leaked")
print("Owned wardrobe actual client lifecycle PASS: 3D charms, two trails, badge, crest, personal compass, LowFX, replacement and cleanup")
