-- Actual generated four-world geometry + actual PortalZoneRender client.
-- The strict mock holds instance wrappers through parent tables, unlike native
-- Roblox. Explicitly evict weak cache keys to model wrapper collection; this
-- is not evidence that native collection occurred on a particular device.
VERBOSE=false
local function check(ok,why) assert(ok,"PORTAL DRAW LIFECYCLE: "..why) end
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules"}) do
 if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
runScript("MapExpansion",{})
local root=assert(workspace:FindFirstChild("MapExpansionPreview"))
for _=1,120 do if root:GetAttribute("GeometryParts") then break end;step(1/30) end
check(root:GetAttribute("GeometryParts")~=nil,"actual geometry did not finish")
local p=addPlayer("Lifecycle",844,390,2)
p:SetAttribute("MapZone","starter")
local function stepFor(s) for _=1,math.ceil(s*30) do step(1/30) end end
local tracked={}
local groups={}
for _,id in ipairs({"outer","stormglass","embervault","aurora"}) do
 local g=assert(root:FindFirstChild(id));groups[id]=g
 local partCount,guiCount=0,0
 for _,obj in ipairs(g:GetDescendants()) do
  if obj:IsA("BasePart") then
   obj.LocalTransparencyModifier=.12
   tracked[obj]={id=id,key="LocalTransparencyModifier",was=.12,hidden=1,cf=obj.CFrame,collide=obj.CanCollide,query=obj.CanQuery}
   partCount+=1
  elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
   obj.Enabled=true
   tracked[obj]={id=id,key="Enabled",was=true,hidden=false}
   guiCount+=1
  end
 end
 check(partCount>20 and guiCount>0,"actual zone not authored "..id)
end
-- The mock default for an unset LocalTransparencyModifier is nil, not the
-- native numeric zero. Supply that actual engine default for remaining gates.
for _,obj in ipairs(root:GetDescendants()) do
 if obj:IsA("BasePart") and obj.LocalTransparencyModifier==nil then obj.LocalTransparencyModifier=0 end
end
local parent={}
local ctx={player=p}
local scriptObj={Parent=parent,Destroying=signal()}
local env=envFor(ctx,"PortalZoneRender",scriptObj)
local weakTables={}
env.setmetatable=function(t,mt)
 if mt and mt.__mode=="k" then table.insert(weakTables,t) end
 return setmetatable(t,mt)
end
local f=assert(loadstring(SRC.PortalZoneRender));setfenv(f,env);resume(coroutine.create(f),ctx)
local function expect(zone)
 for o,v in pairs(tracked) do
  local active=v.id==zone or (v.id=="outer" and zone=="starter")
  check(o[v.key]==(if active then v.was else v.hidden),"wrong draw state "..v.id.." "..o.Name)
  if v.cf then check(o.CFrame==v.cf and o.CanCollide==v.collide and o.CanQuery==v.query,"authority altered") end
 end
end
expect("starter")
-- Controlled wrapper eviction: weak keys can disappear even though the engine
-- preserves the instance and its local hidden modifier. Do not alter any object.
local evicted=0
for _,t in ipairs(weakTables) do for key in pairs(t) do t[key]=nil;evicted+=1 end end
print("Controlled weak-record eviction count",evicted)
p:SetAttribute("MapZone","stormglass");stepFor(.3)
expect("stormglass")
for _,z in ipairs({"embervault","aurora","embervault","stormglass","starter"}) do p:SetAttribute("MapZone",z);stepFor(.3);expect(z) end
local storm=groups.stormglass
local function addPart(parent,alpha)
 local pt=Instance.new("Part");pt.Name="Lifecycle test part";pt.LocalTransparencyModifier=alpha;pt.CanCollide=false;pt.Parent=parent;return pt
