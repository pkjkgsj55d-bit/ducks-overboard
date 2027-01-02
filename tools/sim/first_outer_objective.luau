-- Real FirstTrail / Lookout; private server-shaped Outer projection, no grants.
VERBOSE=false
for _,n in ipairs({"FirstTrail","MapExpansionPolicy","OuterRescueRoute","RescueCellLayout"}) do
    if not shared:FindFirstChild(n) then local m=make("Folder");m.Name=n;m.Parent=shared;data[m].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local O=assert(loadstring(SRC.OuterRescueRoute))()
local p,r=addPlayer("Outer guide",844,390,2)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function at(x,y,z) r.CFrame=CFrame.new(x,y,z);wait(.3) end
local function set(k,v) p:SetAttribute(k,v);wait(.3) end
p:SetAttribute("FirstRescueZone","outer")
p:SetAttribute("MapZone","starter");p:SetAttribute("Saved",0)
p:SetAttribute("Taken",string.rep("2",#C.Spots))
p:SetAttribute("OuterTaken",string.rep("0",#O.Spots))
p:SetAttribute("Flock","");p:SetAttribute("HasPet",false);p:SetAttribute("PetTokens",0)
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow())
r.CFrame=CFrame.new(0,9,-192)
local script=runScript("FirstTrailClient",{player=p});runScript("Lookout",{player=p})
local gui=assert(p.PlayerGui:FindFirstChild("Lookout"));setSize(gui,844,390);wait(.3)
local trail=assert(workspace:FindFirstChild("FirstTrail"))
local function hud(text)
    for _,q in ipairs(gui:GetDescendants()) do if q:IsA("TextLabel") and q.Text==text then return true end end
    error("missing HUD "..text)
end
local function objective(o)
    assert(trail:GetAttribute("Objective")==o,("expected %s saw %s"):format(tostring(o),tostring(trail:GetAttribute("Objective"))))
    local n=0
    for _,q in ipairs(trail:GetChildren()) do
        if q.Transparency<1 then
            n+=1
            if q.Size.Y<1 then assert(M.onWalkable(p:GetAttribute("MapZone"),q.Position.X,q.Position.Z),"arrow over water") end
        end
    end
    assert((o==nil)==(n==0),"objective/arrow state")
end
objective("ferry");hud("1/3   Take the free ferry")
hud("Free ferry beside the spawn plaza")
at(M.Ferry.PlazaX,9,M.Ferry.PlazaZ);objective("ferry");hud("Use the Travel prompt")
at(-32,9,27);objective("ferry")
at(-43,9,110);objective("ferry")
at(-5,9,101);objective("ferry");hud("Use the Travel prompt")
at(0,9,111);objective("cross");hud("1/3   Walk to Outer Harbor")
p:SetAttribute("MapZone","outer");at(0,9,420);objective("duck");hud("1/3   Find a duckling")
assert(O.Spots[1].x==-9 and O.Spots[1].z==315)
-- From far east rescue island, graph uses authored bridges to reach the
-- real north pickup, not a diagonal across water.
at(600,9,420);objective("duck")
at(600,9,780);objective("duck")
at(0,9,150);objective("duck")
at(-9,9,315);objective("duck")
p:SetAttribute("OuterTaken","2"..string.rep("0",#O.Spots-1));set("Flock","1");objective("bank");hud("2/3   Bring it home")
at(0,9,420);objective(nil)
p:SetAttribute("Flock","");p:SetAttribute("Saved",1);set("PetTokens",3);objective("duck")
set("PetTokens",39);objective("duck")
set("PetTokens",40);objective("return");hud("3/3   Return for your first pet")
at(-22,9,420);objective("return");hud("Use the Travel prompt")
p:SetAttribute("MapZone","starter");at(0,9,0);objective("egg");hud("3/3   Hatch your first pet")
at(106,9,-182);objective("egg");hud("Companions \u{2192} Eggs \u{2192} Harbor Egg")
set("PetTokens",39);objective("ferry")
set("PetTokens",40);objective("egg")
set("LocalPetPanelOpen",true);set("LocalPetPanelOpen",false)
set("SecretObbyActive",true);objective(nil);set("SecretObbyActive",false);objective("egg")
at(106,4,-182);objective(nil);hud("Get out of the water!");at(106,9,-182);objective("egg")
for _,size in ipairs({{280,500},{620,304},{844,390},{1024,600},{1920,1080}}) do setSize(gui,size[1],size[2]);wait(.3);hud("3/3   Hatch your first pet") end
set("HasPet",true);assert(not workspace:FindFirstChild("FirstTrail"),"owned pet must clean guide")
-- Gold status must match the real Outer label (not the retired Starter beam).
p:SetAttribute("MapZone","outer");p:SetAttribute("GoldDone",0)
at(0,9,420)
wait(math.max(.5,C.GoldFirst+.5-(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"))))
hud("Look for the GOLDEN DUCK marker")
for _,q in ipairs(gui:GetDescendants()) do
    if q:IsA("TextLabel") then assert(q.Text~="Follow the beam of light","retired Golden beam copy") end
end

print("PASS real Outer-first projection ferry/boardwalk/duck/bank/token gate/return/egg, no Starter mask or premature hatch, responsive HUD")
