-- Ordinary weather, the same for everyone. It follows from the shared clock, so nothing is sent and anyone who joins
-- or respawns is in the same rain. Looks and sound only: no effect on waves, movement, rewards or odds.
-- A world event always clears the weather first, so the two never fight.
local script=getfenv().script
local E=if script then require(script.Parent.WorldEvents) else require("./WorldEvents")
local W={Slot=240,Fade=18}
local function kind(t) return table.freeze(t) end
-- dark: how much the daylight drops. rain: how much falls. cloud: how covered the sky is, 0 to 1. fog and haze: soft distance, never so much that waves hide.
W.Kinds=table.freeze({
    clear=kind({dark=0,rain=0,cloud=0,fog=0,wind=0,tint="FFFFFF",air="FFFFFF",name="Clear"}),
    breeze=kind({dark=0,rain=0,cloud=.15,fog=0,wind=1,tint="FFFFFF",air="E6F4FF",name="Windy"}),
    mist=kind({dark=0,rain=0,cloud=.3,fog=.45,wind=0,tint="F8FBFF",air="DCE8F2",name="Morning mist"}),
    fog=kind({dark=0.1,rain=0,cloud=.55,fog=1,wind=0,tint="F1F6FB",air="CBD8E4",name="Fog"}),
    rain=kind({dark=0.25,rain=.5,cloud=.65,fog=.25,wind=.3,tint="E9F1FA",air="A9BED2",name="Rain"}),
    downpour=kind({dark=0.5,rain=1,cloud=.9,fog=.45,wind=.6,tint="DFE9F5",air="94A9C0",name="Heavy rain"}),
    storm=kind({dark=0.85,rain=.85,cloud=1,fog=.35,wind=1,storm=true,tint="D8E1F3",air="8290B0",name="Thunderstorm"}),
})
-- Mostly fair. A storm is rare enough to be worth looking up for.
W.Rota=table.freeze({"clear","breeze","rain","clear","clear","mist","breeze","clear","downpour","clear","fog","clear","breeze","storm","clear","rain","clear"})
-- Worlds with their own air. Aurora always snows, Embervault drops embers, and neither follows the harbor's weather.
W.Own=table.freeze({aurora="snow",embervault="embers"})
-- true while a world event is on, or about to be
local function busy(t)
    return E.at(math.max(0,t)).event~=nil or E.at(t+W.Fade).event~=nil
end
function W.slot(n) return W.Rota[(n*7)%#W.Rota+1] end
-- kind and how strong it is, 0 to 1. Fades in and out within its own slot, so two kinds never overlap.
function W.at(t)
    local n=math.floor(t/W.Slot)
    local id=W.slot(n)
    if id=="clear" then return id,W.Kinds.clear,0 end
    local since,left=t-n*W.Slot,(n+1)*W.Slot-t
    local k=math.min(since,left)/W.Fade
    local s=E.at(t)
    if s.event then k=0 else k=math.min(k,(t-s.endTime)/W.Fade,(s.nextStart-t)/W.Fade) end
    k=math.clamp(k,0,1)
    if k<=0 then return "clear",W.Kinds.clear,0 end
    return id,W.Kinds[id],k
end
-- Lightning: one soft glow at a time, at least 20 seconds apart. It swells and fades, and never flickers.
W.Every,W.Glow=26,1.3
-- storming: whether a full storm is on. Without it, the schedule decides.
function W.strike(t,storming)
    if storming==nil then
        local id,_,k=W.at(t)
        storming=id=="storm" and k>=1
    end
    if not storming then return nil end
    local n=math.floor(t/W.Every)
    local start=2+((n*.6180339)%1)*4
    local age=t-n*W.Every-start
    if age<0 then return nil end
    return n,age
end
function W.glow(t,storming)
    local _,age=W.strike(t,storming)
    if not age or age>W.Glow then return 0 end
    return if age<.25 then age/.25 else 1-(age-.25)/(W.Glow-.25)
end
return table.freeze(W)
