-- Living background: gulls that glide and flap, shy crabs, and butterflies by the dune grass. Local, never collidable.
-- Everything is placed from Config.Lanes, so another map with lanes gets its own animals. Light effects turns it off.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local ball=Enum.PartType.Ball
local folder=Instance.new("Folder")
folder.Name="Wildlife"
folder.Parent=workspace
-- An animal is a list of parts, each resting in a named group that can turn on its own.
local function animal()
    return {parts={},rest={},group={},frames={},eyes={},shut=false}
end
local function piece(beast,group,color,size,at,shape)
    local p=Instance.new("Part")
    p.Name="Critter"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape==ball then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    end
    p.Material=Enum.Material.SmoothPlastic
    p.Color,p.Size,p.CFrame=color,size,at
    p.Parent=folder
    table.insert(beast.parts,p)
    table.insert(beast.rest,at)
    table.insert(beast.group,group)
    return p
end
local function eye(beast,group,size,at)
    local p=piece(beast,group,hex("162C48"),size,at,ball)
    table.insert(beast.eyes,{part=p,open=size})
end
local function draw(beast,groups)
    for i,g in ipairs(beast.group) do beast.frames[i]=groups[g]*beast.rest[i] end
    workspace:BulkMoveTo(beast.parts,beast.frames,Enum.BulkMoveMode.FireCFrameChanged)
end
local function blink(beast,t,seed)
    local span=2.8+seed%2
    local shut=(t+seed*3.1)%span<.14
    if shut==beast.shut then return end
    beast.shut=shut
    for _,e in ipairs(beast.eyes) do e.part.Size=if shut then V(e.open.X,e.open.Y*.14,e.open.Z) else e.open end
end

local gulls={}
for i=1,5 do
    local g=animal()
    piece(g,"body",hex("FFFFFF"),V(.85,.75,2.5),C(0,0,0),ball)
    piece(g,"body",hex("FFFFFF"),V(.66,.62,.72),C(0,.16,-1.35),ball)
    piece(g,"body",hex("F5A93B"),V(.17,.17,.5),C(0,.08,-1.82),ball)
    piece(g,"body",hex("EEF2F6"),V(.95,.08,.8),C(0,.05,1.35))
    for _,s in ipairs({-1,1}) do
        local side=if s<0 then "L" else "R"
        piece(g,"in"..side,hex("C3CEDA"),V(1.7,.1,.95),C(s*.85,0,0))
        piece(g,"out"..side,hex("AEBBCB"),V(1.8,.08,.66),C(s*.9,0,.1))
        piece(g,"out"..side,hex("33404F"),V(.45,.09,.5),C(s*1.95,0,.16))
    end
    gulls[i]={beast=g,radius=62+i*11,height=34+i*4.5,speed=(if i%2==0 then -1 else 1)*(.085+.01*i),phase=i*1.9}
end
local function fly(g,t)
    local f=t+g.phase*7
    local a=f*g.speed+g.phase
    local r=g.radius+9*sin(f*.13)
    local at=V(r*cos(a),g.height+4*sin(f*.21)+.5*sin(f*.9),r*sin(a))
    local way=if g.speed>0 then 1 else -1
    local ahead=V(-sin(a)*way,.10*cos(f*.21),cos(a)*way)
    -- Bank into the circle. Glide most of the time, with a few strong beats to climb.
    local cf=CFrame.lookAt(at,at+ahead)*A(0,0,way*-.24)
    local beat=math.clamp(sin(f*.55)*2.4-1.1,0,1)
    local up=.10+.05*sin(f*1.3)+beat*.55*sin(f*8.5)
    local tip=-.16+beat*.6*sin(f*8.5-1)
    local groups={body=cf}
    for _,s in ipairs({-1,1}) do
        local side=if s<0 then "L" else "R"
        local wing=cf*C(s*.28,.12,-.15)*A(0,0,s*up)
        groups["in"..side]=wing
        groups["out"..side]=wing*C(s*1.65,0,0)*A(0,-s*.22,s*tip)
    end
    draw(g.beast,groups)
end

