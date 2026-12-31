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
assert(gui.DisplayOrder==5,"urgent water warning must elevate above ordinary HUD")
-- The strict client mock does not mount PetClient. Match its actual ScreenGui
-- order and modal attribute so this catches cross-ScreenGui overlap regressions.
local petOrder=tonumber(SRC.PetClient:match("DisplayOrder=(%d+)"))
assert(petOrder==4,"PetLookout layering changed; re-review urgent overlap")
local petGui=Instance.new("ScreenGui") petGui.Name="PetLookout" petGui.DisplayOrder=petOrder petGui.Parent=p.PlayerGui
p:SetAttribute("LocalPetPanelOpen",true)
for _=1,4 do put(12,-36,1.6) end
assert(gui.Enabled and gui.DisplayOrder>petGui.DisplayOrder,"pet modal covers physical hazard")
local warning
for _,x in ipairs(gui:GetDescendants()) do
    if x:IsA("TextLabel") and x.Text=="Get out of the water!" and x.Parent.Visible then warning=x end
end
assert(warning,"water warning hidden with pet modal open")
-- A real hatch cinematic owns its own visual layer and temporarily disables Lookout.
local cinema=Instance.new("ScreenGui") cinema.Name="HatchCinema" cinema.Parent=p.PlayerGui
gui.Enabled=false
for _=1,4 do put(12,-36,1.6) end
assert(not gui.Enabled and gui.DisplayOrder==3,"danger must not enable or overdraw cinematic")
cinema:Destroy() gui.Enabled=true
for feet=1.6,6,.6 do put(10,-36,feet) end
for _=1,10 do put(9,-36,6) end
assert(gui.DisplayOrder==3,"normal display order did not restore on dry deck")
assert(not warning.Parent.Visible,"normal pet modal should hide nonurgent HUD")
p:SetAttribute("LocalPetPanelOpen",false)
for _=1,4 do put(9,-36,6) end
assert(gui.DisplayOrder==3 and warning.Parent.Visible,"normal HUD did not restore after modal close")
print("PASS real Lookout journal auto-close, pet-modal hazard layering, cinematic exclusion and dry recovery")
-- Mount the actual fast-travel UI beside real Lookout, not a synthetic hazard
-- attribute. This is the precise modal collision found in review.
local travelAction=Instance.new("RemoteEvent");travelAction.Name="FastTravelAction";travelAction.Parent=net
local travelState=Instance.new("RemoteEvent");travelState.Name="FastTravelState";travelState.Parent=net
runScript("FastTravelClient",ctx)
local travel=p.PlayerGui.FastTravelGui
setSize(travel,844,332)
local launcher=travel:FindFirstChild("FastTravelButton")
local modal=travel:FindFirstChild("FastTravelModal")
local function openTravel()
    assert(gui.DisplayOrder==3 and launcher.Visible,"dry launcher is not visible")
    launcher.Activated:Fire()
    assert(modal.Visible,"actual fast travel modal did not open")
end
openTravel()
for feet=6,1.6,-.6 do put(11.5,-36,feet) end
for _=1,10 do put(12,-36,1.6) end
assert(gui.DisplayOrder==5 and warning.Parent.Visible,"real water warning lost")
assert(travel.DisplayOrder<gui.DisplayOrder and not modal.Visible and not launcher.Visible,"travel modal obscures urgent water warning")
launcher.Activated:Fire()
travel:SetAttribute("OpenStoreRequest",1)
assert(not modal.Visible,"travel modal reopened during urgent water warning")
for feet=1.6,6,.6 do put(10,-36,feet) end
for _=1,10 do put(9,-36,6) end
assert(gui.DisplayOrder==3 and launcher.Visible and not modal.Visible,"dry recovery did not restore locked launcher")
-- Hatch cinematic is never interrupted, even when its own Lookout is disabled.
openTravel()
local hatch=Instance.new("ScreenGui");hatch.Name="HatchCinema";hatch.Parent=p.PlayerGui
gui.Enabled=false
assert(not modal.Visible and not launcher.Visible and travel.DisplayOrder<5,"travel overdraws hatch cinematic")
hatch:Destroy();gui.Enabled=true
for _=1,4 do put(9,-36,6) end
assert(gui.DisplayOrder==3 and launcher.Visible and not modal.Visible,"dry post-cinematic launcher not restored")
-- Now wait on a dry real pier for the genuine moving wave forecast. The
-- modal must close when Lookout raises the jump-warning display layer.
openTravel()
local waveSeen=false
for _=1,1800 do
    put(9,-36,6)
    if gui.DisplayOrder==5 then
        waveSeen=true
        assert(travel.DisplayOrder<5 and not modal.Visible and not launcher.Visible,"travel modal conceals actual wave warning")
        break
    end
end
assert(waveSeen,"actual moving-wave warning never reached dry pier")
print("PASS real FastTravel + Lookout: dry modal, urgent water and wave auto-close, no re-open, hatch exclusion, dry recovery")
-- Real Upgrade UI next to actual Lookout: close immediately when physical
-- warning elevates, not just a synthetic state or timer.
for _=1,1800 do
    put(9,-36,6)
    if gui.DisplayOrder==3 then break end
end
runScript("UpgradeClient",ctx)
local upgrade=p.PlayerGui.UpgradeGui
setSize(upgrade,844,332)
local ul=upgrade:FindFirstChild("UpgradeButton")
local um=upgrade:FindFirstChild("UpgradeModal")
assert(ul.Visible and gui.DisplayOrder==3,"dry Upgrade launcher missing")
ul.Activated:Fire()
assert(um.Visible and p:GetAttribute("LocalUpgradeOpen")==true)
for feet=6,1.6,-.6 do put(11.5,-36,feet) end
for _=1,10 do put(12,-36,1.6) end
assert(gui.DisplayOrder==5 and warning.Parent.Visible,"real water warning lost")
assert(upgrade.DisplayOrder<5 and not um.Visible and not ul.Visible,"Upgrade obscured real urgent water warning")
ul.Activated:Fire();assert(not um.Visible,"Upgrade reopened while urgent")
print("PASS real Upgrade + Lookout hazard closure and priority")
