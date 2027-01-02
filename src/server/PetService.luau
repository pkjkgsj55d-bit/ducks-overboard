-- Server-authoritative pet economy and skill controller.
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local C=require(Rep.Shared.Config)
local P=require(Rep.Shared.PetCatalog)
local Rules=require(Rep.Shared.PetRules)
local GameRewards=require(Rep.Shared.GameRewards)
local X=require(Rep.Shared.ExpeditionEconomy)
local R=require(Rep.Shared.Rescue)
local K=require(Rep.Shared.CarryCapacity)
local EggMapArt=require(script.Parent:WaitForChild("EggMapArt"))
local W=require(Rep.Shared.ExpeditionWearables)
local Q=require(Rep.Shared.RoutePermitPolicy)
local hasTransit,Transit=pcall(function() return require(script.Parent.MapExpansionSession) end)
local hasSkillMap,SkillMap=pcall(function() return require(Rep.Shared.MapExpansionPolicy) end)
local hasSkillEvidence,SkillEvidence=pcall(function() return require(script.Parent.AcceptedMovementEvidence) end)
local hasOuter,Outer=pcall(function() return require(Rep.Shared.OuterRescueRoute) end)
local crew
local Pet={}
local Net=Rep.Dock
local states={}
-- Trusted Dock callback. The mirror MapZone is never used as authority.
local zoneOf=nil
function Pet.bindZone(callback)
 assert(zoneOf==nil and type(callback)=="function")
 zoneOf=callback
end
local rarityMap={}
for id,pet in pairs(P.Pets) do rarityMap[id]=pet.rarity end
table.freeze(rarityMap)
function Pet.zoneEvidence(pl)
 local s=states[pl]
 -- failed only ever means live pet storage was blocked at join, so s.data is then a fresh baseline: nothing unearned to prove.
 -- Without this proof Dock cannot judge any step and sends the player back for the whole session.
 if not s or not s.ready or s.leaving or s.busy then return nil end
 local inv=s.data.inventory
 -- Cache an immutable validated expedition copy keyed to the private profile
 -- table. Every accepted transition copies the profile; no client data enters.
 if s.expProofSource~=s.data.expedition then
  local ok,proof=pcall(Q.snapshot,s.data.expedition)
  if not ok then return nil end
  s.expProofSource,s.expProof=s.data.expedition,proof
 end
 -- Only verified equipped rows and their actual counts, not private inventory
 -- receipts. The validated permit proof stays within the server callback.
 local copy={version=2,stacks={},slots=table.clone(inv.slots),receipts={}}
 for _,key in ipairs(copy.slots) do copy.stacks[key]=table.freeze(table.clone(inv.stacks[key])) end
 table.freeze(copy.stacks);table.freeze(copy.slots);table.freeze(copy.receipts);table.freeze(copy)
 return table.freeze({ready=true,skillIdle=not(s.phase or s.preview or s.replayChar or s.targets),
   carryLevel=s.data.carryLevel,lifetimeCreditedDucks=s.data.lifetimeCreditedDucks,inventory=copy,rarities=rarityMap,expedition=s.expProof})
end
-- V2 inventory migration must not write existing live saves until explicit migration QA/approval.
local liveBlocked=C.SaveEnabled and game.GameId~=0 and not Run:IsStudio()
if liveBlocked then warn("[Ducks] Pet v2 migration blocked: live storage unavailable") end
local function routeCertificatesAvailable()
 -- A real installed private transit binding and actual route geometry must
 -- exist before accepting a certificate purchase. No replicated client
 -- assertion, debug token, or live-storage enablement can grant access.
 if liveBlocked or not hasTransit or not zoneOf or not Transit.ready() then return false end
 local root=workspace:FindFirstChild("MapExpansionPreview")
 return root~=nil and root:FindFirstChild("stormglass")~=nil and root:FindFirstChild("main2_gate")~=nil and root:FindFirstChild("storm_return")~=nil
end
local rng=Random.new()
local function clock() return workspace:GetServerTimeNow() end
-- Read the server-owned rescue roster itself, never client proof or wallet.
local function evidence(p)
 local gold=0
 for i=1,#C.Birds do if p.gold[i] then gold+=1 end end
 return {physical=p.total,xp=p.points,best=p.best,gold=gold,crewPairs=0}
end
local function expeditionState(s)
 local d=s.data.expedition
 local proof=evidence(s.rescue)
 local goals,entitlements={},{}
 for _,a in ipairs(X.Achievements) do
  local available=a.field~="crewPairs" -- no durable crew-pair counter yet
  table.insert(goals,{id=a.id,field=a.field,need=a.need,gems=a.gems,progress=math.min(proof[a.field],a.need),
   claimed=d.claimed[a.id]==true,available=available,claimable=available and not d.claimed[a.id] and proof[a.field]>=a.need})
 end
 for _,e in ipairs(X.WheelEntitlements) do
  table.insert(entitlements,{id=e.id,physical=e.physical,eligible=proof.physical>=e.physical and d.spun[e.id]==nil,
   spun=d.spun[e.id]~=nil})
 end
 local catalog={}
 for _,item in ipairs(X.Catalog) do
  if W.canBuy(item.id) then
   local owned=W.owned(d,item.id)
   local unlocked=proof.physical>=item.physical and d.prestige>=item.prestige
   local balance=if item.currency=="credits" then s.data.creditedDucks else d.gems
   table.insert(catalog,{id=item.id,name=item.name,currency=item.currency,cost=item.cost,physical=item.physical,prestige=item.prestige,slot=W.Items[item.id].slot,owned=owned,unlocked=unlocked,affordable=balance>=item.cost,canBuy=not s.failed and not owned and unlocked and balance>=item.cost})
  end
 end
 local permitsAvailable=not s.failed and routeCertificatesAvailable()
 return {version=1,gems=d.gems,prestige=d.prestige,voyage=X.voyage(d,proof),physical=proof.physical,xp=proof.xp,
  achievements=goals,wheelEntitlements=entitlements,wheelRewards=X.WheelRewards,accessories=table.clone(d.accessories),
  lastReceipt=s.lastExpedition,purchasesEnabled=not s.failed,accessoryEffectsAvailable=not s.failed,crewPairsAvailable=false,
  catalog=catalog,wearables=table.clone(s.data.wearables),ownedItems=table.clone(d.owned),
  permits=Q.rows(d,proof.physical,s.data.creditedDucks,permitsAvailable),permitChainCount=Q.chainCount(d),routeCertificatesAvailable=permitsAvailable,
  walletLifetime=s.data.lifetimeCreditedDucks}
