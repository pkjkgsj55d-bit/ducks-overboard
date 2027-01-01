--!nolint UnknownGlobal
-- Pure pet economy, inventory and roll logic; live migration is gated by PetService.
local scriptRef=getfenv().script
local I=if scriptRef then require(scriptRef.Parent.PetInventoryPolicy) else require("./PetInventoryPolicy")
local E=if scriptRef then require(scriptRef.Parent.WorldEvents) else require("./WorldEvents")
local X=if scriptRef then require(scriptRef.Parent.ExpeditionEconomy) else require("./ExpeditionEconomy")
local W=if scriptRef then require(scriptRef.Parent.ExpeditionWearables) else require("./ExpeditionWearables")
local Q=if scriptRef then require(scriptRef.Parent.RoutePermitPolicy) else require("./RoutePermitPolicy")
local K=if scriptRef then require(scriptRef.Parent.CarryCapacity) else require("./CarryCapacity")
local G=if scriptRef then require(scriptRef.Parent.GameRewards) else require("./GameRewards")
local M={}
local function whole(n,min)
    return type(n)=="number" and n>=min and n<1e13 and n%1==0
end
local function identifier(s)
    return type(s)=="string" and #s>0 and #s<=128
end
local function eventValid(variant)
    if variant==I.DefaultVariant then return true end
    for _,e in ipairs(E.Events) do if e.variant==variant then return true end end
    return false
end
function M.roll(pool, roll)
    assert(whole(roll,1) and roll<=10000)
    local cumulative=0
    for _,entry in ipairs(pool) do
        assert(identifier(entry.id) and whole(entry.weight,1))
        cumulative+=entry.weight
    end
    assert(cumulative==10000)
    cumulative=0
    for _,entry in ipairs(pool) do
        cumulative+=entry.weight
        if roll<=cumulative then return entry.id end
    end
    error("Invalid egg pool")
