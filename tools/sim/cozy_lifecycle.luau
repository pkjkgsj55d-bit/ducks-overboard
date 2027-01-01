-- Exact generated Harbor geometry; remove and re-arrive source instances.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
local Cfg=require("./Config")
local harbor=Instance.new("Model");harbor.Name="Harbor"
local groups={}
for _,h in ipairs(HARBOR) do
    if not table.find({"Poppy","Honey","Lilac","Bluebell"},h[1]) then continue end
    local g=groups[h[1]]
    if not g then g=Instance.new("Model");g.Name=h[1];groups[h[1]]=g end
    local p=Instance.new(h[3]);p.Name=h[2]
    p.Size=Vector3.new(unpack(h[4]))
    p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13]
    p.Parent=g
end
local p,r=addPlayer("Cozy",844,332,2)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function scene() return workspace:FindFirstChild("CozyHarbor") end
local function model(name) local g=scene();return g and g:FindFirstChild(name) end
local function children(g) local n=0; for _,x in ipairs(g:GetDescendants()) do if x:IsA("BasePart") then
    n+=1;check(x.Anchored and not x.CanCollide and not x.CanQuery and not x.CanTouch,"nonphysical art")
end end;return n end
local function refs(g) local r={} for _,a in ipairs(g:GetDescendants()) do r[a]=true end return r end
local function same(g,old) local n=0 for _,a in ipairs(g:GetDescendants()) do check(old[a],"new instance on same geometry");n+=1 end local k=0 for _ in pairs(old) do k+=1 end check(n==k,"cache lost") end
-- No Harbor yet, then only one incomplete lane. Old script errors at WaitForChild.
local scriptObj=runScript("Cozy",{player=p})
wait(.4);check(not scene(),"no floating root without Harbor")
harbor.Parent=workspace
local lane=groups.Poppy
local missing=assert(lane:FindFirstChild("Bollard_038"))
missing.Parent=nil;lane.Parent=harbor
wait(.6);check(not model("Poppy"),"partial bollards must not create mispaired garland")
missing.Parent=lane;wait(.6)
local art=assert(model("Poppy"));check(children(art)>85,"current full lane art")
local baseline=refs(art);local small=art:FindFirstChild("SmallThings")
check(small~=nil,"normal details")
local count=children(art)
for _,name in ipairs({"Honey","Lilac","Bluebell"}) do groups[name].Parent=harbor end
wait(.6)
local root=assert(scene());local all=children(root);local old=refs(root)
check(all==595 and count==152,"authored exact normal part counts")
local steady=created
print("FULL",all,"Poppy",count)
-- A single source post or real solid deck can stream out independently.
for i=1,3 do
    missing.Parent=nil;wait(.6);check(not model("Poppy") and model("Honey"),"only missing lane parked")
    missing.Parent=lane;wait(.6);check(model("Poppy")==art,"same model re-arrival");same(art,baseline)
end
check(created==steady,"no repeat-stream instance allocations")
local beach=assert(lane:FindFirstChild("Beach_085"))
beach.Parent=nil;wait(.6);check(not model("Poppy"),"missing beach parks lane")
beach.Parent=lane;wait(.6);same(art,baseline)
-- New source objects with identical geometry retain original art cache.
local copied=missing:Clone();copied.Name=missing.Name
missing.Parent=nil;wait(.6);copied.Parent=lane;wait(.6);same(art,baseline)
-- Entire Harbor and character/zone return while LowFX is on.
harbor.Parent=nil;wait(.3);check(not scene(),"missing Harbor hides all")
p:SetAttribute("LowFX",true);harbor.Parent=workspace;wait(.5)
check(scene()==root and model("Poppy")==art and not art:FindFirstChild("SmallThings"),"LowFX return no normal-detail flash")
check(children(root)==393,"authored exact LowFX part count")
for _,x in ipairs(root:GetDescendants()) do if x:IsA("PointLight") or x:IsA("ParticleEmitter") then check(not x.Enabled,"LowFX emitters") end end
p:SetAttribute("LowFX",false);wait(.5);same(root,old);check(art:FindFirstChild("SmallThings")==small,"small cache")
p:SetAttribute("MapZone","stormglass");wait(.3);check(not scene(),"remote zone teardown")
p:SetAttribute("MapZone","starter");wait(.5);same(root,old)
local character=p.Character;r.Parent=nil;wait(.3);check(not scene(),"missing avatar root hides")
r.Parent=character;wait(.5);same(root,old)
-- A fresh source Model can contain the same authored parts; no art churn.
local nextLane=Instance.new("Model");nextLane.Name=lane.Name
lane.Parent=nil;wait(.4)
for _,part in ipairs(lane:GetChildren()) do part.Parent=nextLane end
nextLane.Parent=harbor;lane=nextLane;wait(.5);same(root,old)
-- Fish is a bounded shared pool. It must not finish a stale leap after a
-- LowFX toggle or loss of the actual source while the character stays put.
r.CFrame=CFrame.new(0,9,-50)
local function activeFish()
    for _=1,30*16 do
        local fish=root:FindFirstChild("Fish")
        if fish then return fish end
        step(1/30)
    end
    error("no genuine fish animation")
end
local fish=activeFish()
p:SetAttribute("LowFX",true);wait(.2);check(not fish.Parent,"LowFX cancels active fish")
p:SetAttribute("LowFX",false);wait(.6);check(activeFish()==fish,"fish pool reused")
lane.Parent=nil;wait(.5);check(not fish.Parent and not model("Poppy"),"source removal cancels active fish")
lane.Parent=harbor;r.CFrame=CFrame.new(0,9,0);wait(.6);same(root,old)
-- Changed physical source signature invalidates only that lane, not stale copies.
copied.CFrame=copied.CFrame+Vector3.new(.2,0,0);wait(.6)
check(model("Poppy")~=art and raw[art].dead,"changed source evicts stale art")
check(raw[small].dead,"detached small pool destroyed")
local replacement=model("Poppy");check(children(replacement)==count,"no duplicates or extra art")
local newSmall=assert(replacement:FindFirstChild("SmallThings"))
p:SetAttribute("LowFX",true);wait(.5)
local parked=replacement:FindFirstChild("SmallThings");check(not parked,"low art parked")
local beforeDestroy=created
scriptObj.Destroying:Fire();wait(16)
check(not scene() and raw[root].dead and raw[replacement].dead and raw[newSmall].dead and raw[fish].dead,"real script teardown including detached pools")
check(created==beforeDestroy,"no post-destroy allocations")
print("PASS exact generated lane anchors, partial/cold/removal/rearrival/cache identity, LowFX and zone/character/script teardown")