end
local passiveIntervals=table.freeze({Normal=10,Gold=5,Diamond=4,Prismatic=3})
local function refreshPulses(s,t)
 local inv=s.data.inventory
 s.pulses=s.pulses or {}
 for i,key in ipairs(inv.slots) do
  local stack=inv.stacks[key]
  if not s.pulses[i] or s.pulses[i].key~=key then
   s.pulses[i]={key=key,readyAt=t+passiveIntervals[stack.tier]}
  end
 end
 for i=#s.pulses,#inv.slots+1,-1 do s.pulses[i]=nil end
end
-- Private, indexed by equipped copy. Never replicate timers as player attributes.
-- A loadout can exist well before this character first enters a rescue lane.
local function passiveClock(pl,s)
 local slots={}
 for i,slot in ipairs(s.pulses) do
  slots[i]={key=slot.key,readyAt=slot.readyAt}
 end
 return {slots=slots,zone=s.pulseZone or "",character=s.pulseCharacter==pl.Character and pl.Character or nil,
  enabled=not s.failed}
end
local function send(pl,s,msg,hatchPresentationId)
 if not pl.Parent then return end
 pl:SetAttribute("HasPet",next(s.data.owned)~=nil)
 pl:SetAttribute("PetTokens",s.data.tokens)
 local stats=Rules.stats(s.data)
 refreshPulses(s,clock())
 local slots={}
 for _,key in ipairs(s.data.inventory.slots) do
   local stack=s.data.inventory.stacks[key]
   table.insert(slots,{key=key,species=stack.species,variant=stack.variant,tier=stack.tier})
 end
 pl:SetAttribute("EquippedPet",if P.Pets[s.data.equipped] then s.data.equipped else "")
 pl:SetAttribute("EquippedPetSlots",Http:JSONEncode(slots))
 pl:SetAttribute("CreditedDucks",s.data.creditedDucks)
 pl:SetAttribute("LifetimeCreditedDucks",s.data.lifetimeCreditedDucks)
 pl:SetAttribute("ExpeditionGems",s.data.expedition.gems)
 pl:SetAttribute("ExpeditionPrestige",s.data.expedition.prestige)
 for _,slot in ipairs(W.Slots) do pl:SetAttribute("ExpeditionWearable_"..slot,s.data.wearables[slot] or "") end
 local eggOdds={}
 for _,egg in ipairs(P.allEggs()) do eggOdds[egg.id]=Rules.actualOdds(Rules.earnedPool(egg.pool,P.Pets,s.data),P.Pets,s.data,P.Guarantee) end
 Net.PetState:FireClient(pl,{dryRare=s.data.dryRare or 0,dryChase=s.data.dryChase or 0,tokens=s.data.tokens,owned=table.clone(s.data.owned),equipped=s.data.equipped,
 inventoryVersion=2,inventory=s.data.inventory.stacks,equippedSlots=table.clone(s.data.inventory.slots),creditedDucks=s.data.creditedDucks,passiveIntervals=passiveIntervals,
 passiveClock=passiveClock(pl,s),lifetimeCreditedDucks=s.data.lifetimeCreditedDucks,expedition=expeditionState(s),
 carryLevel=s.data.carryLevel,carryCapacity=K.capacity(s.data.carryLevel),carryUpgradeCost=K.cost(s.data.carryLevel),carryUpgradeMax=K.MaxLevel,
 carryNextCapacity=if s.data.carryLevel<K.MaxLevel then K.capacity(s.data.carryLevel+1) else 0,carryUpgradeAvailable=not s.failed and s.data.carryLevel<K.MaxLevel,
 duckMultiplier=stats.duckMultiplier,eventMultiplier=stats.eventMultiplier,speciesMultiplier=stats.speciesMultiplier,luckMultiplier=stats.luckMultiplier,eggOdds=eggOdds,practiceOnly=true,
 cooldownUntil=s.cooldown or 0,phase=s.phase or "",expiresAt=s.expires or 0,marks=s.marks or {},preview=s.preview or "",charge=s.shield or 0,message=msg or "",hatchPresentationId=hatchPresentationId})
end
local function effect(event,pl,id,pos,aim,points,preview,award,hatchPresentationId,eggId,eggOdds)
 local payload={aim=aim or pos,points=points or {},preview=preview==true,award=award,hatchPresentationId=hatchPresentationId,eggId=eggId}
 if event=="Hatch" then
   local ownerPayload=table.clone(payload)
   ownerPayload.eggOdds=eggOdds
   Net.PetEffect:FireClient(pl,event,pl,id,pos,ownerPayload)
   if not preview then
     for _,peer in ipairs(Players:GetPlayers()) do
       if peer~=pl then Net.PetEffect:FireClient(peer,event,pl,id,pos,payload) end
     end
   end
 else Net.PetEffect:FireAllClients(event,pl,id,pos,payload) end
end
local function fresh() return Rules.read(nil,P.StarterTokens) end
local function cancelEffect(pl,s,id)
 local origin=s.anchor or s.replayOrigin
 if origin then local key=id or s.preview or s.data.equipped; if P.Pets[key] then effect("SkillCancel",pl,key,origin) end end
end
local function clear(pl,s)
 s.phase=nil; s.expires=nil; s.marks={}; s.anchor=nil; s.shield=0; s.skillRegion=nil
 s.castChar=nil; s.replayChar=nil; s.replayOrigin=nil; s.generation=(s.generation or 0)+1; s.recordNext=0
 if s.targets then s.targets:Destroy(); s.targets=nil end; s.practice=nil
