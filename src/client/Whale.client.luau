-- A whale and her calf swim past the start and the Outer Harbor islands. She blows, leaps once on every pass with a duckling
-- on her back. Local looks only, far outside every deck, and everyone sees the same pass.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local hex=Color3.fromHex
local Sea=2 -- where the water's surface looks to be
local Every,Pass=75,56 -- seconds from one pass to the next, and how long a pass takes
-- Where a pass runs, from one end to the other. Even passes swim the other way, or along the other side.
local routes={
    starter={{V(-145,0,-292),V(145,0,-292)},{V(145,0,-292),V(-145,0,-292)}},
    outer={{V(315,0,635),V(315,0,1060)},{V(-315,0,1060),V(-315,0,635)}},
}
local root=Instance.new("Folder")
root.Name="Whale"
local function piece(color,size,clear)
    local p=Instance.new("Part")
    p.Name="Whale"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material,p.Color,p.Size,p.Transparency=Enum.Material.SmoothPlastic,color,size,clear or 0
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    p.CFrame=C(0,-60,0)
    p.Parent=root
    return p
end
local parts,frames={},{}
local function own(p) table.insert(parts,p) table.insert(frames,p.CFrame) return #parts end
local white,ink,gold,orange=hex("FFFFFF"),hex("16304A"),hex("FFD94A"),hex("FF9A2E")
-- She faces -Z. u is the size.
local function whale(u,back,belly,rider)
    local w={u=u,pieces={},eyes={},shut=false}
    local function add(color,size,at,onBack)
        local i=own(piece(color,size*u))
        table.insert(w.pieces,{i=i,at=C(at.Position*u)*at.Rotation,z=at.Position.Z,rider=onBack})
        return i
    end
    add(back,V(11,9,23),C(0,0,0))
    add(back,V(10.2,8.4,14),C(0,.3,-7.5))
    add(belly,V(9.6,6.8,21),C(0,-1.55,-3.4))
    add(back,V(6.6,5.2,15),C(0,.7,12))
    add(back,V(3.4,2.8,10),C(0,1.3,19))
    for s=-1,1,2 do
        add(back,V(7.4,.9,4.2),C(s*3.1,1.7,24.4)*A(0,-s*.55,0))
        add(back,V(7.6,.9,3.6),C(s*6.9,-1.7,-3)*A(0,-s*.35,-s*.35))
        local eye=add(ink,V(.9,1.25,1.05),C(s*4.75,.3,-10.3))
        table.insert(w.eyes,{part=parts[eye],size=V(.9,1.25,1.05)*u})
        add(white,V(.35,.45,.4),C(s*5.1,.68,-10.6))
        add(hex("FF9EB5"),V(.7,1,1.5),C(s*4.7,-1.1,-9.8))
        add(back:Lerp(white,.35),V(1.6,.6,2.4),C(s*2.2,4.1,3.5))
    end
    add(back:Lerp(white,.35),V(2,.6,2.8),C(.4,4.35,-2.5))
    if rider then
        local function duck(color,size,at) add(color,size,at,true) end
        duck(gold,V(2.5,2,3.1),C(0,5.4,.2))
        duck(gold,V(1.9,1.85,1.9),C(0,7,-.9))
        duck(orange,V(1,.35,.9),C(0,6.8,-1.95))
        duck(ink,V(.3,.42,.25),C(-.5,7.25,-1.68))
        duck(ink,V(.3,.42,.25),C(.5,7.25,-1.68))
        duck(white,V(1.6,.75,1.6),C(0,7.95,-.85))
        duck(hex("21406E"),V(1.72,.3,1.72),C(0,7.7,-.85))
    end
    return w
end
local mother=whale(1.35,hex("4D93D9"),hex("EAF7FF"),true)
local calf=whale(.58,hex("7DB9EE"),hex("F4FBFF"),false)
local blow,spray,wake={},{},{}
for _=1,16 do table.insert(blow,own(piece(hex("E6F9FF"),V(1.1,1.1,1.1),.15))) end
for _=1,20 do table.insert(spray,own(piece(white,V(1.7,1.7,1.7),.1))) end
for _=1,6 do table.insert(wake,own(piece(white,V(5.5,.35,3),.35))) end
local far=C(0,-60,0)
-- Her path: k runs 0 to 1 along a pass. Under water at both ends, up in between, and one leap in the middle.
local Leap=2.8
local function pose(line,t)
    local k=t/Pass
    local way=(line[2]-line[1])
    local dir=way.Unit
    local side=V(-dir.Z,0,dir.X)
    local sway=7*sin(k*2*pi)
    local heading=dir+side*(7*2*pi*cos(k*2*pi)/way.Magnitude)
    local under=math.clamp(math.min(t,Pass-t)/5,0,1)
    under=under*under*(3-2*under)
    local leap=(t-(Pass-Leap)/2)/Leap
    local y,pitch=Sea-19+20*under+.5*sin(t*.9),.04*sin(t*.9+1)
    local jump=nil
    if leap>0 and leap<1 then
        jump=leap
        y+=18*sin(pi*leap)
        pitch=.75*cos(pi*leap)
    elseif leap>-.5 and leap<=0 then
        y-=7*sin(pi*(leap+.5)*2)*.6 -- she sinks a little first
    elseif leap>=1 and leap<1.8 then
        y-=7*sin(pi*(leap-1)/.8)*.6
    end
    local at=line[1]+way*k+side*sway+V(0,y,0)
    return CFrame.lookAt(at,at+heading)*A(pitch,0,0),jump
