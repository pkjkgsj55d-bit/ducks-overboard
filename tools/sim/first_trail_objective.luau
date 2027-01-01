-- Real FirstTrail and Lookout scripts with synthetic replicated projection only.
-- The actual first rescue, bank, and earned hatch are tested in main_spawn_hub.
VERBOSE=false
local C=assert(loadstring(SRC.Config))()
for _,n in ipairs({"FirstTrail","MapExpansionPolicy"}) do
    if not shared:FindFirstChild(n) then local m=make("Folder");m.Name=n;m.Parent=shared;data[m].mod=n end
end
local p,r=addPlayer("Guide",844,390,2)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function at(x,y,z) r.CFrame=CFrame.new(x,y,z);wait(.3) end
local function set(k,v) p:SetAttribute(k,v);wait(.3) end
p:SetAttribute("MapZone","starter");p:SetAttribute("Saved",0);p:SetAttribute("Taken",string.rep("0",#C.Spots));p:SetAttribute("Flock","");p:SetAttribute("HasPet",false);p:SetAttribute("PetTokens",40)
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow())
r.CFrame=CFrame.new(0,9,-192)
local script=runScript("FirstTrailClient",{player=p});runScript("Lookout",{player=p})
local gui=assert(p.PlayerGui:FindFirstChild("Lookout"));setSize(gui,844,390);wait(.3)
local trail=assert(workspace:FindFirstChild("FirstTrail"))
local function find(text) for _,q in ipairs(gui:GetDescendants()) do if q:IsA("TextLabel") and q.Text==text then return q end end end
local function objective(o)
    assert(trail:GetAttribute("Objective")==o,("expected objective %s, saw %s"):format(tostring(o),tostring(trail:GetAttribute("Objective"))))
    local visible=0;for _,q in ipairs(trail:GetChildren()) do if q.Transparency<1 then visible+=1 end end
    assert((o==nil)==(visible==0),"objective disagrees with visible pointers")
end
local function hud(text) assert(find(text),"missing HUD "..text) end
objective("duck");hud("1/3   Find a duckling")
set("LowFX",true);objective("duck");local before=trail:GetChildren()[1].CFrame.Position;wait(.5);assert((trail:GetChildren()[1].CFrame.Position-before).Magnitude<.001)
set("LocalPetPanelOpen",true);assert(not find("1/3   Find a duckling"),"pet modal kept tutorial HUD");set("LocalPetPanelOpen",false);hud("1/3   Find a duckling")
local cinema=Instance.new("ScreenGui");cinema.Name="HatchCinema";cinema.Parent=p.PlayerGui;gui.Enabled=false;wait(.15);assert(not find("1/3   Find a duckling") and not gui.Enabled and gui.DisplayOrder==3,"hatch priority");cinema:Destroy();gui.Enabled=true;wait(.15);hud("1/3   Find a duckling")
set("SecretObbyActive",true);objective(nil);set("SecretObbyActive",false);objective("duck")
set("DashLeg",1);objective(nil);set("DashLeg",0);objective("duck")
set("MapZone","outer");objective(nil);assert(not find("1/3   Find a duckling"));set("MapZone","starter");objective("duck")
at(0,4,-192);objective(nil);hud("Get out of the water!");assert(gui.DisplayOrder==5);at(0,9,-192);objective("duck")
-- Remove the character root without moving or awarding anything.
local char=r.Parent;r.Parent=nil;wait(.15);objective(nil);assert(not find("1/3   Find a duckling"));r.Parent=char;wait(.3);objective("duck")
-- A missing whole wrapper is not a valid current character, even if its
-- named root and Humanoid are still attached to that wrapper.
char.Parent=nil;wait(.3);objective(nil);assert(not find("1/3   Find a duckling"));char.Parent=workspace;wait(.3);objective("duck");hud("1/3   Find a duckling")
local human=char:FindFirstChildOfClass("Humanoid")
human.Health=0;wait(.15);objective(nil);assert(not find("1/3   Find a duckling"));human.Health=100;wait(.3);objective("duck")
human.Parent=nil;wait(.15);objective(nil);assert(not find("1/3   Find a duckling"));human.Parent=char;wait(.3);objective("duck")
-- A stale/destroyed root or a nonphysical namesake cannot drive a guide.
local oldRoot=r;r:Destroy();wait(.15);objective(nil);assert(not find("1/3   Find a duckling"))
local impostor=Instance.new("Folder");impostor.Name="HumanoidRootPart";impostor.Parent=char;wait(.15);objective(nil);assert(not find("1/3   Find a duckling"));impostor:Destroy()
r=Instance.new("Part");r.Name="HumanoidRootPart";r.Size=Vector3.new(2,2,1);r.CFrame=CFrame.new(0,9,-192);r.AssemblyLinearVelocity=Vector3.zero;r.Parent=char;wait(.3);objective("duck");hud("1/3   Find a duckling")
assert(oldRoot.Parent==nil,"replaced root restored unexpectedly")
-- The same actual classic pier forecast still beats guide/menu UI. The client
-- epoch is captured at startup; move during its current 13-second wave.
local remaining=13-(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"))
if remaining>0 then wait(remaining) end
at(94,9,0);assert(gui.DisplayOrder==5 and not find("1/3   Find a duckling"),"classic pier warning lost to guide")
at(0,9,-192);objective("duck")
-- A private taken projection is never an objective for an already rescued duck.
set("Taken",string.rep("1",#C.Spots));objective(nil);set("Taken",string.rep("0",#C.Spots));objective("duck")
-- Actual natural zero-length bank route: at the local Honey bank center.
at(100,9,-100);set("Flock","1");objective(nil);assert(not find("2/3   Bring it home"))
at(118,9,-100);objective("bank");hud("2/3   Bring it home")
p:SetAttribute("Flock","");p:SetAttribute("Saved",1);wait(.3);objective("egg");hud("3/3   Hatch your first pet")
-- A first-time player may already afford the egg while carrying more ducks.
-- The server hatch action does not require an empty flock. Do not imply that
-- banking is mandatory, or advertise arrows while the guide is intentionally hidden.
set("Flock","1");objective(nil);hud("3/3   Hatch your first pet");hud("Head to the Egg Market")
set("PetTokens",39);objective(nil);assert(not find("3/3   Hatch your first pet"))
set("PetTokens",40);hud("3/3   Hatch your first pet")
set("LocalPetPanelOpen",true);assert(not find("3/3   Hatch your first pet"));set("LocalPetPanelOpen",false);hud("3/3   Hatch your first pet")
at(124.25,9,-182);objective(nil);hud("Head to the Egg Market")
at(124,9,-182);objective(nil);hud("Companions \u{2192} Eggs \u{2192} Harbor Egg")
set("MapZone","outer");assert(not find("3/3   Hatch your first pet"));set("MapZone","starter");hud("3/3   Hatch your first pet")
at(106,4,-182);objective(nil);assert(not find("3/3   Hatch your first pet"));at(106,9,-182);hud("3/3   Hatch your first pet")
set("Flock","");objective("egg")
at(124.25,9,-182);objective("egg");hud("Follow arrows to the Egg Market")
at(124,9,-182);objective("egg");hud("Companions \u{2192} Eggs \u{2192} Harbor Egg")
at(106,9,-182);objective("egg");hud("Companions \u{2192} Eggs \u{2192} Harbor Egg")
p:SetAttribute("PetTokens",39);wait(.04);objective(nil);wait(.2);assert(not find("3/3   Hatch your first pet"));p:SetAttribute("PetTokens",40);wait(.3);objective("egg")
script.Destroying:Fire();wait(.3);assert(not workspace:FindFirstChild("FirstTrail"),"teardown retained guide")
assert(not find("3/3   Hatch your first pet"),"teardown kept stale instruction")
print("PASS actual client tutorial visible/empty route, LowFX, modal/cinematic, remote/obby/dash/water/root, affordability and teardown")
