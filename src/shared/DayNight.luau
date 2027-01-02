-- One shared clock: 12 minutes of day, then 12 minutes of night. Every server and player reads the same time, so nothing is sent.
-- Pure numbers. Sky.client turns them into light.
local D={Day=720,Night=720}
D.Cycle=D.Day+D.Night
-- at: seconds into the cycle. clock: Roblox hour, and past 24 it is the next morning. dusk: how much lanterns and night life are on.
-- The light comes from the sun until 18:00 and from the moon after it. That swap would make every shadow jump,
-- so the direct light is almost off at that moment and the sky's own light carries the scene.
-- fog: the color of the far sea. It must match the sky at the horizon, or a pale line shows there at night.
-- lat: how high the sun or moon climbs. At night the moon stays low, where players can see it.
local function look(t) return table.freeze(t) end
D.Looks=table.freeze({
    -- Roblox paints its own sky from light to dark between about 17.5 and 18, and back just after 6, so the clock goes slowly there.
    look({at=0,fog="F0AFB4",clock=6,lat=25,bright=0.35,ambient="737398",outdoor="A294BC",haze=2.1,air="F7B3B0",decay="E58AA2",tint="FFE6DE",glow=0.05,exp=0.18,cloud="F7BEBB",dusk=0.9}),
    look({at=50,fog="F8C2A8",clock=6.25,lat=25,bright=0.8,ambient="7E7896",outdoor="B49AAE",haze=2.2,air="FFC09A",decay="F29A8E",tint="FFE8D6",glow=0.11,exp=0.13,cloud="FFC9B4",dusk=0.7}),
    look({at=105,fog="F6DABC",clock=6.6,lat=25,bright=1.5,ambient="807C90",outdoor="B0A2AC",haze=1.6,air="FFD6A4",decay="F4AE8C",tint="FFF0DE",glow=0.1,exp=0.07,cloud="FFE2C6",dusk=0.4}),
    look({at=160,fog="D8E4E4",clock=7.6,lat=25,bright=2.05,ambient="747C92",outdoor="9CA4B4",haze=0.8,air="F0E2C8",decay="C8C4CC",tint="FFF9EE",glow=0.06,exp=0.02,cloud="FFF6E8",dusk=0.1}),
    look({at=225,fog="ADEAFF",clock=9.4,lat=25,bright=2.35,ambient="6B7C96",outdoor="93A6BC",haze=0.4,air="BFE2FF",decay="8FCBEF",tint="FFFDF8",glow=0.03,exp=0,cloud="FFFFFF",dusk=0}),
    look({at=400,fog="ADEAFF",clock=13.4,lat=25,bright=2.35,ambient="6B7C96",outdoor="93A6BC",haze=0.4,air="BFE2FF",decay="8FCBEF",tint="FFFDF8",glow=0.03,exp=0,cloud="FFFFFF",dusk=0}),
    look({at=510,fog="EBDCC4",clock=15.9,lat=25,bright=2.3,ambient="77768A",outdoor="A09DAA",haze=0.8,air="FFE0B0",decay="F2B58A",tint="FFF6E6",glow=0.07,exp=0.03,cloud="FFF0D6",dusk=0.25}),
    look({at=575,fog="F6C69A",clock=17,lat=25,bright=2.15,ambient="807590",outdoor="B09AA6",haze=1.4,air="FFC48E",decay="F0967E",tint="FFEAD2",glow=0.11,exp=0.07,cloud="FFD2AE",dusk=0.5}),
    look({at=635,fog="F7A98A",clock=17.5,lat=25,bright=1.6,ambient="82748E",outdoor="BC98A2",haze=2.1,air="FFA877",decay="E8768A",tint="FFDCC8",glow=0.13,exp=0.11,cloud="FFB59E",dusk=0.75}),
    look({at=685,fog="D98A98",clock=17.77,lat=26,bright=0.9,ambient="7A7094",outdoor="AC92AE",haze=2.2,air="F48C88",decay="C0689C",tint="FFDCD6",glow=0.08,exp=0.17,cloud="EE9AA8",dusk=0.9}),
    look({at=720,fog="966FA8",clock=18,lat=30,bright=0.35,ambient="6E6E9E",outdoor="9690C0",haze=1.9,air="B47CB8",decay="7A5CAA",tint="F4E2F6",glow=0.03,exp=0.23,cloud="B48EBC",dusk=1}),
    look({at=775,fog="4A4C90",clock=18.45,lat=48,bright=1.1,ambient="626CA0",outdoor="868FC8",haze=1.3,air="6C6CBE",decay="4650A2",tint="E8E6FF",glow=0.02,exp=0.26,cloud="8684C0",dusk=1}),
    look({at=840,fog="33437E",clock=19.3,lat=64,bright=1.8,ambient="5C6BA0",outdoor="8094CA",haze=0.9,air="4A62B4",decay="2A3F8C",tint="E4EBFF",glow=0.02,exp=0.27,cloud="7687C0",dusk=1}),
    look({at=1080,fog="1C2856",clock=24,lat=71,bright=2.3,ambient="5E70A8",outdoor="8298D2",haze=0.7,air="3A5296",decay="22357A",tint="E0EAFF",glow=0.02,exp=0.3,cloud="8093CC",dusk=1}),
    look({at=1310,fog="38478A",clock=28.6,lat=64,bright=1.8,ambient="6070A2",outdoor="8497CC",haze=0.9,air="5468B0",decay="36468E",tint="E8ECFF",glow=0.02,exp=0.27,cloud="8A93C6",dusk=1}),
    look({at=1390,fog="84709E",clock=29.55,lat=45,bright=0.9,ambient="6A6E9E",outdoor="928FC2",haze=1.6,air="A884B8",decay="7C60A6",tint="F2E6F6",glow=0.03,exp=0.23,cloud="B69CC6",dusk=1}),
    look({at=1440,fog="F0AFB4",clock=30,lat=25,bright=0.35,ambient="737398",outdoor="A294BC",haze=2.1,air="F7B3B0",decay="E58AA2",tint="FFE6DE",glow=0.05,exp=0.18,cloud="F7BEBB",dusk=0.9}),
})
-- The late afternoon air the Aurora world was tuned with.
D.Evening=look({at=0,haze=1,air="FFC9A0",decay="EE9C96",tint="FFF1E2",glow=.09,cloud="FFD6BE"})
-- t: server time in seconds. Gives the phase, how long it has lasted and how long is left.
function D.at(t)
    local s=t%D.Cycle
    local night=s>=D.Day
    local since=if night then s-D.Day else s
    return {second=s,night=night,cycle=math.floor(t/D.Cycle),since=since,left=(if night then D.Night else D.Day)-since}
end
-- The two looks around a moment, and how far it is between them.
function D.between(second)
    local s=second%D.Cycle
    for i=2,#D.Looks do
        local b=D.Looks[i]
        if s<b.at then
            local a=D.Looks[i-1]
            return a,b,(s-a.at)/(b.at-a.at)
        end
    end
    return D.Looks[#D.Looks],D.Looks[#D.Looks],0
end
function D.number(second,key)
    local a,b,k=D.between(second)
    return a[key]+(b[key]-a[key])*k
end
-- 0 in daylight, 1 under the moon.
function D.moonlight(second)
    local s=second%D.Cycle
    if s<D.Day then return 0 end
    return math.clamp(math.min((s-D.Day)/70,(D.Cycle-s)/70),0,1)
end
return table.freeze(D)
