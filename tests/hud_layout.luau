local H=require("../src/client/HudLayout")
local function intersects(a,b)
    return a[1]<b[1]+b[3] and b[1]<a[1]+a[3] and a[2]<b[2]+b[4] and b[2]<a[2]+a[4]
end
for _,v in ipairs({{750,330},{844,390},{390,844},{1024,768},{1366,768},{1920,1080},{320,480},{280,300}}) do
    local w,h=table.unpack(v)
    local a=H.top(w,h,6)
    assert(a.width*a.scale+6<=w+0.1,"HUD horizontal overflow")
    assert(a.slotW>=9 and a.slotsX+6*(a.slotW+3)<a.safeX,"slots overlap safe counter")
    assert(a.titleW>=200,"mission title too narrow")
    assert(a.toastY+34*a.scale<=151,"toast overlaps pet nav")
    assert(48*a.scale>=43.5,"log touch target")
    local e=H.eventCard(w,h)
    if e.visible then
        local event={e.left,e.y,e.width,e.height}
        local hud={(w-a.width*a.scale)/2,5,a.width*a.scale,a.height*a.scale}
        local toast={(w-a.toastWidth*a.scale)/2,a.toastY,a.toastWidth*a.scale,32*a.scale}
        local petNav={w-144,151,132,56}
        local petNotice={(w-370)/2,187,370,54}
        local sprintTip={(w-330)/2,h-184,330,34}
        local skillDock={(w-370)/2,h-142,370,126}
        assert(e.left>=0 and e.left+e.width<=w and e.y+e.height<=h,"weather card outside safe area")
        for i,other in ipairs({hud,toast,petNav,petNotice,sprintTip,skillDock}) do
            assert(not intersects(event,other),string.format("weather card overlaps overlay %d at %dx%d",i,w,h))
        end
        assert(e.scale>=.80,"weather card unreadably small")
    else
        assert(w<372 and h<470,"weather hidden on supported view")
    end
    local j=H.journal(w,h)
    assert(j.width*j.scale+4<=w+0.1 and j.height*j.scale+4<=h+0.1,"journal overflow")
    assert(j.lightY>=j.orderY+j.orderH+8 and j.collectionY>=j.lightY+j.lightH+8,"lighthouse card overlaps journal")
    assert(j.cols*j.cellW+(j.cols-1)*8<=j.content,"collection tiles overlap")
    assert(j.hatCols*j.hatW+(j.hatCols-1)*8<=j.content,"hat buttons overflow")
    assert(j.settingW*2+8<=j.content,"setting buttons overlap")
    assert(j.canvasH>=j.rulesY+23+5*28,"rules scrollable")
    assert(48*j.scale>=44,"journal controls too small")
    print(string.format("%dx%d: HUD %dx%d, journal %dx%d, %d columns",w,h,a.width,a.height,j.width,j.height,j.cols))
end
assert(H.compact(9)=="9" and H.compact(9999)=="9999" and H.compact(10999)=="10.9k")
assert(H.compact(1000000)=="1.0m" and H.compact(1250000000)=="1.2b")
local close,show=H.hazardVisibility(true,false,true)
assert(close and show,"water warning must close journal and show HUD")
close,show=H.hazardVisibility(true,true,true)
assert(close and show,"physical warning must override other modal")
close,show=H.hazardVisibility(true,false,false)
assert(not close and not show,"normal modal hides HUD")
close,show=H.hazardVisibility(false,true,false)
assert(not close and not show,"normal pet modal hides HUD")
print("Lookout HUD layout and hazard priority passed")
-- Include both message window and input bar; the observed desktop overlap
-- was approximately 818px across the left of a 1404px-wide Studio viewport.
local function journalClear(w,h,rects,noticeExpected)
    local chat=H.chatBounds(w,h,rects)
    assert(chat,"bad chat fixture")
    local j=H.journalPlacement(w,h,chat)
    local jw,jh=j.width*j.scale,j.height*j.scale
    local jr={j.x-jw/2,j.y-jh/2,jw,jh}
    local cr={chat.left,chat.top,chat.right-chat.left,chat.bottom-chat.top}
    assert(not intersects(jr,cr),"journal covers core chat")
    assert(jr[1]>=0 and jr[2]>=0 and jr[1]+jw<=w+.01 and jr[2]+jh<=h+.01,"journal outside safe area")
    assert((j.chatNotice==true)==noticeExpected,"unexpected compact notice")
    if not noticeExpected then
        assert(48*j.scale>=44,"journal touch targets too small")
        assert(j.height-87>=57,"scroll viewport unusable")
    else
        assert(j.height>=100 and j.width>=176,"compact chat notice too small")
    end
    return j
end
local desktop=journalClear(1404,918,{{x=0,y=90,w=818,h=375},{x=0,y=465,w=818,h=42}},false)
assert(desktop.x>818 and desktop.width==440,"desktop journal did not move right of chat")
journalClear(844,390,{{x=0,y=0,w=365,h=190},{x=0,y=190,w=365,h=44}},false)
journalClear(390,844,{{x=0,y=0,w=390,h=340},{x=0,y=340,w=390,h=42}},false)
journalClear(800,300,{{x=0,y=0,w=600,h=245},{x=0,y=245,w=600,h=44}},true)
journalClear(1024,768,{{x=660,y=20,w=364,h=430},{x=660,y=450,w=364,h=42}},false)
local closed=H.chatBounds(844,390,{{x=0,y=0,w=0,h=0},{x=0,y=0,w=0,h=0}})
local centered=H.journalPlacement(844,390,closed)
assert(centered.x==422 and centered.y==195 and not centered.chatNotice,"no-chat layout changed")
local invalid=H.chatBounds(320,480,{{x=0/0,y=0,w=90,h=90},{x=0,y=0,w=1e9,h=10}})
assert(not invalid,"invalid native geometry accepted")
local fallback=H.journalPlacement(280,300,H.fallbackChat(280,300))
assert(not fallback.chatNotice,"unobservable legacy chat must not trap journal behind a pause")
print("Chat-aware journal desktop, landscape, portrait, compact notice, right-side chat and fallback passed")