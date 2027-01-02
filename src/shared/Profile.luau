--!nolint SameLineStatement
--!nolint UnknownGlobal
-- One player's whole saved progress, and the only way to change it. Pure: no Roblox calls, no storage, not wired to the game yet.
-- Every change copies the record. A refused or broken change leaves the caller's record as it was.
local scriptRef=getfenv().script
local Rules=if scriptRef then require(scriptRef.Parent.PetRules) else require("./PetRules")
local Ledger=if scriptRef then require(scriptRef.Parent.Ledger) else require("./Ledger")
local Economy=if scriptRef then require(scriptRef.Parent.ExpeditionEconomy) else require("./ExpeditionEconomy")
local function load(name) return if scriptRef then require(scriptRef.Parent[name]) else nil end
local Carry=load("CarryCapacity") or require("./CarryCapacity")
local Config=load("Config") or require("./Config")
local Rescue=load("Rescue") or require("./Rescue")
local Storm=load("StormglassRescueRoute") or require("./StormglassRescueRoute")
local Transit=load("MapTransitRules") or require("./MapTransitRules")
local Mission=load("Mission") or require("./Mission")
local Inventory=load("PetInventoryPolicy") or require("./PetInventoryPolicy")
local M={Version=1}
-- Which gate opens a world, and how many rescue sites it has. The numbers are the game's own, never the caller's.
local Worlds=table.freeze({
    outer=table.freeze({sites=0}),
    stormglass=table.freeze({sites=#Storm.Spots,needs="outer"}),
    embervault=table.freeze({sites=#Storm.Extras.embervault.Spots,needs="stormglass",gate="ember_gate"}),
    aurora=table.freeze({sites=#Storm.Extras.aurora.Spots,needs="embervault",gate="aurora_gate"}),
})
-- Everything an operation may say. Prices, odds, pets and rewards are not in here: they come from the rules and the catalog.
-- Where something may happen only once, the operation names it: the order's number, the bank a crewmate was helped with, the reward's source.
-- The server still has to witness the event itself: a real bank, a finished course, a walk through a portal.
local Fields={home={"physical","daring","double","seen","gold","zone","sites"},buddy={"bank"},order={"order"},world={"zone"},trim={"trim"},wear={"slot","item"},
    hatch={"egg","roll","variantRoll","eventTime"},fuse={"key"},equip={"pet"},equipSlots={"slots"},carryUpgrade={"expectedLevel"},
    reward={"source","value"},obbyCredit={},expedition={"action","key","roll","expectedPrestige","confirm"}}
local Common={"kind","epoch","seq","time"}
for _,list in pairs(Fields) do table.freeze(list) end
table.freeze(Fields)
local function whole(n,min,max)
    return type(n)=="number" and n>=min and n<=max and n%1==0
end
local function evidence(r)
    local gold=0
    for _,found in pairs(r.gold) do if found then gold+=1 end end
    return {physical=r.total,xp=r.points,best=r.best,gold=gold,crewPairs=0}
end
local function done(marks) return marks~=nil and not string.find(marks,"0",1,true) end
local function marked(marks) return if marks then select(2,string.gsub(marks,"1","")) else 0 end
-- What the record itself can prove about a world's gate. The jump stage isn't saved, so the live gate still checks that one.
local function mayEnter(d,zone)
    local w=Worlds[zone]
    if zone=="outer" then return true end
    if zone=="stormglass" then
        local need,exp=Transit.Main2Requirement,d.pets.expedition
        return d.rescue.total>=need.physical and Mission.level(d.rescue.points)>=need.level and exp.prestige>=need.prestige and exp.owned[need.permit]==true
    end
    return d.worlds[w.needs]==true and Transit.laterEligible(Transit.gate(w.gate),{physical=d.rescue.total,xp=d.rescue.points,
        routeMarks={stormglass=marked(d.sites.stormglass),embervault=marked(d.sites.embervault)}})
end
-- Single banks, hatches and fusions can't repeat: the operation count already refuses that. So their receipts are not kept,
-- and a long visit doesn't grow the record. Purchases, claims and one-time rewards keep their proof for good.
local function slim(pets)
    pets.receipts,pets.signatures,pets.awards,pets.awardDetails,pets.inventory.receipts={},{},{},{},{}
end
local function same(a,b)
    if type(a)~="table" or type(b)~="table" then return a==b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
-- The legacy readers clone individual stacks and expedition receipts wholesale.
-- This new exact schema must reject fields they would otherwise preserve.
local StackFields={species=true,variant=true,tier=true,count=true}
local BaseReceipt={kind=true,key=true,signature=true,currency=true,amount=true}
local function onlyFields(value,fields)
    for key,entry in pairs(value) do
        assert(fields[key] and (type(entry)=="string" or type(entry)=="number" or type(entry)=="boolean"),"Unknown or nested record field")
    end
end
local function exactReceipt(receipt)
    local fields=table.clone(BaseReceipt)
    if receipt.kind=="spin" then
        fields.roll=true
        local prize=Economy.wheelPrize(receipt.roll)
        if prize.kind=="accessory" then
            fields.item=true
            if receipt.currency=="gems" then fields.fallback=true end
        elseif prize.kind=="pet" then
            fields.species,fields.variant,fields.tier=true,true,true
        end
    end
    onlyFields(receipt,fields)
end
-- How many hatched pets one pet stands for: three make the next tier.
local Units={}
for i,tier in ipairs(Inventory.tiers()) do Units[tier]=Inventory.FusionCost^(i-1) end
-- catalog: PetCatalog, or a small copy of it in tests, because that file needs Roblox colors.
function M.with(catalog)
local P={}
local starter=catalog.StarterTokens
local function newPets()
    local pets=Rules.read(nil,starter)
    pets.dryRare,pets.dryChase=0,0
    return pets
end
local PetFields={}
for key in pairs(newPets()) do PetFields[key]=true end
function P.fresh()
    local hatched={}
    for _,egg in ipairs(catalog.Eggs) do hatched[egg.id]=0 end
    return {v=M.Version,ops={epoch=0,seq=0,home=0},rescue={total=0,points=0,best=0,seen={},gold={},trim=1,order=1},
        hatched=hatched,sites={},finale=false,worlds={},pets=newPets()}
end
local function checked(old)
    assert(type(old)=="table" and old.v==M.Version,"Unknown record version")
    assert(type(old.ops)=="table" and whole(old.ops.epoch,0,1e12) and whole(old.ops.seq,0,1e12) and whole(old.ops.home,0,old.ops.seq),"Invalid operation mark")
    assert(type(old.pets)=="table" and old.pets.v==2,"Pets are missing") -- PetRules.read would turn nothing into a new player
    for key in pairs(old.pets) do assert(PetFields[key],"Unknown pet field") end
    for key in pairs(PetFields) do assert(old.pets[key]~=nil,"Missing pet field") end
    assert(type(old.hatched)=="table","Hatches are missing")
    local hatched,hatches,eggTokens={},0,0
    for _,egg in ipairs(catalog.Eggs) do
        local n=old.hatched[egg.id]
        assert(whole(n,0,1e9),"Invalid hatch count")
        hatched[egg.id]=n
        hatches+=n
        eggTokens+=n*egg.cost
    end
    local r=old.rescue
    assert(type(r)=="table" and whole(r.trim,1,100) and whole(r.order,1,1e9),"Invalid rescue progress")
    local ledger=Ledger.read({v=1,total=r.total,points=r.points,best=r.best,seen=r.seen,gold=r.gold,receipts={}})
    assert(type(r.gold)=="table" and r.best<=r.total and r.points>=r.total,"Invalid rescue totals")
    assert(r.trim<=#Rescue.Unlocks and r.total>=Rescue.Unlocks[r.trim],"Trim was not earned")
    local kinds=0
    for key,found in pairs(r.seen) do
        assert(found==true and whole(tonumber(key),1,#Config.Birds) and tostring(tonumber(key))==key,"Unknown duck kind")
        kinds+=1
    end
    assert(kinds<=r.total,"More kinds than ducks")
    for key,found in pairs(r.gold) do assert(found==true and r.seen[key],"Golden duck was never met") end
    local d={v=M.Version,ops={epoch=old.ops.epoch,seq=old.ops.seq,home=old.ops.home},sites={},finale=old.finale,worlds={},pets=Rules.read(old.pets,starter),
        rescue={total=ledger.total,points=ledger.points,best=ledger.best,seen=table.clone(r.seen),gold=table.clone(r.gold),trim=r.trim,order=r.order},
        hatched=hatched}
    assert(type(old.finale)=="boolean" and type(old.sites)=="table" and type(old.worlds)=="table","Invalid world progress")
    for zone,open in pairs(old.worlds) do
        assert(Worlds[zone] and open==true,"Unknown world")
        d.worlds[zone]=true
    end
    local sites=0
    for zone,marks in pairs(old.sites) do
        assert(Worlds[zone] and d.worlds[zone] and type(marks)=="string" and #marks==Worlds[zone].sites and #marks>0 and not string.find(marks,"[^01]"),"Invalid site marks")
        d.sites[zone]=marks
        sites+=marked(marks)
    end
    assert(sites<=d.rescue.total and d.finale==done(d.sites.stormglass),"Sites don't match the rescues")
    for zone in pairs(d.worlds) do assert(mayEnter(d,zone),"World was not unlocked") end
    assert(d.rescue.best<=Carry.capacity(d.pets.carryLevel),"Flock was larger than the carry level allows")
    -- Every credit ever earned is either still there or was spent on something in this record.
    local spent=0
    for level=0,d.pets.carryLevel-1 do spent+=Carry.cost(level) end
    for _,item in ipairs(Economy.Catalog) do if item.currency=="credits" and d.pets.expedition.owned[item.id] then spent+=item.cost end end
    assert(d.pets.lifetimeCreditedDucks==d.pets.creditedDucks+spent and d.pets.lifetimeCreditedDucks>=d.rescue.total,"Credits don't add up")
    -- The same for egg tokens, at the catalog's own rates, and for pets: each was hatched, won on the wheel, or fused from those.
    local rewards=0
    for _,n in pairs(d.pets.earnedOnce) do rewards+=n end
    assert(d.pets.tokens==starter+d.rescue.total*catalog.RescueTokens+rewards-eggTokens,"Tokens don't add up")
    local units,won=0,0
    for _,stack in pairs(d.pets.inventory.stacks) do
        onlyFields(stack,StackFields)
        assert(catalog.Pets[stack.species],"Unknown pet")
        units+=stack.count*Units[stack.tier]
    end
    for _,roll in pairs(d.pets.expedition.spun) do if Economy.wheelPrize(roll).kind=="pet" then won+=1 end end
    assert(units==hatches+won,"Pets don't add up")
    assert(next(d.pets.receipts)==nil and next(d.pets.signatures)==nil and next(d.pets.awards)==nil and next(d.pets.awardDetails)==nil
        and next(d.pets.inventory.receipts)==nil,"Receipts that should be gone")
    -- Nothing bought or claimed may need more rescues than this record has. Two separate saves could disagree here.
    local proof,exp=evidence(d.rescue),d.pets.expedition
    for _,receipt in pairs(exp.receipts) do exactReceipt(receipt) end
    assert(exp.baselinePhysical<=proof.physical,"Voyage is ahead of the rescues")
    for _,a in ipairs(Economy.Achievements) do assert(not exp.claimed[a.id] or proof[a.field]>=a.need,"Milestone was not earned") end
    for _,item in ipairs(Economy.Catalog) do assert(not exp.owned[item.id] or proof.physical>=item.physical,"Item was not unlocked") end
    for _,turn in ipairs(Economy.WheelEntitlements) do assert(exp.spun[turn.id]==nil or proof.physical>=turn.physical,"Wheel turn was not earned") end
    return d
end
-- Check everything and return a copy. Anything unexpected is an error, and the caller must not write over the stored record.
-- The old readers fill in what is missing. Here that is damage: a record must already be complete and exactly as this code writes it.
function P.read(old)
    local d=checked(old)
    assert(same(old,d),"Incomplete or unknown fields")
    return d
end
-- Start a new ownership. No operation of an older one is accepted again.
function P.begin(old,epoch)
    local d=P.read(old)
    assert(whole(epoch,1,1e12) and epoch>d.ops.epoch,"Ownership must move forward")
    d.ops={epoch=epoch,seq=0,home=0}
    return P.read(d)
end
-- A bank: ducks, XP, kinds, sites, tokens and credits in one change. The caller only says what happened:
-- how many ducks, which kinds, which were golden, how daring, which sites and whether the crew's double time was on.
-- What that is worth comes from the game's own rules.
local function home(d,op,id)
    local zone=op.zone
    assert(whole(op.physical,1,Carry.capacity(d.pets.carryLevel)) and whole(op.daring,0,Config.DaringCap) and type(op.double)=="boolean"
        and type(op.seen)=="table" and #op.seen>=1 and #op.seen<=op.physical and type(op.gold)=="table" and #op.gold<=op.physical,"Invalid bank")
    assert(zone==nil or Worlds[zone] and d.worlds[zone],"World is not open")
    local award=Rules.bankAward(d.pets,op.physical,catalog.RescueTokens)
    award.id,award.kind,award.time=id,"earn",op.time
    d.pets=Rules.apply(d.pets,starter,award)
    assert(d.pets.receipts[id],"Bank award missing")
    -- As in Rescue.buddy: a smaller bank, or one in another world, leaves the waiting one alone.
    if zone==nil and op.physical>=Config.BuddyFlock then d.ops.home=op.seq end
    local r,seen,golden=d.rescue,{},{}
    for _,kind in ipairs(op.seen) do assert(whole(kind,1,#Config.Birds) and not seen[kind]) seen[kind]=true r.seen[tostring(kind)]=true end
    for i,kind in ipairs(op.gold) do assert(zone==nil and seen[kind]) golden[i]=true r.gold[tostring(kind)]=true end
    local worth=Rescue.worth({flock=table.create(op.physical,1),carriedGold=golden,daring=op.daring},Config)
    r.total+=op.physical
    r.points+=worth*(if op.double then 2 else 1)
    r.best=math.max(r.best,op.physical)
    local count=if zone then Worlds[zone].sites else 0
    if count>0 then
        assert(type(op.sites)=="table" and #op.sites>=1 and #op.sites<=op.physical,"Which sites?")
        local marks=d.sites[zone] or string.rep("0",count)
        for _,i in ipairs(op.sites) do
            assert(whole(i,1,count))
            marks=string.sub(marks,1,i-1).."1"..string.sub(marks,i+1)
        end
        d.sites[zone]=marks
        if zone=="stormglass" and not d.finale and done(marks) then d.finale=true r.points+=Storm.FinaleXP end
    else assert(op.sites==nil) end
end
-- One pet operation: what PetRules gets is put together here, from the catalog and the few fields above.
local function pets(d,op,id)
    local data={id=id,kind=op.kind,time=op.time}
    for _,key in ipairs(Fields[op.kind]) do data[key]=op[key] end
    if op.kind=="expedition" then data.evidence=evidence(d.rescue) if op.action=="spin" then data.pets=catalog.Pets end
    elseif op.kind=="obbyCredit" then data.credited=350
    elseif op.kind=="hatch" then
        local egg
        for _,e in ipairs(catalog.Eggs) do if e.id==op.egg then egg=e end end
        assert(egg and whole(op.roll,1,10000) and whole(op.variantRoll,1,10000) and type(op.eventTime)=="number","Invalid hatch")
        data.egg,data.eggId,data.cost,data.pool,data.pets,data.guarantee=nil,egg.id,egg.cost,egg.pool,catalog.Pets,catalog.Guarantee
    end
    local reason
    d.pets,reason=Rules.apply(d.pets,starter,data)
    if not d.pets.receipts[id] and not d.pets.carryReceipts[id] then return reason or "NOT_GRANTED" end
    if op.kind=="hatch" then d.hatched[op.egg]+=1 end
    return nil
end
-- op: epoch, seq and time come from the server alone. Returns the new record and "OK", or the same record and why not.
-- After a hatch the third value says which pet came out.
-- seq only moves on success, so a refused change can be made again and a repeated one does nothing.
function P.apply(old,op)
    assert(type(op)=="table" and whole(op.epoch,1,1e12) and whole(op.seq,1,1e12) and whole(op.time,0,1e12),"Invalid operation")
    if op.epoch~=old.ops.epoch then return old,"STALE_EPOCH" end
    if op.seq<=old.ops.seq then return old,"REPLAY" end
    if op.seq~=old.ops.seq+1 then return old,"GAP" end
    local id=op.epoch..":"..op.seq
    local why,award
    local ok,d=pcall(function()
        local fields=assert(Fields[op.kind],"Unknown operation")
        for key in pairs(op) do assert(table.find(fields,key) or table.find(Common,key),"Unknown field "..tostring(key)) end
        local d=P.read(old)
        if op.kind=="home" then home(d,op,id)
        elseif op.kind=="world" then
            assert(Worlds[op.zone] and mayEnter(d,op.zone),"World is not earned yet")
            d.worlds[op.zone]=true
        elseif op.kind=="order" then
            -- Small goals come one after the other, and any can be skipped. Each number pays at most once.
            assert(whole(op.order,d.rescue.order,1e9-1),"Order was already paid")
            d.rescue.points+=Config.order(op.order).reward
            d.rescue.order=op.order+1
        elseif op.kind=="buddy" then
            assert(op.bank~=0 and op.bank==d.ops.home,"No bank to share, or already paid")
            d.rescue.points+=Config.BuddyStars
            d.ops.home=0
        elseif op.kind=="trim" then
            assert(whole(op.trim,1,100))
            d.rescue.trim=op.trim
        elseif op.kind=="wear" then
            local worn
            d.pets,worn=Rules.setWearable(d.pets,starter,op.slot,op.item)
            if not worn then why="NOT_OWNED" return old end
        else
            why=pets(d,op,id)
            if why then return old end
        end
        award=d.pets.awardDetails[id]
        slim(d.pets)
        d.ops.seq=op.seq
        return P.read(checked(d)) -- the first pass rounds off what the old readers cap, the second must change nothing
    end)
    if not ok then return old,"REFUSED: "..tostring(d) end
    return d,why or "OK",if why then nil else award
end
return table.freeze(P)
end
return table.freeze(M)
