-- Later-world giant duck landmarks. Local visuals only, offshore and noncolliding.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local G=require(Shared:WaitForChild("Giants"))
local M=require(Shared:WaitForChild("MapExpansionPolicy"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local smooth,neon,glass=Enum.Material.SmoothPlastic,Enum.Material.Neon,Enum.Material.Glass
local function build(g)
    local model=Instance.new("Model")
    model.Name="Giant duck"
    local rig={model=model,parts={},rest={},eyes={},halo={}}
    local u=g.size/10 -- everything below is drawn on a duck ten units wide
    local function piece(color,size,at,round,material,clear)
        local p=Instance.new("Part")
        p.Name="Giant"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material,p.Color,p.Size=material or smooth,color,size*u
        p.Transparency=clear or 0
        if round then
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Parent=p
        end
        p.Parent=model
        table.insert(rig.parts,p)
        table.insert(rig.rest,C(at.Position*u)*at.Rotation)
        return #rig.parts
    end
    local body,wing,beak,trim=hex(g.body),hex(g.wing),hex(g.beak),hex(g.trim)
    local dark=hex("22243A")
    -- It faces +Z.
    piece(body,V(10,7,13),C(0,2.4,-1),true)
    piece(body:Lerp(Color3.new(1,1,1),.25),V(7.6,5.4,8),C(0,2.5,2.4),true)
    piece(body,V(3.6,2.6,4.4),C(0,5,-7)*A(.7,0,0),true)
    piece(body,V(4.6,5,4.6),C(0,6.2,3),true)
    piece(body,V(6.6,6.2,6.4),C(0,9.4,3.6),true)
    for _,s in ipairs({-1,1}) do
        piece(wing,V(2,4.6,8.4),C(s*4.9,3,-1.4)*A(.1,-s*.1,s*.16),true)
        table.insert(rig.eyes,piece(dark,V(.9,1.25,.7),C(s*1.75,10.1,6.25),true))
        piece(Color3.new(1,1,1),V(.34,.4,.3),C(s*1.6,10.42,6.56),true)
        piece(hex("FF9EB5"),V(1.2,.7,.5),C(s*2.5,8.8,5.75),true,nil,.25)
    end
    piece(beak,V(3.1,.85,2.8),C(0,8.95,7.2),true)
    piece(beak:Lerp(dark,.16),V(2.5,.6,2.1),C(0,8.5,6.9),true)
    if g.hat=="crystals" then
        for i=-1,1 do piece(trim,V(.9,3.4-math.abs(i)*.9,.9),C(i*1.3,13.1-math.abs(i)*.5,3.4)*A(0,pi/4,-i*.3),false,if g.glass then glass else neon,.08) end
    elseif g.hat=="crown" then
        for i=0,5 do local a=i*pi/3 piece(trim,V(.8,1.9,.8),C(1.9*cos(a),12.8,3.6+1.9*sin(a))*A(0,-a,0),false,neon) end
    elseif g.hat=="float" then
        -- A striped swim ring.
        for i=0,11 do local a=i*pi/6 piece(if i%2==0 then trim else Color3.new(1,1,1),V(3.6,2.1,2.1),C(6*cos(a),.6,-1+7.2*sin(a))*A(0,-a+pi/2,0),true) end
    end
    if g.hat=="ribbons" or g.hat=="crystals" then
        -- A slow halo of lights.
        for i=0,7 do table.insert(rig.halo,piece(if i%2==0 then trim else wing,V(.55,.55,.55),C(0,0,0),true,neon)) end
    end
    return rig
end
local rig=nil
local shown=nil
local frames={}
local function place(rig,g,home,t,low)
    local u=g.size/10
    local bob=if low then C(0,0,0) else C(0,.16*u*sin(t*.45),0)*A(.012*sin(t*.37),.02*sin(t*.21),.014*sin(t*.5))
    local at=home*bob
    for i,rest in ipairs(rig.rest) do frames[i]=at*rest end
    for i,index in ipairs(rig.halo) do
        local a=i*pi/4+(if low then 0 else t*.18)
        frames[index]=at*C(6.2*u*cos(a),(12.4+.5*sin(a*2+(if low then 0 else t*.4)))*u,3.4*u+6.2*u*sin(a))
    end
    for i=#rig.rest+1,#frames do frames[i]=nil end
    workspace:BulkMoveTo(rig.parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
    -- A long slow blink.
    local shut=not low and t%7<.22
    if rig.shut~=shut then
        rig.shut=shut
        for _,i in ipairs(rig.eyes) do rig.parts[i].Size=if shut then V(.95,.16,.7)*u else V(.9,1.25,.7)*u end
    end
end
local nextMove=0
local home=nil
local stopped=false
local function look()
    if stopped then return end
    local zone=player:GetAttribute("MapZone")
    local id=if zone and G[zone] then zone else nil
    if id==shown then return end
    if rig then rig.model:Destroy();rig=nil end
    shown,home=id,nil
    if not id then return end
    local g=G[id]
    rig=build(g)
    local from=M.arrival(id)
    local spot=V(g.x,2.6,g.z)
    home=CFrame.lookAt(spot,V(2*g.x-from.x,2.6,2*g.z-from.z)) -- its front is +Z, so look away to face the arrival
    rig.model.Parent=workspace
    place(rig,g,home,workspace:GetServerTimeNow(),player:GetAttribute("LowFX")==true)

end
local zoneConnection=player:GetAttributeChangedSignal("MapZone"):Connect(look)
local lowConnection=player:GetAttributeChangedSignal("LowFX"):Connect(function()
    if rig and not stopped then place(rig,G[shown],home,workspace:GetServerTimeNow(),player:GetAttribute("LowFX")==true) end
end)
look()
local clockConnection=Run.Heartbeat:Connect(function()
    if stopped or not shown or player:GetAttribute("LowFX")==true then return end
    local t=workspace:GetServerTimeNow()
    if t<nextMove and nextMove-t<1 then return end
    nextMove=t+1/20
    place(rig,G[shown],home,t,false)
end)
script.Destroying:Connect(function()
    stopped=true;zoneConnection:Disconnect();lowConnection:Disconnect();clockConnection:Disconnect()
    if rig then rig.model:Destroy();rig=nil end
end)
