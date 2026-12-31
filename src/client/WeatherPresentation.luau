-- Pure presentation contract; never award or activate gameplay from this client.
local P={}
function P.clock(seconds)
    local left=math.max(0,math.ceil(seconds))
    return string.format("%02d:%02d",math.floor(left/60),left%60)
end
function P.card(E,now,activeCycle,rewardsWired,variantsWired)
    local s=E.at(now)
    if s.event and activeCycle==s.cycle then
        local e=s.event
        local left=math.max(0,math.ceil(s.endTime-now))
        local caption=if rewardsWired then ("%.2fx earned rewards"):format(e.multiplierBps/10000)
            elseif variantsWired then ("Free hatch variant %.2f%%"):format(e.variantBps/100)
            else "Weather only - perks not live"
        return {active=true,event=e,cycle=s.cycle,startTime=s.startTime,remaining=left,
            title=e.name.."  "..P.clock(left),caption=caption}
    end
    -- The known schedule is not confirmation of an active server event. If its
    -- commit marker has not arrived yet, show syncing for the current event.
    local pending=s.event~=nil
    local nextEvent=if pending then s.event else E.at(s.nextStart).event
    local left=if pending then 0 else math.max(0,math.ceil(s.nextStart-now))
    return {active=false,event=nextEvent,cycle=s.cycle,startTime=s.startTime,remaining=left,
        title="Next: "..nextEvent.name,
        caption=if pending then "Starts now / syncing" else "Starts in "..P.clock(left)}
end
-- Keep the primary hazard and interactive controls clear, on all input modes.
function P.visibility(hasCamera,scriptable,petOpen,journalOpen,hatching,obbyActive,urgent,fits,low)
    local allowed=hasCamera and not(scriptable or petOpen or journalOpen or hatching or obbyActive or urgent)
    return allowed and fits,allowed and not low
end
return P

