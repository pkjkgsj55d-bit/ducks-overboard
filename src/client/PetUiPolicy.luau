-- Numeric layout & first-session decisions, intentionally free of Roblox Instances for CLI QA.
local Policy={}
function Policy.measure(w,h)
    local landscape=w>=620 and h<500 and h>=304
    local portrait=w<500 and h>=500
    local panelW,panelH,target,cardH=500,562,1,272
    if landscape then
        panelW=math.min(720,w-24)
        panelH=math.min(440,h-16)
        cardH=math.max(146,math.min(192,panelH-162))
    elseif portrait then
        panelW=math.max(290,w-18)
        panelH=math.min(660,h-18)
        target=math.min(1,(w-18)/panelW)
    else
        local widthScale=math.clamp((w-18)/500,.44,1.12)
        if h<500 then
            target=math.min(widthScale,.94)
            panelH=math.min(562,math.max(356,math.floor((h-18)/target)))
            target=math.min(target,(h-18)/panelH)
        else
            target=math.min(widthScale,(h-18)/panelH)
        end
    end
    return landscape,portrait,panelW,panelH,target,cardH
end
function Policy.gridWidth(panelW,columns)
    return math.floor((panelW-54-10*(columns-1))/columns)
end
function Policy.firstStep(saved,owned,equipped,used)
    if owned==0 then return if saved then "hatch" else "rescue" end
    if equipped==nil or equipped=="" then return "equip" end
    return if used then "done" else "skill"
end
function Policy.keepReveal(preview,learnedEquip,equipped)
    return not preview and not learnedEquip and (equipped or "")==""
end
function Policy.canEquip(now,readyAt,id,owned)
    return id~=nil and now>=readyAt and (owned[id] or 0)>0
end
function Policy.remaining(limit,dry)
    return math.max(0,limit-(dry or 0))
end
return Policy
