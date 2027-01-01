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
-- Root and cached lane groups are detached until their real anchors are present.
local small=nil
local owner=folder
local stopped=false
local lanes={}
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
local bulbs,lights,flies,fires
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
    local holder=piece(owner,bulbDay,V(.2,.2,.2),C(from),ball)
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
        local bulb=piece(owner,bulbDay,V(.3,.38,.3),C(at)*A(0,seed+i,0),ball,neon)
        table.insert(bulbs,bulb)
    end
end
local function lantern(at,lit)
    piece(owner,hex("2B3740"),V(.12,.72,.72),C(at+V(0,.06,0))*A(0,0,pi/2),rod,Enum.Material.Metal)
    piece(owner,hex("2B3740"),V(.72,.30,.72),C(at+V(0,.92,0)),ball,Enum.Material.Metal)
    local core=piece(owner,bulbDay,V(.5,.74,.5),C(at+V(0,.48,0)),ball,neon)
    table.insert(bulbs,core)
    if lit then lamp(core,20,1.2) end -- Every other one, to keep the light count low on phones.
end
local function campfire(at,face)
    local stone,bark=hex("6F7A7E"),hex("6A4830")
    for i=0,7 do
        local a=i*pi/4
        piece(owner,stone:Lerp(hex("4E575C"),(i%3)*.3),V(.8,.55,.68),C(at)*A(0,a,0)*C(0,.2,1.5)*A(0,i,0),ball,Enum.Material.Slate)
    end
    for i=0,3 do
        piece(owner,bark,V(1.9,.34,.34),C(at)*A(0,i*pi/4,0)*C(0,.42,0)*A(0,0,.42),rod,wood)
    end
    local coals=piece(owner,hex("E8642C"),V(1.1,.28,1.1),C(at+V(0,.2,0)),ball,neon)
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
        piece(owner,bark,V(3.5,1.05,1.05),seat,rod,wood)
        for _,s in ipairs({-1,1}) do piece(owner,hex("C79A6B"),V(.06,.86,.86),seat*C(s*1.76,0,0),rod,wood) end
        piece(owner,if turn<0 then hex("C8625A") else hex("4C8E98"),V(1.5,.1,1.0),seat*C(.4,.53,0),nil,Enum.Material.Fabric)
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
local blades
local bladeParts,bladeFrames={},{}
local function grass(at,seed)
    for i=1,4 do
        local lean=.16+.1*(i%3)
        local tuft=C(at)*A(0,seed+i*1.7,0)*A(lean,0,0)
        local blade=piece(small,if i%2==0 then hex("6FB04F") else hex("A9CC5C"),V(.12,1.2+.2*(i%3),.2),tuft*C(0,.6,0))
        table.insert(blades,{part=blade,tuft=tuft,at=at,phase=at.X*.12+at.Z*.09+i*.4})
    end
end
local shells={hex("F3D9CB"),hex("F0B7A4"),hex("F6EBDD"),hex("D9B7C4")}
-- Every original lane has a real Dock and Beach plus six posts per side.
-- A partially replicated lane is not enough to place decorations safely or
-- pair its garlands; retain the old cached art off-world until it is complete.
local function anchors(harbor,lane)
    local model=harbor and harbor:FindFirstChild(lane.name)
    if not model then return nil end
    local posts={[-1]={},[1]={}}
    local dock,beach
    for _,p in ipairs(model:GetChildren()) do
        if not p:IsA("BasePart") then continue end
        if string.match(p.Name,"^Dock_%d+$") and p.CanCollide then dock=p end
        if string.match(p.Name,"^Beach_%d+$") and p.CanCollide then beach=p end
        if string.match(p.Name,"^Bollard_%d+$") then
            local along=p.Position.X*lane.x+p.Position.Z*lane.z
            local side=if -p.Position.X*lane.z+p.Position.Z*lane.x>0 then 1 else -1
            table.insert(posts[side],{along=along,top=V(p.Position.X,p.Position.Y+.72,p.Position.Z),part=p})
        end
    end
    if not (dock and beach) or #posts[-1]~=6 or #posts[1]~=6 then return nil end
    -- This decoration is authored for the original fixed lane footprint.
    -- An incomplete or different support must not show misplaced beach art.
    local function support(p,along,top)
        return math.abs(p.Position.X-lane.x*along)<.02 and math.abs(p.Position.Z-lane.z*along)<.02 and math.abs(top-6)<.02
    end
    if not support(dock,56.5,dock.Position.Y+dock.Size.Y/2)
        or not support(beach,94,beach.Position.Y+beach.Size.X/2) then return nil end
    local key={}
    local source={harbor=harbor,model=model,name=lane.name,dock=dock,beach=beach,parts={}}
    local function remember(p)
        table.insert(source.parts,{part=p,cf=p.CFrame,size=p.Size})
    end
    local function point(v) return string.format("%.5f,%.5f,%.5f",v.X,v.Y,v.Z) end
    for _,p in ipairs({dock,beach}) do
        table.insert(key,point(p.Position));table.insert(key,point(p.Size));remember(p)
    end
    for _,side in ipairs({-1,1}) do
        local list=posts[side]
        table.sort(list,function(a,b) return a.along<b.along end)
        for _,p in ipairs(list) do table.insert(key,point(p.top));remember(p.part) end
    end
    return posts,table.concat(key,"|"),source
