-- Homely details for the piers and beaches: lantern strings, campfires, shells, dune grass, fireflies and leaping fish.
-- Local and never collidable. Light effects removes the small pieces and all movement.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local ball,rod=Enum.PartType.Ball,Enum.PartType.Cylinder
local neon,wood,sand=Enum.Material.Neon,Enum.Material.Wood,Enum.Material.Sand
local hex=Color3.fromHex
local folder=Instance.new("Folder")
folder.Name="CozyHarbor"
folder.Parent=workspace
local small=Instance.new("Folder")
small.Name="SmallThings"
small.Parent=folder
local function piece(parent,color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Cozy"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape==ball and not (size.X==size.Y and size.Y==size.Z) then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    else
        p.Shape=shape or Enum.PartType.Block
    end
    p.Material=material or Enum.Material.SmoothPlastic
    p.Color,p.Size,p.CFrame=color,size,cf
    p.Parent=parent
    return p
end
local function emitter(parent,values)
    local e=Instance.new("ParticleEmitter")
    for k,v in pairs(values) do e[k]=v end
    e.Parent=parent
    return e
end
local bulbs,lights,flies,fires={},{},{},{}
local bulbDay,bulbNight=hex("E9DDBF"),hex("FFC56B")
local function lamp(parent,range,strong)
    local l=Instance.new("PointLight")
    l.Color,l.Range,l.Brightness,l.Shadows=hex("FFB765"),range,0,false
    l.Parent=parent
    table.insert(lights,{light=l,strong=strong})
    return l
end
-- A sagging string of bulbs between two posts.
local function garland(from,to,seed)
    local a,b=Instance.new("Attachment"),Instance.new("Attachment")
    local holder=piece(folder,bulbDay,V(.2,.2,.2),C(from),ball)
    holder.Transparency=1
    a.Parent,b.Parent=holder,holder
    b.Position=to-from
    local wire=Instance.new("Beam")
    local count=math.max(3,math.floor((to-from).Magnitude/2.4))
    wire.Attachment0,wire.Attachment1=a,b
    wire.Color=ColorSequence.new(hex("33404A"),hex("33404A"))
    wire.Width0,wire.Width1,wire.FaceCamera,wire.Segments=.07,.07,true,1
    wire.Parent=holder
    for i=1,count do
        local k=i/(count+1)
        local at=from:Lerp(to,k)-V(0,.25,0)
        local bulb=piece(folder,bulbDay,V(.3,.38,.3),C(at)*A(0,seed+i,0),ball,neon)
        table.insert(bulbs,bulb)
    end
end
local function lantern(at,lit)
    piece(folder,hex("2B3740"),V(.12,.72,.72),C(at+V(0,.06,0))*A(0,0,pi/2),rod,Enum.Material.Metal)
    piece(folder,hex("2B3740"),V(.72,.30,.72),C(at+V(0,.92,0)),ball,Enum.Material.Metal)
    local core=piece(folder,bulbDay,V(.5,.74,.5),C(at+V(0,.48,0)),ball,neon)
    table.insert(bulbs,core)
    if lit then lamp(core,20,1.2) end -- Every other one, to keep the light count low on phones.
end
local function campfire(at,face)
    local stone,bark=hex("6F7A7E"),hex("6A4830")
    for i=0,7 do
        local a=i*pi/4
        piece(folder,stone:Lerp(hex("4E575C"),(i%3)*.3),V(.8,.55,.68),C(at)*A(0,a,0)*C(0,.2,1.5)*A(0,i,0),ball,Enum.Material.Slate)
    end
    for i=0,3 do
        piece(folder,bark,V(1.9,.34,.34),C(at)*A(0,i*pi/4,0)*C(0,.42,0)*A(0,0,.42),rod,wood)
    end
    local coals=piece(folder,hex("E8642C"),V(1.1,.28,1.1),C(at+V(0,.2,0)),ball,neon)
    local flame=emitter(coals,{Texture="rbxasset://textures/particles/fire_main.dds",Rate=16,LightEmission=.8,
        Color=ColorSequence.new(hex("FFD27A"),hex("F0632B")),Size=NumberSequence.new(1.3,.2),Transparency=NumberSequence.new(.25,1),
        Lifetime=NumberRange.new(.5,.95),Speed=NumberRange.new(2,3.4)})
    local smoke=emitter(coals,{Texture="rbxasset://textures/particles/smoke_main.dds",Rate=2.5,
        Color=ColorSequence.new(hex("C9CCCB"),hex("AEB8BC")),Size=NumberSequence.new(.7,2.6),Transparency=NumberSequence.new(.8,1),
        Lifetime=NumberRange.new(2.4,3.6),Speed=NumberRange.new(2,3)})
    local l=lamp(coals,20,1.7)
    table.insert(fires,{light=l,flame=flame,smoke=smoke,phase=at.X+at.Z})
    -- Two log benches and a blanket, facing the water.
    for _,turn in ipairs({-.95,.95}) do
        local seat=C(at)*A(0,face+turn,0)*C(0,.55,3.5)
        piece(folder,bark,V(3.5,1.05,1.05),seat,rod,wood)
        for _,s in ipairs({-1,1}) do piece(folder,hex("C79A6B"),V(.06,.86,.86),seat*C(s*1.76,0,0),rod,wood) end
        piece(folder,if turn<0 then hex("C8625A") else hex("4C8E98"),V(1.5,.1,1.0),seat*C(.4,.53,0),nil,Enum.Material.Fabric)
    end
end
local function starfish(at,color,turn)
    for i=0,4 do
        piece(small,color,V(.26,.16,.8),C(at)*A(0,turn+i*2*pi/5,0)*C(0,0,-.34),ball)
    end
end
local function castle(at,turn)
    local base=C(at)*A(0,turn,0)
    local c=hex("DCC596")
    piece(small,c,V(2.2,.7,2.2),base*C(0,.35,0),nil,sand)
    for _,s in ipairs({{-1,-1},{1,-1},{-1,1},{1,1}}) do
        piece(small,c,V(1.3,.75,.75),base*C(s[1],.65,s[2])*A(0,0,pi/2),rod,sand)
        piece(small,c,V(.7,.5,.7),base*C(s[1],1.35,s[2]),ball,sand)
    end
    piece(small,hex("8A6A48"),V(.06,1.1,.06),base*C(0,1.2,0),nil,wood)
    piece(small,hex("E0685B"),V(.05,.34,.6),base*C(0,1.55,.32),nil,Enum.Material.Fabric)
end
local blades,bladeFrames={},{}
local function grass(at,seed)
    for i=1,4 do
        local lean=.16+.1*(i%3)
        local tuft=C(at)*A(0,seed+i*1.7,0)*A(lean,0,0)
        local blade=piece(small,if i%2==0 then hex("6FB04F") else hex("A9CC5C"),V(.12,1.2+.2*(i%3),.2),tuft*C(0,.6,0))
        table.insert(blades,{part=blade,tuft=tuft,at=at,phase=at.X*.12+at.Z*.09+i*.4})
    end
end
local harbor=workspace:WaitForChild("Harbor")
local shells={hex("F3D9CB"),hex("F0B7A4"),hex("F6EBDD"),hex("D9B7C4")}
for index,lane in ipairs(Config.Lanes) do
    -- Same frame as Config.Spots: along the pier, then to its side.
    local function at(along,side,y) return V(lane.x*along-lane.z*side,y or 6,lane.z*along+lane.x*side) end
    local out=math.atan2(-lane.x,-lane.z)
    local posts={[-1]={},[1]={}}
    for _,p in ipairs(harbor:WaitForChild(lane.name):GetChildren()) do
        if p:IsA("BasePart") and string.match(p.Name,"^Bollard_%d+$") then
            local along=p.Position.X*lane.x+p.Position.Z*lane.z
            local side=if -p.Position.X*lane.z+p.Position.Z*lane.x>0 then 1 else -1
            table.insert(posts[side],{along=along,top=V(p.Position.X,p.Position.Y+.72,p.Position.Z)})
        end
    end
    for side,list in pairs(posts) do
        table.sort(list,function(a,b) return a.along<b.along end)
        for i,p in ipairs(list) do
            lantern(p.top,i%2==1)
            -- Leave the wide landing's corners open. Strings run only along straight rails.
            local q=list[i+1]
            if q and i%2==1 then garland(p.top+V(0,.5,0),q.top+V(0,.5,0),side*i+index) end
        end
    end
    -- The larger map's walkway leaves from the end of the Lilac beach. Keep small things off that strip.
    local function free(along,side) return lane.name~="Lilac" or along<104.5 or math.abs(side)>9.5 end
    campfire(at(89,12),out)
    castle(at(86,-11.5),index)
    for i=1,5 do
        local a=index*2.1+i*1.25
        local spot=at(94+15.2*cos(a),15.2*sin(a),6.06)
        if free(94+15.2*cos(a),15.2*sin(a)) then piece(small,shells[(i+index)%4+1],V(.5,.24,.42),C(spot)*A(.2,a,0),ball) end
    end
    starfish(at(82,8.6,6.08),hex("E8835A"),index)
    if free(108.6,-7) then starfish(at(108.6,-7,6.08),hex("D9667A"),index*2) end
    for i=1,7 do
        local a=index*.7+i*.9
        if free(94+16*cos(a),16*sin(a)) then grass(at(94+16*cos(a),16*sin(a),5.95),a) end
    end
    local swarm=piece(folder,bulbNight,V(26,4,26),C(at(94,0,9)))
    swarm.Transparency=1
    table.insert(flies,emitter(swarm,{Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=0,LightEmission=1,
        Color=ColorSequence.new(hex("FFE89A"),hex("C9F28A")),Size=NumberSequence.new(.16,.1),Transparency=NumberSequence.new(.1,1),
        Lifetime=NumberRange.new(2.5,5),Speed=NumberRange.new(.3,1)}))
end
-- A fish leaps beside whichever pier the player is on.
local fish=Instance.new("Model")
fish.Name="Fish"
fish.WorldPivot=CFrame.identity
piece(fish,hex("7FC4D1"),V(.5,.72,1.7),C(0,0,0),ball).Reflectance=.15
piece(fish,hex("F2F4E8"),V(.44,.5,1.4),C(0,-.12,-.05),ball)
piece(fish,hex("4B95AC"),V(.1,.8,.55),C(0,.05,1.0)*A(.5,0,0),ball)
piece(fish,hex("162C48"),V(.54,.12,.12),C(0,.1,-.55),ball)
local splash=piece(folder,hex("FFFFFF"),V(1,.2,1),C(0,-20,0))
splash.Transparency=1
local drops=emitter(splash,{Texture="rbxasset://textures/particles/smoke_main.dds",Rate=0,Color=ColorSequence.new(hex("FFFFFF"),hex("D7EDEE")),
    Size=NumberSequence.new(.35,.9),Transparency=NumberSequence.new(.4,1),Lifetime=NumberRange.new(.3,.6),Speed=NumberRange.new(3,6),Acceleration=V(0,-14,0)})
-- Wind runs across the dune grass in waves. Only the tufts near you move.
local function inMain()
    local zone=player:GetAttribute("MapZone")
    return not zone or zone=="starter" or zone=="outer"
end
local function breeze()
    if not inMain() then return end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not small.Parent then return end
    local t=os.clock()
    local parts={}
    table.clear(bladeFrames)
    for _,b in ipairs(blades) do
        local d=(b.at-root.Position).Magnitude
        if d<60 then
            local push=.12+.16*sin(t*1.7-b.phase)+.06*sin(t*4.1-b.phase*2)
            if d<5 then push+=.5*(1-d/5) end -- grass bends as you brush past
            table.insert(parts,b.part)
            table.insert(bladeFrames,b.tuft*A(push,0,push*.3)*C(0,.6,0))
        end
    end
    if #parts>0 then workspace:BulkMoveTo(parts,bladeFrames,Enum.BulkMoveMode.FireCFrameChanged) end
end
task.spawn(function()
    while true do
        if player:GetAttribute("LowFX")~=true then breeze() end
        task.wait(1/15)
    end
end)
local random=Random.new()
local function leap()
    if not inMain() then return end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local lane,along=Config.locate(root.Position.X,root.Position.Z)
    if along<26 or along>84 then return end
    local dir=Config.Lanes[lane]
    local side=(if random:NextNumber()<.5 then -1 else 1)*(23+7*random:NextNumber())
    local r=math.clamp(along+8*random:NextNumber(),28,80)
    local a=V(dir.x*r-dir.z*side,2.8,dir.z*r+dir.x*side)
    local away=V(dir.x,0,dir.z)*6
    splash.CFrame=C(a)
    drops:Emit(7)
    fish.Parent=folder
    for i=0,24 do
        if not inMain() then fish.Parent=nil; return end
        local k=i/24
        fish:PivotTo(CFrame.lookAt(a+away*k+V(0,3.6*4*k*(1-k),0),a+away*(k+.05)+V(0,3.6*4*(k+.05)*(.95-k),0)))
        task.wait(1/30)
    end
    fish.Parent=nil
    splash.CFrame=C(a+away)
    drops:Emit(9)
end
task.spawn(function()
    while true do
        task.wait(6+7*random:NextNumber())
        if player:GetAttribute("LowFX")~=true then leap() end
    end
end)
local shown=-1
while true do
    if not inMain() then
        if folder.Parent then folder.Parent=nil end
        if fish.Parent then fish.Parent=nil end
        task.wait(.25)
        continue
    end
    if not folder.Parent then folder.Parent=workspace end
    local low=player:GetAttribute("LowFX")==true
    local dusk=math.clamp(((player:GetAttribute("Dusk") or 0)-.45)/.4,0,1)
    small.Parent=if low then nil else folder
    if dusk~=shown then
        shown=dusk
        for _,b in ipairs(bulbs) do b.Color=bulbDay:Lerp(bulbNight,dusk) end
        for _,l in ipairs(lights) do l.light.Brightness=.12+l.strong*dusk end
        for _,f in ipairs(flies) do f.Rate=9*dusk end
    end
    for _,l in ipairs(lights) do l.light.Enabled=not low end
    for _,f in ipairs(flies) do f.Enabled=not low end
    for _,f in ipairs(fires) do
        f.flame.Enabled,f.smoke.Enabled=not low,not low
        local t=os.clock()+f.phase
        f.light.Brightness=.5+1.3*dusk+.16*sin(t*9)+.1*sin(t*14.3)
    end
    task.wait(if low then 1 else .1)
end
