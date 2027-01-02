-- Actual OuterRescue renderer lifecycle fixture. Pure presentation only;
-- no server pickups, grants, client-side authority or native FPS assertions.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","OuterRescueRoute","StormglassRescueRoute"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=require("./Config")
local M=require("./MapExpansionPolicy")
local O=require("./OuterRescueRoute")
local S=require("./StormglassRescueRoute")
local p,r=addPlayer("Nearest",844,390,2)
local a,b=M.RescueCells.OuterCells[1],M.RescueCells.OuterCells[8]
local function position(x,z) r.CFrame=CFrame.new(x,9,z) end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function check(ok,why) assert(ok,"OUTER RESCUE POOL: "..why.." @"..clock) end
local function parts(m)
    for _,d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then
        check(d.Anchored and not d.CanCollide and not d.CanQuery and not d.CanTouch,"cosmetic part authority")
    end end
end
local function modelObjects()
    local all={}
    for m,d in pairs(raw) do
        if d.cls=="Model" and not d.dead and (m.Name:find(" - outer rescue",1,true) or m.Name:find(" - Stormglass rescue",1,true)) then all[m]=true end
    end
    return all
end
local function active(zone)
    local f=workspace:FindFirstChild(if zone=="outer" then "LocalOuterRescue" else "LocalStormglassRescue")
    local ids={}
    if f then for _,m in ipairs(f:GetChildren()) do
        if m:IsA("Model") then
            local id=m:GetAttribute("RescueVisualSite")
            check(type(id)=="number" and not ids[id],"exact unique visible site attribute")
            ids[id]=m
        end
    end end
    return ids,f
end
local function expected(zone,low)
    local route=if zone=="outer" then O else S
    local bits=p:GetAttribute(if zone=="outer" then "OuterTaken" else "StormTaken")
    return C.nearest(route.Spots,r.Position.X,r.Position.Z,if low then 65 else 110,if low then 14 else 36,
        function(i)return bits:sub(i,i)=="0" end)
