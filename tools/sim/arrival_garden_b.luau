-- Owner-selected B decoration on current exact authored Harbor geometry.
VERBOSE=false
local function check(ok,why) assert(ok,why) end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=g end

local M=require("./MapExpansionPolicy")
local p,r,body=addPlayer("ArrivalB",844,390,2)
p:SetAttribute("MapZone","starter")
p:SetAttribute("Moonlight",0) p:SetAttribute("Cloudy",0) p:SetAttribute("SkyPower",0)
r.CFrame=CFrame.new(0,9,-192)
local old=methods.BulkMoveTo
local calls=0
methods.BulkMoveTo=function(w,parts,poses,mode)
    calls+=1
    for _,q in pairs(parts) do check(q:IsDescendantOf(workspace),"detached move") end
    return old(w,parts,poses,mode)
end
local scriptRef=runScript("ArrivalGarden",{player=p})
local skipper=runScript("CaptainsCove",{player=p})
local function wait(n) for _=1,math.ceil(n*30) do step(1/30) end end
wait(.5)
local f=assert(workspace:FindFirstChild("ArrivalGarden"))
local c=assert(workspace:FindFirstChild("CaptainsCove"))
check(c:FindFirstChild("Skipper") and #c.BlossomBeds:GetChildren()==0,"sole skipper, garden ownership")
local count,lowCount=0,0
local function parts(g)
    if not g then return {} end
    local list={}
    for _,o in g:GetDescendants() do if o:IsA("BasePart") then table.insert(list,o) end end
    return list
end
local function geometry()
    local garden=f:FindFirstChild("Garden")
    for _,g in {garden,f:FindFirstChild("Extras")} do if g then for _,o in parts(g) do
        check(o.Anchored and not o.CanCollide and not o.CanQuery and not o.CanTouch and not o.CastShadow,"garden can interfere")
        local cf,s=o.CFrame,o.Size
        for _,x in {-s.X/2,s.X/2} do for _,y in {-s.Y/2,s.Y/2} do for _,z in {-s.Z/2,s.Z/2} do
            local v=(cf*CFrame.new(x,y,z)).Position
            check(math.abs(v.X)>6,"forward path obstructed "..o.Name)
            check(math.abs(v.Z+164)>4,"cross path obstructed "..o.Name)
            if v.Y<9.5 then
                check(M.onWalkable("starter",v.X,v.Z),"planted foot beyond authored deck "..o.Name)
                check(not(v.Z>-162 and v.X>-42 and v.X<-22),"Pier Challenge lane blocked")
                check(not(v.Z>-159 and(math.abs(v.X-100)<6 or math.abs(v.X+100)<6)),"bank entry blocked")
            end
        end end end
    end end end
end
geometry()
count=#parts(f)
check(count<=470 and count>=260,"normal garden budget "..count)
local fam=assert(f:FindFirstChild("Family"))
check(#parts(fam)==50,"five family ducks")
for _=1,180 do
    step(1/30)
    for _,q in parts(fam) do
        check(q.Position.X>20 and q.Position.X<37 and q.Position.Z>-180 and q.Position.Z<-170,"family leaves dedicated garden")
    end
end
geometry()
p:SetAttribute("Moonlight",1) wait(.3) check(not f:FindFirstChild("Rainbow"),"rainbow at night")
p:SetAttribute("Moonlight",0) p:SetAttribute("SkyPower",1) wait(.3) check(not f:FindFirstChild("Rainbow"),"rainbow during event")
p:SetAttribute("SkyPower",0) p:SetAttribute("Cloudy",1) wait(.3) check(not f:FindFirstChild("Rainbow"),"rainbow in thick clouds")
p:SetAttribute("Cloudy",0) wait(.3) check(f:FindFirstChild("Rainbow") and #parts(f.Rainbow)==72,"fair-weather rainbow")
p:SetAttribute("LowFX",true) wait(.5)
lowCount=#parts(f); check(lowCount<count and lowCount<=210 and not f:FindFirstChild("Family") and not f:FindFirstChild("Rainbow"),"LowFX budget "..lowCount)
local oldCalls=calls
wait(2) check(calls==oldCalls,"LowFX motion")
p:SetAttribute("LowFX",false) wait(.5) check(#parts(f)==count,"restore detail")
local source=nil
for _,q in groups.GrandRescueCoast:GetChildren() do if q.Name:match("^VistaWalkable_%d+$") then source=q end end
check(source,"authored vista support")
source.Parent=nil wait(.5) check(not f.Parent,"streamed source still visible")
source.Parent=groups.GrandRescueCoast wait(.5) check(f.Parent,"stream arrival")
p:SetAttribute("MapZone","outer") wait(.5) check(not f.Parent,"other zone")
p:SetAttribute("MapZone","starter") wait(.5) check(f.Parent,"return")
p:SetAttribute("SecretObbyActive",true) wait(.5) check(not f.Parent,"obby")
p:SetAttribute("SecretObbyActive",false) wait(.5) check(f.Parent,"obby exit")
body.Health=0 wait(.5) check(not f.Parent,"death")
body.Health=100 wait(.5) check(f.Parent,"respawn")
scriptRef.Destroying:Fire() skipper.Destroying:Fire() wait(.3)
check(not workspace:FindFirstChild("ArrivalGarden") and not workspace:FindFirstChild("CaptainsCove"),"cleanup")
print("PASS B arrival garden, budget",count,"normal",lowCount,"LowFX; exact route/plaza clearance, family, day/night sky, streams and teardown")
