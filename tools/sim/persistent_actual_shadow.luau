-- Actual Dock and PetAction handlers, explicit test-only injected in-memory
-- adapter. No server grant fixture: every bank comes from accepted movement.
VERBOSE=false
clock=800
local randomCalls=0
local rolls={1,2000}
Random.new=function() return {NextInteger=function(_,a,b)
 assert(a==1 and b==10000);randomCalls+=1;return assert(rolls[randomCalls],"unexpected extra roll")
end} end
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
local sea=Instance.new("Part");sea.Name="Mock Harbor seabed";sea.Size=Vector3.new(300,1,300);sea.Anchored=true;sea.CanQuery=true;sea.CanCollide=true;sea.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        if math.abs(from.X)<=150 and math.abs(from.Z)<=150 and from.Y>=1.6 and from.Y+ray.Y<=1.6 then
            return {Instance=sea,Position=Vector3.new(from.X,1.6,from.Z)}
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
local server={cache={}}
local parent={}
for _,n in ipairs({"Profiles","PetService","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
function parent:WaitForChild(n) assert(SRC[n]);return parent[n] or {__mod=n,Parent=self} end
if not shared:FindFirstChild("PersistentProfile") then
 local h=make("Folder");h.Name="PersistentProfile";h.Parent=shared;data[h].mod="PersistentProfile"
end
local function module(name)
 local f=assert(loadstring(SRC[name],name));setfenv(f,envFor(server,name,{Parent=parent}))
 local result=f();server.cache[name]=result;return result
end
local Profiles=module("Profiles")
local Factory=module("PersistentProfileAdapter")
local Catalog=assert(loadstring(SRC.PetCatalog))()
local P=assert(server.cache.PersistentProfile)
local function now() return math.floor(workspace:GetServerTimeNow()) end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function clone(x)
 if type(x)~="table" then return x end
 local out={};for k,v in pairs(x) do out[k]=clone(v) end;return out
end
local records={}
local store={failBankBefore=0,failBankAfter=0,calls=0,bankWrites=0,xpWrites=0}
function store:UpdateAsync(key,transform)
 self.calls+=1
 local prior=clone(records[key]);transform(clone(prior)) -- discarded retry
 local result=transform(clone(prior))
 local isBank=result and result.last and string.find(result.last.signature,"s4:bank",1,true)
 if isBank and self.failBankBefore>0 then self.failBankBefore-=1;error("before bank write") end
 if result then
  if not prior or result.revision>prior.revision then
   if isBank then self.bankWrites+=1 end
   if result.last and string.find(result.last.signature,"s2:xp",1,true) and string.find(result.last.signature,"s4:kinds2:xp",1,true) then self.xpWrites+=1 end
  end
  records[key]=clone(result)
 end
 if isBank and self.failBankAfter>0 then self.failBankAfter-=1;error("after bank write") end
 return clone(records[key])
end
local api=Factory.new(store,Catalog,now)
local absent={legacyFrozen=true,dockChecked=true,petChecked=true,dockPresent=false,petPresent=false}
game.GameId=1
assert(not pcall(Profiles.configureShadowForTest,api,now,function() return absent end),"published place must refuse test injection")
game.GameId=0
Profiles.configureShadowForTest(api,now,function() return absent end)
local function serve(n)
 local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
step(1/30)


local function advance(t) for _=1,math.ceil(t*30) do step(1/30) end end
local function join(name,id)
 local p,r,h=addPlayer(name,844,390,2);raw[p].p.UserId=id
 Players.PlayerAdded:Fire(p);advance(.8)
 return p,r,h
end
local p,root=join("ShadowA",101)
assert(server.cache.MapExpansionSession.ready() and server.cache.JumpProgressionService.ready(),"actual map/flight installed")
local function state() return assert(petState and petState[p.Name],"missing actual pet state") end
local function action(kind,arg,mode)
 context={player=p};Rep.Dock.PetAction:FireServer(kind,arg,mode);context=nil;advance(.25)
end
local function walk(x,z)
 local ox,oz=root.Position.X,root.Position.Z
 local dx,dz=x-ox,z-oz
 local distance=math.sqrt(dx*dx+dz*dz);local steps=math.max(1,math.ceil(distance/(17/30)))
 for i=1,steps do
  root.CFrame=CFrame.new(ox+dx*i/steps,9,oz+dz*i/steps)
  root.AssemblyLinearVelocity=Vector3.new(dx/steps*30,0,dz/steps*30)
  step(1/30)
  if p:GetAttribute("Storage")=="Shadow QA unavailable - rejoin" then break end
 end
 root.AssemblyLinearVelocity=Vector3.zero;advance(.1)
end
local function homeEvents(name)
 local n=0;for _,event in ipairs(events) do if event.to==name and event[1]=="Home" then n+=1 end end;return n
end
local function leave()
 Players.PlayerRemoving:Fire(p);p.Parent=nil;advance(.2)
end
eq(p:GetAttribute("Storage"),"Shadow QA (test only)");eq(p:GetAttribute("PetStorage"),"Shadow QA (test only)")
assert(server.cache.AcceptedMovementEvidence.read(p)==nil,"side minigame evidence blocked")
assert(not server.cache.SecretObbySession.canEnter(p),"obby deliberately unavailable in shadow")
local moved=false
local journey,reason=server.cache.MapExpansionSession.tryTransit(p,"main1_ferry",{x=0,z=0,feetY=6,grounded=true},function() moved=true;return true end)
assert(not journey and reason=="MOTION_NOT_ACCEPTED" and not moved,"unwired route must fail closed")


assert(state().practiceOnly==true);eq(state().tokens,40);eq(records.p101.dock.total,0)
-- A same-server duplicate cannot join or expose another fresh authority.
local denied,deniedRoot=join("Duplicate",101)
eq(denied:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");assert(deniedRoot.Anchored)
assert(not petState.Duplicate);Players.PlayerRemoving:Fire(denied);denied.Parent=nil
-- Actual accepted first duck + one bank lost response on all three adapter
-- attempts; Profiles retries same revision, no duplicate physical/token/XP.
walk(29,0);assert(#p:GetAttribute("Flock")>0)
assert(server.cache.AcceptedMovementEvidence.read(p)==nil,"accepted starter motion cannot activate side minigames in shadow")
store.failBankAfter=3;walk(0,0)
eq(store.bankWrites,1);eq(p:GetAttribute("Saved"),1);eq(state().tokens,48);eq(state().creditedDucks,1)
eq(records.p101.dock.total,1);eq(records.p101.dock.points,p:GetAttribute("Score"));eq(homeEvents("ShadowA"),1)
action("Hatch","harbor");eq(randomCalls,2);eq(state().tokens,8)
local key,stack=next(state().inventory)
assert(key and stack.variant=="eclipse" and stack.count==1)
advance(1.1);action("EquipSlots",{key});eq(#state().equippedSlots,1);eq(state().duckMultiplier,250)
walk(-29,0);assert(#p:GetAttribute("Flock")>0);walk(0,0)
walk(0,29);assert(#p:GetAttribute("Flock")>0);walk(0,0)
eq(p:GetAttribute("Saved"),3);eq(state().tokens,24);eq(state().creditedDucks,501)
action("ClaimAchievement","first_light");eq(state().expedition.gems,1)
action("BuyExpeditionItem","signal_pin");eq(state().creditedDucks,486)
action("EquipExpeditionItem","signal_pin");eq(state().expedition.wearables.signal,"signal_pin")
eq(store.xpWrites,0) -- bank order XP is not a separate transaction
local saved=clone(records.p101)
eq(saved.pets.creditedDucks,486);eq(saved.pets.tokens,24);eq(saved.pets.lifetimeCreditedDucks,501)
eq(saved.dock.points,p:GetAttribute("Score"));assert(saved.pets.expedition.owned.signal_pin)
local before=store.bankWrites;leave();assert(records.p101.lease.owner=="")
p,root=join("ShadowB",101)
eq(p:GetAttribute("Saved"),3);eq(p:GetAttribute("Score"),saved.dock.points)
eq(state().tokens,24);eq(state().creditedDucks,486);eq(state().expedition.gems,1)
eq(state().expedition.wearables.signal,"signal_pin");eq(state().equippedSlots[1],key)
eq(store.bankWrites,before);eq(randomCalls,2)
local ownerBefore=records.p101.lease.owner
local epochBefore=records.p101.epoch
advance(76) -- actual 75-second periodic Profiles.flush must not release
eq(records.p101.lease.owner,ownerBefore);eq(records.p101.epoch,epochBefore)
eq(p:GetAttribute("Storage"),"Shadow QA (test only)");eq(state().creditedDucks,486)

-- Before-write exhaustion: no false visible success, no bank, no fresh fallback.
walk(0,-29);assert(#p:GetAttribute("Flock")>0)
local heldBefore=p:GetAttribute("Saved");local eventsBefore=homeEvents("ShadowB")
local creditBefore=state().creditedDucks
store.failBankBefore=6;walk(0,0)
eq(p:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");assert(root.Anchored)
eq(p:GetAttribute("Saved"),heldBefore);eq(state().creditedDucks,creditBefore)
eq(records.p101.dock.total,heldBefore);eq(homeEvents("ShadowB"),eventsBefore)
local replacement=Instance.new("Model");replacement.Parent=workspace
local replacementRoot=Instance.new("Part");replacementRoot.Name="HumanoidRootPart";replacementRoot.Parent=replacement
raw[p].p.Character=replacement;p.CharacterAdded:Fire(replacement);advance(.1)
assert(replacementRoot.Anchored,"quarantined respawn must not reopen movement")
leave()
clock+=91;p,root=join("ShadowC",101)
eq(p:GetAttribute("Saved"),3);eq(state().creditedDucks,486)
-- Ambiguous after actual commit: no unconfirmed client success. Rejoin reads
-- durable accepted bank once, never repeats it or rolls back spent wallet.
walk(29,0);assert(#p:GetAttribute("Flock")>0)
eventsBefore=homeEvents("ShadowC");store.failBankAfter=6;walk(0,0)
eq(p:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
eq(p:GetAttribute("Saved"),3);eq(homeEvents("ShadowC"),eventsBefore)
eq(records.p101.dock.total,4);eq(records.p101.pets.creditedDucks,736);eq(records.p101.pets.tokens,32)
leave();clock+=91;p,root=join("ShadowD",101)
eq(p:GetAttribute("Saved"),4);eq(state().creditedDucks,736);eq(state().tokens,32)
eq(state().expedition.wearables.signal,"signal_pin");eq(state().equippedSlots[1],key)
-- Another server wins expired lease before the old handler acts. Actual
-- old PetAction must quarantine, not touch its older in-memory wallet.
local prior=clone(records.p101);clock+=91
local other=assert(api.acquire("p101","other-server",prior.epoch))
eq(other.epoch,prior.epoch+1)
action("Equip","")
eq(p:GetAttribute("Storage"),"Shadow QA unavailable - rejoin")
eq(records.p101.pets.equipped,"sproutling");eq(records.p101.pets.creditedDucks,736)
leave()
-- Corrupt present profile cannot join as fresh practice; original untouched.
records.p202=clone(records.p101);records.p202.pets.creditedDucks=nil
p,root=join("Corrupt",202)
eq(p:GetAttribute("Storage"),"Shadow QA unavailable - rejoin");assert(root.Anchored)
assert(not petState.Corrupt and p:GetAttribute("Saved")==nil)
assert(records.p202.pets.creditedDucks==nil);leave()
-- Separate fresh profile: a genuine 3-in-one first order is one bank
-- transaction (normal physical bank XP6 + order XP5 = 11), even if the
-- save response is lost. Choose a real calm phase; no movement or reward fixture.
local elapsed=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
local calm
for candidate=math.ceil(elapsed)+1,math.ceil(elapsed)+300 do
 local phase=(candidate-13)%48 -- lane2 starts at 13s
 if phase==36 then
  local noGold=true
  for t=candidate,candidate+10,.2 do
   local gold=C.golden(t)
   if gold==7 or gold==8 or gold==9 then noGold=false;break end
  end
  if noGold then calm=candidate;break end
 end
end
assert(calm,"no calm fixture window")
clock+=calm-elapsed
p,root=join("OrderAtomic",303)
eq(p:GetAttribute("Saved"),0);eq(state().tokens,40)
local bankBefore,xpBefore=store.bankWrites,store.xpWrites
walk(29,0);walk(43,0);walk(55,-10)
local held=p:GetAttribute("Flock") or ""
local _,commas=held:gsub(",",",")
assert(held~="" and commas==2,"actual three distinct ducklings must be carried")
store.failBankAfter=3
walk(0,0)
eq(store.bankWrites,bankBefore+1);eq(store.xpWrites,xpBefore)
eq(records.p303.dock.total,3);eq(records.p303.dock.points,11)
eq(records.p303.pets.tokens,64);eq(records.p303.pets.creditedDucks,3)
eq(records.p303.pets.lifetimeCreditedDucks,3)
eq(p:GetAttribute("Saved"),3);eq(p:GetAttribute("Score"),11);eq(state().tokens,64)
eq(homeEvents("OrderAtomic"),1)
assert(string.find(records.p303.last.signature,"s2:xpn11;",1,true),"order XP not inside exact bank receipt")
local orders=0
for _,event in ipairs(events) do if event.to=="OrderAtomic" and event[1]=="Order" then orders+=1 end end
eq(orders,1);leave()
print("PASS actual three-in-one bank: normal XP6 + order XP5 = 11 in one lost-response receipt")
print("PASS actual loaded shadow Dock movement bank, lost-response exact once, actual earned hatch/equip/spend/wardrobe/gem, rejoin, before/after ambiguity quarantine, stale session, raw corruption no fresh fallback; service not live")
