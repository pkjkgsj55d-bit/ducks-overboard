-- Deterministic UTC schedule. No Roblox API dependency.
local E = {}
E.CycleSeconds = 600
E.MaxMultiplierBps = 15000
E.RollDenominator = 10000
E.Events = table.freeze({
    table.freeze({id="blood_moon", name="Blood Moon", duration=135, multiplierBps=12500, variant="crimson", variantBps=250, color="FF768C", secondary="8A385D", kind="moon"}),
    table.freeze({id="slime_rain", name="Slime Rain", duration=120, multiplierBps=12000, variant="slime", variantBps=300, color="83EDAE", secondary="317E7D", kind="rain"}),
    table.freeze({id="meteor_shower", name="Meteor Shower", duration=120, multiplierBps=14000, variant="meteor", variantBps=175, color="FFC889", secondary="C77863", kind="meteor"}),
    table.freeze({id="celestial_starlight", name="Celestial Starlight", duration=150, multiplierBps=13000, variant="celestial", variantBps=200, color="B8B8FF", secondary="7279BA", kind="stars"}),
    table.freeze({id="solar_flare", name="Solar Flare", duration=120, multiplierBps=14500, variant="solar", variantBps=150, color="FFD97D", secondary="C29B59", kind="sun"}),
    table.freeze({id="eclipse", name="Eclipse", duration=120, multiplierBps=15000, variant="eclipse", variantBps=100, color="C6D2FF", secondary="536182", kind="eclipse"}),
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
-- species/guarantee is independent and unchanged; cosmetic tag only.
function E.rollVariant(earnedTokenHatch, t, roll)
    assert(type(earnedTokenHatch)=="boolean", "invalid hatch eligibility")
    assert(whole(roll,E.RollDenominator) and roll>=1, "invalid variant roll")
    local s=E.at(t)
    if earnedTokenHatch and s.event and roll<=s.event.variantBps then
        return s.event.variant
    end
    return nil
end
return table.freeze(E)
