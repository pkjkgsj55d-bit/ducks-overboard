-- Strict actual GUI callbacks + actual Dock/PetService; rendering-only stub.
VERBOSE=false
clock=800
os=table.clone(os); os.clock=function() return clock end
LASTINPUT=Enum.UserInputType.Touch
SRC.PetVisuals=[=[
return {mountPreview=function() return function() end end,follow=function() end,cleanup=function() end,hatch=function() return nil,.75 end,skip=function() end,skill=function() end,cancelSkill=function() end}
]=]
local rolls={9001,7001,9000,10000}
local rng=0
Random.new=function() return {NextInteger=function(_,lo,hi) assert(lo==1 and hi==10000); rng+=1; return assert(rolls[rng]) end} end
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
local p,root=addPlayer("VoyageUI",750,330,2); Players.PlayerAdded:Fire(p); p:SetAttribute("LowFX",true)
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
advance(.2)
local record=assert(records[p])
local ctx={player=p}
runScript("PetClient",ctx)
local gui=p.PlayerGui.PetLookout
setSize(gui,750,330)
advance(.3)
local function state() return assert(petState.VoyageUI) end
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
 b.Activated:Fire(); advance(wait or .4)
end
local function launcher()
 for _,x in ipairs(gui:GetChildren()) do if x:IsA("TextButton") and (x.Text:find("TOKENS",1,true) or x.Text=="COMPANIONS") then return x end end
end
local function refresh(n)
 record.total=n
 context={player=p}; Rep.Dock.PetAction:FireServer("State"); context=nil; advance(.3)
end
assert(launcher()); click(launcher()); click("ExpeditionTab")
assert(hasText("0 CREDITS / 0 LIFETIME / 0 GEMS") and not named("Claim_first_light").Active)
-- Actual 3-physical route server proof; UI controls update.
local function move(x,z)
 local ox,oz=root.Position.X,root.Position.Z; local dx,dz=x-ox,z-oz
 local count=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/(17/30)))
 for i=1,count do root.CFrame=CFrame.new(ox+dx*i/count,9,oz+dz*i/count); root.AssemblyLinearVelocity=Vector3.new(dx/count*30,0,dz/count*30); step(1/30) end
 root.AssemblyLinearVelocity=Vector3.zero; advance(.1)
end
move(29,0); move(43,0); move(55,-10); move(0,0)
assert(record.total==3 and exp().physical==3)
click("Claim_first_light")
assert(exp().gems==1 and hasText("3 CREDITS / 3 LIFETIME / 1 GEMS") and hasText("Achievement claimed"))
assert(not named("Claim_first_light").Active)
click("ExpeditionWheel")
assert(hasText("40%") and hasText("30%") and hasText("20%") and hasText("8%") and hasText("2%"))
assert(hasText("No purchase") and hasText(if exp().accessoryEffectsAvailable then "wearable when earned" else "wearable effect unavailable") and not named("Spin_voyage_30").Active)
refresh(30); click("Spin_voyage_30",1.4)
assert(exp().lastReceipt.receipt.species=="comet" and state().owned.comet==1 and hasText("Comet Duck collected"))
assert(not named("Spin_voyage_30").Active and rng==1)
refresh(100); click("Spin_voyage_100",1.4)
assert(exp().accessories.beacon_charm and hasText("Beacon Charm collected") and hasText(if exp().accessoryEffectsAvailable then "Owned in your wardrobe" else "Wearable effect not available yet."))
click("ExpeditionVoyage")
local before=state().creditedDucks; local tokens=state().tokens; local xp=exp().xp
click("RechartReview")
assert(named("RechartConfirm") and hasText("Reset this voyage counter only"))
click("RechartCancel"); assert(exp().prestige==0 and not named("RechartConfirm"))
click("RechartReview"); click("RechartYes")
assert(exp().prestige==1 and exp().voyage.banked==0 and exp().voyage.required==150 and exp().gems==8)
assert(state().creditedDucks==before and state().tokens==tokens and exp().xp==xp and state().owned.comet==1)
assert(hasText("Voyage recharted") and hasText("1.1x"))
setSize(gui,390,844); advance(.2); click("ExpeditionWheel")
refresh(300); click("Spin_voyage_300",1.4)
assert(exp().gems==11 and exp().lastReceipt.receipt.fallback and hasText("+3 gems / duplicate Charm"))
refresh(800); click("Spin_voyage_800",1.4)
assert(state().owned.jackal==1 and hasText("Redline Jackal collected"))
assert(rng==4 and not named("Spin_voyage_800").Active)
-- Legacy payload hides feature, never infers entitlement.
Rep.Dock.PetState:FireClient(p,{tokens=40,owned={},equipped="",phase="",preview="",cooldownUntil=0,marks={}})
advance(.2)
assert(not named("ExpeditionTab").Visible)
print("PASS actual Expedition UI, physical claim, 5 disclosed rewards, 4 server outcomes, accessory duplicate, confirmed/cancelled rebirth, wallet retention, portrait, legacy")
