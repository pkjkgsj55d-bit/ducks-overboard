-- How the light feels in each place and moment. Pure numbers; Sky.client applies them. Always bright: moods tint, never darken.
local M={}
-- twilight: this place keeps its own early evening sky. The sun stays just up, because after sunset the engine paints the sky black.
-- Thick violet air does the rest. Its sun and moon are hidden, so the lights are the only thing in the sky. The ground light stays high, so paths and ducks are easy to see.
local function mood(t) return table.freeze(t) end
M.None=mood({tint="FFFFFF",air="FFFFFF",mix=0,haze=0,sat=0,con=0,exp=0})
M.Places=table.freeze({
    starter=M.None,
    plaza=mood({tint="FFF9EC",air="FFE9C4",mix=.25,haze=.05,sat=.04,con=.01,exp=.02}),
    eggs=mood({tint="FFF0F4",air="FFD3E2",mix=.35,haze=.1,sat=.06,con=0,exp=.03}),
    portals=mood({tint="F1EEFF",air="CFC6FF",mix=.35,haze=.1,sat=.06,con=.02,exp=.02}),
    coast=mood({tint="F6FFFB",air="B8F0EC",mix=.3,haze=0,sat=.07,con=.02,exp=.02}),
    outer=mood({tint="F2FFF8",air="A9EBDD",mix=.4,haze=.15,sat=.06,con=.02,exp=.02}),
    stormglass=mood({tint="EAF0FF",air="9DB4F2",mix=.65,haze=.35,sat=.03,con=.05,exp=.03}),
    embervault=mood({tint="FFF0E0",air="FFB98A",mix=.65,haze=.35,sat=.07,con=.04,exp=.03}),
    aurora=mood({tint="EEEFFF",air="6F78D8",mix=.9,haze=1.5,sat=.1,con=.04,exp=.04,
        twilight=table.freeze({clock=17.7,bright=1.9,ambient="8F9FC6",outdoor="B9C6E8",cloud=.12})}),
})
-- Night in a world whose ground is dark or all one color: its own light from the ground and its own horizon.
M.Nights=table.freeze({
    stormglass=table.freeze({ambient="7C80A8",outdoor="B4B0CE",fog="2A2C66",exp=.05}),
    embervault=table.freeze({ambient="A2786C",outdoor="E0A890",fog="4A2020",air="7A3A34",exp=.16}),
})
-- Added on top of the place.
M.Moments=table.freeze({
    wave=mood({tint="DDF1FF",sat=-.04,con=.07,exp=0}),
    bright=mood({tint="FFF4DE",sat=.08,con=.02,exp=.05}),
    flock=mood({tint="FFF5DE",sat=.05,con=0,exp=.02}),
    glade=mood({tint="EDF6E0",sat=.05,con=.03,exp=-.04}),
    trial=mood({tint="E8ECFF",sat=.02,con=.05,exp=0}),
})
-- What a world event does to the light. share: how strong it is at the wrong time of day. shift: color the sun or moon adds. own: the event shows its own moon or sun.
M.Events=table.freeze({
    blood_moon=mood({own=true,night=true,share=.25,tint="FFD2CB",air="C2405C",mix=.62,haze=.5,sat=.06,con=.03,exp=.06,outdoor="BE8298",shift="6A1A22"}),
    celestial_starlight=mood({night=true,share=.35,tint="EFE8FF",air="8F86F0",mix=.42,haze=.1,sat=.05,con=.02,exp=.03,outdoor="A39CE0",shift="1E1A48"}),
    meteor_shower=mood({night=true,share=.35,tint="FFEADC",air="B87898",mix=.46,haze=.25,sat=.05,con=.03,exp=.05,outdoor="CCA0AC",shift="4A2C1C"}),
    solar_flare=mood({own=true,night=false,share=.3,tint="FFF3D2",air="FFD486",mix=.45,haze=.35,sat=.06,con=.02,exp=.04,outdoor="C4AE8C",shift="3A2606"}),
    eclipse=mood({own=true,night=false,share=.3,tint="C6D0F4",air="4C598E",mix=.85,haze=.3,sat=-.06,con=.05,exp=-.12,outdoor="7480B4",shift="0A1026"}),
    slime_rain=mood({night=false,share=.6,tint="ECFFEA",air="A6E8BE",mix=.42,haze=.4,sat=.05,con=0,exp=.02,outdoor="93B8A4",shift="0A2A14"}),
})
-- 0 to 1: fades in and out over its first and last seconds, so nobody sees a jump. moonlight is DayNight's.
M.EventFade=14
function M.eventStrength(id,t,startsAt,endsAt,moonlight)
    local e=M.Events[id]
    if not e or type(startsAt)~="number" or type(endsAt)~="number" then return 0 end
    local fade=math.clamp(math.min(t-startsAt,endsAt-t)/M.EventFade,0,1)
    local right=if e.night then moonlight else 1-moonlight
    return fade*(e.share+(1-e.share)*right)
end
-- The color of the sea under each event and each kind of weather, and how much of it shows.
M.Seas=table.freeze({
    blood_moon="7A2236",celestial_starlight="5A4FB8",meteor_shower="8A4A72",solar_flare="6FB89A",eclipse="34456E",slime_rain="4FC96A",
    breeze="1689BE",mist="A6CFD6",fog="A9BDC8",rain="4C8FA8",downpour="3A7088",storm="2C4F6C",
})
-- Crimson on green turns nearly black at night, so the ground gets a lighter red than the sea.
M.Soils=table.freeze({blood_moon="D0687A",solar_flare="E0A23C"})
function M.sea(event,power,weather,strength)
    if power>0 and M.Seas[event] then return M.Seas[event],.62*power end
    if strength>0 and M.Seas[weather] then return M.Seas[weather],.55*strength end
    return nil,0
end
-- zone: the map area, or nothing at the starter harbor. district: a part of the starter harbor.
function M.place(zone,district)
    if zone and M.Places[zone] then return zone end
    if district=="eggs" or district=="portals" then return district end
    if district=="spawn" then return "plaza" end
    if district=="vista" then return "coast" end
    return "starter"
end
-- One moment at a time, the most important first.
function M.moment(s)
    if s.wave then return "wave" end
    if s.trial then return "trial" end
    if s.glade then return "glade" end
    if s.bright then return "bright" end
    if s.ducks and s.ducks>=10 then return "flock" end
    return nil
end
return table.freeze(M)
