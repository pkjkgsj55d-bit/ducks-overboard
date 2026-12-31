-- Actual Dock/PetService practice handlers; follow one physical route, then use
-- a captured server-owned roster fixture for long milestone thresholds (not simulated 800 rescues).
VERBOSE=false
clock=800 -- authoritative UTC 1800, active event
local rolls={9001,10000,7001,9000,1,2000}
local rng=0
Random.new=function() return {NextInteger=function(_,lo,hi) assert(lo==1 and hi==10000); rng+=1; return assert(rolls[rng],"unexpected server RNG") end} end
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
local pl,root=addPlayer("Expedition",844,390,2); Players.PlayerAdded:Fire(pl)
local function advance(seconds) for _=1,math.ceil(seconds*30) do step(1/30) end end
advance(.2)
local record=assert(records[pl])
local function state() return assert(petState.Expedition) end
local function exp() return assert(state().expedition) end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function action(name,arg,mode,pause)
 context={player=pl}; Rep.Dock.PetAction:FireServer(name,arg,mode); context=nil; advance(pause or .2)
end
local function move(x,z)
 local ox,oz=root.Position.X,root.Position.Z
 local dx,dz=x-ox,z-oz; local distance=math.sqrt(dx*dx+dz*dz)
 local steps=math.max(1,math.ceil(distance/(17/30)))
 for i=1,steps do
  root.CFrame=CFrame.new(ox+dx*i/steps,9,oz+dz*i/steps)
  root.AssemblyLinearVelocity=Vector3.new(dx/steps*30,0,dz/steps*30)
  step(1/30)
 end
 root.AssemblyLinearVelocity=Vector3.zero; advance(.09)
