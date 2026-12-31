-- Villages, trees, lighthouses, boats and gulls for the far islands. Local only, never collides.
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local L=require(Rep:WaitForChild("Shared"):WaitForChild("Landscape"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local cream,red,ink,wood,lamp=hex("EDE8D6"),hex("C86558"),hex("142F40"),hex("76513B"),hex("FFD78A")
local root=Instance.new("Folder")
root.Name="Backdrop"
local detail=Instance.new("Folder") -- Hidden by Light effects.
detail.Name="Detail"
detail.Parent=root
local function part(parent,color,size,cf,kind,material)
    local p=Instance.new(if kind=="Wedge" then "WedgePart" else "Part")
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=material or Enum.Material.SmoothPlastic
    p.Size,p.CFrame,p.Color=size,cf,color
    if kind=="Round" then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    elseif kind=="Tube" then
        p.Shape=Enum.PartType.Cylinder
    end
    p.Parent=parent
    return p
end
local function tube(parent,color,at,radius,height,material)
    return part(parent,color,V(height,radius*2,radius*2),at*C(0,height/2,0)*A(0,0,pi/2),"Tube",material)
end
local function model(name,parent)
    local m=Instance.new("Model")
    m.Name=name
    m.WorldPivot=CFrame.identity
    m.Parent=parent
    return m
end
local leaves={hex("4C7A4E"),hex("5E8A50"),hex("3F6B4C"),hex("7C9457")}
local function tree(x,h,z,random)
    local s=(1.5+random()*1.3)*(if x*x+z*z<250^2 then .68 else 1) -- nearer trees stay small
    local at=C(x,h-.5,z)*A(0,random()*6,0)
    local tint=leaves[1+math.floor(random()*4)]
    tube(detail,wood,at,.42*s,4*s,Enum.Material.Wood)
    if random()<.45 then -- slim cypress
        part(detail,tint,V(3*s,9.5*s,3*s),at*C(0,7*s,0),"Round",Enum.Material.Grass)
    else
        part(detail,tint,V(6.4*s,4.7*s,6*s),at*C(0,5.2*s,0),"Round",Enum.Material.Grass)
        part(detail,tint:Lerp(cream,.12),V(4.2*s,3.5*s,4.4*s),at*C(1.1*s,7*s,.5*s),"Round",Enum.Material.Grass)
    end
end
local roofs={red,hex("B9764E"),hex("4F7F8C"),hex("8A6A93")}
local function hut(at,random)
    local w,d,t=8+random()*3,7+random()*2,5.5+random()*2
    local roof=roofs[1+math.floor(random()*4)]
    part(root,cream,V(w,t+5,d),at*C(0,t/2-2.5,0))
    for side=-1,1,2 do -- two wedges meet at the ridge
        part(root,roof,V(w+1.4,3.6,d/2+.8),at*C(0,t+1.8,side*(d/4+.4))*A(0,if side>0 then pi else 0,0),"Wedge")
        part(root,lamp,V(1.5,1.7,.2),at*C(side*w*.27,t*.55,-d/2-.06),nil,Enum.Material.Neon)
    end
    part(root,wood,V(1.7,3.4,.2),at*C(0,1.7,-d/2-.06))
end
local function facingHarbor(x,h,z)
    return CFrame.lookAt(V(x,h,z),V(0,h,0))
end
-- Walk outward from the harbor side until dry land, for jetties and shore lights.
local function shore(s,offset)
    local sideX,sideZ=-s.outZ,s.outX
    for step=-s.deep*1.3,s.deep,2 do
        local x,z=s.x+s.outX*step+sideX*offset,s.z+s.outZ*step+sideZ*offset
        if L.height(x,z)>L.Sea+1.2 then return x,z end
    end
    return nil
end
local blades,beams={},{}
local function lighthouse(s,offset,tall)
    local x,z=shore(s,offset)
    if not x then return end
    x,z=x+s.outX*7,z+s.outZ*7
    local at=C(x,L.height(x,z)-1,z)
    tube(root,ink,at,5.2,3)
    for i=0,3 do tube(root,if i%2==0 then cream else red,at*C(0,3+i*tall/4,0),4.2-i*.45,tall/4) end
    tube(root,ink,at*C(0,3+tall,0),4,1)
    tube(root,lamp,at*C(0,4+tall,0),2.1,3.4,Enum.Material.Neon)
    part(root,red,V(6.4,4.4,6.4),at*C(0,8+tall,0),"Round")
    local m=model("Beam",detail)
    local b=part(m,lamp,V(46,.9,2.6),C(24,0,0),nil,Enum.Material.Neon)
    b.Transparency=.8
    table.insert(beams,{m=m,at=at*C(0,5.7+tall,0),phase=offset})
end
local function windmill(s)
    local top,tx,tz=-1,s.x,s.z
    for around=-.45,.45,.1 do -- the best crest that still faces the harbor
        for out=-.5,.05,.1 do
            local x=s.x+s.outX*out*s.deep-s.outZ*around*s.wide
            local z=s.z+s.outZ*out*s.deep+s.outX*around*s.wide
            local h=L.height(x,z)
            if h>top and L.slope(x,z)<.8 then top,tx,tz=h,x,z end
        end
    end
    local at=facingHarbor(tx,top-1.5,tz)
    for i=0,2 do tube(root,cream,at*C(0,i*5,0),4.4-i*.65,5.1) end
    part(root,red,V(7.2,5.4,7.2),at*C(0,15.4,0),"Round")
    local m=model("Sails",root)
    for i=0,3 do
        local arm=A(0,0,i*pi/2)
        part(m,wood,V(.45,12.5,.35),arm*C(0,6.2,0))
        part(m,cream,V(2.5,8.8,.18),arm*C(1.35,7.4,0))
    end
    table.insert(blades,{m=m,at=at*C(0,14.6,-4.6)})
end
local jetties={}
local function village(s,index)
    local spots={}
    L.scatter(s,120,index+40,L.Sea+3.2,s.h*.5,.62,function(x,h,z,random)
        -- Keep to the harbor side, close to the water and not on top of a neighbor.
        if #spots>=8 or (x-s.x)*s.outX+(z-s.z)*s.outZ>s.deep*.1 then return end
        for _,o in ipairs(spots) do if (o.X-x)^2+(o.Z-z)^2<15^2 then return end end
        table.insert(spots,V(x,h,z))
        hut(facingHarbor(x,h,z)*A(0,(random()-.5)*.7,0),random)
    end)
    local x,z=shore(s,0)
    if x then
        local at=facingHarbor(x,5,z)
        part(root,wood,V(5,.8,30),at*C(0,0,-11),nil,Enum.Material.WoodPlanks)
        for i=0,3 do for side=-1,1,2 do tube(root,ink,at*C(side*2.3,-3.5,-3-i*7),.4,5) end end
        table.insert(jetties,at*C(9,0,-20))
    end
end
local function fishingBoat(tint)
    local m=model("Fishing boat",root)
    part(m,tint,V(5.2,2.2,12),C(0,.6,1))
    for side=-1,1,2 do -- pointed bow
        part(m,tint,V(2.2,2.6,5),C(side*1.3,.6,-7.5)*A(0,0,side*pi/2),"Wedge")
    end
    part(m,cream,V(5.5,.4,12.2),C(0,1.8,1))
    part(m,cream,V(3.4,3.2,3.6),C(0,3.5,3))
    part(m,tint,V(4.2,.5,4.4),C(0,5.3,3))
    part(m,lamp,V(2.6,1,.15),C(0,3.9,1.14),nil,Enum.Material.Neon)
    tube(m,wood,C(0,1.8,-2.4),.18,9)
    part(m,wood,V(.25,.25,7),C(0,8,-5.2)*A(.5,0,0))
    return m
end
local function gull()
    local body=model("Gull",detail)
    part(body,cream,V(.8,.7,2.4),C(0,0,0),"Round")
    local wings={}
    for side=-1,1,2 do
        local m=model("Wing",detail)
        part(m,cream,V(2.7,.12,.95),C(side*1.4,0,0))
        part(m,ink,V(.8,.13,.7),C(side*2.9,0,.15))
        table.insert(wings,{m=m,side=side})
    end
    return {body=body,wings=wings}
end
local boats,flock={},{}
local function build()
    for i,s in ipairs(L.Islands) do
        if s.village then village(s,i) end
        if s.r<400 then
            L.scatter(s,if s.r<250 then 4 else 13,i,L.Sea+4,s.h*.95,.8,tree)
        end
        task.wait()
    end
    windmill(L.Islands[11])
    windmill(L.Islands[15])
    lighthouse(L.Islands[10],10,26)
    lighthouse(L.Islands[14],-12,30)
    for i,at in ipairs(jetties) do -- moored at each village
        fishingBoat(roofs[i]):PivotTo(C(at.X,3.1,at.Z)*A(0,i*1.3,0))
    end
    for i=1,6 do
        local lane=(i-1)%#L.Lanes+1
        table.insert(boats,{m=fishingBoat(roofs[(i-1)%4+1]),phase=i*2.4,r=L.Lanes[lane],way=if lane==2 then -1 else 1})
    end
    for i=1,8 do flock[i]=gull() end
    root.Parent=workspace
end
local function animate(t)
    for _,b in ipairs(blades) do b.m:PivotTo(b.at*A(0,0,t*.55)) end
    for i,b in ipairs(boats) do
        local phase=b.phase+t*.006
        local x,z,dx,dz=L.boatAt(b.r,phase)
        local at=V(x,3.05+.22*sin(t*.9+i),z)
        b.m:PivotTo(CFrame.lookAt(at,at+V(dx,0,dz))*A(.025*sin(t*.8+i),0,.04*sin(t*.7+i*2)))
    end
    if player:GetAttribute("LowFX")==true then return end
    for _,b in ipairs(beams) do b.m:PivotTo(b.at*A(0,t*.5+b.phase,0)) end
    for i,g in ipairs(flock) do
        local a=t*(.11+.012*i)+i*1.7
        local r=66+i%4*19
        local at=V(cos(a)*r,33+i%3*7+2.5*sin(t*.5+i),sin(a)*r)
        local cf=CFrame.lookAt(at,at+V(-sin(a),0,cos(a)))*A(0,0,.22)
        g.body:PivotTo(cf)
        local flap=if sin(t*.35+i)>-.2 then .5*sin(t*7+i) else .14 -- flap, then glide
        for _,w in ipairs(g.wings) do w.m:PivotTo(cf*A(0,0,w.side*flap)) end
    end
end
build()
local function lowEffects()
    local zone=player:GetAttribute("MapZone")
    local on=not zone or zone=="starter" or zone=="outer"
    root.Parent=if on then workspace else nil
    detail.Parent=if not on or player:GetAttribute("LowFX")==true then nil else root
end
lowEffects()
player:GetAttributeChangedSignal("LowFX"):Connect(lowEffects)
player:GetAttributeChangedSignal("MapZone"):Connect(lowEffects)
local elapsed=0
Run.Heartbeat:Connect(function(dt)
    if not root.Parent then elapsed=0;return end
    elapsed+=dt
    local interval=if player:GetAttribute("LowFX")==true then 1/12 else 1/30
    if elapsed<interval then return end
    elapsed%=interval
    animate(workspace:GetServerTimeNow()%100000)
end)
print("[Ducks] Scenery ready",#root:GetDescendants())
