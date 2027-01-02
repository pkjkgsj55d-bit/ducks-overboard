-- Run the actual cove renderer. No server state, mocked positions and render clock.
VERBOSE=false
local p,r=addPlayer("Arrival",844,390,2)
r.CFrame=CFrame.new(0,9,-192)
local function go(n) for _=1,n do step(1/30) end end
local original=methods.BulkMoveTo
local calls=0
methods.BulkMoveTo=function(w,parts,poses,mode)
    calls+=1
    for _,v in ipairs(parts) do assert(v:IsDescendantOf(workspace),"animated while detached") end
    return original(w,parts,poses,mode)
end
local scriptObj=runScript("CaptainsCove",{player=p})
go(2)
local park=assert(workspace:FindFirstChild("CaptainsCove"))
local function count()
    local n=0
    for _,o in ipairs(park:GetDescendants()) do
        if o:IsA("BasePart") then
            n+=1
            assert(o.Anchored and not o.CanCollide and not o.CanQuery and not o.CanTouch and not o.CastShadow)
            local v=o.Position
            assert(v.Y>2.5 and v.Y<33 and v.Z< -100 and v.Z> -182,"out of harbor: "..o.Name)
            if o:IsDescendantOf(park.BlossomBeds) then
                assert(math.abs(v.X)-o.Size.X/2>6,"forward ribbon overlap")
                assert(math.abs(v.Z+164)-o.Size.Z/2>4,"crossing overlap")
                assert((v.X+12.6)^2+(v.Z+173.4)^2>3.7^2,"too near Barnaby")
            end
        end
    end
    return n
end
-- Actual generated support and existing planters, not a guessed map radius.
local deck,planters=nil,{}
for _,a in ipairs(HARBOR) do
    if a[1]=="MainSpawnHub" and a[2]=="GrandWalkable_003" then deck=a
    elseif a[1]=="MainSpawnHub" and a[2]:match("^Planter_") then table.insert(planters,a) end
end
assert(deck and deck[8]=="Cylinder" and deck[10] and deck[11],"actual spawn support missing")
local function onDeck(x,z)
    return (x-deck[5][1])^2+(z-deck[5][3])^2<=(deck[4][2]/2)^2
end
for _,o in ipairs(park.BlossomBeds:GetChildren()) do
    if o.Name=="Border" then
        local v,s=o.Position,o.Size
        for sx=-1,1,2 do for sz=-1,1,2 do
            assert(onDeck(v.X+sx*s.X/2,v.Z+sz*s.Z/2),"blossom bed over water")
        end end
        for _,a in ipairs(planters) do
            local dx=math.max(0,math.abs(v.X-a[5][1])-s.X/2)
            local dz=math.max(0,math.abs(v.Z-a[5][3])-s.Z/2)
            assert(dx*dx+dz*dz>(a[4][2]/2+.2)^2,"blossom bed overlaps authored planter")
        end
    elseif o.Name=="Stem" then
        assert(onDeck(o.Position.X,o.Position.Z),"tree trunk over water")
    end
end
local M=require("./MapExpansionPolicy")
local function fountainCount()
    local n=0
    for _,o in ipairs(park:GetDescendants()) do if o.Name=="FountainDrop" then
        n+=1
        assert(o.Position.X>=10.5 and o.Position.X<=39.5 and o.Position.Z>=-117.5 and o.Position.Z<=-113.5 and o.Position.Y>=3.5,"lagoon fountain bounds")
        for _,dx in {-.4,.4} do for _,dz in {-.4,.4} do
            assert(not M.onWalkable("starter",o.Position.X+dx,o.Position.Z+dz),"fountain into playable support")
        end end
    end end
    return n
end
assert(fountainCount()==12,"two fountain arcs")
local normal=count()
local duck=park.Skipper
local lowY,highY=math.huge,-math.huge
for i=1,270 do
    step(1/30)
    assert(fountainCount()==12)
    for _,v in ipairs(duck:GetChildren()) do
        assert(v.Position.X>10 and v.Position.X<41 and v.Position.Z< -101 and v.Position.Z> -132)
        if v.Name=="Salute" then lowY=math.min(lowY,v.Position.Y);highY=math.max(highY,v.Position.Y) end
    end
end
assert(normal<=200 and highY-lowY>1.5)
p:SetAttribute("LowFX",true);go(10)
local light=count()
assert(fountainCount()==0,"LowFX fountain hidden")
assert(light<normal and light<=135)
local before=calls
go(60);assert(before==calls,"light effects moved")
p:SetAttribute("MapZone","outer");go(12);assert(not park.Parent)
p:SetAttribute("LowFX",false);go(20);assert(before==calls)
p:SetAttribute("MapZone","starter");go(12);assert(park.Parent and count()==normal)
p:SetAttribute("SecretObbyActive",true);go(10);assert(not park.Parent)
p:SetAttribute("SecretObbyActive",false);go(12);assert(park.Parent)
r.CFrame=CFrame.new(400,9,-100);go(10);assert(not park.Parent)
r.CFrame=CFrame.new(0,9,-192);go(10);assert(park.Parent)
r.Parent=nil;go(12);assert(not park.Parent)
r.Parent=p.Character;go(12);assert(park.Parent)
p:SetAttribute("LowFX",true);go(10)
scriptObj.Destroying:Fire()
go(30);assert(not park.Parent and not workspace:FindFirstChild("CaptainsCove"))
print("PASS captain at spawn, 9s salute range",highY-lowY,"parts",normal,"light",light,"routes, conditional mounting, teardown")