end
local function op(pl,s,kind,data,serverReceipt)
 if not s.ready or s.busy or s.failed then return false end
 s.busy=true
 data.id=serverReceipt or Http:GenerateGUID(false); data.kind=kind; data.time=os.time()
 -- Same pure atomic transition used by a future UpdateAsync callback; practice only.
 local ok,d,why=pcall(Rules.apply,s.data,P.StarterTokens,data)
 if ok then s.data=d end
 s.busy=false
 -- Rules.apply works on a copy, so the last valid profile is untouched: refuse this one change, keep the session.
 if not ok then warn("[Ducks] Refused "..kind..": "..tostring(d)); send(pl,s,"That did not work. Nothing was changed."); return false end
 if kind=="equip" or kind=="equipSlots" then
  -- Choosing pets states a wish and grants nothing, and its id is made here, never by a client: no receipt to keep.
  local done=d.receipts[data.id]~=nil
  d.receipts[data.id],d.signatures[data.id],d.inventory.receipts[data.id]=nil,nil,nil
  return done
 end
 if kind=="carryUpgrade" then return d.receipts[data.id]~=nil,why end
 if kind=="expedition" then return d.receipts[data.id]~=nil,d.expedition.receipts[data.id],why,data.id end
 return d.awards[data.id] or d.receipts[data.id]~=nil,d.awardDetails[data.id]
end
function Pet.join(pl,p)
 local s={data=fresh(),rescue=p,ready=false,failed=liveBlocked,marks={},generation=0,cooldown=0,nextAction=0}
 states[pl]=s
 if states[pl]~=s or not pl.Parent then return end
 s.ready=true
 pl:SetAttribute("PetStorage",if s.failed then "Unavailable" else "Practice")
 send(pl,s,if s.failed then "Pet storage unavailable" else nil)
end
function Pet.leave(pl)
 local s=states[pl]
 if s then
   cancelEffect(pl,s); clear(pl,s); s.leaving=true
   local deadline=os.clock()+10
   while (s.busy or s.draining) and os.clock()<deadline do task.wait(.05) end
 end
 states[pl]=nil
end
function Pet.bank(pl,n)
 if pl:GetAttribute("SecretObbyActive")==true then return end
 local s=states[pl]
 if not s or not s.ready or s.failed or s.leaving then return end
 -- Practice transitions have no yielding storage callback. Capture one exact
 -- loadout/prestige/carry snapshot and commit the same physical bank immediately.
 -- Do not aggregate snapshots across equip/prestige changes.
 local award=Rules.bankAward(s.data,n,P.RescueTokens)
 if op(pl,s,"earn",award) then
  send(pl,s,"+"..award.amount.." pet tokens / +"..award.credited.." duck credits")
 end
end
-- Only server game/discovery scripts can call this; never exposed through PetAction.
-- The atomic profile rule derives tokens, cap and minimum improvement itself.
function Pet.earned(pl,source)
 local s=states[pl]
 if not s or not s.ready or s.failed or s.leaving or s.busy then return nil end
 return s.data.earnedOnce[source] or 0
end
function Pet.reward(pl,source,value,why)
 local s=states[pl]
 if not pl.Parent or not s or not s.ready or s.failed or s.leaving or s.busy or type(why)~="string" or not GameRewards.valid(source,value) then return false end
 local before=s.data.tokens
 if not op(pl,s,"reward",{source=source,value=value}) then return false end
 local amount=s.data.tokens-before
 if amount<=0 then return false end
 send(pl,s,"+"..amount.." pet tokens: "..why)
 return true
end
-- Server-only API. The obby owns run validation and server-generated IDs.
function Pet.grantObbyCredits(pl,runId,amount)
 if pl:GetAttribute("SecretObbyActive")~=true then return false end
 if amount~=350 or type(runId)~="string" or #runId==0 or #runId>100 or not string.match(runId,"^[%w_%-]+$") then return false end
 local s=states[pl]
 if not s or s.leaving then return false end
 if op(pl,s,"obbyCredit",{credited=350},"obby:"..runId) then send(pl,s,"+350 secret obby duck credits"); return true end
 return false
end
function Pet.cancel(pl)
 local s=states[pl]
 if s and (s.phase or s.preview or s.replayChar or s.targets) then if s.phase and not s.preview then local id=s.data.equipped; if P.Pets[id] then s.cooldown=math.max(s.cooldown,clock()+P.Pets[id].cooldown) end end; cancelEffect(pl,s); clear(pl,s); s.preview=nil; send(pl,s) end
end
function Pet.shield(pl,p)
 local s=states[pl]
 if s and not s.preview and zoneOf and zoneOf(pl)=="outer" and s.phase=="shelter" and s.expires>clock() and s.shield<3 and p.last and (Vector3.new(p.last.x,9,p.last.z)-s.anchor).Magnitude<=12 then
    s.shield+=1
    effect("SkillMark",pl,"moth",s.anchor,s.anchor,{s.anchor})
    send(pl,s,"Sanctuary charge "..s.shield.."/3")
    return true
 end
 return false
end
local function pos(p,pl)
 -- A server downward correction is not independently accepted footing.
 if p.edgeAwaitDeck or p.gapFlight then return end
 local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
 local hum=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 or not p.last then return end
 local v=Vector3.new(p.last.x,p.last.y,p.last.z)
 if (v-root.Position).Magnitude>10 then return end
 return v
end
local function finite(v)
 return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z
  and math.abs(v.X)<2000 and math.abs(v.Y)<100 and math.abs(v.Z)<2000
end
-- The Starter is a travel/egg district. Live active skills use only genuine
-- Outer rescue regions (one authored cell or one of the four legacy islands).
-- No hub, bank, bridge, water, wrong tenancy, cross-region aim or client proof.
local function activeRegion(x,z)
 if not (hasSkillMap and hasOuter and SkillMap.onWalkable("outer",x,z)) or Outer.home(x,z) then return nil end
 local cell=SkillMap.outerCell(x,z)
 if cell then return cell.id end
 local map=SkillMap.Zones.outer
 for i,island in ipairs(map.islands) do
  if i>1 and island.route and island.route>0 and (x-island.x)^2+(z-island.z)^2<=island.r^2 then
   return "island:"..i
  end
 end
 return nil
