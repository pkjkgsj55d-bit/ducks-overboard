-- Deterministic UTC schedule. No Roblox API dependency.
local E = {}
E.CycleSeconds = 1800
E.ActiveSeconds = 480
E.MaxMultiplierBps = 15000
E.RollDenominator = 10000
E.VariantOddsBps = 2000
E.MaxEquippedPets = 4
E.MaxDuckMultiplier = 250
E.MaxLuckMultiplier = 10
E.Events = table.freeze({
    table.freeze({id="blood_moon", name="Blood Moon", duration=E.ActiveSeconds, multiplierBps=12500, variant="crimson", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="FF768C", secondary="8A385D", kind="moon"}),
    table.freeze({id="slime_rain", name="Slime Rain", duration=E.ActiveSeconds, multiplierBps=12000, variant="slime", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="83EDAE", secondary="317E7D", kind="rain"}),
    table.freeze({id="meteor_shower", name="Meteor Shower", duration=E.ActiveSeconds, multiplierBps=14000, variant="meteor", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="FFC889", secondary="C77863", kind="meteor"}),
    table.freeze({id="celestial_starlight", name="Celestial Starlight", duration=E.ActiveSeconds, multiplierBps=13000, variant="celestial", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="B8B8FF", secondary="7279BA", kind="stars"}),
    table.freeze({id="solar_flare", name="Solar Flare", duration=E.ActiveSeconds, multiplierBps=14500, variant="solar", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="FFD97D", secondary="C29B59", kind="sun"}),
    table.freeze({id="eclipse", name="Eclipse", duration=E.ActiveSeconds, multiplierBps=15000, variant="eclipse", variantBps=2000,duckMultiplier=250,luckMultiplier=10, color="C6D2FF", secondary="536182", kind="eclipse"}),
})
local function whole(n, max)
    return type(n)=="number" and n>=0 and n<=max and n%1==0
end
local function validTime(t)
    return type(t)=="number" and t>=0 and t<=1e12
end

