-- The harbor welcome, adapted from the ArrivalGarden concept in Claude's
-- start-garden patch. Decorations stay local and never become pickup targets.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local navy,ink,cream,gold=hex("163556"),hex("241D37"),hex("FFF5DE"),hex("FFB327")
local coral,honey,sun=hex("E64344"),hex("FFA329"),hex("FFCD35")
local up=A(0,0,pi/2)
local function group(name,parent)
    local m=Instance.new("Model")
    m.Name=name
    m.Parent=parent
    return m
end
local park=group("CaptainsCove")
local garden=group("BlossomBeds",park)
local detail=group("Petals",park)
local captain=group("Skipper",park)
local function piece(parent,name,color,size,cf,shape)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material,p.Color,p.Size,p.CFrame=Enum.Material.SmoothPlastic,color,size,cf
    if shape=="round" then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    elseif shape=="disc" then p.Shape=Enum.PartType.Cylinder end
    p.Parent=parent
    return p
end

-- One bank of poses, all in the same local space. The head and cap turn
-- together. The wing hinges at its shoulder instead of scaling the feathers.
local parts,frames={},{}
local body,face,wing={},{},{}
local function sculpt(joint,name,color,size,cf,shape)
    local p=piece(captain,name,color,size,C(),shape or "round")
    local index=#parts+1
    parts[index],frames[index]=p,C()
    joint[index]=cf
    return p
end
local function pose(joint,cf)
    for i,rest in pairs(joint) do frames[i]=cf*rest end
end
local function buildCaptain()
    sculpt(body,"Hull",sun,V(16,13,18),C(0,8,1))
    sculpt(body,"Bib",cream,V(11.8,9.6,8.3),C(0,7,-4.4))
    sculpt(body,"Tail",gold,V(5.8,5.8,7),C(0,11,8.1)*A(-.62,0,0))
    sculpt(body,"RestingWing",honey,V(4.8,6.2,10.6),C(7,8.6,1)*A(-.21,0,.15))
    sculpt(body,"WingTip",sun,V(4.5,4.3,7.7),C(7.9,9.3,1.4)*A(-.31,0,.18))
    sculpt(wing,"Salute",honey,V(6.1,4.2,5.1),C(-2,0,0))
    for i=-1,1 do
        sculpt(wing,"Feather",sun,V(4.4-i*i*.9,1.95,2.9),C(-4.1+i*i*.65,i*1.15,-.8)*A(0,0,-i*.24))
    end
    -- Knotted scarf, with a short swallowtail over the bib.
    sculpt(body,"Collar",coral,V(13.4,3.3,13),C(0,12.1,-1.7)*A(-.05,0,.08))
    sculpt(body,"Scarf",hex("BC2942"),V(3.3,5,1.7),C(-2.3,9.25,-8)*A(.07,0,-.43))
    sculpt(body,"Scarf",coral,V(2.4,4.5,1.3),C(-.3,9.35,-8.35)*A(.12,0,.24))
    sculpt(body,"Knot",hex("FA5347"),V(3,2.7,2.15),C(-1.2,11.2,-8.05))

    sculpt(face,"Head",hex("FFDA47"),V(15.6,14.25,14.6),C())
    for s=-1,1,2 do
        local eye=C(s*3.32,.38,-6.54)*A(0,-s*.43,0)
        sculpt(face,"Eye",ink,V(1.82,2.46,1.16),eye)
        sculpt(face,"Catchlight",cream,V(.61,.7,.35),eye*C(.22,.5,-.5))
        sculpt(face,"Catchlight",hex("87CCEA"),V(.32,.32,.16),eye*C(-.21,-.53,-.5))
        sculpt(face,"Cheek",hex("FF8561"),V(2.24,1.08,.64),C(s*5.01,-1.43,-5.36)*A(0,-s*.65,-s*.11))
        sculpt(face,"Brow",honey,V(1.73,.54,.51),C(s*3.41,2.69,-5.94)*A(-.24,-s*.48,-s*.16))
    end
    sculpt(face,"LowerBill",hex("F06523"),V(5.76,1.52,4.32),C(0,-2.52,-7.18)*A(-.10,0,0))
    sculpt(face,"Smile",hex("8F382D"),V(6.08,.77,4.66),C(0,-2.04,-7.44))
    sculpt(face,"Bill",hex("FF9329"),V(6.87,1.72,5.55),C(0,-1.48,-7.4)*A(.08,0,0))
    for s=-1,1,2 do
        sculpt(face,"Nostril",hex("C55322"),V(.43,.21,.56),C(s*.91,-.68,-8.3))
    end
    -- A soft white crown, dark patent peak and gold anchor on a tilted cap.
    local cap=C(.38,5.68,.12)*A(.10,-.12,-.13)
    sculpt(face,"Brim",navy,V(1.72,10.8,10.8),cap*up,"disc")
    sculpt(face,"Peak",ink,V(9.95,.88,5.7),cap*C(0,-.54,-4.6)*A(-.14,0,0))
    sculpt(face,"Cord",gold,V(.35,11.04,11.04),cap*C(0,-.14,0)*up,"disc")
    sculpt(face,"Crown",cream,V(13.35,5.7,12.3),cap*C(0,2.1,-.36))
    sculpt(face,"Badge",navy,V(.58,3.26,3.26),cap*C(0,1.87,-6.41)*A(0,pi/2,0),"disc")
    local crest=cap*C(0,1.84,-6.81)
    sculpt(face,"Anchor",gold,V(.31,1.95,.23),crest,"bar")
    sculpt(face,"Anchor",gold,V(1.39,.27,.22),crest*C(0,.33,0),"bar")
    sculpt(face,"Anchor",gold,V(.55,.55,.32),crest*C(0,1,0))
    for s=-1,1,2 do
        sculpt(face,"Anchor",gold,V(1.22,.33,.25),crest*C(s*.48,-.7,0)*A(0,0,.55*s),"bar")
    end
