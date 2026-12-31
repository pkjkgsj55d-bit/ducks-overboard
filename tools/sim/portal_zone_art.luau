-- Actual expensive starter art scripts, using generated Harbor geometry.
-- Proves rendering partition and motion pause, not unloading or device FPS.
VERBOSE=false
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local groups={}
for _,h in ipairs(HARBOR) do
    local g=groups[h[1]]
    if not g then g=Instance.new("Model");g.Name=h[1];g.Parent=harbor;groups[h[1]]=g end
    local p=Instance.new(h[3]);p.Name=h[2];p.Size=Vector3.new(unpack(h[4]))
    p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13];p.Parent=g
end
local dock=svcget("ReplicatedStorage"):FindFirstChild("Dock")
dock:SetAttribute("Epoch",0)
local p,r=addPlayer("PortalArt",844,390,2)
p:SetAttribute("MapZone","starter")
local ctx={player=p}
for _,n in ipairs({"Scenery","Cozy","Wildlife","Ambience"}) do runScript(n,ctx) end
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
advance(2)
local scenery=assert(workspace:FindFirstChild("Backdrop"))
local cozy=assert(workspace:FindFirstChild("CozyHarbor"))
local wildlife=assert(workspace:FindFirstChild("Wildlife"))
local before=(pivots or 0)
advance(.6)
assert((pivots or 0)>before,"starter art wasn't animated")
p:SetAttribute("MapZone","stormglass");r.CFrame=CFrame.new(1680,9,1200);advance(.6)
assert(not scenery.Parent and not cozy.Parent and not wildlife.Parent,"inactive territory still rendered")
before=(pivots or 0)
advance(1.5)
assert((pivots or 0)==before,"inactive area still animated")
p:SetAttribute("LowFX",true);advance(.5)
assert(not scenery.Parent and not cozy.Parent and not wildlife.Parent,"LowFX exposed inactive scenery")
p:SetAttribute("MapZone","outer");r.CFrame=CFrame.new(0,9,420);advance(.6)
assert(scenery.Parent==workspace and cozy.Parent==workspace and not wildlife.Parent,"Main1 return didn't restore correct LowFX")
p:SetAttribute("LowFX",false);advance(.6)
assert(wildlife.Parent==workspace and workspace:FindFirstChild("Backdrop")==scenery,"no restore/reused group")
before=(pivots or 0);advance(.6);assert((pivots or 0)>before,"return animation did not resume")
print("Portal zone art PASS: three starter local groups unparent off Main1 / no pivot updates; return same groups and LowFX")
