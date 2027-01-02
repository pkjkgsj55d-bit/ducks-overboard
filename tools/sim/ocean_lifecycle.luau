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
for _,name in ipairs({"MapExpansionPolicy"}) do
    if not shared:FindFirstChild(name) then local h=make("Folder");h.Name=name;h.Parent=shared;data[h].mod=name end
end
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules"}) do
 if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
runScript("MapExpansion",{})
local expansion=assert(workspace:FindFirstChild("MapExpansionPreview"))
for _=1,120 do if expansion:GetAttribute("GeometryParts") then break end;step(1/30) end
check(expansion:GetAttribute("GeometryParts")~=nil,"actual map geometry absent")
local C=loadstring(SRC.Config)()
local p,r=addPlayer("OceanLifecycle",844,390,2)
local peer,pr=addPlayer("Peer",844,390,2)
p:SetAttribute("Taken",string.rep("0",#C.Spots));p:SetAttribute("MapZone","starter")
peer:SetAttribute("MapZone","starter")
p:SetAttribute("Flock",string.rep("1,",119).."1")
peer:SetAttribute("Flock","2,2,2,2")
local ctx={player=p}
local parent={}
function parent:WaitForChild(n) assert(n=="FlockParade" and SRC[n]);return {__mod=n,Parent=self} end
local obj={Parent=parent,Destroying=signal()}
local f=assert(loadstring(SRC.Ocean));setfenv(f,envFor(ctx,"Ocean",obj))
local O=f()
local epoch=workspace:GetServerTimeNow()
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
local renderBefore=#Run.RenderStepped.list
local leaveBefore=#Players.PlayerRemoving.list
context=ctx;O.start(C,p,epoch);context=nil
local surf=assert(workspace:FindFirstChild("LocalSurf"))
advance(.5)
check(#surf:GetChildren()==27,"exact visible local/peer flock, no obsolete starter markers")
-- Existing visible surf and flock lifecycle remain tested; removed pickups
-- must never be counted as required rendered scenery.
for _,part in ipairs(surf:GetDescendants()) do
    check(part.Name~="Rescue marker" and part.Name~="Glint" and part.Name~="Golden beam","obsolete starter pickup visual")
end
local char=r.Parent
r.Parent=nil;advance(.15)
check(#surf:GetChildren()==0,"missing local HumanoidRootPart rendered origin surf/peer")
check(not r:FindFirstChild("Flock overflow"),"detached root retained overflow")
local frozen=created
advance(.5);check(created==frozen,"missing root allocates local art")
r.Parent=char;advance(.3)
check(#surf:GetChildren()>=27 and r:FindFirstChild("Flock overflow"),"reattached root did not restore")
char.Parent=nil;advance(.15)
check(#surf:GetChildren()==0,"detached character rendered surf")
char.Parent=workspace;advance(.3)
-- Replace actual root identity (not only reparent same instance).
r.Parent=nil
local staleRoot=r
r=Instance.new("Part");r.Name="HumanoidRootPart";r.CFrame=CFrame.new(0,9,0);r.Parent=char
advance(.3)
check(not staleRoot:FindFirstChild("Flock overflow") and r:FindFirstChild("Flock overflow"),"replaced root retained old summary or failed new one")
for _,z in ipairs({"stormglass","embervault","aurora"}) do
 p:SetAttribute("MapZone",z);peer:SetAttribute("MapZone",z)
 local arrival=assert(require("./MapExpansionPolicy").arrival(z))
 -- Physical world geometry is generated; fixture position is presentation only.
 r.CFrame=CFrame.new(arrival.x,9,arrival.z);pr.CFrame=CFrame.new(arrival.x+7,9,arrival.z)
 advance(.3);check(#surf:GetChildren()==27,"later world flock-only rendering "..z)
 p:SetAttribute("LowFX",true);advance(.15);check(#surf:GetChildren()==13,"later LowFX budget")
 pr.Parent=nil;advance(.15);check(#surf:GetChildren()==12,"detached peer trail retained")
 pr.Parent=peer.Character;advance(.15);check(#surf:GetChildren()==13,"peer replacement not restored")
 p:SetAttribute("LowFX",false)
end
p:SetAttribute("MapZone","starter");peer:SetAttribute("MapZone","starter")
r.CFrame=CFrame.new(0,9,0);pr.CFrame=CFrame.new(7,9,0)
advance(.3);check(#surf:GetChildren()>=27,"starter flock return missing")
-- A repeated start must retire the previous local cohort/callbacks.
context=ctx;O.start(C,p,epoch);context=nil
check(surf.Parent==nil and #surf:GetChildren()==0,"restart leaked previous cohort")
surf=assert(workspace:FindFirstChild("LocalSurf"));advance(.3)
check(#surf:GetChildren()>=27 and #Run.RenderStepped.list==renderBefore+1 and #Players.PlayerRemoving.list==leaveBefore+1,"restart duplicated callbacks or failed restore")
obj.Destroying:Fire();advance(.15)
check(surf.Parent==nil and #surf:GetChildren()==0,"module teardown leaked local surf")
check(not r:FindFirstChild("Flock overflow"),"module teardown leaked summary")
check(#Run.RenderStepped.list==renderBefore and #Players.PlayerRemoving.list==leaveBefore,"module teardown leaked callbacks")
print("PASS actual starter/later-world art, missing/detached/rearrived local and peer roots, LowFX, cleanup")