end
eq(state().practiceOnly,true); eq(exp().gems,0); eq(exp().purchasesEnabled,true); eq(exp().crewPairsAvailable,false)
eq(exp().accessoryEffectsAvailable,true); eq(#exp().catalog,5); eq(#exp().wheelRewards,5)
eq(state().lifetimeCreditedDucks,0)
-- No client attribute proof, amount, arbitrary selection or roll is trusted.
pl:SetAttribute("Saved",99999); pl:SetAttribute("Score",99999)
action("ClaimAchievement","first_light"); eq(exp().gems,0)
action("ClaimAchievement", {id="first_light",physical=99999}); eq(exp().gems,0)
action("SpinMilestone","voyage_30",9001); eq(rng,0)
action("RechartVoyage",0,true); eq(exp().prestige,0)
-- Three actual ducks through accepted Dock movement.
move(29,0); move(43,0); move(55,-10); move(0,0)
eq(record.total,3); eq(pl:GetAttribute("Saved"),3)
eq(exp().physical,3); eq(state().creditedDucks,3); eq(state().lifetimeCreditedDucks,3)
local tokenBefore=state().tokens; local xpBefore=record.points
action("ClaimAchievement","first_light"); eq(exp().gems,1); eq(state().tokens,tokenBefore); eq(record.points,xpBefore)
action("ClaimAchievement","first_light"); eq(exp().gems,1)
action("SpinMilestone","voyage_30"); eq(rng,0)
-- Server-owned roster fixture raises thresholds without forging the client.
record.total=30
action("State")
action("SpinMilestone","voyage_30",nil,1.25)
eq(rng,1); eq(state().owned.comet,1); eq(exp().lastReceipt.receipt.species,"comet")
action("SpinMilestone","voyage_30",nil,1.25); eq(rng,1); eq(state().owned.comet,1)
record.total=100
action("SpinMilestone","voyage_100",nil,1.25)
eq(rng,2); eq(state().owned.jackal,1); eq(exp().lastReceipt.receipt.species,"jackal")
local before=state().creditedDucks; local tokens=state().tokens
action("RechartVoyage",0,false); eq(exp().prestige,0)
action("RechartVoyage",0,true); eq(exp().prestige,1); eq(exp().voyage.banked,0); eq(exp().voyage.required,150)
eq(exp().gems,8); eq(state().creditedDucks,before); eq(state().tokens,tokens); eq(state().owned.comet,1); eq(state().owned.jackal,1); eq(record.points,xpBefore)
action("RechartVoyage",0,true); eq(exp().prestige,1); eq(exp().gems,8)
action("RechartVoyage",1,true); eq(exp().prestige,1)
-- Server bank fixture exercises one-at-a-time fractional carry across 10 accepted operations.
for _=1,10 do Pet.bank(pl,1) end
eq(state().creditedDucks,before+11); eq(state().lifetimeCreditedDucks,before+11)
eq(pl:GetAttribute("LifetimeCreditedDucks"),before+11)
eq(record.total,100); eq(record.points,xpBefore); eq(state().tokens,tokens+80)
-- Two accessory outcomes, first actual ownership, second exact fallback.
record.total=300
action("SpinMilestone","voyage_300",nil,1.25)
eq(rng,3); eq(exp().accessories.beacon_charm,true); eq(exp().gems,8)
record.total=800
action("SpinMilestone","voyage_800",nil,1.25)
eq(rng,4); eq(exp().lastReceipt.receipt.fallback,true); eq(exp().gems,11)
local credit=state().creditedDucks; tokens=state().tokens
action("BuyExpeditionItem","signal_pin"); eq(state().creditedDucks,credit); eq(exp().gems,11) -- 14 credits, insufficient
action("BuyExpeditionItem","wave_lantern"); eq(state().creditedDucks,credit) -- unimplemented gear
action("EquipExpeditionItem","beacon_charm"); eq(exp().wearables.charm,"beacon_charm"); eq(pl:GetAttribute("ExpeditionWearable_charm"),"beacon_charm")
action("BuyExpeditionItem","copper_trail"); eq(exp().gems,6); eq(exp().lastReceipt.receipt.kind,"buy")
action("BuyExpeditionItem","copper_trail"); eq(exp().gems,6)
action("EquipExpeditionItem","copper_trail"); eq(exp().wearables.trail,"copper_trail")
action("EquipExpeditionItem","solar_trail"); eq(exp().wearables.trail,"copper_trail")
action("UnequipExpeditionItem","trail"); eq(exp().wearables.trail,nil); eq(pl:GetAttribute("ExpeditionWearable_trail"),"")
Pet.bank(pl,1)
credit=state().creditedDucks; local earned=state().lifetimeCreditedDucks
action("BuyExpeditionItem","signal_pin"); eq(state().creditedDucks,credit-15); eq(state().lifetimeCreditedDucks,earned)
action("BuyExpeditionItem","signal_pin"); eq(state().creditedDucks,credit-15)
action("EquipExpeditionItem","signal_pin"); eq(exp().wearables.signal,"signal_pin")
-- Actual earned hatch and primary equip activates species 1.3 x event 250, not prestige stacking.
action("Hatch","harbor",nil,1.25); eq(rng,6)
local variantKey
for key,stack in pairs(state().inventory) do if stack.species=="sproutling" and stack.variant~="Normal" then variantKey=key end end
assert(variantKey)
action("EquipSlots",{variantKey}); eq(state().duckMultiplier,325); eq(state().eventMultiplier,250); eq(state().speciesMultiplier,1.3);eq(state().luckMultiplier,10)
credit=state().creditedDucks; tokens=state().tokens
Pet.bank(pl,1); eq(state().creditedDucks,credit+325); eq(state().lifetimeCreditedDucks,credit+325+15); eq(state().tokens,tokens+8)
-- Fixed obby remains fixed, and does count toward lifetime-earned balance.
pl:SetAttribute("SecretObbyActive",true)
credit=state().creditedDucks; tokens=state().tokens
assert(Pet.grantObbyCredits(pl,"exp-test",350)); assert(Pet.grantObbyCredits(pl,"exp-test",350))
eq(state().creditedDucks,credit+350); eq(state().lifetimeCreditedDucks,credit+350+15); eq(state().tokens,tokens)
action("ClaimAchievement","fresh_paint"); eq(exp().gems,6)
pl:SetAttribute("SecretObbyActive",false)
print("Expedition actual practice remotes passed: physical proof, gems, free atomic wheel pets/accessory/fallback, confirmed prestige, credit carry/lifetime, no fake purchases")
