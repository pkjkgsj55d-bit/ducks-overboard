-- Actual standalone UI, mock server projection only. Real server authority is
-- tested in the independent economy fixture, not replaced by these UI quotes.
VERBOSE=false
local P=addPlayer("Upgrade",390,844)
local ctx={player=P}
local requests={}
Rep.Dock.PetAction.OnServerEvent:Connect(function(pl,...)
    assert(pl==P);table.insert(requests,table.pack(...))
end)
local f=assert(loadstring(SRC.UpgradeClient,"UpgradeClient"))
local moduleParent={};function moduleParent:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=self} end
local env=envFor(ctx,"UpgradeClient",{Parent=moduleParent,Destroying=signal()})
env.os=table.clone(os);env.os.clock=function() return clock end
setfenv(f,env);resume(coroutine.create(f),ctx)
local gui=P.PlayerGui.UpgradeGui
local function named(n)
    for _,d in ipairs(gui:GetDescendants()) do if d.Name==n then return d end end
    error("missing "..n)
end
local function click(n) named(n).Activated:Fire();step(.5) end
local function send(s) Rep.Dock.PetState:FireClient(P,s);step(.2) end
local function quote(level,balance,cost,cap,nextCap,available,msg)
    send({carryLevel=level,carryCapacity=cap,carryNextCapacity=nextCap,carryUpgradeCost=cost,
        carryUpgradeMax=50,creditedDucks=balance,carryUpgradeAvailable=available,message=msg or ""})
