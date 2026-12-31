local E=require("../src/shared/WorldEvents")
local P=require("../src/client/WeatherPresentation")
local H=require("../src/client/HudLayout")
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
for i=0,47 do
 local t=i*1800; local s=E.at(t)
 local active=P.card(E,t,s.cycle,false,false)
 eq(active.active,true); eq(active.event.id,s.event.id); eq(active.remaining,480)
 assert(active.title:find("08:00",1,true) and active.caption=="Weather only - perks not live")
 local endActive=P.card(E,t+479.5,s.cycle,true,true); eq(endActive.remaining,1)
 assert(endActive.title:find("00:01",1,true))
 local endQuiet=P.card(E,t+480,s.cycle,false,false)
 eq(endQuiet.active,false); eq(endQuiet.event.id,E.at(t+1800).event.id); eq(endQuiet.caption,"Starts in 22:00")
 local before=P.card(E,t+1799.999,-1,false,false); eq(before.caption,"Starts in 00:01")
 local unconfirmed=P.card(E,t+1800,s.cycle,true,true)
 eq(unconfirmed.active,false); eq(unconfirmed.caption,"Starts now / syncing")
 local confirmed=P.card(E,t+1800,s.cycle+1,false,true)
 eq(confirmed.active,true); eq(confirmed.remaining,480); eq(confirmed.caption,"Free hatch variant 20.00%")
end
for _,d in ipairs({{750,330},{844,390},{390,844},{1024,768},{1366,768},{1920,1080},{320,480},{280,300}}) do
 local fit=H.eventCard(d[1],d[2]).visible
 local a,b=P.visibility(true,false,false,false,false,false,false,fit,false)
 eq(a,fit); eq(b,true)
 a,b=P.visibility(true,false,false,false,false,false,false,fit,true); eq(a,fit); eq(b,false)
 for i=2,7 do
  local flags={true,false,false,false,false,false,false,fit,false}; flags[i]=true
  a,b=P.visibility(table.unpack(flags)); eq(a,false); eq(b,false)
 end
 a,b=P.visibility(false,false,false,false,false,false,false,fit,false); eq(a,false); eq(b,false)
end
print("Weather card passed: 48 daily starts, boundaries, stale server marker, no fake perk, countdown, 8 layouts and modal/LowFX/urgent suppression")