end
-- The waterline stays fixed while the duck rocks in its buoy.
local home=CFrame.lookAt(V(25,0,-117),V(0,0,-192))
local function makeBuoy()
    local float=group("LifeRing",park)
    for i=0,15 do
        local a=i*pi/8
        local at=home*A(0,a,0)*C(0,4.44,-9.55)
        piece(float,"Float",if i%4<2 then coral else cream,V(5.75,3.45,3.94),at,"round")
        if i%2==0 then
            piece(detail,"Ripple",hex("CAF9F5"),V(5.5,.29,1.65),home*A(0,a+.13,0)*C(0,3.22,-11.75),"round")
        end
    end
end

-- Hand-placed beds leave the crosswalk, first-rescue turn, turtle and signposts clear.
local jade,leaf,lime=hex("187D64"),hex("36AD66"),hex("89DD61")
local function bed(x,z,wide,flower)
    local cf=C(x,6.30,z)
    piece(garden,"Border",hex("F8D29B"),V(wide,.35,5.8),cf)
    piece(garden,"Lawn",leaf,V(wide-.42,.4,5.38),cf*C(0,.12,0))
    for i=-1,1 do
        local pos=cf*C((wide*.5-2.5)*i,0,if i==0 then -.35 else .12)
        piece(garden,"Hedge",if i==0 then lime else jade,V(5.2,2.65,4.64),pos*C(0,.49,0),"round")
        piece(garden,"Leaf",leaf,V(1.52,3.7,1.48),pos*C(1,1.51,.2)*A(-.23,0,-.69),"round")
        piece(garden,"Leaf",lime,V(1.32,3.34,1.38),pos*C(-.76,1.48,0)*A(.16,0,.66),"round")
        local bud=pos*C(.16,1.98,-1.39)*A(.43,0,i*.67)
        for n=1,5 do
            piece(detail,"Petal",flower,V(.78,1.12,.47),bud*A(0,0,n*pi*.4)*C(0,.57,0),"round")
        end
        piece(garden,"Bud",if flower==cream then gold else cream,V(.88,.89,.61),bud*C(0,0,-.16),"round")
    end