end
local rank={Common=1,Uncommon=2,Rare=3,Epic=4,Legendary=5,Mythic=6,Secret=7}
local function qualifies(r,limit) return (rank[r] or 0)>=limit end
function M.pick(pool,pets,d,guarantee,roll)
    local id=M.roll(pool,roll)
    local chase=(d.dryChase or 0)+1>=guarantee.chase
    local rare=(d.dryRare or 0)+1>=guarantee.rare
    local rarity=pets[id].rarity
    if not chase and not (rare and not qualifies(rarity,3)) then return id end
    if chase and (rarity=="Secret" or (rarity=="Mythic" and not d.owned[id])) then return id end
    local choices,fresh={},{}
    for _,entry in ipairs(pool) do
        local r=pets[entry.id].rarity
        if r=="Mythic" or (qualifies(r,3) and not chase) then
            table.insert(choices,entry)
            if not d.owned[entry.id] then table.insert(fresh,entry) end
        end
    end
    if chase and #fresh>0 then choices=fresh end
    if #choices==0 then return id end
    local sum=0
    for _,entry in ipairs(choices) do sum+=entry.weight end
    local target=math.ceil(roll*sum/10000)
    for _,entry in ipairs(choices) do
        target-=entry.weight
        if target<=0 then return entry.id end
    end
    return choices[#choices].id
end
-- Exact integer distribution of M.pick, including its pity remapping.
-- Mapping is piecewise constant at base and proportional-choice boundaries.
function M.actualOdds(pool,pets,d,guarantee)
    local chase=(d.dryChase or 0)+1>=guarantee.chase
    local rare=(d.dryRare or 0)+1>=guarantee.rare
    if not chase and not rare then return pool end
    local cuts={0,10000}
    local choices,fresh={},{}
    local acc=0
    for _,entry in ipairs(pool) do
        acc+=entry.weight; table.insert(cuts,acc)
        local r=pets[entry.id].rarity
        if r=="Mythic" or (qualifies(r,3) and not chase) then
            table.insert(choices,entry)
            if not d.owned[entry.id] then table.insert(fresh,entry) end
        end
    end
    if chase and #fresh>0 then choices=fresh end
    local total=0
    for _,entry in ipairs(choices) do total+=entry.weight end
    acc=0
    for _,entry in ipairs(choices) do
        acc+=entry.weight; table.insert(cuts,math.floor(acc*10000/total))
    end
    table.sort(cuts)
    local counts={}
    for i=2,#cuts do
        local lo,hi=cuts[i-1],cuts[i]
        if hi>lo then
            local id=M.pick(pool,pets,d,guarantee,lo+1)
            counts[id]=(counts[id] or 0)+hi-lo
        end
    end
    local result={}
    for _,entry in ipairs(pool) do table.insert(result,{id=entry.id,weight=counts[entry.id] or 0}) end
    return result
end
local function mirror(inv)
    I.validate(inv)
    local owned={}
    for _,stack in pairs(inv.stacks) do
        assert(eventValid(stack.variant),"Unknown variant")
        local num=(owned[stack.species] or 0)+stack.count
        assert(whole(num,1))
        owned[stack.species]=num
    end
    return owned,if inv.slots[1] then inv.stacks[inv.slots[1]].species else ""
end
local function sameOwned(a,b)
    for id,n in pairs(a) do if n~=b[id] then return false end end
    for id,n in pairs(b) do if n~=a[id] then return false end end
    return true
end
function M.read(old,starter)
    assert(whole(starter,0))
    if old==nil then old={v=1,tokens=starter,owned={},equipped="",receipts={},awards={}} end
    assert(type(old)=="table" and (old.v==1 or old.v==2 or old.v==3) and whole(old.tokens,0)
      and type(old.owned)=="table" and type(old.equipped)=="string" and type(old.receipts)=="table")
    if old.v==1 then assert(old.inventory==nil,"Unexpected v1 inventory") end
    local d=table.clone(old)
    d.inventory=if old.v==1 then I.migrate(old) else I.migrate(old.inventory)
    if old.v>=2 then assert(type(old.inventory)=="table" and old.inventory.version==2,"Missing v2 inventory") end
    local owned,equipped=mirror(d.inventory)
    if old.v>=2 then assert(sameOwned(old.owned,owned) and old.equipped==equipped,"Stale inventory mirrors") end
    d.owned,d.equipped,d.v=owned,equipped,3
    d.receipts=table.clone(old.receipts)
    for id,t in pairs(d.receipts) do assert(identifier(id) and whole(t,0)) end
    assert(old.dryRare==nil or whole(old.dryRare,0))
    assert(old.dryChase==nil or whole(old.dryChase,0))
    if old.dryRare then d.dryRare=math.min(old.dryRare,1000) end
    if old.dryChase then d.dryChase=math.min(old.dryChase,1000) end
    assert(old.awards==nil or type(old.awards)=="table")
    d.awards=table.clone(old.awards or {})
    for id,pet in pairs(d.awards) do assert(identifier(id) and identifier(pet)) end
    assert(old.awardDetails==nil or type(old.awardDetails)=="table")
    d.awardDetails={}
    for id,a in pairs(old.awardDetails or {}) do
        assert(type(a)=="table" and d.awards[id]==a.species and eventValid(a.variant) and a.tier=="Normal" and a.key==I.key(a.species,a.variant,a.tier))
        d.awardDetails[id]=table.clone(a)
    end
    assert((old.v<3 and old.signatures==nil) or type(old.signatures)=="table","Missing or invalid receipt signatures")
    d.signatures=table.clone(old.signatures or {})
    for id,sig in pairs(d.signatures) do assert(d.receipts[id]~=nil and type(sig)=="string" and #sig<=3000) end
    d.creditedDucks=if old.creditedDucks==nil then 0 else old.creditedDucks
    assert(whole(d.creditedDucks,0))
    d.lifetimeCreditedDucks=if old.lifetimeCreditedDucks==nil then d.creditedDucks else old.lifetimeCreditedDucks
    assert(whole(d.lifetimeCreditedDucks,0) and d.lifetimeCreditedDucks>=d.creditedDucks,"Invalid lifetime earned credits")
    d.carryLevel=if old.carryLevel==nil then 0 else old.carryLevel
    assert(K.validLevel(d.carryLevel),"Invalid carry upgrade level")
    assert(old.carryReceipts==nil or type(old.carryReceipts)=="table")
    d.carryReceipts=table.clone(old.carryReceipts or {})
    local carriedLevels,carryCount={},0
    for id,level in pairs(d.carryReceipts) do
        assert(identifier(id) and K.validLevel(level) and level>=1 and level<=d.carryLevel and not carriedLevels[level],"Invalid carry receipt")
        carriedLevels[level]=true;carryCount+=1
    end
    assert(carryCount==d.carryLevel,"Missing carry upgrade receipt")
    local carrySpent=0
    for level=0,d.carryLevel-1 do carrySpent+=K.cost(level) end
    assert(d.lifetimeCreditedDucks>=d.creditedDucks+carrySpent,"Invalid carry upgrade spending proof")
    d.earnedOnce,d.bestTimes,d.earnedSetVersions=G.read(old.earnedOnce,old.bestTimes,old.earnedSetVersions,old.v<3)
    G.validateReceipts(d.earnedOnce,d.bestTimes,d.earnedSetVersions,d.signatures)
    d.expedition=X.read(old.expedition)
    d.wearables=W.read(old.wearables,d.expedition)
    return d
end
function M.setWearable(old,starter,slot,id)
    local d=M.read(old,starter)
    local slots,ok=W.set(d.wearables,d.expedition,slot,id)
    if ok then d.wearables=slots end
    return d,ok
end
function M.variants(d)
    local out={}
    for _,key in ipairs(d.inventory.slots) do
        local variant=d.inventory.stacks[key].variant
        table.insert(out,if variant==I.DefaultVariant then "" else variant)
    end
    return out
end
function M.stats(d)
    local e=E.equippedStats(M.variants(d))
    local species=K.loadoutBps(d.inventory)
    local factor=if e.duckMultiplier==X.EventMultiplier then species*X.EventMultiplier else species*X.ordinaryMultiplierBps(d.expedition.prestige)/10000
    return {duckMultiplier=factor/K.Scale,eventMultiplier=e.duckMultiplier,speciesMultiplier=species/K.Scale,speciesBps=species,luckMultiplier=e.luckMultiplier}
end
function M.earnedPool(pool,pets,d)
    local rarities={}
    for id,p in pairs(pets) do rarities[id]=p.rarity end
    return E.hatchPool(pool,rarities,true,M.variants(d))
end
-- Snapshot equipped ownership at the accepted physical bank, not later in queue.
function M.bankAward(d,n,tokenRate)
    assert(whole(n,1) and n<=K.Max and whole(tokenRate,1))
    local stats=M.stats(d)
    local multiplier=stats.eventMultiplier
    local delta,carry=X.creditAward(d.expedition,n,multiplier,stats.speciesBps)
    return {amount=n*tokenRate,physical=n,credited=delta,tokenRate=tokenRate,eventMultiplier=multiplier,
        speciesBps=stats.speciesBps,prestige=d.expedition.prestige,carryBefore=d.expedition.creditCarryBps,carryAfter=carry}
end
local function legacySlots(d,pet)
    if pet=="" then return {} end
    if d.equipped==pet then return table.clone(d.inventory.slots) end
    local slots=table.clone(d.inventory.slots)
    -- A species already equipped in a secondary position can become primary.
    for i=2,#slots do
        if d.inventory.stacks[slots[i]].species==pet then slots[1],slots[i]=slots[i],slots[1]; return slots end
    end
    local keys={}
    for k,stack in pairs(d.inventory.stacks) do
        if stack.species==pet and I.freeCount(d.inventory,k)>0 then table.insert(keys,k) end
    end
    table.sort(keys)
    local normal=I.key(pet,I.DefaultVariant,"Normal")
    local chosen=if I.freeCount(d.inventory,normal)>0 then normal else keys[1]
    if not chosen then return nil end
    slots[1]=chosen
    return slots
end
local function sig(op)
    if op.kind=="reward" then return "reward:"..op.source..":"..tostring(op.value) end
    if op.kind=="obbyCredit" then return "obbyCredit:350" end
    if op.kind=="carryUpgrade" then return "carryUpgrade:"..tostring(op.expectedLevel) end
    if op.kind=="earn" then
        local old=table.concat({"earn",op.amount,op.physical or 0,op.credited or 0,op.tokenRate or 0},":")
        if op.eventMultiplier~=nil then
            local snap=old..":"..table.concat({op.eventMultiplier,op.prestige,op.carryBefore,op.carryAfter},":")
            return if op.speciesBps~=nil then snap..":species:"..tostring(op.speciesBps) else snap
        end
        return old
    end
    if op.kind=="expedition" then
        return table.concat({"expedition",op.action,op.key or "",op.roll or 0,op.expectedPrestige or 0,if op.confirm then "yes" else "no"},":")
    end
    if op.kind=="hatch" then return table.concat({"hatch",op.cost,op.pet or "",op.rarity or "",op.roll or 0,op.variantRoll or 0,op.eventTime or 0,op.eggId or ""},":") end
    if op.kind=="equip" then return "equip:"..op.pet end
    if op.kind=="fuse" then return "fuse:"..op.key end
    local parts={"equipSlots"}
    for i=1,#op.slots do if type(op.slots[i])~="string" then return "invalid" end; table.insert(parts,tostring(#op.slots[i])..":"..op.slots[i]) end
    return table.concat(parts,"|")
end
function M.apply(old,starter,op)
    assert(type(op)=="table" and identifier(op.id) and whole(op.time,0))
    if op.kind=="earn" then
        assert(whole(op.amount,1))
        if op.physical~=nil or op.credited~=nil or op.tokenRate~=nil then
            assert(whole(op.physical,1) and whole(op.credited,1) and whole(op.tokenRate,1))
            assert(op.amount==op.physical*op.tokenRate and op.credited>=op.physical)
            if op.speciesBps~=nil then
                assert(op.physical<=K.Max and whole(op.speciesBps,K.Scale) and op.speciesBps<=K.MaxSpeciesBps and op.speciesBps%500==0 and op.eventMultiplier~=nil)
                assert(op.credited<=op.physical*K.MaxSpeciesBps/K.Scale*E.MaxDuckMultiplier)
            else assert(op.credited<=op.physical*E.MaxDuckMultiplier) end
            if op.eventMultiplier~=nil then
                assert((op.eventMultiplier==1 or op.eventMultiplier==X.EventMultiplier) and whole(op.prestige,0)
                    and op.prestige<=X.MaxPrestige and whole(op.carryBefore,0) and op.carryBefore<10000
                    and whole(op.carryAfter,0) and op.carryAfter<10000,"Invalid credit snapshot")
            else
                -- Permit the historical signature only for an already applied receipt.
                assert(op.prestige==nil and op.carryBefore==nil and op.carryAfter==nil)
            end
        else
            assert(op.eventMultiplier==nil and op.speciesBps==nil and op.prestige==nil and op.carryBefore==nil and op.carryAfter==nil)
        end
    elseif op.kind=="carryUpgrade" then assert(K.validLevel(op.expectedLevel) and op.cost==nil and op.level==nil)
    elseif op.kind=="reward" then
        assert(G.valid(op.source,op.value) and op.amount==nil and op.cap==nil and op.best==nil
            and op.setVersion==nil and op.version==nil and op.earnedSetVersions==nil)
    elseif op.kind=="obbyCredit" then assert(op.credited==350)
    elseif op.kind=="expedition" then
        assert(type(op.evidence)=="table")
        if op.action=="claim" or op.action=="buy" then
            assert(identifier(op.key) and op.roll==nil and op.expectedPrestige==nil and op.confirm==nil)
        elseif op.action=="spin" then
            assert(identifier(op.key) and whole(op.roll,1) and op.roll<=10000 and op.expectedPrestige==nil and op.confirm==nil and type(op.pets)=="table")
        elseif op.action=="prestige" then
            assert(op.key==nil and op.roll==nil and whole(op.expectedPrestige,0) and op.expectedPrestige<=X.MaxPrestige and op.confirm==true)
        else error("Expedition operation not wired") end
    elseif op.kind=="hatch" then
        assert(whole(op.cost,1) and (identifier(op.pet) or (whole(op.roll,1) and op.roll<=10000)))
        if op.variantRoll~=nil then
            assert(op.roll~=nil and op.pet==nil and whole(op.variantRoll,1) and op.variantRoll<=10000 and type(op.eventTime)=="number" and identifier(op.eggId))
            E.at(op.eventTime)
        end
    elseif op.kind=="equip" then assert(type(op.pet)=="string" and #op.pet<=128)
    elseif op.kind=="equipSlots" then assert(type(op.slots)=="table")
    elseif op.kind=="fuse" then assert(type(op.key)=="string" and #op.key<=300)
    else error("Unknown operation") end
    local d=M.read(old,starter)
    -- Reject malformed slot requests before building a bounded signature.
    if op.kind=="equipSlots" then
        local n=0
        for i,k in pairs(op.slots) do
            if not whole(i,1) or i>I.MaxSlots or type(k)~="string" or #k>300 then return d end
            n+=1
        end
        for i=1,n do if not op.slots[i] then return d end end
    end
    local signature=sig(op)
    if d.receipts[op.id] then
        assert(d.signatures[op.id]==nil or d.signatures[op.id]==signature,"Operation receipt mismatch")
        return d
    end
    if d.carryReceipts[op.id] then
        assert(op.kind=="carryUpgrade" and d.carryReceipts[op.id]==op.expectedLevel+1,"Carry receipt mismatch")
        return d
    end
    if op.kind=="carryUpgrade" then
        if op.expectedLevel~=d.carryLevel then return d,"STALE_CARRY_LEVEL" end
        if d.carryLevel>=K.MaxLevel then return d,"MAX_CARRY_LEVEL" end
        local cost=K.cost(d.carryLevel)
        if d.creditedDucks<cost then return d,"INSUFFICIENT" end
        d.creditedDucks-=cost
        d.carryLevel+=1
        d.carryReceipts[op.id]=d.carryLevel
    elseif op.kind=="earn" then
        local delta=op.credited or 0
        if op.physical~=nil then
            assert(op.eventMultiplier~=nil and op.speciesBps~=nil,"Missing authoritative credit snapshot")
            assert(op.prestige==d.expedition.prestige and op.carryBefore==d.expedition.creditCarryBps,"Stale credit snapshot")
            local expected,carry=X.creditAward(d.expedition,op.physical,op.eventMultiplier,op.speciesBps)
            assert(expected==delta and carry==op.carryAfter,"Invalid calculated credit snapshot")
            d.expedition.creditCarryBps=carry
        end
        assert(whole(d.tokens+op.amount,0) and whole(d.creditedDucks+delta,0) and whole(d.lifetimeCreditedDucks+delta,0))
        d.tokens+=op.amount
        d.creditedDucks+=delta
        d.lifetimeCreditedDucks+=delta
    elseif op.kind=="reward" then
        local amount,best,setVersion=G.award(d.earnedOnce,d.bestTimes,op.source,op.value)
        if amount==0 then return d,"NO_NEW_REWARD" end
        assert(whole(d.tokens+amount,0))
        d.earnedOnce[op.source]=(d.earnedOnce[op.source] or 0)+amount
        if best then d.bestTimes[op.source]=best end
        if setVersion then d.earnedSetVersions[op.source]=setVersion end
        d.tokens+=amount
    elseif op.kind=="obbyCredit" then
        assert(whole(d.creditedDucks+350,0) and whole(d.lifetimeCreditedDucks+350,0))
        d.creditedDucks+=350; d.lifetimeCreditedDucks+=350
    elseif op.kind=="expedition" then
        -- The finite expedition receipt and any exact pet award commit in this
        -- same copied profile. A failed grant throws before caller replaces state.
        if op.action=="buy" and not (W.canBuy(op.key) or Q.canBuy(op.key)) then return d,"UNAVAILABLE_ITEM" end
        local nextExpedition,balance,receipt,reason,fresh=X.apply(d.expedition,d.creditedDucks,{
            id=op.id,kind=op.action,key=op.key,roll=op.roll,expectedPrestige=op.expectedPrestige,confirm=op.confirm,
        },op.evidence)
        if not receipt then return d,reason end
        if op.action=="buy" then
            assert(receipt.kind=="buy" and receipt.key==op.key and (W.canBuy(op.key) or Q.canBuy(op.key)))
            assert(balance==d.creditedDucks-(if fresh and receipt.currency=="credits" then receipt.amount else 0),"Invalid credit purchase debit")
        else assert(balance==d.creditedDucks,"Unexpected expedition wallet debit") end
        d.creditedDucks=balance
        if fresh and receipt.currency=="pet" then
            local info=op.pets[receipt.species]
            assert(info and ((receipt.species=="comet" and info.rarity=="Rare") or (receipt.species=="jackal" and info.rarity=="Mythic"))
                and receipt.variant==I.DefaultVariant and receipt.tier=="Normal" and receipt.amount==1,"Invalid wheel pet grant")
            local key=I.key(receipt.species,receipt.variant,receipt.tier)
            local entry=d.inventory.stacks[key]
            local count=(if entry then entry.count else 0)+receipt.amount
            assert(whole(count,1))
            d.inventory.stacks[key]={species=receipt.species,variant=receipt.variant,tier=receipt.tier,count=count}
        end
        d.expedition=nextExpedition
    elseif op.kind=="hatch" then
        if d.tokens<op.cost then return d end
        local pet,rarity,variant=op.pet,op.rarity,I.DefaultVariant
        if op.roll then
            local pool=if op.variantRoll then M.earnedPool(op.pool,op.pets,d) else op.pool
            pet=M.pick(pool,op.pets,d,op.guarantee,op.roll)
            rarity=op.pets[pet].rarity
            if op.variantRoll then variant=E.rollVariant(true,op.eventTime,op.variantRoll) or I.DefaultVariant end
        end
        local key=I.key(pet,variant,"Normal")
        local entry=d.inventory.stacks[key]
        local count=(if entry then entry.count else 0)+1
        assert(whole(count,1))
        d.inventory.stacks[key]={species=pet,variant=variant,tier="Normal",count=count}
        d.tokens-=op.cost
        d.awards[op.id]=pet
        d.awardDetails[op.id]={species=pet,variant=variant,tier="Normal",key=key}
        d.dryRare=if qualifies(rarity,3) then 0 else (d.dryRare or 0)+1
        d.dryChase=if qualifies(rarity,6) then 0 else (d.dryChase or 0)+1
    elseif op.kind=="equip" or op.kind=="equipSlots" then
        local slots=if op.kind=="equip" then legacySlots(d,op.pet) else op.slots
        if not slots then return d end
        local result,ok=I.equip(d.inventory,slots)
        if not ok then return d end
        d.inventory=result
    elseif op.kind=="fuse" then
        local result,receipt=I.fuse(d.inventory,op.key,op.id)
        if not receipt then return d end
        d.inventory=result
    end
    d.owned,d.equipped=mirror(d.inventory)
    d.receipts[op.id]=op.time
    d.signatures[op.id]=signature
    for id,t in pairs(d.receipts) do
        if t<op.time-86400*3 then
            d.receipts[id]=nil; d.awards[id]=nil; d.awardDetails[id]=nil; d.signatures[id]=nil; d.inventory.receipts[id]=nil
        end
    end
    return d
end
return M
