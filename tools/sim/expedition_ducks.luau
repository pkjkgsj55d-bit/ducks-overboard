-- Run both expedition renderers with real site catalogs, cosmetic transforms
-- and private taken bits. This measures geometry, not screen pixels or FPS.
VERBOSE=false
for _,name in ipairs({"MapExpansionPolicy","OuterRescueRoute","StormglassRescueRoute"}) do
    if not shared:FindFirstChild(name) then
        local h=make("Folder");h.Name=name;h.Parent=shared;data[h].mod=name
    end
end
local O=require("./OuterRescueRoute")
local S=require("./StormglassRescueRoute")
local M=require("./MapExpansionPolicy")
local p,r=addPlayer("Observer",844,390,2)
local ctx={player=p}
local outer=runScript("OuterRescue",ctx)
local later=runScript("LaterRescue",ctx)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function find(folder,index)
    for _,m in ipairs(folder:GetChildren()) do
        if m:GetAttribute("RescueVisualSite")==index then return m end
    end
end
local function inspect(zone,route,bits,folderName)
    local site=route.Spots[2]
    local bank=M.Zones[zone]
    local home=Vector3.new(bank.x-site.x,0,bank.z-site.z).Unit
    local at=Vector3.new(site.x,9,site.z)
    local function move(v) r.CFrame=CFrame.new(at+v) end
    local clear=string.rep("0",#route.Spots)
    p:SetAttribute("MapZone",zone);p:SetAttribute(bits,clear);p:SetAttribute("LowFX",false)
    move(home*9);wait(1)
    local folder=assert(workspace:FindFirstChild(folderName))
    local m=assert(find(folder,2),zone.." waiting model")
    local body,bill,eye=m.Body,m.Bill,m.Eye
    local wing=m:FindFirstChild("Flight feather")
    local parts,glints=0,0
    for _,part in ipairs(m:GetChildren()) do
        assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
        assert(not part.CastShadow)
        parts+=1
        if part.Name=="Catchlight" then glints+=1 end
    end
    assert(glints==2 and parts==(if zone=="outer" then 16 else 17))
    assert(m.Bib and m.Cheek and m["Lower bill"] and wing)
    assert(body.CFrame.LookVector:Dot(home)>.95,"bird faces its bank")
    local crest=m:FindFirstChild("Stormglass crest") or m:FindFirstChild("Rescue district crest")
    assert((crest~=nil)==(zone~="outer"))
    local allocated=created
    local high,low=-1,1
    local blink,awake=false,false
    local keyDist=(m.Head.Position-bill.Position).Magnitude
    local wingspan=0
    for _=1,165 do
        step(1/30)
        local offset=wing.Position.Y-body.Position.Y
        high,low=math.max(high,offset),math.min(low,offset)
        local closed=eye.Size.Y<.1
        assert(m.Catchlight.Transparency==(if closed then 1 else 0),"catchlight follows blink")
        blink=blink or closed;awake=awake or not closed
        assert(math.abs((m.Head.Position-bill.Position).Magnitude-keyDist)<1e-4,"bill drift")
        if crest then assert(math.abs((crest.Position-m.Head.Position).Magnitude-math.sqrt(.76^2+.05^2))<1e-4,"crest drift") end
        assert(body.Position.Y>=6.95 and body.Position.Y<=7.15,"body leaves pickup height")
        wingspan=math.max(wingspan,math.abs((wing.Position-body.Position):Dot(body.CFrame.RightVector)))
    end
    assert(awake and blink and high-low>.16 and wingspan<1.4,"blink and wing arc")
    assert(created==allocated,"stationary animation must not allocate instances")
    for _,side in ipairs({-1,1}) do
        move(body.CFrame.RightVector*(side*9));wait(.28)
        assert((bill.Position-m.Head.Position):Dot(body.CFrame.RightVector)*side>.12,"turn toward the viewer")
    end
    move(home*45);wait(.4)
    assert(math.abs(body.Position.Y-6.95)<1e-4 and eye.Size.Y>.25,"distant birds settle")
    move(home*9);p:SetAttribute("LowFX",true);wait(.4)
    local poses,count=bulk or 0,created
    wait(.55)
    assert(poses==(bulk or 0) and count==created and eye.Size.Y>.25,"stationary Light FX")
    p:SetAttribute(bits,"02"..clear:sub(3));wait(.3)
    assert(not find(folder,2),"carried duck still visible")
    p:SetAttribute(bits,"01"..clear:sub(3));wait(.3)
    assert(not find(folder,2),"refilling duck still visible")
    p:SetAttribute(bits,clear);wait(.3)
    assert(find(folder,2),"available site did not return")
    p:SetAttribute("MapZone","starter");wait(.2)
    assert(not workspace:FindFirstChild(folderName) and raw[m].dead,"departure left stale art")
    print("PASS",zone,"parts",parts,"wing rise",high-low)
end
inspect("outer",O,"OuterTaken","LocalOuterRescue")
inspect("stormglass",S,"StormTaken","LocalStormglassRescue")
inspect("embervault",S.Extras.embervault,"EmberTaken","LocalLaterRescue")
inspect("aurora",S.Extras.aurora,"AuroraTaken","LocalLaterRescue")
outer.Destroying:Fire();later.Destroying:Fire()
print("PASS four expedition zones, gaze, blink, wing lift, rigid facial details, FX Light, private refill and cleanup")