end
setSize(gui,390,844)
step(.5);click("UpgradeButton")
assert(named("UpgradeModal").Visible and not named("CarryUpgradeBuy").Active)
assert(P:GetAttribute("LocalUpgradeOpen")==true)
quote(0,20,50,30,31,true)
assert(named("CarryCurrent").Text=="Current capacity: 30 ducks" and P:GetAttribute("LocalCarryUpgradeLevel")==0)
assert(named("CarryNext").Text=="Next capacity: 31 ducks")
assert(named("CarryCost").Text=="Next cost: 50 ducks")
assert(named("CarryWallet").Text=="Duck balance: 20")
assert(named("CarryUpgradeBuy").Text=="NEED MORE DUCKS" and not named("CarryUpgradeBuy").Active)
local count=#requests;click("CarryUpgradeBuy");assert(#requests==count)
quote(0,200,50,30,31,true)
assert(named("CarryUpgradeBuy").Active)
click("CarryUpgradeBuy")
assert(#requests==count+1 and requests[#requests].n==2 and requests[#requests][1]=="CarryUpgrade" and requests[#requests][2]==0)
assert(not named("CarryUpgradeBuy").Active and named("CarryUpgradeBuy").Text=="REQUESTING...")
named("CarryUpgradeBuy").Activated:Fire();assert(#requests==count+1)
-- Unrelated economy projection must not clear an outstanding purchase.
quote(0,200,50,30,31,true,"Banked rescue ducks")
assert(not named("CarryUpgradeBuy").Active)
quote(1,150,100,31,33,true,"Carry upgrade: capacity is now 31 ducks!")
assert(named("CarryCurrent").Text=="Current capacity: 31 ducks" and named("CarryUpgradeBuy").Active and P:GetAttribute("LocalCarryUpgradeLevel")==1)
assert(named("UpgradeStatus").Text:find("capacity is now"))
-- Forged malformed projection ignored; no optimistic mutation.
send({carryLevel=51,carryCapacity=999,carryUpgradeCost=0,creditedDucks=1e9,carryUpgradeMax=50})
assert(named("CarryCurrent").Text=="Current capacity: 31 ducks")
-- A slow purchase does not auto-reenable from the same stale quote.
step(.5);count=#requests;click("CarryUpgradeBuy")
assert(#requests==count+1 and requests[#requests][1]=="CarryUpgrade" and requests[#requests][2]==1)
step(3.2);assert(named("CarryUpgradeBuy").Text=="VERIFY PURCHASE" and not named("CarryUpgradeBuy").Active)
quote(1,150,100,31,33,true,"Banked rescue ducks")
click("CarryUpgradeBuy");assert(#requests==count+1 and not named("CarryUpgradeBuy").Active)
-- Explicit refresh sends State only. A same-level blank reply reconciles;
-- the subsequent purchase keeps the exact same expected level on the wire.
click("UpgradeRefresh");assert(#requests==count+2 and requests[#requests].n==1 and requests[#requests][1]=="State")
assert(not named("CarryUpgradeBuy").Active)
quote(1,150,100,31,33,true,"")
assert(named("CarryUpgradeBuy").Active)
step(.5);click("CarryUpgradeBuy")
assert(#requests==count+3 and requests[#requests][2]==1)
-- Original delayed success advances to level 2; duplicate stale response
-- cannot roll back quote or clear the next purchase using old success copy.
quote(2,50,200,33,35,true,"Carry upgrade: capacity is now 33 ducks!")
quote(1,150,100,31,33,true,"Carry upgrade: capacity is now 31 ducks!")
assert(named("CarryCurrent").Text=="Current capacity: 33 ducks")
quote(2,500,200,33,35,true,"")
step(.5);count=#requests;click("CarryUpgradeBuy")
assert(#requests==count+1 and requests[#requests][2]==2)
quote(2,500,200,33,35,true,"Carry upgrade: capacity is now 33 ducks!")
assert(not named("CarryUpgradeBuy").Active)
quote(2,500,200,33,35,true,"Carry upgrade: quote changed; review again")
assert(named("CarryUpgradeBuy").Active)
quote(49,100000,61300,118,120,true)
assert(named("CarryCost").Text=="Next cost: 61,300 ducks")
assert(named("CarryNext").Text=="Next capacity: 120 ducks")
quote(50,90000,0,120,0,false,"Carry upgrades complete")
assert(named("CarryUpgradeBuy").Text=="MAX LEVEL" and not named("CarryUpgradeBuy").Active)
assert(named("CarryCurrent").Text=="Current capacity: 120 ducks" and P:GetAttribute("LocalCarryUpgradeLevel")==50)
for _,sz in ipairs({{280,500},{320,568},{390,844},{750,330},{1366,768},{390,500},{400,480},{844,332}}) do
    setSize(gui,sz[1],sz[2]);local panel=named("UpgradeModal")
    assert(panel.Size.X.Offset<=sz[1]-16 and panel.Size.Y.Offset<=sz[2]-12)
    for _,n in ipairs({"CarryUpgradeBuy","UpgradeClose","UpgradeRefresh","UpgradeButton"}) do
        local b=named(n);assert(b.Size.Y.Offset>=44 and b.Size.X.Offset>=44)
    end
    local b=named("UpgradeButton")
    assert(sz[1]+b.Position.X.Offset-b.Size.X.Offset>=0 and b.Position.Y.Offset+b.Size.Y.Offset<=sz[2])
end
local focus=game:GetService("GuiService");focus.SelectedObject=named("CarryUpgradeBuy")
context=ctx;svcget("UserInputService").InputBegan:Fire({KeyCode=Enum.KeyCode.ButtonB},false);context=nil
assert(not named("UpgradeModal").Visible and P:GetAttribute("LocalUpgradeOpen")==false)
click("UpgradeButton")
P:SetAttribute("LocalFastTravelOpen",true)
assert(not named("UpgradeModal").Visible and not named("UpgradeButton").Visible)
P:SetAttribute("LocalFastTravelOpen",false);click("UpgradeButton")
P:SetAttribute("MapTransitActive",true)
assert(not named("UpgradeModal").Visible and not named("UpgradeButton").Visible)
P:SetAttribute("MapTransitActive",false);click("UpgradeButton")
local lookout=Instance.new("ScreenGui");lookout.Name="Lookout";lookout.DisplayOrder=5;lookout.Parent=P.PlayerGui;step(.2)
assert(not named("UpgradeModal").Visible and not named("UpgradeButton").Visible)
lookout.DisplayOrder=3;step(.2);assert(named("UpgradeButton").Visible and not named("UpgradeModal").Visible)
lookout.DisplayOrder=3;step(.2);click("UpgradeButton")
assert(named("UpgradeModal").Visible)
send({carryLevel=50,carryCapacity=120,carryNextCapacity=0,carryUpgradeCost=0,carryUpgradeMax=50,
    creditedDucks=90000,carryUpgradeAvailable=false,phase="orbit"})
assert(not named("UpgradeModal").Visible and not named("UpgradeButton").Visible)
send({carryLevel=50,carryCapacity=120,carryNextCapacity=0,carryUpgradeCost=0,carryUpgradeMax=50,
    creditedDucks=90000,carryUpgradeAvailable=false,phase=""})
assert(named("UpgradeButton").Visible and not named("UpgradeModal").Visible)
print("PASS Upgrade actual UI: eight safe viewport reflows, expected-level quote purchase, pending/poor/max, focus, modal and urgent warning coexistence")