local crabs,flutters={},{}
for index,lane in ipairs(Config.Lanes) do
    local function on(along,side,y) return V(lane.x*along-lane.z*side,y,lane.z*along+lane.x*side) end
    local crab=animal()
    local shell=hex("EF6A4C")
    piece(crab,"body",shell,V(1.05,.5,.78),C(0,.40,0),ball)
    for _,s in ipairs({-1,1}) do
        piece(crab,"body",shell,V(.08,.26,.08),C(s*.18,.68,-.22))
        eye(crab,"body",V(.17,.2,.17),C(s*.18,.86,-.24))
        piece(crab,if s<0 then "clawL" else "clawR",hex("F58A62"),V(.42,.3,.5),C(0,0,-.22),ball)
        for i=-1,1 do piece(crab,if (i+s)%2==0 then "stepA" else "stepB",hex("D4553B"),V(.5,.09,.1),C(s*.62,.2,i*.22)*A(0,0,-s*.6)) end
    end
    -- Along the sand, beside the walking line.
    crabs[index]={beast=crab,home=on(98,-7.5,Config.Floor+.05),across=V(-lane.z,0,lane.x),face=V(-lane.x,0,-lane.z),spot=0,goal=0,rest=index*1.5,seed=index*2.7}
    for i=1,2 do
        local b=animal()
        local tint=({hex("FFB52E"),hex("7FC8FF"),hex("FF8FB3"),hex("C79BFF")})[(index+i)%4+1]
        piece(b,"body",hex("3B3140"),V(.08,.08,.42),C(0,0,0),ball)
        piece(b,"L",tint,V(.42,.03,.46),C(-.22,0,-.02),ball)
        piece(b,"R",tint,V(.42,.03,.46),C(.22,0,-.02),ball)
        table.insert(flutters,{beast=b,home=on(94+(if i==1 then 9 else -4),if i==1 then 11 else -13,Config.Floor+2.1),phase=index*3.3+i*5.1})
    end
end
local random=Random.new()
local function scuttle(c,t,dt,eye3)
    local at=c.home+c.across*c.spot
    -- Shy: it runs from feet that come close, then settles down again.
    local gap=eye3-at
    if V(gap.X,0,gap.Z).Magnitude<7 and c.rest>.25 then
        c.goal=if gap:Dot(c.across)>0 then -5 else 5
        c.rest=0
    end
    c.rest-=dt
    local go=0
    if c.rest<=0 then
        local left=c.goal-c.spot
        go=math.clamp(left,-4.2*dt,4.2*dt)
        c.spot+=go
        if math.abs(left)<.05 then
            c.rest=2+3.5*random:NextNumber()
            c.goal=-5+10*random:NextNumber()
        end
    end
    local run=if math.abs(go)>1e-4 then 1 else 0
    at=c.home+c.across*c.spot+V(0,.05*run*math.abs(sin(t*22)),0)
    local cf=CFrame.lookAt(at,at+c.face)
    local wave=if run==0 then math.max(0,sin(t*.9+c.seed))*.5*sin(t*7) else 0
    draw(c.beast,{body=cf,stepA=cf*C(0,.07*run*math.max(0,sin(t*22)),0),stepB=cf*C(0,.07*run*math.max(0,-sin(t*22)),0),
        clawL=cf*C(-.56,.44,-.42)*A(.3+wave,.3,0),clawR=cf*C(.56,.44,-.42)*A(.3-wave,-.3,0)})
    blink(c.beast,t,c.seed)
end
local function flit(b,t)
    local f=t*.55+b.phase
    local at=b.home+V(2.6*sin(f)+.9*sin(f*2.7),.7*sin(f*1.9)+.22*sin(t*9+b.phase),2.6*cos(f*.8)+.8*sin(f*3.1))
    local cf=C(at)*A(.2,f*1.3+.6*sin(f*2),0)
    local flap=.25+.95*math.abs(sin(t*11+b.phase))
    draw(b.beast,{body=cf,L=cf*A(0,0,-flap),R=cf*A(0,0,flap)})
end
local since,shown=0,true
Run.Heartbeat:Connect(function(dt)
    since+=dt
    if since<1/30 then return end
    local step=math.min(since,.1)
    since=0
    local zone=player:GetAttribute("MapZone")
    local on=player:GetAttribute("LowFX")~=true and (not zone or zone=="starter" or zone=="outer")
    if on~=shown then
        shown=on
        folder.Parent=if on then workspace else nil
    end
    if not on then return end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local eye3=if root then root.Position else Vector3.zero
    local t=workspace:GetServerTimeNow()%100000
    for _,g in ipairs(gulls) do fly(g,t) end
    -- Far animals rest where they are. Each is placed once first, so none waits at the map's center.
    for _,c in ipairs(crabs) do if not c.placed or (c.home-eye3).Magnitude<75 then c.placed=true scuttle(c,t,step,eye3) end end
    for _,b in ipairs(flutters) do if not b.placed or (b.home-eye3).Magnitude<55 then b.placed=true flit(b,t) end end
end)
