-- Claude B arrival garden, adapted to the active Harbor's actual bridges.
-- The detailed existing Skipper remains the only captain; garden life is
-- silent scenery, not pickup ducks, navigation, collision or rewards.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local white,ink,gold,orange=hex("FFFFFF"),hex("22243A"),hex("FFD23F"),hex("FF8A3C")
local grass,stem,deep=hex("7FD069"),hex("3E9A52"),hex("4FB45C")
local root=Instance.new("Folder") root.Name="ArrivalGarden"
local still=Instance.new("Model") still.Name="Garden" still.Parent=root
local extras=Instance.new("Model") extras.Name="Extras" extras.Parent=root
local life=Instance.new("Model") life.Name="Family" life.Parent=root
local sky=Instance.new("Model") sky.Name="FairgroundSky" sky.Parent=root
local rainbow=Instance.new("Model") rainbow.Name="Rainbow"
local parts,frames={},{}
local function piece(parent,name,c,size,at,shape,material,alpha)
    local p=Instance.new("Part")
    p.Name,p.Color,p.Size,p.CFrame,p.Material,p.Transparency=name,c,size,at,material or Enum.Material.SmoothPlastic,alpha or 0
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape=="ball" then
        local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=p
    elseif shape=="rod" then p.Shape=Enum.PartType.Cylinder end
    p.Parent=parent
    return p