end
local function draw(w,at,t,hop)
    local u=w.u
    for _,q in ipairs(w.pieces) do
        local beat=if q.z>6 then sin(t*2.1-q.z*.09)*(q.z-6)*.11*u else 0
        frames[q.i]=at*C(0,beat+(if q.rider then hop else 0),0)*q.at
    end
end
local function blink(w,shut)
    if w.shut==shut then return end
    w.shut=shut
    for _,e in ipairs(w.eyes) do e.part.Size=if shut then V(e.size.X,e.size.Y*.14,e.size.Z*1.05) else e.size end
end
local due=0
local function hide()
    if root.Parent then root.Parent=nil end
end
local beat=Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<due and due-t<1 then return end
    due=t+1/30
    local zone=player:GetAttribute("MapZone") or "starter"
    local lines=routes[zone]
    local me=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    local pg=player:FindFirstChildOfClass("PlayerGui")
    local loading=pg and (pg:FindFirstChild("PortalTravel") or pg:FindFirstChild("HarborLoading"))
    local time=t%Every
    if not lines or not me or not humanoid or humanoid.Health<=0 or loading or time>=Pass or player:GetAttribute("LowFX")==true or player:GetAttribute("SecretObbyActive")==true then hide() return end
    local line=lines[math.floor(t/Every)%2+1]
    local at,jump=pose(line,time)
    if (at.Position-me.Position).Magnitude>520 then hide() return end
    if not root.Parent then root.Parent=workspace end -- first: bulk moves only reach parts that are in the world
    draw(mother,at,t,if jump then 3.4*sin(pi*jump) else .25*abs(sin(t*2.2)))
    -- The calf follows at her side, a moment later, with a smaller leap of its own.
    local late,hop=pose(line,math.max(0,time-1.7))
    local beside=late*C(15,0,12)
    draw(calf,C(0,if hop then -5*sin(pi*hop) else .9+.4*sin(t*1.7),0)*beside,t+1,0)
    blink(mother,t%4.3<.16) blink(calf,(t+1.9)%3.6<.14)
    -- She blows every eleven seconds while she is up.
    local since=if not jump and time>7 and time<Pass-7 then (time-7)%11 else 9
    local hole=(at*C(0,6.2,-7)).Position
    for i,p in ipairs(blow) do
        local age=since-(i%8)*.07
        if age>0 and age<1.5 then
            local a=i*2.4
            frames[p]=C(hole+V(cos(a)*(.6+2.6*age),13*age-10*age*age,sin(a)*(.6+2.6*age)))
        else frames[p]=far end
    end
    -- Out of the water and back in: a ring of spray.
    local into=(time-(Pass-Leap)/2)/Leap
    local ring=if into>=.05 and into<.6 then (into-.05)*Leap elseif into>=.92 and into<1.6 then (into-.92)*Leap else nil
    for i,p in ipairs(spray) do
        if ring then
            local a=i*pi/10
            local out=8+(7+3*(i%3))*ring
            local y=Sea+(11+4*(i%4))*ring-9.5*ring*ring
            frames[p]=if y>Sea-1 then C(at.Position.X+out*cos(a),y,at.Position.Z+out*sin(a)) else far
        else frames[p]=far end
    end
    for i,p in ipairs(wake) do
        if jump or at.Position.Y<Sea-6 then frames[p]=far
        else
            local s=if i%2==0 then 1 else -1
            local spot=(at*C(s*(6.6+i*1.1),0,-9+i*6.5)).Position
            frames[p]=C(spot.X,Sea+.35+.12*sin(t*2+i),spot.Z)*A(0,i*.5,0)
        end
    end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end)
script.Destroying:Connect(function()
    beat:Disconnect() root:Destroy()
end)
