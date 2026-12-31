-- Pure safe-area layout shared by Lookout and the standalone layout assertions.
local H={}
function H.top(w,h,limit)
    local width=math.clamp(math.floor(w-16),300,420)
    local scale=math.min(1,math.max(.1,(w-6)/width))
    local compact=h<390
    local height=if compact then 100 else 108
    local slotsX=106
    local safeX=width-81
    local slotW=math.floor((safeX-slotsX-4)/limit)-3
    return {width=width,height=height,scale=scale,compact=compact,slotsX=slotsX,slotW=slotW,
        safeX=safeX,slotY=if compact then 53 else 59,statsY=if compact then 76 else 83,
        toastY=7+height*scale,toastWidth=math.min(300,width),titleW=width-89}
end
function H.journal(w,h)
    -- Reflow instead of shrinking touch targets on phones.
    local width=math.clamp(math.floor(w-16),280,440)
    local height=math.clamp(math.floor(h-16),214,570)
    local scale=math.min(1,math.max(.1,(w-4)/width),math.max(.1,(h-4)/height))
    local cols=if width>=398 then 4 else 2
    local hats=if width>=398 then 3 else 2
    local pad=16
    local content=width-2*pad-5
    local cell=math.floor((content-8*(cols-1))/cols)
    local hatW=math.floor((content-8*(hats-1))/hats)
    local orderH=if width<380 then 114 else 94
    local orderY=80
    local lightY=orderY+orderH+8
    local lightH=74
    local collectionY=lightY+lightH+8
    local tilesY=collectionY+28
    local goldY=tilesY+math.ceil(8/cols)*65
    local hatTitleY=goldY+27
    local hatsY=hatTitleY+28
    local settingsY=hatsY+math.ceil(6/hats)*54+12
    local settingW=math.floor((content-8)/2)
    local saveY=settingsY+52
    local rulesY=saveY+42
    return {width=width,height=height,scale=scale,content=content,pad=pad,cols=cols,hatCols=hats,
        cellW=cell,hatW=hatW,orderH=orderH,orderY=orderY,lightY=lightY,lightH=lightH,collectionY=collectionY,tilesY=tilesY,
        goldY=goldY,hatTitleY=hatTitleY,hatsY=hatsY,settingsY=settingsY,settingW=settingW,
        saveY=saveY,rulesY=rulesY,canvasH=rulesY+175}
end
-- Secondary weather card stays outside primary HUD, toast, pet nav and
-- conservative sprint/skill overlays. Hide only at an exceptionally cramped safe area.
function H.eventCard(w,h)
    local anchor,offset,y,s,visible=0,8,5,1,true
    if w>=940 then
        -- Full desktop: place beside rather than beneath the main objective.
    elseif h<410 then
        if w>=720 then
            y=151
            s=math.min(1,(w*.5-165-16)/238)
        else visible=false end
    elseif w>=540 then
        anchor,offset,y=.5,0,151
    elseif w>=372 then
        y=151
        s=math.min(1,(w-164)/238)
    elseif h>=470 then
        anchor,offset,y=.5,0,244
        s=math.min(1,(w-16)/238)
    else visible=false end
    return {anchor=anchor,offset=offset,y=y,scale=s,width=238*s,height=36*s,
        left=w*anchor+offset-238*s*anchor,visible=visible}
end
-- Urgent physical hazards override modal chrome; water and imminent waves close the journal.
function H.hazardVisibility(journalOpen,petOpen,danger)
    return journalOpen and danger,danger or not (journalOpen or petOpen)
end
function H.compact(n)
    n=math.floor(tonumber(n) or 0)
    if n<10000 then return tostring(n) end
    local size
    local unit
    if n<1000000 then size,unit=1000,"k"
    elseif n<1000000000 then size,unit=1000000,"m"
    else size,unit=1000000000,"b" end
    return string.format("%.1f%s",math.floor(n/size*10)/10,unit)
end
return H