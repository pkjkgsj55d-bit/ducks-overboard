-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
os=table.clone(os);os.clock=function() return clock end
LASTINPUT=Enum.UserInputType.Touch
SRC.PetVisuals=[=[
return {mountPreview=function() return function() end end,follow=function() end,cleanup=function() end,hatch=function() return nil,.75 end,skip=function() end,skill=function() end,cancelSkill=function() end}
]=]
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        return nil
    end
    local best=nil
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
            local x,z=from.X-p.Position.X,from.Z-p.Position.Z
            local top,inside
            if p.Name=="Walkable island" then
                top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
            else
                top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN1 SIM FAILED: "..why.." @"..clock) end
-- Fixture-only record capture for fast GUI controls; full independent server scene
-- earns all 402 physical rescues/XP and actual obby credits without fixture.
serve("MapExpansion")
local f=assert(loadstring(SRC.PetService,"PetService"));setfenv(f,envFor(server,"PetService",{Parent=parent}))
local Pet=f();local records={};local join=Pet.join
Pet.join=function(pl,p) records[pl]=p;return join(pl,p) end
server.cache.PetService=Pet
serve("Dock");serve("MapTransit")
local p,root=addPlayer("RouteUI",750,330,2);Players.PlayerAdded:Fire(p)
p:SetAttribute("LowFX",true)
local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(35,10,0),Vector3.new(0,10,0));camera.Parent=workspace;workspace.CurrentCamera=camera
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
advance(.6)
local record=assert(records[p])
runScript("PetClient",{player=p})
local gui=p.PlayerGui.PetLookout;setSize(gui,750,330);advance(.42)
local function state() return assert(petState.RouteUI) end
local function exp() return assert(state().expedition) end
local function named(n) for _,x in ipairs(gui:GetDescendants()) do if x.Name==n then return x end end end
local function hasText(t)
 for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find(t,1,true) then return true end end
end
local function click(n)
 local b=if type(n)=="string" then named(n) else n
 assert(b and b.Active~=false,"missing/disabled "..tostring(n));b.Activated:Fire();advance(.42)
end
local function action(a,arg,mode) context={player=p};Rep.Dock.PetAction:FireServer(a,arg,mode);context=nil;advance(.42) end
local function launcher()
 for _,x in ipairs(gui:GetChildren()) do if x:IsA("TextButton") and (x.Text:find("TOKENS",1,true) or x.Text=="COMPANIONS") then return x end end
end
click(launcher());click("ExpeditionTab");click("ExpeditionShop");click("RouteOpen")
assert(named("RouteGateRequirements") and hasText("0 OF 3") and hasText("Free travel at the world gate") and hasText("not clearance"))
assert(not named("RouteBuy_outer_permit").Active and not named("RouteBuy_breakwater_permit").Active)
assert(not named("WearBuy_outer_permit") and not named("WearEquip_tempest_permit"))
-- Fixture thresholds are server-side test setup only; actual purchase events,
-- state responses and UI callbacks are real. Separate strict scenario proves all earned.
record.total=400;record.points=495;Pet.bank(p,1800);advance(.42)
action("RechartVoyage",0,true)
assert(exp().prestige==1 and state().creditedDucks==1800 and exp().routeCertificatesAvailable)
assert(hasText("Level: 10/10") and hasText("Lifetime Credits: 500/500") and hasText("Prestige: 1/1"))
assert(p:GetAttribute("JumpUnlockedStage")==4 and p:GetAttribute("JumpAppliedStage")==4 and hasText("Jump stage: 4 unlocked / 4 applied"))
assert(named("RouteBuy_outer_permit").Active and not named("RouteBuy_breakwater_permit").Active)
local before=state().creditedDucks;local lifetime=state().lifetimeCreditedDucks
click("RouteBuy_outer_permit");assert(named("RouteConfirm") and hasText("Spend exactly 120 Duck Credits"))
click("RouteCancel");assert(not named("RouteConfirm") and state().creditedDucks==before)
click("RouteBuy_outer_permit");local stale=assert(named("RouteYes"))
local geometry=workspace.MapExpansionPreview;local returnModel=assert(geometry:FindFirstChild("storm_return"))
returnModel.Parent=nil;advance(.6);action("State")
assert(not exp().routeCertificatesAvailable and not named("RouteConfirm") and not named("RouteBuy_outer_permit").Active and hasText("No purchase possible"))
pcall(function() stale.Activated:Fire() end);advance(.42)
assert(state().creditedDucks==before and exp().permitChainCount==0)
returnModel.Parent=geometry;advance(.6);action("State")
assert(exp().routeCertificatesAvailable and named("RouteBuy_outer_permit").Active)
local debit=0
for i,item in ipairs({{"outer_permit",120},{"breakwater_permit",450},{"tempest_permit",1200}}) do
 local id,cost=item[1],item[2]
 if i==2 then setSize(gui,390,844);advance(.2) end
 assert(named("RouteBuy_"..id).Active)
 click("RouteBuy_"..id);assert(named("RouteConfirm") and hasText("Spend exactly "..cost.." Duck Credits") and hasText("not an immediate map unlock"))
 click("RouteYes");debit+=cost
 assert(exp().permitChainCount==i and exp().ownedItems[id] and state().creditedDucks==before-debit and state().lifetimeCreditedDucks==lifetime)
 assert(exp().lastReceipt.receipt.key==id and exp().lastReceipt.receipt.amount==cost and hasText("Spent "..cost.." Duck Credits"))
 assert(not named("RouteConfirm") and not named("RouteBuy_"..id).Active and not named("WearEquip_"..id))
 action("BuyExpeditionItem",id);assert(state().creditedDucks==before-debit)
end
assert(debit==1770 and state().creditedDucks==30 and hasText("3 OF 3") and hasText("not clearance"))
click("RouteBack");assert(named("WearBuy_signal_pin") and named("RouteOpen") and not named("RouteGateRequirements") and not named("ExpeditionReceipt"))
-- Legacy payload hides pass page and leaves actual wardrobe available.
local old=table.clone(state());old.expedition=table.clone(old.expedition);old.expedition.permits=nil;old.expedition.permitChainCount=nil;old.expedition.routeCertificatesAvailable=nil
Rep.Dock.PetState:FireClient(p,old);advance(.2)
assert(not named("RouteOpen") and named("WearBuy_signal_pin"))
print("PASS actual route GUI + real server: unavailable/stale/cancel, three exact ordered receipts, free gate disclosure, portrait, wardrobe and legacy")
