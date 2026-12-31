-- Actual Shop GUI callbacks, real Dock/PetService and WardrobeVisuals.
-- Only expensive unrelated PetVisuals rendering and input plumbing are stubbed.
VERBOSE=false
clock=800
os=table.clone(os); os.clock=function() return clock end
LASTINPUT=Enum.UserInputType.Touch
SRC.PetVisuals=[=[
return {mountPreview=function() return function() end end,follow=function() end,cleanup=function() end,hatch=function() return nil,.75 end,skip=function() end,skill=function() end,cancelSkill=function() end}
]=]
local rng=0
Random.new=function() return {NextInteger=function(_,lo,hi) assert(lo==1 and hi==10000); rng+=1; assert(rng==1); return 7001 end} end
local server={}
local parent={}
function parent:WaitForChild(n) assert(SRC[n]); return {__mod=n,Parent=self} end
local loadPet=assert(loadstring(SRC.PetService,"PetService"))
setfenv(loadPet,envFor(server,"PetService",{Parent=parent}))
local Pet=loadPet()
local records={}
local join=Pet.join
Pet.join=function(pl,p) records[pl]=p; return join(pl,p) end
server.cache.PetService=Pet
runScript("Dock",server); step(1/30)
local p,root=addPlayer("ShopUI",750,330,2); Players.PlayerAdded:Fire(p); p:SetAttribute("LowFX",true)
local camera=Instance.new("Camera"); camera.CFrame=CFrame.lookAt(Vector3.new(35,10,0),Vector3.new(0,10,0)); camera.Parent=workspace; workspace.CurrentCamera=camera
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
advance(.2)
local record=assert(records[p])
local ctx={player=p}
runScript("PetClient",ctx); local visual=runScript("WardrobeVisuals",{player=p})
local gui=p.PlayerGui.PetLookout
setSize(gui,750,330); advance(.3)
local function state() return assert(petState.ShopUI) end
local function exp() return assert(state().expedition) end
local function named(n)
 for _,x in ipairs(gui:GetDescendants()) do if x.Name==n then return x end end
end
local function hasText(str)
 for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find(str,1,true) then return true end end
end
local function click(n,wait)
 local b=if type(n)=="string" then named(n) else n
 assert(b and b.Active~=false,"missing/disabled "..tostring(n))
 b.Activated:Fire(); advance(wait or .42)
end
local function launcher()
 for _,x in ipairs(gui:GetChildren()) do if x:IsA("TextButton") and (x.Text:find("TOKENS",1,true) or x.Text=="COMPANIONS") then return x end end
end
local function refresh(n)
 record.total=n
 context={player=p}; Rep.Dock.PetAction:FireServer("State"); context=nil; advance(.42)
end
local function object(slot) return p.Character:FindFirstChild("ExpeditionWearable_"..slot) end
local function count(parent,class)
 local n=0; for _,x in ipairs(assert(parent):GetDescendants()) do if x:IsA(class) then n+=1 end end
 return n
end
local function buy(id,cost,currency)
 local before=if currency=="credits" then state().creditedDucks else exp().gems
 local lifetime=state().lifetimeCreditedDucks
 click("WearBuy_"..id)
 assert(named("ShopConfirm") and (if currency=="credits" then state().creditedDucks else exp().gems)==before)
 assert(hasText("Spend exactly "..cost.." "..(if currency=="credits" then "Duck Credits" else "Gems")))
 click("ShopYes")
 assert(exp().ownedItems[id] and state().lifetimeCreditedDucks==lifetime)
 assert((if currency=="credits" then state().creditedDucks else exp().gems)==before-cost)
 assert(exp().lastReceipt.receipt.kind=="buy" and exp().lastReceipt.receipt.key==id)
 assert(hasText("Spent "..cost.." "..(if currency=="credits" then "Duck Credits" else "Gems")))
 assert(not named("ShopConfirm") and not named("WearBuy_"..id))
