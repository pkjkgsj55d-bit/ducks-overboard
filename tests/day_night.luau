-- 12 minutes of day, 12 of night, no jumps, and a night that stays bright enough to play in.
local D=require("../src/shared/DayNight")
assert(D.Day==12*60 and D.Night==12*60)
for c=0,2 do
    local t=1798761600+c*D.Cycle t-=t%D.Cycle
    assert(not D.at(t).night and not D.at(t+719.9).night and D.at(t+720).night and D.at(t+1439.9).night and not D.at(t+1440).night)
    assert(math.abs(D.at(t+100).left-620)<1e-6 and math.abs(D.at(t+1000).left-440)<1e-6)
end
assert(D.Looks[1].at==0 and D.Looks[#D.Looks].at==D.Cycle)
local function light(hex) local r,g,b=tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16) return (.3*r+.59*g+.11*b)/255 end
for k,v in pairs(D.Looks[1]) do if k~="at" and k~="clock" then assert(D.Looks[#D.Looks][k]==v,"sunrise jumps in "..k) end end
assert(D.Looks[#D.Looks].clock-24==D.Looks[1].clock)
for i,l in ipairs(D.Looks) do
    assert(light(l.outdoor)>.5,"open ground too dark at "..l.at)
    assert(light(l.ambient)>.38,"covered places too dark at "..l.at)
    if i>1 then assert(l.at>D.Looks[i-1].at and l.clock>D.Looks[i-1].clock) end
end
local was
for s=0,D.Cycle-.5,.5 do
    local now={} for _,k in ipairs({"clock","lat","bright","haze","exp","dusk","glow"}) do now[k]=D.number(s,k) end
    if was then
        assert(now.clock-was.clock>0 and now.clock-was.clock<.02,"sun or moon jumps at "..s)
        assert(math.abs(now.bright-was.bright)<.03 and math.abs(now.exp-was.exp)<.01 and math.abs(now.haze-was.haze)<.02 and math.abs(now.lat-was.lat)<.3,"light jumps at "..s)
    end
    local swap=math.min(math.abs(s-720),s,D.Cycle-s)
    if swap<2 then assert(now.bright<.5,"shadows would jump at "..s) end
    assert((now.clock<18)==(s<720),"day and night do not match the sky at "..s)
    was=now
end
assert(D.moonlight(400)==0 and D.moonlight(1080)==1 and D.moonlight(720)==0)
print("PASS day and night")