end
local function skillTrusted(pl,p,v,region,explicit)
 if not (hasSkillMap and hasSkillEvidence and zoneOf and type(region)=="string") then return false end
 local current=zoneOf(pl)
 local practice=region=="practice:starter" or region=="practice:outer"
 if practice then
   if not Run:IsStudio() or (current~="starter" and current~="outer") or region~="practice:"..current or not SkillMap.onWalkable(current,v.X,v.Z) then return false end
 elseif current~="outer" or activeRegion(v.X,v.Z)~=region then return false end
 local m=p.motion
 local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
 local age=m and clock()-m.t
 if not (m and m.accepted and m.character==pl.Character and m.zone==current
   and m.supported and m.supportKind=="deck" and age>=0 and age<=.16 and root
   and math.abs(v.X-m.x)<=.25 and math.abs(v.Z-m.z)<=.25
   and math.abs(root.Position.X-m.x)<=1.5 and math.abs(root.Position.Z-m.z)<=1.5
   and math.abs(root.Position.Y-v.Y)<=1.5) then return false end
 if explicit then
  local e=SkillEvidence.read(pl)
  if not (e and e.characterIdentity==pl.Character and e.zone==current and e.supported and e.supportKind=="deck"
      and math.abs(e.x-m.x)<=.25 and math.abs(e.z-m.z)<=.25) then return false end
 end
 return true
end
local skillCasts={}
local function aimSupported(ground,current)
 local geometry=workspace:FindFirstChild("MapExpansionPreview")
 local model=if current=="starter" then workspace:FindFirstChild("Harbor") else geometry and geometry:FindFirstChild(current)
 if not model then return false end
 local cast=skillCasts[current]
 if not cast or cast.root~=model then
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={model}
  cast={root=model,params=params};skillCasts[current]=cast
 end
 local hit=workspace:Raycast(ground,Vector3.new(0,-4,0),cast.params)
 return hit~=nil and hit.Instance.CanCollide and math.abs(hit.Position.Y-C.Floor)<=.15
end
local function validAim(a,v,pl,p,preview)
 if not finite(a) or not zoneOf or not hasSkillMap then return nil end
 local ground=Vector3.new(a.X,9,a.Z)
 if (ground-Vector3.new(v.X,9,v.Z)).Magnitude>P.AimDistance then return nil end
 local current=zoneOf(pl)
 local region=nil
 if preview and Run:IsStudio() and (current=="starter" or current=="outer") then
  if not SkillMap.onWalkable(current,ground.X,ground.Z) then return nil end
  region="practice:"..current
 elseif current=="outer" then region=activeRegion(ground.X,ground.Z) end
 if not region or not skillTrusted(pl,p,v,region,true) or not aimSupported(ground,current) then return nil end
 return ground,region
end
local function candidates(p,center,radius,region)
 local out={}
 if not hasOuter or not region or activeRegion(center.X,center.Z)~=region or not aimSupported(center,"outer") then return out end
 for _,index in ipairs(C.nearby(Outer.Spots,center.X,center.Z,radius)) do
   local spot=Outer.Spots[index]
   local id=Outer.StartId+index
   if activeRegion(spot.x,spot.z)==region then
     local v=Vector3.new(spot.x,9,spot.z)
     local distance=(v-center).Magnitude
     if R.canCapture(p,crew,id) and distance<=radius and aimSupported(v,"outer") then
       table.insert(out,{id=id,pos=v,dist=distance})
     end
   end
 end
 table.sort(out,function(a,b) return a.dist<b.dist or (a.dist==b.dist and a.id<b.id) end)
 return out
end
local function capture(p,center,radius,max,points,practice,region)
 if practice then
   local n=0
   for _,part in ipairs(practice) do
     if n>=max then break end
     if part.Parent and (part.Position-center).Magnitude<=radius then
       table.insert(points,part.Position);part:Destroy();n+=1
     end
   end
   return n
 end
 local n=0
 if not hasOuter then return n end
 for _,target in ipairs(candidates(p,center,radius,region)) do
   if R.full(p,Outer.All) or n>=max then break end
   if R.capture(p,Outer.All,crew,target.id) then
     table.insert(points,target.pos);n+=1
   end
 end
 return n
end
local function practiceTargets(pl,s,center)
 if not Run:IsStudio() then return end
 local folder=Instance.new("Folder"); folder.Name="PetPractice_"..pl.UserId; folder.Parent=workspace; s.targets=folder; s.practice={}
 for i=1,5 do
  local part=Instance.new("Part"); part.Name="Practice pickup"; part.Shape=Enum.PartType.Ball
  part.Size=Vector3.new(1.3,1.3,1.3); part.Position=center+Vector3.new(math.cos(i*1.26)*6,0,math.sin(i*1.26)*6)
  part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.Material=Enum.Material.Neon; part.Color=Color3.fromRGB(255,220,80); part.Parent=folder; table.insert(s.practice,part)
 end