end
-- Mock Parent does not fire DescendantRemoving itself: emulate documented
-- immediate and deferred ancestry delivery explicitly around actual reparent.
local subtree=Instance.new("Model");subtree.Name="Replacement subtree"
local a=addPart(subtree,.23)
local sign=Instance.new("BillboardGui");sign.Enabled=true;sign.Parent=a
subtree.Parent=storm
check(a.LocalTransparencyModifier==1 and not sign.Enabled,"late nested subtree not hidden")
storm.DescendantRemoving:Fire(subtree);subtree.Parent=nil
check(a.LocalTransparencyModifier==.23 and sign.Enabled,"immediate subtree detach not restored")
a.LocalTransparencyModifier=.31;subtree.Parent=storm
check(a.LocalTransparencyModifier==1 and not sign.Enabled,"subtree rearrival not hidden")
-- Deferred callback arrives after the direct object's Parent becomes nil.
local direct=addPart(storm,.42)
check(direct.LocalTransparencyModifier==1,"direct not hidden")
direct.Parent=nil;storm.DescendantRemoving:Fire(direct)
check(direct.LocalTransparencyModifier==.42,"deferred detached record not restored")
direct.LocalTransparencyModifier=.47;direct.Parent=storm
check(direct.LocalTransparencyModifier==1,"rearrived direct object not hidden")
-- A deferred old removal can arrive AFTER the wrapper has reentered.
-- It must not leave that actual off-map subtree visible indefinitely.
local stale=addPart(storm,.39)
local staleSign=Instance.new("BillboardGui");staleSign.Enabled=true;staleSign.Parent=stale
stale.Parent=nil;stale.Parent=storm
storm.DescendantRemoving:Fire(stale)
stepFor(.3)
check(stale.LocalTransparencyModifier==1 and not staleSign.Enabled,"deferred stale removal exposed reentered hidden subtree")
-- Real authored hidden-group transfer: new group sees alpha already hidden,
-- then the old group's delayed removal restores it. Reassociate globally.
local ember=groups.embervault
local cross
for o,v in pairs(tracked) do
 if v.id=="stormglass" and v.cf and not o.CanCollide and #o:GetDescendants()==0 then cross=o;break end
