-- Actual source waiting duck renderer, authored map/decor and portal LOD.
-- This is a visual fixture; server authority is exercised by multiplayer_supply.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) assert(ok,why) end
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local groups={}
for _,h in HARBOR do
    local g=groups[h[1]]
    if not g then g=Instance.new("Model");g.Name=h[1];g.Parent=harbor;groups[h[1]]=g end
    local p=Instance.new(h[3]);p.Name=h[2];p.Size=Vector3.new(unpack(h[4]))
    p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13];p.Parent=g
end
for _,name in ipairs({"MapExpansionPolicy"}) do
    if not shared:FindFirstChild(name) then local h=make("Folder");h.Name=name;h.Parent=shared;data[h].mod=name end
end
local C=loadstring(SRC.Config)()
local p,r=addPlayer("Supply",844,390,2)
local peer,pr=addPlayer("Peer",844,390,2)
p:SetAttribute("Taken",string.rep("0",#C.Spots));p:SetAttribute("MapZone","starter")
peer:SetAttribute("MapZone","starter")
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow())
local ctx={player=p}
runScript("Cozy",ctx);runScript("Beaches",ctx)
local parent={}
function parent:WaitForChild(n) assert(n=="FlockParade" and SRC[n]);return {__mod=n,Parent=self} end
local f=assert(loadstring(SRC.Ocean));setfenv(f,envFor(ctx,"Ocean",{Parent=parent,Destroying=signal()}))
local O=f()
context=ctx;O.start(C,p,workspace:GetServerTimeNow());context=nil
local surf=workspace.LocalSurf
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function extraCounts()
    local owned,visible=0,0
    for obj,d in pairs(raw) do
        if d.attr.SupplyExtraSpot and not d.dead then
            owned+=1
            if obj.Parent==surf then visible+=1 end
        end
    end
    return owned,visible
end
local function exactVisibleAtBank(low)
    local taken=p:GetAttribute("Taken")
    local expected=C.nearest(C.Spots,0,0,if low then 58 else 95,if low then 14 else 36,function(i)
        local state=taken:sub(i,i)
        return i>C.CoreSpotCount and state~="1" and state~="2"
    end)
    local got={}
    for obj,d in pairs(raw) do
        if d.attr.SupplyExtraSpot and not d.dead and obj.Parent==surf then
            got[d.attr.SupplyExtraSpot]=true
        end
    end
    local n=0
    for _ in pairs(got) do n+=1 end
    check(n==#expected,"exact new nearby model count at bank")
    for _,id in ipairs(expected) do check(got[id],"missing exact nearby model "..id) end
    return n,got
end
wait(.5)
local first,visible=extraCounts()
local expected=exactVisibleAtBank(false)
check(first>0 and visible==first and first==expected and first<=36,"normal exact nearby extras bounded at bank")
p:SetAttribute("LowFX",true);wait(.3)
local owned,low=extraCounts()
check(owned==low and low==exactVisibleAtBank(true) and low<=14 and low<visible,"LowFX exact bounded nearby extras")
p:SetAttribute("LowFX",false);wait(.3)
local old=created;wait(.5)
check(created==old,"stationary extra renderer does not allocate")
p:SetAttribute("Taken",string.rep("0",24).."1"..string.rep("0",#C.Spots-25));wait(.15)
local _,after=extraCounts()
local expectedAfter,setAfter=exactVisibleAtBank(false)
check(after==expectedAfter and not setAfter[25],"personal refilling extra hides, next nearest may replace at cap")
p:SetAttribute("Taken",string.rep("0",#C.Spots));wait(.15)
local _,restored=extraCounts();local expectedRestored,setRestored=exactVisibleAtBank(false);check(restored==visible and restored==expectedRestored and setRestored[25],"private refill visual restored")
-- Test remote portal presentation with a mirrored flock (fixture only; server
-- independently enforces bank-before-transit and 24 maximum).
local flock={};for i=1,120 do flock[i]="1" end
p:SetAttribute("Flock",table.concat(flock,","));peer:SetAttribute("Flock","2,2,2,2")
p:SetAttribute("MapZone","stormglass");peer:SetAttribute("MapZone","stormglass")
r.CFrame=CFrame.new(1680,9,1200);pr.CFrame=CFrame.new(1687,9,1200);wait(.3)
local n,v=extraCounts();check(n==0 and v==0,"portal destroys extra starter duck cache")
check(#surf:GetChildren()==27,"24 representative local +3 remote, no starter wave/marker/lagoon remnants")
check(r["Flock overflow"]["Actual flock count"].Text=="120 ducks  /  +96 more","actual 120 shown with normal visual budget")
local overflow=r["Flock overflow"]["Actual flock count"]
local overflowRim=assert(overflow:FindFirstChild("HarborLabelRim"))
check(overflow.Font==Enum.Font.FredokaOne and overflow.TextStrokeTransparency==.12 and overflowRim.Thickness==2 and overflowRim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border,"actual overflow style")
check(r["Flock overflow"].AlwaysOnTop and r["Flock overflow"].MaxDistance==70,"actual overflow visibility")
p:SetAttribute("LowFX",true);wait(.2)
check(#surf:GetChildren()==13,"LowFX keeps 12 representative local +1 remote only")
check(r["Flock overflow"]["Actual flock count"].Text=="120 ducks  /  +108 more","actual 120 shown with LowFX budget")
local stable=created;wait(.5);check(created==stable,"stationary remote flock has no new allocations")
p:SetAttribute("Flock","");peer:SetAttribute("Flock","");p:SetAttribute("MapZone","starter");peer:SetAttribute("MapZone","starter")
r.CFrame=CFrame.new(0,9,0);pr.CFrame=CFrame.new(0,9,0);p:SetAttribute("LowFX",false);wait(.3)
local own,again=extraCounts();check(own==first and again==visible,"return rebuild exact waiting duck density")
check(not r:FindFirstChild("Flock overflow"),"bank/departure destroys overflow indicator")

-- Full actual authored dry support plus clearance against current local
-- beach/Cozy geometry. Visual assertions never grant or move server ducks.
local function supported(x,z)
    for _,part in ipairs(harbor:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide and part.CanQuery then
            local localAt=part.CFrame:Inverse()*CFrame.new(x,6,z)
            local size=part.Size
            if part.Shape==Enum.PartType.Cylinder then
                if math.abs(localAt.X)<=size.X/2+.01 and (localAt.Y/(size.Y/2))^2+(localAt.Z/(size.Z/2))^2<=1.0001 then return true end
            elseif math.abs(localAt.X)<=size.X/2+.01 and math.abs(localAt.Y)<=size.Y/2+.01 and math.abs(localAt.Z)<=size.Z/2+.01 then
                return true
            end
        end
    end
    return false
end
for lane,d in ipairs(C.Lanes) do
    r.CFrame=CFrame.new(d.x*94,9,d.z*94);wait(.6)
    for sample=1,24 do
        for i,s in ipairs(C.Spots) do
            if i>C.CoreSpotCount and i<=C.LegacySpotCount and s.lane==lane then
                check(supported(s.x,s.z),"authored dry center "..i)
                for a=0,7 do
                    local angle=a*math.pi/4
                    check(supported(s.x+1.25*math.cos(angle),s.z+1.25*math.sin(angle)),"authored dry duck footprint "..i)
                end
                for _,folder in ipairs({harbor,workspace.CozyHarbor,workspace.Beaches}) do
                    if folder then for _,part in ipairs(folder:GetDescendants()) do
                        if part:IsA("BasePart") and part.Transparency<1 then
                            local c,size=part.CFrame,part.Size
                            local hx=(math.abs(c.r[1])*size.X+math.abs(c.r[2])*size.Y+math.abs(c.r[3])*size.Z)/2
                            local hy=(math.abs(c.r[4])*size.X+math.abs(c.r[5])*size.Y+math.abs(c.r[6])*size.Z)/2
                            local hz=(math.abs(c.r[7])*size.X+math.abs(c.r[8])*size.Y+math.abs(c.r[9])*size.Z)/2
                            check(c.Y+hy<=6.2 or c.Y-hy>=8.8 or math.abs(c.X-s.x)>=hx+1.25 or math.abs(c.Z-s.z)>=hz+1.25,
                                "visual duck clearance "..lane.."/"..i.." "..part.Name)
                        end
                    end end
                end
            end
        end
        wait(.25)
    end
end
-- Exercise the 16 newly authored resource cells as presentation only.
-- Real movement/banking and generated deck clearance is a distinct fixture.
local L=require("./RescueCellLayout")
for _,cell in ipairs(L.StarterCells) do
    r.CFrame=CFrame.new(cell.x,9,cell.z);wait(.2)
    local own,n=extraCounts()
    check(own==n and n==36,"normal starter waiting budget "..cell.id)
    p:SetAttribute("LowFX",true);wait(.2)
    local lowOwn,lowN=extraCounts()
    check(lowOwn==lowN and lowN==14,"LowFX starter waiting budget "..cell.id)
    local stationary=created;wait(.3);check(created==stationary,"stationary cell creates nothing")
    p:SetAttribute("LowFX",false)
end
for _,name in ipairs({"OuterRescueRoute","StormglassRescueRoute"}) do
    if not shared:FindFirstChild(name) then local h=make("Folder");h.Name=name;h.Parent=shared;data[h].mod=name end
end
runScript("OuterRescue",ctx)
p:SetAttribute("MapZone","outer");p:SetAttribute("OuterTaken",string.rep("0",279))
local function outerCount()
    local f=workspace:FindFirstChild("LocalOuterRescue")
    local n=0
    if f then for _,m in ipairs(f:GetChildren()) do if m:GetAttribute("RescueVisualSite") then n+=1 end end end
    return n
end
local O=require("./OuterRescueRoute")
for _,cell in ipairs(L.OuterCells) do
    r.CFrame=CFrame.new(cell.x,9,cell.z);wait(.3)
    local expected=C.nearest(O.Spots,cell.x,cell.z,110,36,function() return true end)
    check(outerCount()==#expected and #expected>10,"outer waiting count "..cell.id)
    p:SetAttribute("LowFX",true);wait(.3)
    local expectedLow=C.nearest(O.Spots,cell.x,cell.z,65,14,function() return true end)
    check(outerCount()==#expectedLow,"outer LowFX budget "..cell.id)
    local stationary=created;wait(.4);check(created==stationary,"stationary outer creates nothing")
    p:SetAttribute("LowFX",false)
end
p:SetAttribute("MapZone","stormglass");r.CFrame=CFrame.new(1680,9,1200);wait(.3)
check(not workspace:FindFirstChild("LocalOuterRescue"),"outer portal removes all waiting art")
print("PASS 16 expanded cells nearby dry-site presentation; normal36/LowFX14, exact private bits, no stationary allocations; true 120 flock overflow")
print("PASS actual authored 23 additional dry duck footprints + current four beaches/Cozy visual clearance; normal",visible,"LowFX",low,"portal 24+3, cleanup")
