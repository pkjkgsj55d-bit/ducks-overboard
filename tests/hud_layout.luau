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