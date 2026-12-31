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
function H.journal(w,h,chatCompact)
    -- Reflow instead of shrinking touch targets on phones. Chat coexistence
    -- may reduce the scrolling viewport further, never shrinking controls.
    local width=math.clamp(math.floor(w-16),280,440)
    local height=math.clamp(math.floor(h-16),if chatCompact then 156 else 214,570)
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
-- Chat configuration rectangles, in CoreUISafeInsets coordinates. Include
-- both the message window and input bar; no chat text is inspected.
function H.chatBounds(w,h,rects)
    local l,t,r,b
    for _,q in ipairs(rects) do
        if type(q.x)=="number" and type(q.y)=="number" and type(q.w)=="number" and type(q.h)=="number"
            and q.x==q.x and q.y==q.y and q.w>0 and q.h>0
            and math.abs(q.x)<1e6 and math.abs(q.y)<1e6 and q.w<1e6 and q.h<1e6 then
            local x0,y0=math.clamp(q.x,0,w),math.clamp(q.y,0,h)
            local x1,y1=math.clamp(q.x+q.w,0,w),math.clamp(q.y+q.h,0,h)
            if x1>x0 and y1>y0 then
                l=math.min(l or x0,x0); t=math.min(t or y0,y0)
                r=math.max(r or x1,x1); b=math.max(b or y1,y1)
            end
        end
    end
    if l then return {left=l,top=t,right=r,bottom=b} end
end
function H.fallbackChat(w,h)
    -- Legacy/unavailable geometry: leave a conservative upper-left chat lane.
    -- Never disable the player's chat or rely on reading CoreGui descendants.
    if w>=720 then return {left=0,top=0,right=math.min(w*.60,900),bottom=math.min(h*.62,440),estimated=true} end
    return {left=0,top=0,right=w,bottom=h*.48,estimated=true}
end
function H.journalPlacement(w,h,chat)
    local original=H.journal(w,h)
    original.x,original.y=w/2,h/2
    if not chat then return original end
    -- Extra breathing room for the decorative chat bevel.
    local l,t=math.max(0,chat.left-12),math.max(0,chat.top-12)
    local r,b=math.min(w,chat.right+12),math.min(h,chat.bottom+12)
    local ow,oh=original.width*original.scale,original.height*original.scale
    if original.x+ow/2<=l or original.x-ow/2>=r or original.y+oh/2<=t or original.y-oh/2>=b then return original end
    local regions={{x=r,y=0,w=w-r,h=h},{x=0,y=0,w=l,h=h},{x=0,y=b,w=w,h=h-b},{x=0,y=0,w=w,h=t}}
    local best,bestScore,notice,noticeArea
    for _,region in ipairs(regions) do
        if region.w>=264 and region.h>=148 then
            local j=H.journal(region.w,region.h,true)
            local area=j.width*j.scale*j.height*j.scale
            if 48*j.scale>=44 and j.height*j.scale>=144 and (not bestScore or area>bestScore) then
                j.x,j.y=region.x+region.w/2,region.y+region.h/2
                best,bestScore=j,area
            end
        end
        if region.w>=184 and region.h>=108 and (not noticeArea or region.w*region.h>noticeArea) then
            notice,noticeArea=region,region.w*region.h
        end
    end
    if best then return best end
    -- If two full panels cannot fit, preserve chat and keep a small readable
    -- journal/close prompt in a free rectangle until the chat bounds shrink.
    if notice and not chat.estimated then
        return {width=math.min(440,math.floor(notice.w-8)),height=math.min(108,math.floor(notice.h-8)),
            scale=1,x=notice.x+notice.w/2,y=notice.y+notice.h/2,chatNotice=true}
    end
    -- An unusually enlarged chat/keyboard can leave no useful rectangle.
    -- Do not mutate platform controls; retain ordinary journal access.
    return original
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