end
local function finish(pl,p,s,id,v,aim,expired,sync)
 local anchor=s.anchor or v
 local points={}
 local practice=s.practice
 local skillRegion=s.skillRegion
 local phase=s.phase
 local marks=s.marks or {}
 if phase=="orbit" then
   local elapsed=clock()-s.started
   local timed=not expired and math.abs(elapsed-2.8)<=.65
   capture(p,anchor,if expired then 13 else 10,if timed then 3 else 2,points,practice,skillRegion)
   if not expired then capture(p,aim or v,if timed then 10 else 6,math.min(P.Budgets.maxCapture-#points,if timed then 2 else 1),points,practice,skillRegion) end
 elseif phase=="route" then
   for _,mark in ipairs(marks) do capture(p,mark,6,1,points,practice,skillRegion) end
   if #marks==0 then capture(p,aim or v,9,2,points,practice,skillRegion) end
 elseif phase=="shelter" then
   if not expired then
     local endpoint=aim or v
     for i=1,math.min(4,1+s.shield) do capture(p,anchor:Lerp(endpoint,i/math.min(4,1+s.shield)),7,1,points,practice,skillRegion) end
   end
 elseif phase=="record" then
   -- Echoes replay only points sampled from the authoritative accepted movement.
   local generation=s.generation+1
   local practiceFolder=s.targets; s.targets=nil; s.practice=nil
   clear(pl,s); s.targets=practiceFolder
   s.generation=generation
   s.cooldown=if practice then 0 else clock()+P.Pets[id].cooldown
   effect("SkillRelease",pl,id,anchor,aim,marks)
   send(pl,s,"Echo route released")
   for echo=1,3 do
     task.delay(echo*.42,function()
       if states[pl]~=s or s.generation~=generation or pl.Character~=s.replayChar then return end
       local current=pos(p,pl); if not current then Pet.cancel(pl);return end
       if not skillTrusted(pl,p,current,skillRegion,false) then Pet.cancel(pl);return end
       local result={}
       for _,mark in ipairs(marks) do
         if (mark-current).Magnitude<=40 then capture(p,mark,4,1,result,practice,skillRegion) end
         if #result>=2 then break end
       end
       sync(pl,p)
       effect("SkillMark",pl,id,anchor,current,result)
       if echo==3 then s.replayChar=nil; s.replayOrigin=nil; if s.targets then s.targets:Destroy(); s.targets=nil end end
     end)
   end
   s.replayChar=pl.Character; s.replayOrigin=anchor
   return
 end
 clear(pl,s)
 s.cooldown=clock()+P.Pets[id].cooldown
 if practice then s.cooldown=0 end
 sync(pl,p)
 effect(if expired then "SkillExpire" else "SkillRelease",pl,id,anchor,aim,points)
 send(pl,s,if #points>0 then "Skill collected "..#points.." pickups" else "Skill resolved")
end
-- Passive bonuses are server-generated physical pickups, never wallet grants.
-- Route scope is derived from actual accepted motion and authored cells/islands.
local function passiveRegion(zone,x,z)
 if zone=="starter" then return nil end
 if zone=="outer" then
  local cell=SkillMap.outerCell(x,z)
  if cell then
   if math.abs(x-cell.x)<6 or math.abs(z-cell.z)<6 then return nil end
   return cell.id
  end
 end
 local m=SkillMap.Zones[zone]
 if not m then return nil end
 for i,island in ipairs(m.islands) do
  if (x-island.x)^2+(z-island.z)^2<=island.r^2 then return "island:"..i end
 end
 return nil
end
function Pet.passiveTick(pl,p,sync,route,current,supportAt)
 local s=states[pl]
 if not s then return end
 local function idle() s.pulsePose=nil end
 if current=="starter" then idle();return end
 if not (hasSkillMap and zoneOf and zoneOf(pl)==current and type(supportAt)=="function")
    or not s.ready or s.failed or s.busy or s.leaving or s.phase or s.preview or s.replayChar or s.targets
    or (hasTransit and Transit.isPending(pl)) or pl:GetAttribute("SecretObbyActive")==true then idle();return end
 local m=p.motion;local t=clock()
 local v=pos(p,pl)
 local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
 if not (v and root and m and m.accepted and m.character==pl.Character and m.zone==current
    and m.supported and m.supportKind=="deck" and t>=m.t and t-m.t<=.16
    and math.abs(v.X-m.x)<=.25 and math.abs(v.Z-m.z)<=.25
    and math.abs(root.Position.X-m.x)<=1.5 and math.abs(root.Position.Z-m.z)<=1.5
    and math.abs(root.Position.Y-v.Y)<=1.5 and SkillMap.onWalkable(current,v.X,v.Z)) then idle();return end
 if not route or (current=="outer" and (not hasOuter or route~=Outer)) then idle();return end
 if route and route.home(v.X,v.Z) then idle();return end
 local region=passiveRegion(current,v.X,v.Z)
 if not region then idle();return end
 local changed=s.pulseCharacter~=pl.Character or s.pulseZone~=current
 if changed then
  s.pulseCharacter=pl.Character;s.pulseZone=current;s.pulsePose=nil
  s.pulses={};refreshPulses(s,t)
  if #s.pulses>0 then
   Net.PetEffect:FireClient(pl,"PassiveClock",pl,s.data.equipped,v,{passiveClock=passiveClock(pl,s)})
  end
 end
 if not s.pulses or #s.pulses==0 or R.full(p,route.All) then idle();return end
 if t<(s.nextPulseScan or 0) then return end
 s.nextPulseScan=t+.12
 local previous=s.pulsePose
 s.pulsePose={x=v.X,z=v.Z,t=t,region=region}
 if not previous or previous.region~=region or t-previous.t>.4 or (v.X-previous.x)^2+(v.Z-previous.z)^2<.25 then return end
 local inv=s.data.inventory
 local spots=route.Spots
 local all=route.All
 local start=route.StartId
 for i,slot in ipairs(s.pulses) do
  if t<slot.readyAt or slot.key~=inv.slots[i] then continue end
  local stack=inv.stacks[slot.key]
  local info=stack and P.Pets[stack.species]
  if not info then continue end
  local radius=info.scoopRadius or 10
  local best,target=radius^2,nil
  for _,index in ipairs(C.nearby(spots,v.X,v.Z,radius)) do
   local spot=spots[index];local id=start+index
   local dist=(v.X-spot.x)^2+(v.Z-spot.z)^2
   if dist<=best and (target==nil or dist<best or id<target.id)
       and passiveRegion(current,spot.x,spot.z)==region and R.canCapture(p,crew,id) then
    local point=Vector3.new(spot.x,9,spot.z)
    local supported,kind=supportAt(point,C.Floor,current)
    if supported and kind=="deck" then best=dist;target={id=id,pos=point} end
   end
  end
  if not target or R.full(p,all) then continue end
  if not R.capture(p,all,crew,target.id) then return end
  local interval=passiveIntervals[stack.tier]
  slot.readyAt=t+interval
  sync(pl,p)
  Net.PetEffect:FireClient(pl,"PassivePulse",pl,stack.species,v,{
    aim=target.pos,points={target.pos},slot=i,key=slot.key,variant=stack.variant,tier=stack.tier,interval=interval,
    passiveClock=passiveClock(pl,s),
  })
  return -- one physical pulse per accepted scan; no catch-up or burst
 end
end
function Pet.tick(pl,p,sync)
 local s=states[pl]
 if not s or not s.phase then return end
 local v=pos(p,pl)
 if not v or s.castChar~=pl.Character or not skillTrusted(pl,p,v,s.skillRegion,false) then Pet.cancel(pl); return end
 local id=s.preview or s.data.equipped
 local t=clock()
 if s.phase=="record" and t>=s.recordNext and #s.marks<P.Budgets.maxReplaySamples then
   s.recordNext=t+.22
   table.insert(s.marks,v)
   effect("SkillMark",pl,id,s.anchor,v,{v})
   send(pl,s)
 end
 if s.phase=="shelter" and s.preview and s.shield<3 and t-s.started>=s.shield+1 and (v-s.anchor).Magnitude<=12 then s.shield+=1; effect("SkillMark",pl,id,s.anchor,s.anchor,{s.anchor}); send(pl,s,"Practice charge "..s.shield.."/3") end
 if (v-s.anchor).Magnitude>45 then Pet.cancel(pl); return end
 if t>=s.expires then finish(pl,p,s,id,v,v,true,sync) end
end
function Pet.install(roster,sync,sharedCrew)
 crew=sharedCrew
 -- Two readable, non-colliding altar sculptures. Only the server grants hatch awards.
 local holder=Instance.new("Folder"); holder.Name="PetEggs"; holder.Parent=workspace
 local function sculpt(parent,name,size,cf,color,material,shape)
   local p=Instance.new("Part"); p.Name=name; p.Size=size; p.CFrame=cf
   p.Color=color; p.Material=material; p.Shape=shape or Enum.PartType.Block
   p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
   p.Parent=parent; return p
 end
 local function disk(parent,name,base,height,r,color,material)
   return sculpt(parent,name,Vector3.new(height,r*2,r*2),CFrame.new(base)*CFrame.Angles(0,0,math.pi/2),color,material,Enum.PartType.Cylinder)
 end
 for _,egg in ipairs(P.Eggs) do
   local group=Instance.new("Model"); group.Name=egg.name.." Reliquary"; group.Parent=holder
   local harbor=egg.id=="harbor"
   local metal=Color3.fromHex(if harbor then "BE8F49" else "6A729B")
   local dark=Color3.fromHex(if harbor then "1E414B" else "181E39")
   local accent=Color3.fromHex(if harbor then "F7C96E" else "8B9DFF")
   local body=Color3.fromHex(if harbor then "F4DCAA" else "252C5A")
   local base=Vector3.new(egg.position.X,6.13,egg.position.Z)
   local function at(y) return base+Vector3.new(0,y,0) end
   disk(group,"Stone plinth",at(.13),.26,2.8,dark,Enum.Material.Slate)
   disk(group,"Brushed edge",at(.32),.12,2.6,metal,Enum.Material.Metal)
   disk(group,"Octagonal riser",at(.59),.43,2.1,dark,Enum.Material.Slate)
   disk(group,"Polished collar",at(.84),.09,2.15,metal,Enum.Material.Metal)
   disk(group,"Inset glazing",at(.91),.04,1.93,accent,Enum.Material.Neon)
   disk(group,"Cradle",at(1.00),.13,1.71,dark,Enum.Material.Marble)
   local shell=sculpt(holder,egg.name,Vector3.new(2.2,3.1,2.2),CFrame.new(at(2.55)),body,if harbor then Enum.Material.Marble else Enum.Material.Metal,Enum.PartType.Ball)
   shell.CastShadow=true
   for i=0,7 do
     local a=i*math.pi/4; local n=Vector3.new(math.cos(a),0,math.sin(a))
     local p=at(.86)+n*2.4
     sculpt(group,"Inlaid star",Vector3.new(.25,.09,.25),CFrame.new(p)*CFrame.Angles(0,a+math.pi/4,0),accent,Enum.Material.Neon)
   end
   for i=0,5 do
     local a=i*math.pi/3; local n=Vector3.new(math.cos(a),0,math.sin(a))
     local p=at(1.48)+n*1.53
     sculpt(group,"Cradle fin",Vector3.new(.13,1.15,.40),CFrame.lookAt(p,p+n)*CFrame.Angles(math.rad(16),0,0),metal,Enum.Material.Metal)
   end
   -- A restrained luminous segmented equator keeps the rarer silhouette legible without making the entire shell neon.
   for i=0,11 do
     local a=i*math.pi/6
     local p=at(2.62)+Vector3.new(math.cos(a)*1.04,0,math.sin(a)*1.04)
     sculpt(group,"Shell inlay",Vector3.new(.10,.075,.42),CFrame.lookAt(p,p+Vector3.new(math.cos(a),0,math.sin(a)))*CFrame.Angles(0,math.pi/2,0),accent,Enum.Material.Neon)
   end
   -- Static accents only; original shell, hatch reach and prompt remain unchanged.
   EggMapArt.decorate(group,shell,egg.id)
   local light=Instance.new("PointLight"); light.Color=accent; light.Range=8; light.Brightness=.85; light.Shadows=false; light.Parent=shell
   local bill=Instance.new("BillboardGui"); bill.Name="Egg plaque"; bill.Size=UDim2.fromOffset(174,52); bill.StudsOffset=Vector3.new(0,3.15,0); bill.AlwaysOnTop=false; bill.MaxDistance=28; bill.Parent=shell
   local card=Instance.new("Frame"); card.Size=UDim2.fromScale(1,1); card.BackgroundColor3=dark; card.BackgroundTransparency=.12; card.Parent=bill
   local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,7); corner.Parent=card
   local rim=Instance.new("UIStroke"); rim.Color=metal; rim.Thickness=2; rim.Transparency=.2; rim.Parent=card
   local label=Instance.new("TextLabel"); label.Size=UDim2.new(1,-8,0,26); label.Position=UDim2.fromOffset(4,2); label.BackgroundTransparency=1; label.Font=Enum.Font.FredokaOne; label.TextStrokeColor3=Color3.fromHex("291B24"); label.TextStrokeTransparency=.12; label.TextSize=15; label.TextColor3=Color3.fromRGB(255,247,226); label.Text=egg.name:upper(); label.Parent=card
   local price=Instance.new("TextLabel"); price.Size=UDim2.new(1,-8,0,18); price.Position=UDim2.fromOffset(4,28); price.BackgroundTransparency=1; price.Font=Enum.Font.FredokaOne; price.TextStrokeColor3=Color3.fromHex("291B24"); price.TextStrokeTransparency=.12; price.TextSize=12; price.TextColor3=accent; price.Text=egg.cost.." RESCUE TOKENS"; price.Parent=card
 end

 Net.PetAction.OnServerEvent:Connect(function(pl,action,arg,mode)
   if pl:GetAttribute("SecretObbyActive")==true then return end
   local p=roster[pl]; local s=states[pl]
   if not p or not p.ready or not s or not s.ready or s.leaving then return end
   if type(action)~="string" or clock()<s.nextAction then return end
   s.nextAction=clock()+.15
   if action=="State" then send(pl,s); return end
   if hasTransit and Transit.isPending(pl) then send(pl,s,"Finish travelling first"); return end
   if action=="Skill" or action=="Commit" or action=="Undo" then
     local current=zoneOf and zoneOf(pl)
     if current~="outer" and not (Run:IsStudio() and s.preview and current=="starter") then
       send(pl,s,"Pet rescue skills are available in Outer Harbor");return
     end
   elseif action=="Preview" and zoneOf then
     local current=zoneOf(pl)
     if current~="starter" and current~="outer" then return end
   end
   if s.busy then send(pl,s,"Please wait"); return end
   local v=pos(p,pl)
   if not v then return end
   if action=="Undo" and s.phase=="route" then if not skillTrusted(pl,p,v,s.skillRegion,true) then Pet.cancel(pl);return end;table.remove(s.marks); send(pl,s,"Last mark removed"); effect("SkillMark",pl,s.preview or s.data.equipped,s.anchor,s.anchor,s.marks); return end
   if action=="CarryUpgrade" then
     if not K.validLevel(arg) or mode~=nil or s.failed or s.phase then return end
     if arg~=s.data.carryLevel then send(pl,s,"Carry upgrade: quote changed; review again"); return end
     local accepted,why=op(pl,s,"carryUpgrade",{expectedLevel=arg})
     send(pl,s,if accepted then "Carry upgrade: capacity is now "..K.capacity(s.data.carryLevel).." ducks!"
       elseif why=="INSUFFICIENT" then "Carry upgrade: not enough earned duck credits"
       elseif why=="MAX_CARRY_LEVEL" then "Carry upgrades complete" else "Carry upgrade unavailable")
   elseif action=="EquipExpeditionItem" or action=="UnequipExpeditionItem" then
     if s.failed or s.phase or type(arg)~="string" or #arg>128 or mode~=nil then return end
     local slot,id
     if action=="EquipExpeditionItem" then
       local item=W.Items[arg]; if not item then return end
       slot,id=item.slot,arg
     else
       if not W.validSlot(arg) then return end; slot,id=arg,""
     end
     local nextData,ok=Rules.setWearable(s.data,P.StarterTokens,slot,id)
     if not ok then send(pl,s,"Wearable not owned"); return end
     s.data=nextData
     send(pl,s,if id=="" then "Wearable removed" else "Wearable equipped")
   elseif action=="ClaimAchievement" or action=="SpinMilestone" or action=="RechartVoyage" or action=="BuyExpeditionItem" then
     if s.failed or s.phase then send(pl,s,"Finish current action first"); return end
     local proof=evidence(p)
     local request={evidence=proof}
     if action=="BuyExpeditionItem" then
       if type(arg)~="string" or #arg>128 or mode~=nil then return end
       if Q.canBuy(arg) then
         if not routeCertificatesAvailable() then send(pl,s,"Stormglass certificates unavailable"); return end
       elseif not W.canBuy(arg) then return end
       request.action,request.key="buy",arg
     elseif action=="ClaimAchievement" then
       if type(arg)~="string" or #arg>128 or mode~=nil then return end
       local known=false
       for _,goal in ipairs(X.Achievements) do if goal.id==arg and goal.field~="crewPairs" then known=true; break end end
       if not known then return end
       request.action,request.key="claim",arg
     elseif action=="SpinMilestone" then
       if type(arg)~="string" or #arg>128 or mode~=nil then return end
       local milestone
       for _,e in ipairs(X.WheelEntitlements) do if e.id==arg then milestone=e; break end end
       if not milestone then return end
       if proof.physical<milestone.physical or s.data.expedition.spun[arg] then send(pl,s,"Wheel milestone not available"); return end
       request.action,request.key,request.roll,request.pets="spin",arg,rng:NextInteger(1,10000),P.Pets
     else
       if type(arg)~="number" or arg%1~=0 or arg<0 or arg>X.MaxPrestige or mode~=true then return end
       request.action,request.expectedPrestige,request.confirm="prestige",arg,true
     end
     local accepted,receipt,why,receiptId=op(pl,s,"expedition",request)
     if not accepted or not receipt then
       send(pl,s,if why=="NOT_EARNED" then "Milestone not earned yet" elseif why=="ALREADY_CLAIMED" then "Already claimed"
        elseif why=="STALE_PRESTIGE" then "Voyage changed; review again" elseif why=="INSUFFICIENT" then "Not enough earned currency" elseif why=="LOCKED" then "Item not unlocked yet" elseif why=="ALREADY_OWNED" then "Already owned" else "Expedition reward unavailable")
       return
     end
     s.lastExpedition={id=receiptId,receipt=table.clone(receipt)}
     local message
     if receipt.kind=="buy" then
       message=if Q.canBuy(receipt.key) then "Stormglass certificate "..Q.chainCount(s.data.expedition).."/3 earned" else "Purchased! Equip from your wardrobe."
     elseif receipt.kind=="prestige" then message="Voyage recharted! +"..receipt.amount.." gems; all progress kept"
     elseif receipt.currency=="pet" then message="Milestone reward: "..P.Pets[receipt.species].name
     elseif receipt.currency=="accessory" then message="Beacon Charm collected; equip from your wardrobe"
     else message="+"..receipt.amount.." gems" end
     send(pl,s,message)
     if action=="SpinMilestone" then s.nextAction=clock()+1.2 end
   elseif action=="Hatch" then
     local egg=P.eggById(arg)
     local eventTime=clock()
     if not P.eggActive(egg,eventTime) then send(pl,s,"Egg unavailable"); return end
     if not egg or (egg.position-v).Magnitude>P.EggDistance then send(pl,s,"Move closer to the egg"); return end
     if s.data.tokens<egg.cost then send(pl,s,"Not enough pet tokens"); return end
     if s.failed or s.phase then send(pl,s,"Finish current action first"); return end
     -- One roll for every retry. The saved profile decides the pet, and its receipt says which one to reveal.
     local odds=Rules.actualOdds(Rules.earnedPool(egg.pool,P.Pets,s.data),P.Pets,s.data,P.Guarantee)
     local id,award=op(pl,s,"hatch",{cost=egg.cost,eggId=egg.id,roll=rng:NextInteger(1,10000),variantRoll=rng:NextInteger(1,10000),
       eventTime=eventTime,pool=egg.pool,pets=P.Pets,guarantee=P.Guarantee})
     if not id then send(pl,s,"Hatch not saved"); return end
     -- Presentation-only session correlation; no persisted receipt or grant.
     s.hatchPresentationSerial=(s.hatchPresentationSerial or 0)+1
     send(pl,s,"Hatched "..P.Pets[id].name..(if award and award.variant~="Normal" then " ["..award.variant.."]" else ""),s.hatchPresentationSerial)
     effect("Hatch",pl,id,egg.position,nil,nil,false,award,s.hatchPresentationSerial,egg.id,odds)
     s.nextAction=clock()+1.2
   elseif action=="Equip" or action=="EquipSlots" then
     local kind,data
     if action=="Equip" then
       if type(arg)~="string" or (arg~="" and (not P.Pets[arg] or not s.data.owned[arg])) then return end
       kind,data="equip",{pet=arg}
     else
       if type(arg)~="table" then return end
       local slots,n={},0
       for i,key in pairs(arg) do
         if type(i)~="number" or i%1~=0 or i<1 or i>4 or type(key)~="string" or #key>300 then return end
         local stack=s.data.inventory.stacks[key]
         if not stack or not P.Pets[stack.species] then return end
         slots[i]=key; n+=1
       end
       for i=1,n do if not slots[i] then return end end
       kind,data="equipSlots",{slots=slots}
     end
     local oldId=s.preview or s.data.equipped
     if op(pl,s,kind,data) then
       if s.phase and not s.preview then s.cooldown=math.max(s.cooldown,clock()+26) end
       cancelEffect(pl,s,oldId); clear(pl,s); s.preview=nil; send(pl,s)
     else send(pl,s,"Equip failed: check available copies") end
   elseif action=="Fuse" then
     if type(arg)~="string" or #arg>300 then return end
     local stack=s.data.inventory.stacks[arg]
     if not stack or not P.Pets[stack.species] then return end
     if op(pl,s,"fuse",{key=arg}) then send(pl,s,"Fusion complete")
     else send(pl,s,"Need three unequipped matching copies below Prismatic") end
   elseif action=="Preview" and Run:IsStudio() then
     if type(arg)~="string" or not P.Pets[arg] then return end
     if mode=="Hatch" then
       for _,egg in ipairs(P.allEggs()) do
         for _,entry in ipairs(egg.pool) do
           if entry.id==arg then
             effect("Hatch",pl,arg,v,nil,nil,true,nil,nil,egg.id,egg.pool)
             send(pl,s,"Preview hatch")
             return
           end
         end
       end
     elseif mode=="Skill" and P.Pets[arg].rarity=="Mythic" then
       cancelEffect(pl,s); clear(pl,s); s.preview=arg; s.cooldown=0
       send(pl,s,"Preview: aim and press skill")
     end
   elseif action=="Skill" or action=="Commit" then
     local id=s.preview or s.data.equipped
     if not P.Pets[id] or (not s.preview and not s.data.owned[id]) then return end
     local aim,skillRegion=validAim(arg,v,pl,p,s.preview~=nil)
     if not aim then send(pl,s,"Aim at a supported Outer Harbor rescue area"); return end
     if s.phase then
       if s.skillRegion~=skillRegion then Pet.cancel(pl);return end
       if s.castChar~=pl.Character or (v-s.anchor).Magnitude>45 then Pet.cancel(pl); return end
       if s.phase=="route" and action=="Skill" then
         if #s.marks>=P.Budgets.maxMarks then send(pl,s,"Route full; commit"); return end
         local list=candidates(p,aim,8,skillRegion)
         local mark=if list[1] then list[1].pos else nil
         if s.preview then
           mark=nil; local distance=8
           for _,part in ipairs(s.practice or {}) do
             if part.Parent and (part.Position-aim).Magnitude<=distance then mark=part.Position; distance=(part.Position-aim).Magnitude end
           end
         end
         if not mark then send(pl,s,"Aim at a pickup"); return end
         for _,m in ipairs(s.marks) do if (m-mark).Magnitude<2 then send(pl,s,"Already marked"); return end end
         table.insert(s.marks,mark)
         effect("SkillMark",pl,id,s.anchor,mark,s.marks); send(pl,s,"Marked "..#s.marks.."/5")
       else finish(pl,p,s,id,v,aim,false,sync) end
       return
     end
     if action=="Commit" or clock()<(s.cooldown or 0) then return end
     local phases={leviathan="orbit",jackal="route",moth="shelter",hydra="record"}
     local duration={orbit=P.Budgets.orbitTime,route=P.Budgets.routeTime,shelter=P.Budgets.shelterTime,record=P.Budgets.recordTime}
     local phase=phases[id]
     if not phase then
       local found={}; local info=P.Pets[id]; capture(p,aim,info.scoopRadius or 8,info.scoopCap or 2,found,s.practice,skillRegion); sync(pl,p)
       effect("SkillRelease",pl,id,v,aim,found); s.cooldown=if s.preview then 0 else clock()+P.Pets[id].cooldown; send(pl,s); return
     end
     clear(pl,s); s.phase=phase; s.skillRegion=skillRegion; s.anchor=if phase=="orbit" or phase=="shelter" then aim else v
     s.castChar=pl.Character; s.started=clock(); s.expires=s.started+duration[phase]
     if s.preview then practiceTargets(pl,s,s.anchor) end
     if phase=="route" then
       local list=candidates(p,aim,8,skillRegion)
       if s.preview then local closest=nil; local distance=8; for _,part in ipairs(s.practice or {}) do if (part.Position-aim).Magnitude<=distance then closest=part.Position; distance=(part.Position-aim).Magnitude end end; if closest then table.insert(s.marks,closest) end elseif list[1] then table.insert(s.marks,list[1].pos) end
     end
     effect("SkillStart",pl,id,s.anchor,aim,s.marks)
     send(pl,s,"Skill active")
   end
 end)
end
return Pet