end
local function validate(zone,low,complete,prefix)
    local route=if zone=="outer" then O else S
    local ids,f=active(zone)
    check(f~=nil,"actual visible zone root")
    local gui=f["Bank sign anchor"]:FindFirstChildOfClass("BillboardGui")
    local label=gui:FindFirstChildOfClass("TextLabel")
    local rim=label:FindFirstChild("HarborLabelRim")
    check(gui.Name==(if zone=="outer" then "Outer Bank" else "Stormglass Bank") and gui.MaxDistance==110 and not gui.AlwaysOnTop,"existing bank visibility")
    check(label.Text==(if zone=="outer" then "BANK FLOCK HERE" else "CITADEL BANK") and label.Font==Enum.Font.FredokaOne and label.TextScaled and label.TextStrokeTransparency==.12,"bank label actual text and bold halo")
    check(rim and rim.Thickness==2 and rim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border,"bank label exactly one rim")
    local wanted=expected(zone,low)
    local set={}
    for i,id in ipairs(wanted) do set[id]=i end
    local n=0
    for id,m in pairs(ids) do
        n+=1
        local s=route.Spots[id]
        check(set[id]~=nil and s~=nil,"visible model outside exact nearest selection")
        check(m.Name==C.Birds[s.kind].name..(if zone=="outer" then " - outer rescue" else " - Stormglass rescue"),"reused species identity")
        local body=m:FindFirstChild("Body")
        check(body and (Vector3.new(body.Position.X,0,body.Position.Z)-Vector3.new(s.x,0,s.z)).Magnitude<.18,"reused model correct site pivot "..id)
        local bank=(s.cell and M.outerCell(s.x,s.z)) or M.Zones[zone]
        local approach=Vector3.new(bank.x-s.x,0,bank.z-s.z).Unit
        check((body.CFrame.LookVector-approach).Magnitude<=.3,"face the correct bank after reuse")
        if low then check(math.abs(body.Position.Y-6.95)<1e-5,"LowFX settled exact floor, not frozen normal bob "..id.." at "..body.Position.Y)
        else check(body.Position.Y>=6.95 and body.Position.Y<=7.15,"normal bounded bob") end
        check((m:FindFirstChild("Stormglass crest")~=nil)==(zone=="stormglass"),"zone-specific crest not leaked")
        parts(m)
    end
    check(n<= (if low then 14 else 36),"active budget")
    if complete then check(n==#wanted,"eventual exact nearest models") end
    if prefix then
        for i=1,n do check(ids[wanted[i]]~=nil,"cold nearest-first prefix") end
    end
    local parked=0
    for m in pairs(modelObjects()) do
        if m.Parent==nil then parked+=1;check(m:GetAttribute("RescueVisualSite")==nil,"hidden pooled model retained stale site attribute") end
    end
    check(parked<=48,"bounded spare species pool")
    return ids,n
end
p:SetAttribute("MapZone","outer");p:SetAttribute("OuterTaken",string.rep("0",#O.Spots));p:SetAttribute("LowFX",false)
position(a.x,a.z)
local obj=runScript("OuterRescue",{player=p})
wait(1/30)
local _,cold=validate("outer",false,false,true)
check(cold>0 and cold<=10,"first tick builds at most 10 nearest")
wait(.9)
local original=validate("outer",false,true,false)
local before=created
local atBank=bulk or 0
wait(.4)
check((bulk or 0)==atBank and created==before,"distant flock stays still at the bank")
-- LowFX must settle existing models exactly once, not freeze mid-bob.
p:SetAttribute("LowFX",true);wait(.15);validate("outer",true,true,false)
local settled,poses=pivots or 0,bulk or 0;wait(.4)
check((pivots or 0)==settled and (bulk or 0)==poses,"stationary LowFX keeps zero transform writes")
p:SetAttribute("LowFX",false);wait(.9)
validate("outer",false,true,false)
check(created==before,"warm mode transition reuses parked models")
position(a.x+36,a.z+36);wait(.9)
validate("outer",false,true,false)
before=created
-- Poses reuse the same models. The renderer has one update at most per
-- simulation frame, and only the closest eight sites may move after settling.
local peak=0
for _=1,30 do
    local start=bulk or 0
    step(1/30)
    peak=math.max(peak,(bulk or 0)-start)
end
check(peak==3 and created==before,"only three ducks within the animation radius")
print("PASS dense cell peak moving rigs",peak)
local animated=bulk or 0
p:SetAttribute("LowFX",true);wait(.16);validate("outer",true,true,false)
local stopped=bulk or 0
check(stopped-animated==3,"settle each moving bird once")
wait(.4);check((bulk or 0)==stopped,"no repeat poses in Light FX")
p:SetAttribute("LowFX",false);wait(.9)
validate("outer",false,true,false)
-- Move nearest set within the same island, then switch distant islands;
-- the visible IDs, species and positions must always track actual catalog.
position(a.x+65,a.z+28);wait(.15);validate("outer",false,false,false);wait(.9)
validate("outer",false,true,false)
local old=modelObjects()
position(b.x,b.z);wait(.15);validate("outer",false,false,false);wait(.9)
local newly=validate("outer",false,true,false)
local reused=0
for _,m in pairs(newly) do if old[m] then reused+=1 end end
check(reused>0,"model identities reused across same species sites")
for i=1,8 do
    local low=i%2==1
    p:SetAttribute("LowFX",low);wait(.15)
    validate("outer",low,low,false)
end
p:SetAttribute("LowFX",false);wait(.9)
local ids=validate("outer",false,true,false)
local picked=next(ids)
local bits=p:GetAttribute("OuterTaken")
p:SetAttribute("OuterTaken",bits:sub(1,picked-1).."2"..bits:sub(picked+1))
wait(.9)
local after=validate("outer",false,true,false)
check(not after[picked],"taken site never visible")
local oldOuter=modelObjects()
-- Zone-specific cleanup must destroy both active and spare models.
p:SetAttribute("MapZone","stormglass")
p:SetAttribute("StormTaken",string.rep("0",#S.Spots))
position(M.Zones.stormglass.x,M.Zones.stormglass.z-145);wait(.9)
validate("stormglass",false,true,false)
check(not workspace:FindFirstChild("LocalOuterRescue"),"outer zone folder gone")
for m in pairs(oldOuter) do check(raw[m].dead,"old zone's active/spare model survived") end
p:SetAttribute("LowFX",true);wait(.15);validate("stormglass",true,true,false)
p:SetAttribute("MapZone","starter");wait(.15)
check(not workspace:FindFirstChild("LocalStormglassRescue") and not next(modelObjects()),"all zone models destroyed leaving remote")
-- Reentry starts with clean new models; script Destroying disconnects updates.
p:SetAttribute("MapZone","outer");p:SetAttribute("LowFX",false);position(a.x,a.z);wait(.9)
validate("outer",false,true,false)
obj.Destroying:Fire();wait(.1)
check(not workspace:FindFirstChild("LocalOuterRescue") and not next(modelObjects()),"script destruction cleans whole pool")
local count=created;wait(.6);check(created==count,"no allocation after destruction")
print("PASS exact nearest cold prefix, mode settlement, zero LowFX writes, moving/reused species, private taken, full pool cleanup; reused",reused)
-- Real themed Golden art follows the authoritative epoch/site and personal bits.
p:SetAttribute("FirstRescueZone","outer")
local epoch=workspace:GetServerTimeNow()-C.GoldFirst
Rep.Dock:SetAttribute("Epoch",epoch)
local gid,_,seq=O.golden(C.GoldFirst)
local gi=gid-O.StartId
local site=O.Spots[gi]
p:SetAttribute("MapZone","outer");p:SetAttribute("LowFX",true)
p:SetAttribute("OuterTaken",string.rep("2",gi-1).."1"..string.rep("2",#O.Spots-gi))
position(site.x,site.z)
local objGold=runScript("OuterRescue",{player=p});wait(.9)
local ids=active("outer")
local golden=assert(ids[gi],"Golden visual missing during ordinary cooldown")
check(golden:GetAttribute("GoldenRescue")==true and golden:FindFirstChild("Head"):FindFirstChildOfClass("BillboardGui"),"actual Golden label and model")
local tint=Color3.fromHex("FFC21A");local coat=golden.Body.Color
check(coat.R==tint.R and coat.G==tint.G and coat.B==tint.B,"actual Golden coat")
p:SetAttribute("GoldDone",seq);wait(.3)
check(raw[golden].dead and not active("outer")[gi],"claimed Golden model still visible")
p:SetAttribute("GoldDone",0)
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow()-C.GoldFirst-C.GoldStay)
wait(.3);check(not active("outer")[gi],"expired Golden still visible")
objGold.Destroying:Fire();wait(.1)
print("PASS authoritative Golden schedule/cooldown, LowFX label, claimed and expiry cleanup")
local later=runScript("LaterRescue",{player=p})
for _,id in ipairs({"embervault","aurora"}) do
    p:SetAttribute("MapZone",id);position(M.Zones[id].x,M.Zones[id].z);wait(.2)
    local f=assert(workspace:FindFirstChild("LocalLaterRescue"))
    local gui=f["Bank sign anchor"]["Later District Bank"]
    local label=gui:FindFirstChildOfClass("TextLabel")
    local rim=assert(label:FindFirstChild("HarborLabelRim"))
    local tint=Color3.fromHex(if id=="embervault" then "FFBB66" else "9CE8F8")
    check(gui.MaxDistance==120 and not gui.AlwaysOnTop and label.Text=="BANK FLOCK HERE","actual later bank visibility and text")
    check(label.Font==Enum.Font.FredokaOne and label.TextStrokeTransparency==.12 and label.TextScaled and rim.Thickness==2 and rim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border,"actual later bank style")
    check(label.TextColor3.R==tint.R and label.TextColor3.G==tint.G and label.TextColor3.B==tint.B and rim.Color.R==tint.R and rim.Color.G==tint.G and rim.Color.B==tint.B,"actual distinct zone colors")
    p:SetAttribute("LowFX",true);wait(.2)
    check(workspace.LocalLaterRescue==f and label.Parent==gui,"LowFX exact same later bank label")
    p:SetAttribute("MapZone","starter");wait(.2);check(not workspace:FindFirstChild("LocalLaterRescue"),"later label removed on exit")
end
later.Destroying:Fire();wait(.1)
print("PASS actual two later district label styles, unchanged semantic hues and visibility, LowFX/reentry/exit")