end
-- The sub-second leap can outlive a source removal between reconciliation
-- polls. Validate its captured, bounded 14 anchors without scanning geometry
-- or waiting for another poll; this also fences the last emitted splash.
local function sourceValid(source)
    if not source or source.harbor.Parent~=workspace
        or workspace:FindFirstChild("Harbor")~=source.harbor
        or source.model.Parent~=source.harbor
        or source.harbor:FindFirstChild(source.name)~=source.model
        or not source.dock.CanCollide or not source.beach.CanCollide then return false end
    for _,r in ipairs(source.parts) do
        local p=r.part
        if p.Parent~=source.model or p.CFrame~=r.cf or p.Size~=r.size then return false end
    end
    return true
end
local function makeLane(index,lane,posts,key)
    local model=Instance.new("Folder")
    model.Name=lane.name
    owner=model
    small=Instance.new("Folder")
    small.Name="SmallThings"
    bulbs,lights,flies,fires,blades={},{},{},{},{}
    local group={model=model,small=small,bulbs=bulbs,lights=lights,flies=flies,fires=fires,blades=blades,key=key}
    -- Same authored scene and palette; no change to placement.
    local function at(along,side,y) return V(lane.x*along-lane.z*side,y or 6,lane.z*along+lane.x*side) end
    local out=math.atan2(-lane.x,-lane.z)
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
    local swarm=piece(owner,bulbNight,V(26,4,26),C(at(94,0,9)))
    swarm.Transparency=1
    table.insert(flies,emitter(swarm,{Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=0,LightEmission=1,
        Color=ColorSequence.new(hex("FFE89A"),hex("C9F28A")),Size=NumberSequence.new(.16,.1),Transparency=NumberSequence.new(.1,1),
        Lifetime=NumberRange.new(2.5,5),Speed=NumberRange.new(.3,1)}))
    owner=folder
    small=nil
    bulbs,lights,flies,fires,blades=nil,nil,nil,nil,nil
    -- Both folders are still detached; reconcile appearance before showing.
    return group
end
-- A fish leaps beside whichever pier the player is on.
local fish=Instance.new("Model")
fish.Name="Fish"
fish.WorldPivot=CFrame.identity
piece(fish,hex("7FC4D1"),V(.5,.72,1.7),C(0,0,0),ball).Reflectance=.15
piece(fish,hex("F2F4E8"),V(.44,.5,1.4),C(0,-.12,-.05),ball)
piece(fish,hex("4B95AC"),V(.1,.8,.55),C(0,.05,1.0)*A(.5,0,0),ball)
piece(fish,hex("162C48"),V(.54,.12,.12),C(0,.1,-.55),ball)
local splash=piece(owner,hex("FFFFFF"),V(1,.2,1),C(0,-20,0))
splash.Transparency=1
local drops=emitter(splash,{Texture="rbxasset://textures/particles/smoke_main.dds",Rate=0,Color=ColorSequence.new(hex("FFFFFF"),hex("D7EDEE")),
    Size=NumberSequence.new(.35,.9),Transparency=NumberSequence.new(.4,1),Lifetime=NumberRange.new(.3,.6),Speed=NumberRange.new(3,6),Acceleration=V(0,-14,0)})
-- Wind runs across the dune grass in waves. Only the tufts near you move.
local function inMain()
    local zone=player:GetAttribute("MapZone")
    return not zone or zone=="starter" or zone=="outer"
end
local function avatar()
    if not inMain() or stopped then return nil end
    local character=player.Character
    local root=character and character.Parent and character:FindFirstChild("HumanoidRootPart")
    return root and root:IsA("BasePart") and root or nil
end
local function breeze()
    local root=avatar()
    if not root then return end
    local t=os.clock()
    table.clear(bladeParts)
    table.clear(bladeFrames)
    for _,g in pairs(lanes) do
        if not g.model.Parent or not g.small.Parent then continue end
        for _,b in ipairs(g.blades) do
            local d=(b.at-root.Position).Magnitude
            if d<60 then
                local push=.12+.16*sin(t*1.7-b.phase)+.06*sin(t*4.1-b.phase*2)
                if d<5 then push+=.5*(1-d/5) end
                table.insert(bladeParts,b.part)
                table.insert(bladeFrames,b.tuft*A(push,0,push*.3)*C(0,.6,0))
            end
        end
    end
    if #bladeParts>0 then workspace:BulkMoveTo(bladeParts,bladeFrames,Enum.BulkMoveMode.FireCFrameChanged) end