-- All servers share a UTC schedule; no resets or hopping for a different event.
-- Every six cycles covers every event exactly once, in a deterministic rotation.
function E.at(t)
    assert(validTime(t), "invalid event time")
    local cycle=math.floor(t/E.CycleSeconds)
    local start=cycle*E.CycleSeconds
    local event=E.Events[(cycle*5)%#E.Events+1]
    local finish=start+event.duration
    return {
        cycle=cycle, startTime=start, endTime=finish,
        nextStart=start+E.CycleSeconds,
        event=if t<finish then event else nil,
    }
end

-- Apply ONCE to independently earned base reward only, never paid balances,
-- receipts, rebirth cost, purchases or already multiplied amounts.
-- Integer floor ensures the cap never exceeds 1.5x, including tiny payouts.
function E.earnedReward(base, t)
    assert(whole(base, 1e9), "invalid base earned reward")
    local s=E.at(t)
    local multiplier=if s.event then math.min(s.event.multiplierBps,E.MaxMultiplierBps) else 10000
    return math.floor(base*multiplier/10000)
end

-- Roll once AFTER a successful earned-token hatch. No Robux, paid eggs, paid
-- luck, premium currency, client-selected roll or reroll. Standard hatch
-- species/guarantee roll is independent of variant chance.
function E.rollVariant(earnedTokenHatch, t, roll)
    assert(type(earnedTokenHatch)=="boolean", "invalid hatch eligibility")
    assert(whole(roll,E.RollDenominator) and roll>=1, "invalid variant roll")
    local s=E.at(t)
    if earnedTokenHatch and s.event and roll<=s.event.variantBps then
        return s.event.variant
    end
    return nil
end
-- All six event variants retain their equipped perk after weather ends.
-- Only verified server-owned equipped instances can populate slots.
local function findVariant(id)
    for _,event in ipairs(E.Events) do
        if event.variant==id then return event end
    end
    return nil
end
function E.equippedStats(verifiedVariantSlots)
    assert(type(verifiedVariantSlots)=="table","invalid equipped slots")
    local n=#verifiedVariantSlots
    assert(n<=E.MaxEquippedPets,"too many equipped pets")
    local count=0
    local duck,luck=1,1
    for index,id in pairs(verifiedVariantSlots) do
        assert(whole(index,n) and index>=1 and type(id)=="string","invalid equipped slot")
        count+=1
        if id~="" then
            local event=findVariant(id)
            assert(event,"unknown event variant")
            -- Strongest wins, never multiply four 250x buffs.
            duck=math.min(E.MaxDuckMultiplier,math.max(duck,event.duckMultiplier))
            luck=math.min(E.MaxLuckMultiplier,math.max(luck,event.luckMultiplier))
        end
    end
    assert(count==n,"sparse equipped slots")
    return {duckMultiplier=duck,luckMultiplier=luck}
end

-- Apply to physical ducks actually rescued/banked once per server receipt.
-- Duck-value credits are separate from carry capacity, rescue missions, XP,
-- bonuses, currency purchases and the weather-earned reward function.
function E.duckCredits(physicalBanked,verifiedVariantSlots)
    assert(whole(physicalBanked,1000000),"invalid banked rescue count")
    return physicalBanked*E.equippedStats(verifiedVariantSlots).duckMultiplier
end

-- Ordinary earned hatch luck multiplies NON-COMMON weights by 10, then
-- normalizes to 10,000 integer basis points. This is 10x weight/luck, not a
-- promise that every displayed probability is multiplied by ten. Stable
-- largest-remainder rounding with positive minimum preserves all species.
-- Paid paths receive base odds unchanged. Variant roll stays exactly 20%.
function E.hatchPool(pool, rarities, earnedTokenHatch, verifiedVariantSlots)
    assert(type(pool)=="table" and #pool>=1 and #pool<=64)
    assert(type(rarities)=="table" and type(earnedTokenHatch)=="boolean")
    local stats=E.equippedStats(verifiedVariantSlots)
    local luck=if earnedTokenHatch then stats.luckMultiplier else 1
    local raw,total,baseTotal,seen={},0,0,{}
    for index in pairs(pool) do assert(whole(index,#pool) and index>=1,"invalid pool index") end
    for index,entry in ipairs(pool) do
        assert(type(entry)=="table" and type(entry.id)=="string" and #entry.id>0 and not seen[entry.id])
        assert(whole(entry.weight,10000) and entry.weight>=1)
        local rarity=rarities[entry.id]
        assert(rarity=="Common" or rarity=="Uncommon" or rarity=="Rare" or rarity=="Epic" or rarity=="Legendary" or rarity=="Mythic" or rarity=="Secret","unknown rarity")
        seen[entry.id]=true
        baseTotal+=entry.weight
        local weight=entry.weight*(if rarity=="Common" then 1 else luck)
        total+=weight
        raw[index]={id=entry.id,weight=weight}
    end
    assert(#raw==#pool and baseTotal==10000,"invalid base hatch pool")
    local normalized,sortOrder,assigned={},{},0
    for i,entry in ipairs(raw) do
        local numerator=entry.weight*10000
        local weight=math.max(1,math.floor(numerator/total))
        normalized[i]={id=entry.id,weight=weight}
        sortOrder[i]={index=i,rem=numerator%total}
        assigned+=weight
    end
    table.sort(sortOrder,function(a,b)
        return a.rem>b.rem or (a.rem==b.rem and a.index<b.index)
    end)
    for i=1,10000-assigned do
        normalized[sortOrder[i].index].weight+=1
    end
    -- Numerical minimum may overshoot for extreme tiny common weights.
    -- Remove that tiny surplus deterministically from the largest entry.
    for _=1,assigned-10000 do
        local largest=1
        for i=2,#normalized do
            if normalized[i].weight>normalized[largest].weight then largest=i end
        end
        assert(normalized[largest].weight>1)
        normalized[largest].weight-=1
    end
    return normalized
end
return table.freeze(E)
