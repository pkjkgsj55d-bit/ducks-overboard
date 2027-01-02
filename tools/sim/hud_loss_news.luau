-- News of a lost flock must reach the player, even when it arrives while a warning, a menu or a hatch covers the message box.
VERBOSE=false
runScript("Dock",{}) step(1/30)
local p,r,hu=addPlayer("P",844,332,2)
raw[hu].p.MaxHealth=100
Players.PlayerAdded:Fire(p)
for _=1,5 do step(1/30) end
runScript("Lookout",{player=p})
setSize(p.PlayerGui.Lookout,844,332)
local C=loadstring(SRC.Config)()
local gui=p.PlayerGui.Lookout
local fb=Rep.Dock.Feedback
-- The real server keeps quiet here: every message is sent by this test.
methods.FireClient=function() end
local function put(x,z,feet) r.CFrame=CFrame.new(x,feet+3,z) step(1/30) end
local function walk(x,z,feet)
    local a=r.Position
    local n=math.ceil(math.sqrt((x-a.X)^2+(z-a.Z)^2)/.6)
    for i=1,n do put(a.X+(x-a.X)*i/n,a.Z+(z-a.Z)*i/n,feet) end
end
-- Really on screen: the label and everything it sits in, up to an enabled ScreenGui.
local function seen(want)
    for _,x in ipairs(gui:GetDescendants()) do
        if x:IsA("TextLabel") and x.Text:find(want,1,true) then
            local at,ok=x,true
            while at and at~=gui do ok=ok and at.Visible; at=at.Parent end
            if ok and gui.Enabled then return true end
        end
    end
    return false
end
local Lost,Dry="Flock scattered","Back on dry land!"
local function calm(need) while true do local d,eta=C.wave(clock,1) if not d and eta>need then return end put(4,-36,6) end end
local function dive() walk(10.5,-36,6) for feet=6,1.6,-.6 do put(11.5,-36,feet) end for _=1,4 do put(12,-36,1.6) end assert(seen("Get out of the water!"),"no water warning") end
local function climb() for feet=1.6,6,.6 do put(10,-36,feet) end for i=1,6 do put(10-i,-36,6) end end
local function stay(n) for _=1,math.ceil(n*30) do put(4,-36,6) end end
while true do local d,eta=C.wave(clock,1) if not d and eta>12 then break end put(0,0,6) end
walk(0,-34,6) walk(4,-36,6)
-- 1. A flock lost to the cold, and to a wave, while the water warning is up.
for _,event in ipairs({"Splash","Wave"}) do
    calm(10) dive()
    fb.OnClientEvent:Fire(event,3) put(12,-36,1.6) put(12,-36,1.6)
    assert(seen("Get out of the water!") and not seen(Lost),"the message covers the water warning")
    climb() assert(seen(Lost),event..": the lost flock is never mentioned")
    stay(.7) assert(seen(Lost),event..": gone before it can be read")
    stay(4.4) assert(not seen(Lost),event..": the message never leaves")
end
-- 2. A quiet pickup does not replace it, and bigger news waits its turn.
calm(10) dive()
fb.OnClientEvent:Fire("Splash",3) put(12,-36,1.6)
fb.OnClientEvent:Fire("Found",1) fb.OnClientEvent:Fire("Found",2,1) fb.OnClientEvent:Fire("Soak",60)
climb() assert(seen(Lost) and not seen("is with you!"),"a pickup replaced the lost flock")
stay(4.4) assert(seen("Golden ") and not seen(Lost),"waiting news never came")
stay(4.4) assert(not seen("health left") and not seen("is with you!"),"stale news came up on dry deck")
-- 3. The newest of several urgent messages is the one you read.
calm(10) dive()
fb.OnClientEvent:Fire("Splash",3) put(12,-36,1.6) fb.OnClientEvent:Fire("Splash",0) put(12,-36,1.6)
climb() assert(seen(Dry) and not seen(Lost),"an older message came back")
stay(4.4) assert(not seen(Dry) and not seen(Lost),"the message never leaves")
-- 4. Old news is dropped.
calm(13) dive()
fb.OnClientEvent:Fire("Splash",3) for _=1,7*30 do put(12,-36,1.6) end
climb() assert(not seen(Lost),"seven second old news came up")
-- 5. A menu, the journal or a hatch on dry deck.
for _,cover in ipairs({
    {"pet menu",function(on) p:SetAttribute("LocalPetPanelOpen",on) end},
    {"upgrades",function(on) p:SetAttribute("LocalUpgradeOpen",on) end},
    {"fast travel",function(on) p:SetAttribute("LocalFastTravelOpen",on) end},
    {"portal trip",function(on) if on then local g=Instance.new("ScreenGui") g.Name="PortalTravel" g.Parent=gui.Parent else gui.Parent:FindFirstChild("PortalTravel"):Destroy() end end},
    {"hatch",function(on) gui.Enabled=not on end}}) do
    stay(4.4) calm(8)
    cover[2](true) stay(.2)
    fb.OnClientEvent:Fire("Wave",3) stay(.5) assert(not seen(Lost),cover[1].." is covered")
    cover[2](false) stay(.2) assert(seen(Lost),cover[1]..": the lost flock is never mentioned")
    stay(4.4) assert(not seen(Lost),cover[1]..": the message never leaves")
end
-- 6. Half read when something covers it: it comes back whole, and a small note still waits behind it.
stay(4.4) calm(12)
fb.OnClientEvent:Fire("Wave",3) stay(1) assert(seen(Lost),"no message on deck")
fb.OnClientEvent:Fire("Found",2,1) p:SetAttribute("LocalFastTravelOpen",true) stay(2) assert(not seen(Lost),"half read: not covered")
fb.OnClientEvent:Fire("Soak",80) p:SetAttribute("LocalFastTravelOpen",false) stay(3) assert(seen(Lost),"half read: cut short")
stay(1.4) assert(seen("Golden ") and not seen(Lost) and not seen("health left"),"the small note was lost")
stay(4.4)
print("PASS lost flock news survives water warning, menus and hatch; quiet, queued, repeated and old news")