end
local function rig(parent,name,list)
    local r={first=#parts,rest={}}
    for i,q in ipairs(list) do
        parts[r.first+i]=piece(parent,name,q[1],q[2],C(0,-50,0),q[4],q[5])
        r.rest[i]=q[3] frames[r.first+i]=q[3]
    end
    return r
end
local function pose(r,at)
    for i,rest in ipairs(r.rest) do frames[r.first+i]=at*rest end
end
-- Claude's long beds flank the actual 8-stud cross ribbon; these bounds
-- preserve the twelve-stud forward ribbon and fourteen-stud cell entrances.
local blooms={hex("FF7FA8"),hex("FFE15C"),white,hex("B98CFF"),hex("FF9A5C")}
local function lawn(x1,x2,z1,z2,flowers)
    local w,d=x2-x1,z2-z1
    local at=C((x1+x2)/2,6.36,(z1+z2)/2)
    piece(still,"LawnRim",hex("FFF1D2"),V(w+.32,.035,d+.32),at)
    piece(still,"Lawn",grass,V(w,.035,d),at*C(0,.025,0),nil,Enum.Material.Grass)
    if not flowers then return end
    local n=math.max(2,math.floor(w/5.1))
    local z=if z1< -164 then z1+1.2 else z2-1.2
    for i=0,n-1 do
        local x=x1+1.3+(w-2.6)*i/(n-1)
        local h=.9+(i%3)*.25
        local parent=if i%2==0 then still else extras
        piece(parent,"BloomStem",stem,V(.14,h,.14),C(x,6.38+h/2,z))
        piece(parent,"Bloom",blooms[(i+math.floor(x1))%#blooms+1],V(1.25,.56,1.25),C(x,6.38+h,z),"ball")
        piece(parent,"BloomCenter",gold,V(.43,.32,.43),C(x,6.6+h,z),"ball")
        if i%3==0 then piece(extras,"Hedge",deep,V(2,.95,1.7),C(x,6.69,z+(if z1< -164 then 1.2 else -1.2)),"ball") end
    end
end
local trees={}
local function tree(x,z,u,tint)
    piece(still,"BlossomTrunk",hex("8A5A3C"),V(10.2*u,1.1*u,1.1*u),C(x,6.35+5.1*u,z)*A(0,0,pi/2),"rod",Enum.Material.Wood)
    local list={}
    for i,q in ipairs({{0,9.2,0,7.4,5.4},{-2.8,7.7,.7,5,3.9},{2.9,8,-.6,5.2,4},{.4,7.7,2.6,4.8,3.7},{-.3,8.1,-2.6,4.9,3.8}}) do
        table.insert(list,{tint:Lerp(white,.06+.28*((i%3)/2)),V(q[4],q[5],q[4])*u,C(q[1]*u,(q[2]+3.6)*u,q[3]*u),"ball"})
    end
    table.insert(trees,{r=rig(still,"BlossomCrown",list),x=x,z=z,phase=x*.13+z*.07})
end
local family={}
local function duck(u,color,wing)
    local list={}
    local function put(c,s,p) table.insert(list,{c,s*u,C(p.Position*u)*p.Rotation,"ball"}) end
    put(color,V(2,1.55,2.7),C(0,.95,.1))
    put(color,V(.9,.8,1),C(0,1.45,1.35))
    put(color,V(1.5,1.45,1.5),C(0,2.35,-.85))
    put(orange,V(.85,.26,.75),C(0,2.2,-1.72))
    for side=-1,1,2 do
        put(wing,V(.5,1,1.7),C(side*.95,1.1,.25))
        put(ink,V(.24,.34,.2),C(side*.42,2.55,-1.5))
        put(white,V(.09,.11,.08),C(side*.38,2.64,-1.59))
    end
    return rig(life,"Garden family",list)
end
local balloons={}
local function balloon(x,y,z,tint,phase)
    local list={
        {tint,V(19,21,19),C(), "ball"},
        {white,V(19.3,5,19.3),C(0,1.4,0),"ball"},
        {tint:Lerp(ink,.18),V(3,7,7),C(0,-9.6,0)*A(0,0,pi/2),"rod"},
        {hex("9B603E"),V(4.4,3.2,4.4),C(0,-16.4,0),nil,Enum.Material.Wood},
        {ink,V(.25,5.4,.25),C(-1.9,-12.6,0)},
        {ink,V(.25,5.4,.25),C(1.9,-12.6,0)},
        {gold,V(2.5,2.2,2.5),C(0,-14,0),"ball"},
    }
    table.insert(balloons,{r=rig(sky,"Festival balloon",list),x=x,y=y,z=z,phase=phase})
end
local function build()
    -- B's generous flower borders, trimmed at the actual Pier Challenge
    -- entrance, primary Sign posts and north/south rescue-cell crossings.
    lawn(9,44,-180.5,-170,false) -- reserved little family garden
    lawn(-19.5,-9,-180.5,-170,true)
    for _,o in ipairs({{56,93},{107,142}}) do
        for side=-1,1,2 do
            local a,b=if side>0 then o[1] else -o[2],if side>0 then o[2] else -o[1]
            lawn(a,b,-180.5,-170,true)
            if side<0 and o[1]==56 then lawn(-74,b,-158,-149,true) else lawn(a,b,-158,-149,true) end
        end
    end
    lawn(20,44,-158,-149,true)
    tree(21,-178,1.15,hex("FF9CC2"))
    tree(-15.5,-178.4,.95,hex("C9A2FF"))
    tree(66,-178,1.2,hex("C9A2FF"))
    tree(-60,-178,1.15,hex("FF9CC2"))
    tree(40,-151,1.1,hex("FFC08A"))
    tree(-132,-178,1.2,hex("C9A2FF"))
    -- Small local family walks within its own decorative plot, not around
    -- the actual 37-stud public plaza rim or over a collectible.
    for i=0,4 do
        family[i+1]=duck(if i==0 then .82 else .42,if i==0 then white else hex("FFE066"),if i==0 then hex("E4ECF5") else gold)
    end
    balloon(70,74,-60,hex("FF6F7D"),1.7)
    balloon(-95,92,-30,hex("6FC7FF"),3.4)
    balloon(150,104,10,hex("FFB83F"),6.8)
    -- Original six-band daytime rainbow, reduced from 96 to 72 parts.
    -- Never an overlapping sky during events, rain, night or LowFX.
    for band,c in ipairs({"FF8C8C","FFC27A","FFF08A","8FE8A8","86C8FF","C3A1FF"}) do
        local r=196-band*5
        for i=0,11 do
            local a=(i+.5)*pi/12
            piece(rainbow,"Fairground rainbow",hex(c),V(r*pi/12+1.2,5.2,.6),C(r*cos(a),r*sin(a)-26,150)*A(0,0,a+pi/2),nil,Enum.Material.Neon,.72)
        end
    end
end
local function animate(t,low)
    for _,q in ipairs(trees) do
        local sway=if low then 0 else .025*sin(t*.9+q.phase)
        pose(q.r,C(q.x,6.35,q.z)*A(sway*.6,0,sway))
    end
    for i,r in ipairs(family) do
        local a=(if low then .8 else t*.22)-i*.62
        local x,z=28+5.5*sin(a),-175+2.2*cos(a)
        local yaw=math.atan2(-5.5*cos(a),2.2*sin(a))
        local step=if low then 0 else sin(t*8+i*1.3)
        pose(r,C(x,6.40+.05*math.abs(step),z)*A(0,yaw,step*.065))
    end
    for _,b in ipairs(balloons) do
        local drift=if low then b.phase else t*.02+b.phase
        pose(b.r,C(b.x+18*sin(drift),b.y+(if low then 0 else 2.4*sin(t*.3+b.phase)),b.z+12*cos(drift)))
    end
end
local function present(group,prefix)
    if not group then return false end
    for _,p in ipairs(group:GetChildren()) do if p.Name:match(prefix) then return true end end
    return false
end
local built,attached,was=false,false,nil
local nextTick=0
local link=Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<nextTick and nextTick-t<1 then return end
    local char=player.Character
    local hrp=char and char:FindFirstChild("HumanoidRootPart")
    local body=char and char:FindFirstChildOfClass("Humanoid")
    local gui=player:FindFirstChild("PlayerGui")
    local harbor=workspace:FindFirstChild("Harbor")
    local active=hrp and body and body.Health>0 and (player:GetAttribute("MapZone") or "starter")=="starter"
        and not player:GetAttribute("SecretObbyActive")
        and not (gui and (gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading") or gui:FindFirstChild("HatchCinema")))
        and harbor and present(harbor:FindFirstChild("MainSpawnHub"),"^GrandWalkable_%d+$")
        and present(harbor:FindFirstChild("GrandRescueCoast"),"^VistaWalkable_%d+$")
    local d=if active then (hrp.Position-V(0,7,-176)).Magnitude else math.huge
    if d>(if attached then 180 else 162) then
        root.Parent=nil attached=false was=nil nextTick=t+.22 return
    end
    local low=player:GetAttribute("LowFX")==true
    nextTick=t+(if low then .2 elseif d>100 then .12 else 1/18)
    if not built then build() built=true end
    if was~=low then
        extras.Parent=if low then nil else root
        sky.Parent=if low then nil else root
        life.Parent=if low then nil else root
    end
    local fair=not low and (player:GetAttribute("Moonlight") or 0)<.1 and (player:GetAttribute("SkyPower") or 0)<.1 and (player:GetAttribute("Cloudy") or 0)<.4
    rainbow.Parent=if fair then root else nil
    if attached and was==low and low then return end
    animate(t,low)
    if not attached then
        for i,p in ipairs(parts) do p.CFrame=frames[i] end
        root.Parent=workspace attached=true
    else
        local mounted,poses={},{}
        for i,p in ipairs(parts) do if p:IsDescendantOf(workspace) then table.insert(mounted,p) table.insert(poses,frames[i]) end end
        if #mounted>0 then workspace:BulkMoveTo(mounted,poses,Enum.BulkMoveMode.FireCFrameChanged) end
    end
    was=low
end)
script.Destroying:Connect(function()
    link:Disconnect()
    if not extras.Parent then extras:Destroy() end
    if not life.Parent then life:Destroy() end
    if not sky.Parent then sky:Destroy() end
    if not rainbow.Parent then rainbow:Destroy() end
    root:Destroy()
end)
