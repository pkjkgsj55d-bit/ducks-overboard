-- Exercise real Dock entry point and real PetAction server handler. Deterministic RNG fixture only.
VERBOSE=false
clock=800 -- GetServerTimeNow() is 1000 + clock: starts exactly at UTC cycle 1800.
local randomCalls=0
-- Four same-species variant awards at inclusive 20% boundary, then one
-- boosted hatch just outside the variant boundary and a no-pity boosted hatch.
local rolls={1,2000,1,2000,1,2000,1,2000,1000,2001,1000,2000,6500,2001,8500,2001,9250,2001,9950,2001}
Random.new=function() return {NextInteger=function(_,a,b)
 assert(a==1 and b==10000); randomCalls+=1; return assert(rolls[randomCalls],"unexpected additional RNG roll")
end} end
local server={}
runScript("Dock",server); step(1/30)
local p,root=addPlayer("Inventory",844,390,2)
Players.PlayerAdded:Fire(p)
local function advance(seconds)
 for _=1,math.ceil(seconds*30) do step(1/30) end
end
advance(.2)
local Pet=assert(server.cache.PetService)
local function state() return assert(petState and petState.Inventory) end
local function equal(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function action(kind,arg,wait)
 context={player=p}; Rep.Dock.PetAction:FireServer(kind,arg); context=nil
 advance(wait or .2)
end
local function walk(x,z)
 local ox,oz=root.Position.X,root.Position.Z
 local dx,dz=x-ox,z-oz
 local distance=math.sqrt(dx*dx+dz*dz); local steps=math.max(1,math.ceil(distance/(17/30)))
 for i=1,steps do
  root.CFrame=CFrame.new(ox+dx*i/steps,9,oz+dz*i/steps)
  root.AssemblyLinearVelocity=Vector3.new(dx/steps*30,0,dz/steps*30)
  step(1/30)
 end
 root.AssemblyLinearVelocity=Vector3.zero
 advance(.1)
end
-- No DataStore APIs are implemented by the strict mock. Practice startup must not touch one.
assert(state().practiceOnly==true and p:GetAttribute("PetStorage")=="Practice")
equal(state().tokens,40); equal(state().creditedDucks,0)
walk(29,0); assert(#(p:GetAttribute("Flock") or "")>0,"actual duck not captured")
walk(0,0)
equal(p:GetAttribute("Saved"),1); equal(state().creditedDucks,1); equal(state().tokens,48)
-- Server bank API supplies the remainder of earned-token test funds. No client grant route.
for _=1,3 do Pet.bank(p,6); advance(.05) end
local initial=state().tokens; equal(initial,192)
for i=1,4 do
 action("Hatch","harbor",1.25)
 equal(state().hatchPresentationId,i)
 local fx
 for i=#events,1,-1 do if events[i].to==p.Name and events[i][1]=="Hatch" then fx=events[i];break end end
 assert(fx and fx[1]=="Hatch" and fx[2]==p and fx[5].hatchPresentationId==i,"genuine same-species correlated hatch")
end
equal(randomCalls,8); equal(state().tokens,initial-160)
local key,stack=next(state().inventory)
assert(key and stack and stack.variant~="Normal","expected active event variant")
equal(stack.count,4); equal(state().owned.sproutling,4)
equal(p:GetAttribute("HasPet"),true)
action("EquipSlots",{key,key,key,key})
equal(#state().equippedSlots,4); equal(state().duckMultiplier,550); equal(state().speciesMultiplier,2.2);equal(state().eventMultiplier,250);equal(state().luckMultiplier,10)
equal(p:GetAttribute("EquippedPet"),"sproutling")
assert(string.find(p:GetAttribute("EquippedPetSlots"),stack.variant,1,true))
action("Equip","sproutling"); equal(#state().equippedSlots,4)
local odds=state().eggOdds.harbor
local sum=0; for _,e in ipairs(odds) do sum+=e.weight end
equal(sum,10000); assert(odds[3].weight>1000)
action("EquipSlots",{key,key,key,key,key}); equal(#state().equippedSlots,4)
action("EquipSlots",{[2]=key}); equal(#state().equippedSlots,4)
action("EquipSlots",{"not-owned"}); equal(#state().equippedSlots,4)
action("Fuse",key); equal(state().inventory[key].count,4)
action("EquipSlots",{key}); equal(#state().equippedSlots,1)
action("Fuse",key); equal(state().inventory[key].count,1)
local gold
for _,entry in pairs(state().inventory) do if entry.tier=="Gold" then gold=entry end end
assert(gold and gold.variant==stack.variant and gold.species==stack.species and gold.count==1)
equal(state().owned.sproutling,2)
-- Real physical bank after equipping (another pier avoids the first bird's respawn).
local safe,credit,tokens,score=p:GetAttribute("Saved"),state().creditedDucks,state().tokens,p:GetAttribute("Score")
walk(-29,0); assert(#(p:GetAttribute("Flock") or "")>0,"second duck not captured")
walk(0,0)
equal(p:GetAttribute("Saved"),safe+1); equal(state().creditedDucks,credit+325); equal(state().tokens,tokens+8)
assert(p:GetAttribute("Score")-score<250,"XP inflated by credit multiplier")
-- Actual remotes use normalized luck, independent variant boundary and pity state.
action("Hatch","harbor",1.25)
equal(randomCalls,10); equal(state().dryRare,0)
local ordinaryRare=false
for _,entry in pairs(state().inventory) do
 if entry.species=="comet" and entry.variant=="Normal" then ordinaryRare=true end
end
assert(ordinaryRare,"roll 2001 must not receive event variant")
Pet.bank(p,5); advance(.1) -- server fixture funding for sixth hatch
action("Hatch","harbor",1.25)
equal(randomCalls,12)
local boostedVariant=false
for _,entry in pairs(state().inventory) do
 if entry.species=="comet" and entry.variant==stack.variant then boostedVariant=true end
end
assert(boostedVariant,"roll 1000 must choose rare from equipped 10x pool with no active pity; 2000 variant inclusive")
-- Invalid client actions cannot mint credits; the only public obby API is server-side.
credit=state().creditedDucks; tokens=state().tokens
assert(not Pet.grantObbyCredits(p,"run1",350),"grant bypassed active course")
p:SetAttribute("SecretObbyActive",true)
action("ObbyCredit","run1"); equal(state().creditedDucks,credit)
action("Hatch","harbor"); equal(state().tokens,tokens)
Pet.bank(p,1); advance(.3); equal(state().creditedDucks,credit)
assert(not Pet.grantObbyCredits(p,"bad",351))
assert(Pet.grantObbyCredits(p,"run1",350)); equal(state().creditedDucks,credit+350)
assert(Pet.grantObbyCredits(p,"run1",350)); equal(state().creditedDucks,credit+350)
equal(state().tokens,tokens)
p:SetAttribute("SecretObbyActive",false)
action("Equip",""); equal(#state().equippedSlots,0); equal(state().duckMultiplier,1)
print("Pet inventory real server remotes and physical bank passed: 4 slots, variant/luck, exact fusion, 325 credits, obby gate/receipt")

Pet.bank(p,20); advance(.2)
local keys={}
for _,species in ipairs({"tidecrab","ray","nautilus","oracle"}) do
 action("Hatch","harbor",1.25)
 assert(state().owned[species]==1,"missing actual new species "..species)
 for key,entry in pairs(state().inventory) do if entry.species==species then table.insert(keys,key) end end
end
equal(randomCalls,20); action("EquipSlots",keys); equal(#state().equippedSlots,4)
assert(state().practiceOnly and state().duckMultiplier==10087 and state().speciesMultiplier==10087 and state().luckMultiplier==1)
-- Primary ability must actually run through the same authority, with cooldown
-- for the selected species and no wallet/token minting on mere skill activation.
local priorTokens,priorCredits=state().tokens,state().creditedDucks
-- Actual server skills on all four new owned primaries, each unique cooldown;
-- 29-stud duckling on the unused north pier is outside the crab/ray radius
-- when aiming at z15, but inside Oracle's 16-stud radius.
local function flockCount()
 local value=p:GetAttribute("Flock") or ""
 if value=="" then return 0 end
 local _,commas=value:gsub(",",",")
 return commas+1
end
local initialHeld=flockCount()
for i,seconds in ipairs({7,9,10,12}) do
 local ordered={keys[i]}
 for j,key in ipairs(keys) do if j~=i then table.insert(ordered,key) end end
 action("EquipSlots",ordered)
 assert(state().equipped==state().inventory[keys[i]].species)
 if i==4 then walk(14,14) end
 local before=workspace:GetServerTimeNow()
 -- Keep first two far from available ducklings; compare final higher ability.
 local aim=if i==3 then Vector3.new(0,9,0) else Vector3.new(0,9,15)
 action("Skill",aim)
 assert(math.abs(state().cooldownUntil-before-seconds)<.1,"wrong owned skill cooldown")
 if i<4 then equal(flockCount(),initialHeld) else equal(flockCount(),initialHeld+1) end
 equal(state().tokens,priorTokens);equal(state().creditedDucks,priorCredits)
 if i<4 then advance(seconds+.1) end
end
print("All four new species genuinely hatched and equipped together through actual server remotes")
do
 -- One change that goes wrong is refused; the next one works and the player keeps their movement proof.
 local R=server.cache.PetRules
 local apply=R.apply
 action("Equip","")
 R.apply=function() error("broken rule") end
 action("EquipSlots",keys) equal(#state().equippedSlots,0)
 assert(Pet.zoneEvidence(p),"one refused change took the movement proof away")
 R.apply=apply
 action("EquipSlots",keys) equal(#state().equippedSlots,4)
 print("A refused change does not end the session")
end
do
 -- Choosing pets over and over must leave nothing behind, and must not touch copies, slot order, tokens or other receipts.
 local R=server.cache.PetRules
 local apply,last=R.apply,nil
 R.apply=function(...) local d,why=apply(...) last=d return d,why end
 local function size() local n=0 for _,t in ipairs({last.receipts,last.signatures,last.inventory.receipts}) do for _ in pairs(t) do n+=1 end end return n end
 local function copies() local o={} for k,q in pairs(last.inventory.stacks) do table.insert(o,k.."="..q.count) end table.sort(o) return table.concat(o,",") end
 action("Equip","") local first,held,tokens=size(),copies(),state().tokens
 assert(first>0 and held~="","nothing to compare")
 for _=1,20 do
  action("EquipSlots",keys) for i,key in ipairs(keys) do equal(last.inventory.slots[i],key) end
  action("Equip","")
 end
 equal(size(),first) equal(copies(),held) equal(state().tokens,tokens)
 R.apply=apply
 print("Equip spam leaves no receipts, and keeps copies, order and tokens")
end
