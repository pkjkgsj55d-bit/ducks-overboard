-- Gives each beach its own character, taken from its pier's name: a poppy picnic, honey bees, a lilac painter's corner and a bluebell lookout.
-- Local and never collidable. Each beach is built the first time you come near it, and only the nearest one is shown. Light effects removes the flowers and bees.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local ball,rod=Enum.PartType.Ball,Enum.PartType.Cylinder
local wood,fabric,metal=Enum.Material.Wood,Enum.Material.Fabric,Enum.Material.Metal
local hex=Color3.fromHex
local ground=Config.Floor+.02
local folder=Instance.new("Folder")
folder.Name="Beaches"
folder.Parent=workspace
local function piece(parent,color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Beach"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape==ball then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    else p.Shape=shape or Enum.PartType.Block end
    p.Material=material or Enum.Material.SmoothPlastic
    p.Color,p.Size,p.CFrame=color,size,cf
    p.Parent=parent
    return p
end
local up=A(0,0,pi/2) -- turns a cylinder upright
local cream,navy,bark,brass=hex("FFF3DA"),hex("22324A"),hex("8A5F3C"),hex("D9A441")
-- Flower heads, drawn around the top of the stem.
local heads={
    Poppy=function(add) add(hex("EE4B3C"),V(.72,.42,.72),C(0,0,0)) add(hex("2E2530"),V(.24,.2,.24),C(0,.16,0)) end,
    Honey=function(add) add(hex("FFFBEF"),V(.78,.14,.78),C(0,0,0)*A(.35,0,0)) add(hex("FFC02E"),V(.3,.22,.3),C(0,.06,.02)) end,
    Lilac=function(add) add(hex("A67BE8"),V(.56,.95,.56),C(0,.1,0)) add(hex("C9A6F7"),V(.36,.62,.36),C(.05,.52,0)) end,
    Bluebell=function(add) add(hex("4C86F0"),V(.42,.5,.42),C(.2,-.16,0)*A(0,0,.35)) add(hex("9CC2FF"),V(.5,.14,.5),C(.28,-.36,0)*A(0,0,.35)) end,
}
local tall={Poppy=1.15,Honey=.95,Lilac=1.35,Bluebell=1.05}
local function flower(beach,name,at,seed)
    local height=tall[name]*(.85+.12*(seed%4))
    local root=C(at)*A(0,seed*2.4,0)
    local parts={}
    local function put(color,size,rel,shape) table.insert(parts,{part=piece(beach.flowers,color,size,root*rel,shape),rel=rel}) end
    put(hex("5FA04A"),V(height,.09,.09),C(0,height/2,0)*up,rod)
    heads[name](function(color,size,rel) put(color,size,C(0,height,0)*rel,ball) end)
    table.insert(beach.plants,{root=root,parts=parts,phase=at.X*.13+at.Z*.1+seed*.5})
end
local function bed(beach,name,at,count)
    for i=1,count do
        local a=i*2.4
        local r=.42*math.sqrt(i)
        flower(beach,name,at+V(r*cos(a),0,r*sin(a)),i)
    end
end
local features={}
function features.Poppy(m,base)
    piece(m,hex("D9473F"),V(3.6,.06,3),base*C(0,.03,0),nil,fabric)
    for _,x in ipairs({-1.1,0,1.1}) do piece(m,cream,V(.34,.07,3),base*C(x,.032,0),nil,fabric) end
    piece(m,hex("B98249"),V(1.15,.62,.75),base*C(-.9,.36,-.6)*A(0,.3,0),nil,wood)
    piece(m,hex("9A6837"),V(1.2,.1,.8),base*C(-.9,.70,-.6)*A(0,.3,0),nil,wood)
    piece(m,hex("9A6837"),V(.09,.62,.09),base*C(-1.4,.98,-.45),nil,wood)
    piece(m,hex("9A6837"),V(.09,.62,.09),base*C(-.4,.98,-.75),nil,wood)
    piece(m,hex("9A6837"),V(1.13,.09,.09),base*C(-.9,1.28,-.6)*A(0,.29,0),nil,wood)
    piece(m,cream,V(.07,.95,.95),base*C(.75,.1,.35)*up,rod)
    piece(m,hex("F0B95A"),V(.55,.22,.4),base*C(.72,.22,.3)*A(0,.6,0))
    piece(m,hex("E23D3D"),V(.34,.32,.34),base*C(1.25,.2,-.55),ball)
    piece(m,hex("7CB84A"),V(.34,.32,.34),base*C(.92,.2,-.82),ball)
end
function features.Honey(m,base)
    for n,x in ipairs({-1.05,1.05}) do
        local foot=base*C(x,0,if n==1 then 0 else -.35)
        piece(m,bark,V(1.5,.14,1.3),foot*C(0,.62,0),nil,wood)
        for _,s in ipairs({-.55,.55}) do piece(m,bark,V(.16,.6,1.1),foot*C(s,.3,0),nil,wood) end
        for i,w in ipairs({1.35,1.45,1.25,.85}) do piece(m,if i%2==0 then hex("E3A93F") else hex("EFBE5B"),V(.36,w,w),foot*C(0,.52+.33*i,0)*up,rod,fabric) end
        piece(m,hex("5A3B22"),V(.1,.34,.34),foot*C(0,.95,.68)*A(0,pi/2,0),rod)
    end
end
function features.Lilac(m,base)
    for _,s in ipairs({-1,1}) do piece(m,bark,V(.13,3,.13),base*C(s*.62,1.42,0)*A(-.16,0,-s*.12),nil,wood) end
    piece(m,bark,V(.13,2.8,.13),base*C(0,1.32,-.62)*A(.3,0,0),nil,wood)
    piece(m,bark,V(1.9,.12,.3),base*C(0,1.18,.22),nil,wood)
    local canvas=base*C(0,1.95,.18)*A(-.16,0,0)
    piece(m,cream,V(1.95,1.45,.09),canvas)
    -- A small painting of the lighthouse at sunset.
    piece(m,hex("F6B98A"),V(1.75,.72,.03),canvas*C(0,.27,.055))
    piece(m,hex("4D8FB8"),V(1.75,.52,.03),canvas*C(0,-.35,.055))
    piece(m,hex("FFE08A"),V(.03,.34,.34),canvas*C(-.45,.12,.075)*A(0,pi/2,0),rod)
    for i,c in ipairs({"D9473F","FFF3DA","D9473F"}) do piece(m,hex(c),V(.25-.03*i,.24,.03),canvas*C(.4,-.18+.23*(i-1),.085)) end
    piece(m,hex("C79A6B"),V(.12,.9,.9),base*C(1.5,.85,.9)*up,rod,wood)
    for i=0,2 do piece(m,bark,V(.11,.82,.11),base*C(1.5,.41,.9)*A(0,i*2*pi/3,0)*C(0,0,.28),nil,wood) end
    piece(m,hex("7D5AC8"),V(.3,.26,.26),base*C(1.4,1.05,.85)*up,rod)
end
function features.Bluebell(m,base)
    for i=0,2 do piece(m,bark,V(.13,2.2,.13),base*A(0,i*2*pi/3,0)*C(0,1.02,.46)*A(-.42,0,0),nil,wood) end
    piece(m,navy,V(.3,.5,.5),base*C(0,2.05,0)*up,rod,metal)
    -- Points out to sea, tilted a little up.
    local tube=base*C(0,2.38,0)*A(0,pi/2,0)*A(0,0,.2)
    piece(m,brass,V(1.5,.42,.42),tube*C(.35,0,0),rod,metal)
    piece(m,navy,V(.9,.32,.32),tube*C(-.75,0,0),rod,metal)
    piece(m,brass,V(.16,.56,.56),tube*C(1.12,0,0),rod,metal)
    piece(m,brass,V(.14,.4,.4),tube*C(-1.2,0,0),rod,metal)
    piece(m,hex("9C6B42"),V(1.5,.8,1),base*C(1.75,.4,.5)*A(0,.4,0),nil,wood)
    piece(m,cream,V(.95,.04,.7),base*C(1.75,.83,.5)*A(0,.1,0))
    piece(m,hex("D9473F"),V(.3,.05,.08),base*C(1.85,.84,.45)*A(0,.8,0))
    piece(m,hex("D9473F"),V(.3,.05,.08),base*C(1.85,.84,.45)*A(0,-.8,0))
end
local function build(lane)
    -- Same frame as Config.Spots: along the pier, then to its side.
    local function on(along,side) return V(lane.x*along-lane.z*side,ground,lane.z*along+lane.x*side) end
    local model=Instance.new("Model")
    model.Name=lane.name.."Beach"
    local flowers=Instance.new("Model")
    flowers.Name="Flowers"
    local b={model=model,flowers=flowers,center=on(94,0),plants={},bees={}}
    -- The Lilac pier's sign stands where the other beaches have their feature, so its easel and flowers trade places.
    local lilac=lane.name=="Lilac"
    local at=if lilac then on(104.8,-9.9) else on(93.5,-13.6)
    -- Features face the middle of the beach. The telescope looks out to sea instead.
    local face=if lane.name=="Bluebell" then C(at)*A(0,math.atan2(-lane.x,-lane.z),0) else CFrame.lookAt(at,b.center)*A(0,pi,0)
    if features[lane.name] then features[lane.name](model,face) end
    bed(b,lane.name,on(105,10),8)
    bed(b,lane.name,if lilac then on(89,-14.1) else on(105.4,-9.2),8)
    bed(b,lane.name,on(97.1,-14),4)
    if lane.name=="Honey" then
        for i=1,3 do
            local parts={}
            for _,q in ipairs({{hex("FFC12E"),V(.3,.28,.42),C(0,0,0)},{hex("33261C"),V(.31,.29,.12),C(0,0,.03)},{hex("F4FAFF"),V(.34,.04,.2),C(-.2,.17,0),-1},{hex("F4FAFF"),V(.34,.04,.2),C(.2,.17,0),1}}) do
                table.insert(parts,{part=piece(flowers,q[1],q[2],C(at),ball),rel=q[3],wing=q[4]})
            end
            table.insert(b.bees,{parts=parts,from=at+V(0,1.7,0),to=on(if i==2 then 97.1 else 105.4,if i==2 then -14 else -9.2)+V(0,1.7,0),bend=on(0,if i==2 then 0 else 3.6)*V(1,0,1),phase=i*7.3})
        end
    end
    flowers.Parent=model
    return b
end
local beaches={}
for i,lane in ipairs(Config.Lanes) do beaches[i]={lane=lane,center=V(lane.x*94,ground,lane.z*94)} end
local parts,frames={},{}
local function move(b,t)
    table.clear(parts) table.clear(frames)
    for _,f in ipairs(b.plants) do
        -- The same slow wind as the dune grass, bending each stem from its foot.
        local push=.05+.09*sin(t*1.7-f.phase)+.03*sin(t*4.1-f.phase*2)
        local foot=f.root*A(push,0,push*.4)
        for _,p in ipairs(f.parts) do
            if p.part:IsDescendantOf(b.flowers) and p.part:IsDescendantOf(workspace) then table.insert(parts,p.part);table.insert(frames,foot*p.rel) end
        end
    end
    for _,bee in ipairs(b.bees) do
        -- Hive to flowers and back, pausing at each end.
        local function where(s)
            local k=.5-.5*cos((s+bee.phase)*.32)
            k=math.clamp(k*1.3-.15,0,1)
            local p=bee.from:Lerp(bee.to,k)+bee.bend*sin(k*pi) -- around the palm, not through it
            return p+V(.5*sin(s*1.9+bee.phase),.9*sin(k*pi)+.18*sin(s*3.7+bee.phase),.5*cos(s*1.6+bee.phase))
        end
        local p,q=where(t),where(t+.08)
        local body=CFrame.lookAt(p,V(q.X,p.Y+(q.Y-p.Y)*.4,q.Z))
        for _,x in ipairs(bee.parts) do
            if x.part:IsDescendantOf(b.flowers) and x.part:IsDescendantOf(workspace) then
                table.insert(parts,x.part)
                table.insert(frames,if x.wing then body*x.rel*A(0,0,x.wing*(.35+.5*sin(t*42))) else body*x.rel)
            end
        end
    end
    if #parts>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end
local wait,nextLook=0,0
local near=nil
local lastRoot,lastLow
local heartbeat=Run.Heartbeat:Connect(function(dt)
    local low=player:GetAttribute("LowFX")==true
    local zone=player:GetAttribute("MapZone")
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root and (not root:IsA("BasePart") or not root:IsDescendantOf(workspace) or (zone and zone~="" and zone~="starter" and zone~="outer")) then root=nil end
    -- LowFX and root identity transitions must beat the proximity poll.
    -- Otherwise normal mode can bulk-move a previously detached flower array.
    if root~=lastRoot or low~=lastLow then nextLook=0;lastRoot=root;lastLow=low end
    nextLook-=dt
    if nextLook<=0 then
        nextLook=.3
        local best,away=nil,math.huge
        for _,spot in ipairs(beaches) do
            local d=if root then ((root.Position-spot.center)*V(1,0,1)).Magnitude else math.huge
            -- A little slack, so it does not flicker at the edge.
            if d<(if spot.shown then 86 else 78) and d<away then best,away=spot,d end
        end
        near=nil
        for _,spot in ipairs(beaches) do
            local show=spot==best
            if show and not spot.made then spot.made=build(spot.lane) end
            local b=spot.made
            if b then
                local parent=if show then folder else nil
                if b.model.Parent~=parent then b.model.Parent=parent end
                local flowerParent=if low then nil else b.model
                if b.flowers.Parent~=flowerParent then b.flowers.Parent=flowerParent end
                if show and away<55 then near=b end
            end
            spot.shown=show
        end
    end
    wait+=dt
    if low or not near or not root or near.flowers.Parent~=near.model or not near.flowers:IsDescendantOf(workspace) or wait<1/24 then return end
    wait%=1/24
    move(near,workspace:GetServerTimeNow()%3600)
end)
script.Destroying:Connect(function()
    heartbeat:Disconnect()
    for _,spot in ipairs(beaches) do
        local b=spot.made
        if b then
            -- Cached cohorts may be unparented by LowFX or distance.
            -- Release detached unparented owned parts, not parts transferred to another live owner.
            for _,list in ipairs({b.plants,b.bees}) do
                for _,item in ipairs(list) do
                    for _,detail in ipairs(item.parts) do
                        if detail.part.Parent==nil then detail.part:Destroy() end
                    end
                end
            end
            if b.flowers.Parent~=b.model then b.flowers:Destroy() end
            b.model:Destroy()
            spot.made=nil
        end
    end
    table.clear(parts);table.clear(frames)
    near=nil
    folder:Destroy()
end)
