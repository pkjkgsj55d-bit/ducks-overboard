-- Weather: fair most of the time, never on top of a world event, no jumps, gentle lightning. And the sky fits every event.
local W=require("../src/shared/Weather")
local S=require("../src/shared/SkyClock")
-- A night event that starts just as the night ends keeps the night: the sky never races through a whole day for it.
do
    local E,D=require("../src/shared/WorldEvents"),require("../src/shared/DayNight")
    for c=0,60 do
        local s=E.at(c*E.CycleSeconds)
        for _,span in ipairs({{s.startTime-S.Ramp,s.startTime},{s.endTime,s.endTime+S.Ramp}}) do
            local moved,last=0,S.at(math.max(0,span[1]))
            for t=math.max(0,span[1]),span[2],.5 do
                local now=S.at(t)
                moved+=math.abs((now-last+D.Cycle/2)%D.Cycle-D.Cycle/2)
                last=now
            end
            assert(moved<=930.01,"the sky races "..moved)
            if S.Night[s.event.id] and D.at(s.startTime).second==0 and span[2]==s.startTime then assert(moved<80,"a whole day flew by") end
        end
    end
end
local D=require("../src/shared/DayNight")
local E=require("../src/shared/WorldEvents")
local start=1798761600
local seen,wet,total={},0,0
local wasK,wasId,lastGlow,glowing=0,"clear",-99,0
for t=start,start+36000,.5 do
    local id,look,k=W.at(t)
    total+=1 seen[id]=(seen[id] or 0)+1 if look.rain>0 then wet+=1 end
    assert(k>=0 and k<=1)
    if E.at(t).event then assert(k==0,"weather during a world event") assert(W.glow(t)==0) end
    if id==wasId then assert(math.abs(k-wasK)<.06,"weather jumps") else assert(k<.06 and wasK<.06,"weather cuts from "..wasId.." to "..id) end
    wasK,wasId=k,id
end
for id in pairs(W.Kinds) do assert(seen[id] and seen[id]>100,"never "..id) end
assert(seen.clear/total>.5 and wet/total>.08 and wet/total<.35,"balance "..seen.clear/total.." "..wet/total)
local strikes,lit=0,false
for t=start,start+36000,.05 do
    local g=W.glow(t) assert(g>=0 and g<=1)
    assert(math.abs(g-glowing)<.25,"lightning flickers")
    if g>0 and not lit then assert(t-lastGlow>=20,"strikes too close") lastGlow=t strikes+=1 end
    lit,glowing=g>0,g
end
assert(strikes>5)
-- The sky during events, over every event and every time of day (the two schedules repeat together after 2 hours).
local was=nil
local events={}
for t=start,start+6*7200,.5 do
    local s=S.at(t)
    assert(s>=0 and s<D.Cycle)
    if was then local d=(s-was+720)%D.Cycle-720 assert(d<=14 and d>=-8,"sky jumps "..d.." at "..t-start) end
    was=s
    local e=E.at(t).event
    if e then
        if S.Night[e.id] then assert(s>=D.Day+50 and s<=D.Cycle-50,e.id.." by daylight") end
        if e.id=="eclipse" then assert(s>=S.Low.from-1 and s<=S.Low.to+1,"the eclipse sun is not low: "..s)
        elseif S.Day[e.id] then assert(s>=50 and s<=D.Day-50,e.id.." at night") end
        events[e.id]=true
    elseif E.at(t+61).event==nil and t-E.at(t).endTime>61 then assert(s==D.at(t).second,"the sky lost the time") end
end
local n=0 for _ in pairs(events) do n+=1 end assert(n==6)
print("PASS weather and sky clock")
