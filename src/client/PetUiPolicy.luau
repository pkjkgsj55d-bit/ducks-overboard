-- Numeric layout & first-session decisions, intentionally free of Roblox Instances for CLI QA.
local Policy={}
function Policy.measure(w,h)
    local landscape=w>=620 and h<500 and h>=304
    local portrait=w<500 and h>=500
    local panelW,panelH,target,cardH=680,562,1,272
    if landscape then
        panelW=math.min(720,w-24)
        panelH=math.min(440,h-16)
        cardH=math.max(146,math.min(192,panelH-162))
    elseif portrait then
        panelW=math.max(290,w-18)
        panelH=math.min(660,h-18)
        target=math.min(1,(w-18)/panelW)
    else
        if w<620 then panelW=500 end
        local widthScale=math.clamp((w-18)/panelW,.44,1.12)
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
-- Each actual drop row has two lines (name/tier); footer never overlaps.
function Policy.eggRows(count,landscape,sideEggs)
    assert(count>=1 and count<=64)
    local start=if landscape then 30 elseif sideEggs then 40 else 55
    local rowH=27
    local rosterY=start+count*rowH+7
    local height=start+count*rowH+126
    return {start=start,rowH=rowH,height=height,rosterY=rosterY,hatchY=height-49,distanceY=height-72}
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
-- Selected hero and eight compact browse cards share a measured body. The only equip action
-- lives in the hero. Existing portrait and short landscape use side-by-side details.
function Policy.collectionLayout(w,h,portrait)
    local hw,hh,gx,gy,gw,gh
    if portrait then
        hw,hh=w,if h<330 then 126 else 170
        gx,gy,gw,gh=0,hh+6,w,h-hh-6
    else
        hw,hh=math.min(285,math.floor(w*.40)),h
        gx,gy,gw,gh=hw+10,0,w-hw-10,h
    end
    local gap=6
    local cellW=math.floor((gw-3*gap)/4)
    local cellH=math.floor((gh-gap)/2)
    return {heroW=hw,heroH=hh,gridX=gx,gridY=gy,gridW=gw,gridH=gh,cellW=cellW,cellH=cellH,gap=gap}
end
function Policy.selectPet(current,ids,owned,equipped,preferOwned)
    if current and table.find(ids,current) and (not preferOwned or (owned[current] or 0)>0) then return current end
    if equipped and table.find(ids,equipped) and (owned[equipped] or 0)>0 then return equipped end
    for _,id in ipairs(ids) do if (owned[id] or 0)>0 then return id end end
    return ids[1]
end
return Policy