end
local function tree(x,z,s,tint)
    local at=C(x,6.30,z)
    local wood=hex("904932")
    piece(garden,"Stem",wood,V(7*s,1.27*s,1.27*s),at*C(0,3.5*s,0)*A(0,0,pi/2+.1),"disc")
    for side=-1,1,2 do
        piece(garden,"Bough",wood,V(4*s,.7*s,.7*s),at*C((side*1.09-.33)*s,4.7*s,0)*A(0,0,side*.87),"disc")
    end
    for i,d in ipairs({{0,7.49,0,6.8,5.8},{-2.8,6,.3,5,4},{2.91,6.2,-.42,5,4.6},
        {.6,6.3,2.5,4.9,4.2},{-.8,6.37,-2.2,5.24,4},{1.7,8.6,-1.55,3.9,3.22}}) do
        piece(garden,"Blossom",tint:Lerp(cream,({.22,.06,.28,.12,.16,.42})[i]),
            V(d[4],d[5],d[4])*s,at*C(d[1]*s,d[2]*s,d[3]*s),"round")
    end
    for i=1,5 do
        local a=i*1.2566
        piece(detail,"Fruit",cream,V(.52,.51,.51)*s,at*C((cos(a)*1.61-.8)*s,(sin(a)*1.17+6.3)*s,-4.16*s),"round")
    end
end
local function plant()
    bed(17,-177.1,15,hex("F8546A"))
    bed(-18,-177.1,7.2,cream)
    -- Stay inside the true 52-stud disk and clear of the authored planter at (28,-157).
    bed(14,-154,13,cream)
    tree(14,-154,.96,hex("FF77A9"))
    tree(-18.45,-151,.91,hex("AD84FF"))
    for s=-1,1,2 do
        local base=C(-18.45+s*1.14,7.08,-151.1)
        piece(garden,"Shrub",if s==1 then leaf else jade,V(3.4,2.36,4.7),base,"round")
        piece(detail,"Shrub",lime,V(2.6,1.9,3.4),base*C(.32,.44,-.5),"round")
    end
end

local function animate(t,low)
    -- Ease in and out of a greeting, with two short beats at the raised wrist.
    local phase=t%8.8
    local hello=if low then 0 else math.clamp(math.min(phase/.65,(2.42-phase)/.62),0,1)
    hello=hello*hello*(3-2*hello)
    local rock=if low then 0 else sin(t*.95)
    local bob=if low then 0 else .35*sin(t*1.55)
    local base=home*C(0,bob,0)*A(rock*.027,0,rock*.036-hello*.039)
    local turn=if low then 0 else .115*sin(.72*t)
    pose(body,base)
    pose(face,base*C(0,17.72,-2.46)*A(-.066+.024*rock,turn,.061+.075*hello))
    pose(wing,base*C(-6.6,9,-.4)*A(0,-.37,-.34+hello*(1.38+.28*sin(7.8*phase))))
end

local built,attached,lastLow=false,false,nil
local nextTick=0
local connection=Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<nextTick and nextTick-t<1 then return end
    local char=player.Character
    local hrp=char and char:FindFirstChild("HumanoidRootPart")
    local active=hrp and (player:GetAttribute("MapZone") or "starter")=="starter"
        and not player:GetAttribute("SecretObbyActive")
    local d=if active then (hrp.Position-V(10,7,-150)).Magnitude else math.huge
    if d>(if attached then 225 else 206) then
        if attached then park.Parent=nil;attached=false end
        nextTick=t+.22
        return
    end
    local low=player:GetAttribute("LowFX")==true
    nextTick=t+(if low then .15 elseif d>130 then .12 else 1/24)
    if attached and lastLow==low and low then return end
    if not built then
        buildCaptain()
        makeBuoy()
        plant()
        built=true
    end
    if lastLow~=low then detail.Parent=if low then nil else park end
    animate(t,low)
    if not attached then
        -- Pose out of sight so there is no one-frame pile at the map origin.
        for i,p in ipairs(parts) do p.CFrame=frames[i] end
        park.Parent=workspace
        attached=true
    else
        workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
    end
    lastLow=low
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    if not detail.Parent then detail:Destroy() end
    park:Destroy()
end)
