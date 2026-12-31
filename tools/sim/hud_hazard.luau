-- Strict mock integration: a real open rescue journal must never conceal water warning.
VERBOSE=false
runScript("Dock",{}) step(1/30)
local p,r,hu=addPlayer("P",844,332,2)
raw[hu].p.MaxHealth=100
Players.PlayerAdded:Fire(p)
for _=1,5 do step(1/30) end
local ctx={player=p}
runScript("Lookout",ctx)
setSize(p.PlayerGui.Lookout,844,332)
local C=loadstring(SRC.Config)()
local gui=p.PlayerGui.Lookout
local repairCounter
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Name=="RepairSafeCounter" then repairCounter=x end end
assert(repairCounter and repairCounter.Text=="SAFE 0/3","first lighthouse repair count not visible")
local function put(x,z,feet) r.CFrame=CFrame.new(x,feet+3,z) step(1/30) end
local function walk(x,z,feet)
    local a=r.Position
    local n=math.ceil(math.sqrt((x-a.X)^2+(z-a.Z)^2)/.6)
    for i=1,n do put(a.X+(x-a.X)*i/n,a.Z+(z-a.Z)*i/n,feet) end
end
while true do
    local dist,eta=C.wave(clock,1)
    if not dist and eta>12 then break end
    put(0,0,6)
end
walk(0,-34,6) walk(9,-36,6)
local journal
for _,x in ipairs(gui:GetDescendants()) do
    if x:IsA("TextButton") and x.Name=="RescueJournalButton" then journal=x end
end
assert(journal,"journal control missing")
journal.Activated:Fire()
for _=1,4 do step(1/30) end
assert(p:GetAttribute("LocalRescueJournalOpen")==true,"journal did not open on pier")
for feet=6,1.6,-.6 do put(11.5,-36,feet) end
for _=1,10 do put(12,-36,1.6) end
assert(p:GetAttribute("LocalRescueJournalOpen")==false,"water hazard failed to close journal")
local found=false
for _,x in ipairs(gui:GetDescendants()) do
    if x:IsA("TextLabel") and x.Text=="Get out of the water!" and x.Parent.Visible then found=true end
end
assert(found,"visible water cue missing")
print("PASS real Lookout journal auto-close and visible water warning")