end
task.spawn(function()
    while not stopped do
        if player:GetAttribute("LowFX")~=true then breeze() end
        task.wait(1/15)
    end
end)
local random=Random.new()
local function leap()
    local root=avatar()
    if not root then return end
    local lane,along=Config.locate(root.Position.X,root.Position.Z)
    local g=lanes[lane]
    if not g or g.model.Parent~=folder or not folder.Parent or along<26 or along>84 then return end
    local source=g.source
    local function valid()
        return avatar()==root and g.model.Parent==folder and folder.Parent~=nil
            and player:GetAttribute("LowFX")~=true and sourceValid(source)
    end
    if not valid() then return end
    local dir=Config.Lanes[lane]
    local side=(if random:NextNumber()<.5 then -1 else 1)*(23+7*random:NextNumber())
    local r=math.clamp(along+8*random:NextNumber(),28,80)
    local a=V(dir.x*r-dir.z*side,2.8,dir.z*r+dir.x*side)
    local away=V(dir.x,0,dir.z)*6
    splash.CFrame=C(a)
    drops:Emit(7)
    fish:PivotTo(CFrame.lookAt(a,a+away*.05+V(0,.684,0)))
    fish.Parent=folder
    for i=0,24 do
        if not valid() then if not stopped then fish.Parent=nil end; return end
        local k=i/24
        fish:PivotTo(CFrame.lookAt(a+away*k+V(0,3.6*4*k*(1-k),0),a+away*(k+.05)+V(0,3.6*4*(k+.05)*(.95-k),0)))
        task.wait(1/30)
    end
    if not valid() then if not stopped then fish.Parent=nil end; return end
    fish.Parent=nil
    splash.CFrame=C(a+away)
    drops:Emit(9)
end
task.spawn(function()
    while not stopped do
        task.wait(6+7*random:NextNumber())
        if not stopped and player:GetAttribute("LowFX")~=true then leap() end
    end
end)
local function destroyLane(g)
    g.small:Destroy()
    g.model:Destroy()
end
local function appearance(g,low,dusk)
    local smallParent=if low then nil else g.model
    if g.small.Parent~=smallParent then g.small.Parent=smallParent end
    if dusk~=g.dusk then
        g.dusk=dusk
        for _,b in ipairs(g.bulbs) do b.Color=bulbDay:Lerp(bulbNight,dusk) end
        for _,l in ipairs(g.lights) do l.light.Brightness=.12+l.strong*dusk end
        for _,f in ipairs(g.flies) do f.Rate=9*dusk end
    end
    if low~=g.low then
        g.low=low
        for _,l in ipairs(g.lights) do l.light.Enabled=not low end
        for _,f in ipairs(g.flies) do f.Enabled=not low end
        for _,f in ipairs(g.fires) do f.flame.Enabled,f.smoke.Enabled=not low,not low end
    end
    if not low then
        for _,f in ipairs(g.fires) do
            local t=os.clock()+f.phase
            f.light.Brightness=.5+1.3*dusk+.16*sin(t*9)+.1*sin(t*14.3)
        end
    end
end
local tickAt=0
local lastLow=nil
local function hide()
    if folder.Parent then folder.Parent=nil end
    if fish.Parent then fish.Parent=nil end
    for _,g in pairs(lanes) do if g.model.Parent then g.model.Parent=nil end end
end
script.Destroying:Connect(function()
    if stopped then return end
    stopped=true
    hide()
    for _,g in pairs(lanes) do destroyLane(g) end
    table.clear(lanes)
    fish:Destroy()
    folder:Destroy()
end)
while not stopped do
    local root=avatar()
    local harbor=root and workspace:FindFirstChild("Harbor")
    if not harbor then
        hide()
        tickAt=0
        task.wait(.1)
        continue
    end
    local low=player:GetAttribute("LowFX")==true
    if low~=lastLow then
        lastLow=low
        drops.Enabled=not low
    end
    local dusk=math.clamp(((player:GetAttribute("Dusk") or 0)-.45)/.4,0,1)
    local now=workspace:GetServerTimeNow()
    -- Poll bounded authored lane children, not the whole scene per frame.
    -- Freshly arrived geometry must be reconciled before any art is shown.
    if now>=tickAt then
        tickAt=now+.25
        for index,lane in ipairs(Config.Lanes) do
            local posts,key,source=anchors(harbor,lane)
            local g=lanes[index]
            if not posts then
                if g and g.model.Parent then g.model.Parent=nil end
                continue
            end
            if g and key~=g.key then
                destroyLane(g)
                g=nil
            end
            if not g then
                g=makeLane(index,lane,posts,key)
                lanes[index]=g
            end
            g.source=source
            appearance(g,low,dusk)
            if g.model.Parent~=folder then g.model.Parent=folder end
        end
    else
        for _,g in pairs(lanes) do if g.model.Parent then appearance(g,low,dusk) end end
    end
    if not folder.Parent then folder.Parent=workspace end
    task.wait(.1)
end