end
check(cross~=nil,"missing actual non-support authored transfer part")
local crossParent=cross.Parent
cross.Parent=ember
storm.DescendantRemoving:Fire(cross)
stepFor(.1)
check(cross.LocalTransparencyModifier==1,"deferred cross-group removal exposed authored part")
tracked[cross].id="embervault"
p:SetAttribute("MapZone","embervault");stepFor(.3)
expect("embervault")
check(cross.LocalTransparencyModifier==.12,"cross-group actual arrival lost original alpha")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
cross.Parent=crossParent
ember.DescendantRemoving:Fire(cross)
stepFor(.1)
tracked[cross].id="stormglass"
expect("starter")
-- The stale source group may be torn down before reconciliation. A nested
-- part + sign must be reassociated to the currently hidden destination.
local transfer=Instance.new("Model");transfer.Parent=storm
local tx=addPart(transfer,.27)
local txSign=Instance.new("BillboardGui");txSign.Enabled=true;txSign.Parent=tx
transfer.Parent=ember
storm.DescendantRemoving:Fire(transfer)
storm.Parent=nil
stepFor(.3)
check(tx.LocalTransparencyModifier==1 and not txSign.Enabled,"source teardown lost pending cross-group transfer")
storm.Parent=root;stepFor(.3)
p:SetAttribute("MapZone","embervault");stepFor(.3)
check(tx.LocalTransparencyModifier==.27 and txSign.Enabled,"nested cross-group baseline lost at arrival")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
-- Source forget before its delayed removal signal can be delivered.
local forgetTransfer=Instance.new("Model");forgetTransfer.Parent=storm
local ft=addPart(forgetTransfer,.43)
forgetTransfer.Parent=ember
p:SetAttribute("MapZone","stormglass");stepFor(.1)
check(ft.LocalTransparencyModifier==1,"source became visible before callback; destination exposed")
p:SetAttribute("MapZone","embervault");stepFor(.3)
check(ft.LocalTransparencyModifier==.43,"source forget transfer baseline lost on arrival")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
-- Independent local effect while hidden, then destination add precedes
-- old removal. Stale source must never overwrite the latest captured alpha.
local overlapping=addPart(storm,.22)
overlapping.LocalTransparencyModifier=.61
overlapping.Parent=ember
storm.DescendantRemoving:Fire(overlapping)
stepFor(.1)
check(overlapping.LocalTransparencyModifier==1,"overlapping transfer not concealed")
p:SetAttribute("MapZone","embervault");stepFor(.3)
check(overlapping.LocalTransparencyModifier==.61,"stale source clobbered newer independent alpha")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
-- Two delayed old removals in reverse order across three hidden groups.
overlapping.LocalTransparencyModifier=.73
overlapping.Parent=groups.aurora
overlapping.Parent=storm
groups.aurora.DescendantRemoving:Fire(overlapping)
ember.DescendantRemoving:Fire(overlapping)
stepFor(.1)
check(overlapping.LocalTransparencyModifier==1,"multi-hop deferred transfer not concealed")
p:SetAttribute("MapZone","stormglass");stepFor(.3)
check(overlapping.LocalTransparencyModifier==.73,"multi-hop transfer lost newest independent alpha")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
-- A queued add must not conceal a now unrelated detached object.
local gone=addPart(storm,.62)
storm.DescendantRemoving:Fire(gone);gone.Parent=nil
storm.DescendantAdded:Fire(gone)
check(gone.LocalTransparencyModifier==.62,"stale queued add concealed detached object")
-- Nested destroyed objects emit ancestry callbacks and must not retain old records.
local doomed=Instance.new("Model");doomed.Parent=storm
local dead=addPart(doomed,.13);local deadSign=Instance.new("BillboardGui");deadSign.Enabled=true;deadSign.Parent=dead
storm.DescendantRemoving:Fire(doomed);doomed:Destroy()
storm.DescendantRemoving:Fire(dead);storm.DescendantRemoving:Fire(deadSign)
-- Independent local effect changed a hidden modifier: don't overwrite it
-- on release; a genuinely pre-hidden sign stays disabled on arrival.
local independent=addPart(storm,.16);independent.LocalTransparencyModifier=.55
local preHidden=Instance.new("SurfaceGui");preHidden.Enabled=false;preHidden.Parent=independent
p:SetAttribute("MapZone","stormglass");stepFor(.3);expect("stormglass")
check(stale.LocalTransparencyModifier==.39 and staleSign.Enabled,"stale removal lost original alpha on real arrival")
check(independent.LocalTransparencyModifier==.55 and not preHidden.Enabled,"concurrent effect or original disabled baseline overwritten")
check(a.LocalTransparencyModifier==.31 and sign.Enabled and direct.LocalTransparencyModifier==.47,"rearrival baselines lost")
check(#storm.DescendantAdded.list==0 and #storm.DescendantRemoving.list==0,"visible group leaked listeners")
p:SetAttribute("MapZone","starter");stepFor(.3);expect("starter")
check(#storm.DescendantAdded.list==1 and #storm.DescendantRemoving.list==1,"duplicate lifecycle listeners")
-- A full hidden model can disappear/reappear without taking the root with it.
storm.Parent=nil;stepFor(.3)
check(#storm.DescendantAdded.list==0 and #storm.DescendantRemoving.list==0 and a.LocalTransparencyModifier==.31,"whole model detach not released")
storm.Parent=root;stepFor(.3);expect("starter")
check(#storm.DescendantAdded.list==1 and #storm.DescendantRemoving.list==1,"whole model reentered with duplicate listeners")
-- Remove whole root, then restore it and ensure original values before re-hide.
root.Parent=nil;stepFor(.3)
for o,v in pairs(tracked) do check(o[v.key]==v.was,"root detach left hidden modifier") end
check(#storm.DescendantAdded.list==0 and #storm.DescendantRemoving.list==0,"root detach leaked listeners")
root.Parent=workspace;stepFor(.3);expect("starter")
p:SetAttribute("MapZone","aurora");stepFor(.3);expect("aurora")
scriptObj.Destroying:Fire();stepFor(.3)
for o,v in pairs(tracked) do check(o[v.key]==v.was,"teardown left hidden modifier") end
check(#storm.DescendantAdded.list==0 and #storm.DescendantRemoving.list==0,"teardown leaked listeners")
print("PASS actual four generated map groups; weak-wrapper eviction simulated "..evicted.."; immediate/deferred nested detach/readd/destroy, stale add, root rearrival, unchanged authority and cleanup")
