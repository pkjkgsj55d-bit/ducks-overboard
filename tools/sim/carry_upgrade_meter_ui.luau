-- Actual HUD projection under the new base capacity. Before economy union,
-- only the fixture supplies baseline30 and replicated fields; no production
-- Config/authority is modified. On the union exact real Config is used.
VERBOSE=false
local n=0
SRC.Config,n=SRC.Config:gsub("Limit = 6,","Limit = 30,",1)
local C=assert(loadstring(SRC.Config))()
assert(C.Limit==30)
local p,r,h=addPlayer("P",320,568,2)
raw[h].p.MaxHealth=100
p:SetAttribute("Saved",0);p:SetAttribute("Score",0)
p:SetAttribute("CarryLimit",30);p:SetAttribute("LocalCarryUpgradeLevel",0)
p:SetAttribute("Flock",string.rep("1 ",15))
net:SetAttribute("Epoch",1000)
runScript("Lookout",{player=p})
local gui=p.PlayerGui.Lookout
local function named(n)
    for _,d in ipairs(gui:GetDescendants()) do if d.Name==n then return d end end
    error("missing "..n)
end
local function wait() for _=1,6 do step(1/30) end end
local function check(level,cap,length)
    p:SetAttribute("LocalCarryUpgradeLevel",level);p:SetAttribute("CarryLimit",cap);p:SetAttribute("Flock",string.rep("1 ",length));wait()
    local held=named("RescueCarryCount")
    local meter=named("CarryCapacityMeter")
    local safe=named("RepairSafeCounter")
    local fill=named("CarryCapacityFill")
    assert(held.Text=="WITH YOU  "..length.."/"..cap and meter.Visible)
    assert(named("CarryPetBonus").Text=="CARRY LV "..level)
    assert(math.abs(fill.Size.X.Scale-math.min(length/cap,1))<.001)
    assert(meter.Size.X.Offset>0 and meter.Position.X.Offset>=held.Position.X.Offset+held.Size.X.Offset+4
        and meter.Position.X.Offset+meter.Size.X.Offset<=safe.Position.X.Offset-4)
    local count=0
    for _,d in ipairs(gui:GetDescendants()) do if d.Name:match("^CarryPip%d+$") then count+=1;assert(not d.Visible) end end
    assert(count==6)
end
for _,sz in ipairs({{280,500},{320,568},{390,844},{750,330},{1366,768}}) do
    setSize(gui,sz[1],sz[2]);check(0,30,15);check(50,120,120)
end
p:SetAttribute("CarryLimit",999);p:SetAttribute("LocalCarryUpgradeLevel",51);wait()
assert(named("RescueCarryCount").Text=="WITH YOU  120/30" and named("CarryPetBonus").Text=="BANK FIRST")
print("PASS actual Lookout 30/120 counts, level meter, six bounded hidden pips, invalid projection fallback, five viewport clearance")