end
click(launcher()); click("ExpeditionTab"); click("ExpeditionShop")
assert(#exp().catalog==5 and exp().purchasesEnabled and not named("WearBuy_signal_pin").Active)
assert(not named("WearBuy_wave_lantern") and not named("WearBuy_outer_permit") and not named("WearEquip_beacon_charm"))
-- Three actual ducks accepted through Dock's physical route and bank.
local function move(x,z)
 local ox,oz=root.Position.X,root.Position.Z; local dx,dz=x-ox,z-oz
 local steps=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/(17/30)))
 for i=1,steps do root.CFrame=CFrame.new(ox+dx*i/steps,9,oz+dz*i/steps); root.AssemblyLinearVelocity=Vector3.new(dx/steps*30,0,dz/steps*30); step(1/30) end
 root.AssemblyLinearVelocity=Vector3.zero; advance(.1)
end
move(29,0); move(43,0); move(55,-10); move(0,0)
assert(record.total==3 and state().creditedDucks==3)
-- Later thresholds use the captured server roster/test-only accepted bank API.
Pet.bank(p,6); Pet.bank(p,6); advance(.42)
assert(state().creditedDucks==15)
click("WearBuy_signal_pin"); assert(named("ShopConfirm")); click("ShopCancel")
assert(state().creditedDucks==15 and not exp().ownedItems.signal_pin)
buy("signal_pin",15,"credits")
click("WearEquip_signal_pin"); assert(exp().wearables.signal=="signal_pin" and count(object("signal"),"BasePart")==2)
click("WearUnequip_signal"); assert(not object("signal") and not exp().wearables.signal)
click("WearEquip_signal_pin"); assert(object("signal"))
refresh(100)
click("ExpeditionClaims")
for _,id in ipairs({"first_light","fresh_paint","warm_windows","new_roof","great_light"}) do click("Claim_"..id) end
assert(exp().gems==18)
click("ExpeditionWheel"); click("Spin_voyage_30",1.4)
assert(exp().accessories.beacon_charm and hasText("Owned in your wardrobe"))
click("WheelCharm"); assert(exp().wearables.charm=="beacon_charm" and count(object("charm"),"BasePart")==5)
click("ExpeditionVoyage"); click("RechartReview"); click("RechartYes"); assert(exp().prestige==1)
refresh(250); click("ExpeditionClaims"); click("Claim_long_voyage")
click("ExpeditionVoyage"); click("RechartReview"); click("RechartYes"); assert(exp().prestige==2)
refresh(400); click("ExpeditionClaims"); click("Claim_deep_water"); assert(exp().gems==58)
setSize(gui,390,844); advance(.2); click("ExpeditionShop")
buy("copper_trail",5,"gems"); click("WearEquip_copper_trail")
assert(exp().wearables.trail=="copper_trail" and object("trail") and count(object("trail"),"Trail")==0)
buy("cobalt_badge",8,"gems"); click("WearEquip_cobalt_badge")
assert(exp().wearables.badge=="cobalt_badge" and count(object("badge"),"BasePart")==2)
buy("solar_trail",15,"gems"); local oldTrail=object("trail"); click("WearEquip_solar_trail")
assert(exp().wearables.trail=="solar_trail" and oldTrail.Parent==nil and object("trail"))
p:SetAttribute("LowFX",false); advance(.2); assert(count(object("trail"),"Trail")==1)
p:SetAttribute("LowFX",true); advance(.2); assert(count(object("trail"),"Trail")==0)
buy("prism_crest",25,"gems"); click("WearEquip_prism_crest")
assert(exp().wearables.crest=="prism_crest" and count(object("crest"),"BasePart")==4 and exp().gems==5)
click("WearUnequip_charm"); assert(not object("charm") and exp().accessories.beacon_charm)
click("WearEquip_beacon_charm"); assert(count(object("charm"),"BasePart")==5 and exp().gems==5)
assert(rng==1 and #exp().catalog==5 and not named("WearBuy_prism_crest"))
visual.Destroying:Fire()
assert(not object("signal") and not object("crest") and not object("trail"))
-- Legacy expedition payload without purchase/equip capability hides only new mode.
local old=table.clone(state()); old.expedition=table.clone(old.expedition)
old.expedition.purchasesEnabled=false; old.expedition.accessoryEffectsAvailable=false
Rep.Dock.PetState:FireClient(p,old); advance(.2)
assert(not named("ExpeditionShop") and named("ExpeditionClaims"))
print("PASS actual shop UI + real server + wardrobe 3D lifecycle: cancel, credit purchase, all four gem buys, Beacon wheel equip, replacement, LowFX, unequip, portrait, legacy")
