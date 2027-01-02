-- Additive terrain-independent island prototype. Original Harbor and Terrain
-- remain untouched. Geometry is real; access/progression/huge hazards are OFF.
local Rep=game:GetService("ReplicatedStorage")
local M=require(Rep.Shared.MapExpansionPolicy)
local root=Instance.new("Model")
root.Name="MapExpansionPreview"
root:SetAttribute("PortalsWired",M.PortalsWired)
root:SetAttribute("HazardsWired",M.HazardsWired)
root.Parent=workspace
local pieces=0
local function make(parent,class,props)
    local object=Instance.new(class)
    for k,v in pairs(props) do object[k]=v end
    object.Parent=parent
    return object
end
local function group(parent,name)
    return make(parent,"Model",{Name=name})
end
local function part(parent,name,at,size,tint,solid,material,shape,cf,alpha)
    pieces+=1
    if pieces%40==0 then task.wait() end
    return make(parent,"Part",{
        Name=name,Anchored=true,CanCollide=solid,CanQuery=solid,CanTouch=false,CastShadow=false,
        CFrame=cf or CFrame.new(at),Size=size,Color=Color3.fromHex(tint),
        Material=material or Enum.Material.SmoothPlastic,Shape=shape or Enum.PartType.Block,
        Transparency=alpha or 0,
    })
end
local function V(x,y,z) return Vector3.new(x,y,z) end
local function disc(parent,name,x,y,z,r,h,tint,solid,material,alpha)
    local at=V(x,y,z)
    return part(parent,name,at,V(h,r*2,r*2),tint,solid,material,Enum.PartType.Cylinder,
        CFrame.new(at)*CFrame.Angles(0,0,math.pi/2),alpha)
end
local function beam(parent,name,a,b,width,tint,material,depth)
    local at=(a+b)/2
    return part(parent,name,at,V(width,depth or width,(a-b).Magnitude),tint,false,material,nil,CFrame.lookAt(at,b))
end
local function board(parent,name,x,y,z,w,h,d,tint,solid,material)
    return part(parent,name,V(x,y,z),V(w,h,d),tint,solid,material)
end
local function sign(parent,x,y,z,title,subtitle,tint,range)
    local anchor=board(parent,"Sign anchor",x,y,z,.2,.2,.2,"17344A",false)
    anchor.Transparency=1
    local gui=make(anchor,"BillboardGui",{
        Name="Wayfinding",Size=UDim2.fromOffset(250,65),MaxDistance=range or 90,
        AlwaysOnTop=false,StudsOffsetWorldSpace=V(0,0,0),
    })
    local box=make(gui,"Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromHex("142B42"),
        BorderSizePixel=0,BackgroundTransparency=.1})
    make(box,"UICorner",{CornerRadius=UDim.new(0,10)})
    make(box,"UIStroke",{Color=Color3.fromHex(tint),Thickness=2})
    make(box,"TextLabel",{Position=UDim2.fromOffset(5,4),Size=UDim2.new(1,-10,0,30),BackgroundTransparency=1,
        Font=Enum.Font.FredokaOne,TextStrokeColor3=Color3.fromHex("291B24"),TextStrokeTransparency=.12,TextColor3=Color3.fromHex(tint),Text=title,TextScaled=true})
    make(box,"TextLabel",{Name="GateStatus",Position=UDim2.fromOffset(6,34),Size=UDim2.new(1,-12,0,25),BackgroundTransparency=1,
        Font=Enum.Font.FredokaOne,TextStrokeColor3=Color3.fromHex("291B24"),TextStrokeTransparency=.12,TextColor3=Color3.fromHex("E8F3FF"),Text=subtitle,TextScaled=true})
end
local palettes={
    harbor={land="FFE5A7",inner="91E64B",water="BDF5F1",trim="FFD847",rock="D99062"},
    coral={land="FFE5A7",inner="FFB299",water="BDF5F1",trim="FF7D65",rock="D99062"},
    market={land="FFE5A7",inner="F5C96B",water="BDF5F1",trim="FFD847",rock="D99062"},
    mangrove={land="FFE5A7",inner="91E64B",water="BDF5F1",trim="55C442",rock="D99062"},
    moon={land="FFE5A7",inner="C9A5FF",water="BDF5F1",trim="A075F5",rock="D99062"},
    storm={land="BDB1EC",inner="9C8DDD",edge="FFF3D6",water="59C8ED",trim="D1A4FF",rock="4B58A6"},
    ember={land="E39578",inner="9D4945",water="F5A866",trim="FFE088",rock="76403E"},
    aurora={land="E4ECF7",inner="CFDDF0",edge="8C7BE0",water="9FD8F5",trim="AAF9FA",rock="6B8DB7"},
}
local function shelter(parent,x,z,tint,storm,toy)
    disc(parent,"Rest pavilion inlay",x,6.06,z,9,.08,tint,false)
    for _,dx in ipairs({-6,6}) do for _,dz in ipairs({-5,5}) do
        board(parent,"Pavilion column",x+dx,9.5,z+dz,.85,7,.85,if storm then "4658A5" else "B28052",false,Enum.Material.Wood)
    end end
    if toy then
        part(parent,"Pavilion roof",V(x,13.7,z),V(15,2.5,13),tint,false,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
    else
        board(parent,"Pavilion roof",x,13.1,z,15,.8,13,if storm then "7D85D8" else tint,false,Enum.Material.SmoothPlastic)
    end
    board(parent,"Bench",x,7.5,z+3,8,.9,1.6,if storm then "A9A2F0" else "DDA76D",false,Enum.Material.Wood)
end
local function palm(parent,x,z,tint,toy)
    beam(parent,"Palm trunk",V(x,6,z),V(x+1.4,17,z),1.0,"9E7852",Enum.Material.Wood)
    for i=0,4 do
        local a=i*math.pi*2/5
        if toy then
            part(parent,"Palm canopy",V(x+1.4+math.cos(a)*3.5,17.4,z+math.sin(a)*3.5),V(7.5,5.7,7.5),if i%2==0 then "91E64B" else "55C442",false,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
        else beam(parent,"Palm canopy",V(x+1.4,17,z),V(x+1.4+math.cos(a)*7,15.6,z+math.sin(a)*7),.55,tint,Enum.Material.Grass,2.3) end
    end
end
local function crystal(parent,x,z,tint,height)
    local at=V(x,6+height/2,z)
    part(parent,"Stormglass spire",at,V(3.5,height,3.5),tint,false,Enum.Material.Glass,nil,
        CFrame.new(at)*CFrame.Angles(.15,math.pi/4,-.13),.08)
end
local function landmark(parent,p,pal,zone)
    -- Off the central run: clear wave/bridge routes, no hidden obstacles.
    local x,z=p.x,p.z
    if p.route==0 then
        disc(parent,"Exchange compass",x,6.12,z,20,.09,pal.trim,false)
        disc(parent,"Exchange compass center",x,6.18,z,16,.06,pal.inner,false)
        if p.id:match("^outer_rescue_") then
            disc(parent,"Local bank rim",x,6.16,z,18,.06,"FFF4DF",false)
            disc(parent,"Local bank inner",x,6.20,z,17.1,.025,pal.trim,false)
            -- Low crossed paths from each bridge, visible without collision.
            board(parent,"Rescue route east-west",x,6.095,z,p.r*1.85,.05,12,"EAC38D",false,Enum.Material.WoodPlanks)
            board(parent,"Rescue route north-south",x,6.105,z,12,.05,p.r*1.85,"EAC38D",false,Enum.Material.WoodPlanks)
        end
        sign(parent,x,12,z-17,if p.id:match("^outer_rescue_") then p.title else zone.title,"BANK RESCUED DUCKS",pal.trim,110)
        return
    end
    local d=zone.routes[p.route]
    local sideX,sideZ=-d.dz,d.dx
    for _,s in ipairs({-1,1}) do
        local sx,sz=x+sideX*s*(p.r-17),z+sideZ*s*(p.r-17)
        shelter(parent,sx,sz,pal.trim,p.palette=="storm",zone.id=="outer")
        sign(parent,sx,16,sz,"SHORE SHELTER","Coastal landmark",pal.trim,66)
    end
    local innerX,innerZ=x-d.dx*(p.r-13),z-d.dz*(p.r-13)
    sign(parent,innerX,14,innerZ,string.upper(p.title),"Rescue route / bank your flock",pal.trim)
    local lx,lz=x+d.dx*(p.r*.57),z+d.dz*(p.r*.57)
    if p.palette=="coral" then
        -- The linked north approach now runs through this old centerline.
        -- Shift the whole decorative tower onto the side of Coral Watch,
        -- still fully inside its island and clear of the actual pickup lane.
        lx,lz=lx+sideX*34,lz+sideZ*34
        disc(parent,"Coral watch base",lx,8.5,lz,8,5,pal.rock,false)
        disc(parent,"Coral watch tower",lx,17,lz,4.8,17,"F1DFCD",false,Enum.Material.SmoothPlastic)
        disc(parent,"Coral watch band",lx,17,lz,5,5,pal.trim,false)
        disc(parent,"Watch light",lx,27,lz,3.2,4,"FFE4A4",false,Enum.Material.Neon)
    elseif p.palette=="market" then
        for s=-1,1 do shelter(parent,lx+sideX*s*15,lz+sideZ*s*15,pal.trim,false,zone.id=="outer") end
    elseif p.palette=="mangrove" then
        for s=-1,1 do palm(parent,lx+sideX*s*11,lz+sideZ*s*11,"45C98A",zone.id=="outer") end
    elseif p.palette=="moon" then
        for s=-1,1 do
            board(parent,"Moon lookout pillar",lx+sideX*s*5,11,lz+sideZ*s*5,2,10,2,"A6A0C9",false)
        end
        beam(parent,"Moon lookout crossbeam",V(lx-sideX*6,16,lz-sideZ*6),V(lx+sideX*6,16,lz+sideZ*6),1.8,pal.trim,Enum.Material.Metal)
    elseif p.palette=="ember" then
        for s=-1,1 do
            local fx,fz=lx+sideX*s*14,lz+sideZ*s*14
            disc(parent,"Forge ember pedestal",fx,7,fz,5,2,pal.rock,false,Enum.Material.Slate)
            crystal(parent,fx,fz,pal.trim,18-4*math.abs(s))
        end
    elseif p.palette=="aurora" then
        for s=-1,1 do
            local fx,fz=lx+sideX*s*12,lz+sideZ*s*12
            crystal(parent,fx,fz,pal.trim,19-5*math.abs(s))
        end
    else
        for s=-1,1 do crystal(parent,lx+sideX*s*8,lz+sideZ*s*8,pal.trim,15-2*math.abs(s)) end
    end
end
local function buildZone(zone)
    local model=group(root,zone.id)
    local sea=zone.sea
    local w,d=sea.maxX-sea.minX,sea.maxZ-sea.minZ
    local cx,cz=(sea.maxX+sea.minX)/2,(sea.maxZ+sea.minZ)/2
    local isStorm=zone.id~="outer"
    -- Main1 shares the original water sheet; no coplanar Z-fighting.
    if isStorm then board(model,"Sea surface",cx,0,cz,w,6,d,if zone.id=="embervault" then "B85D60" elseif zone.id=="aurora" then "2B6E9E" else "349EE4",false) end
    local bottom=board(model,"Wade floor",cx,1.1,cz,w,1,d,"CBB99D",true)
    bottom.Transparency=1
    for _,p in ipairs(zone.islands) do
        local island=group(model,p.id)
        local pal=palettes[p.palette]
        disc(island,"Coastal shallows",p.x,3.09,p.z,p.r+5,.15,pal.water,false)
        disc(island,"Island skirt",p.x,3.65,p.z,p.r+1.2,1.2,pal.rock,false)
        -- This top surface is the exact walkable circle from policy.
        local ground=if zone.id=="aurora" then Enum.Material.Snow elseif zone.id=="stormglass" then Enum.Material.Marble elseif isStorm then Enum.Material.Slate else Enum.Material.Sand
        disc(island,"Walkable island",p.x,4.55,p.z,p.r,2.9,pal.edge or pal.land,true,if pal.edge then Enum.Material.SmoothPlastic else ground)
        if pal.edge then disc(island,"Shore ground",p.x,6.015,p.z,p.r-2.4,.03,pal.land,false,ground) end
        disc(island,"Inland surface",p.x,6.04,p.z,p.r*.73,.08,pal.inner,false,if isStorm then ground else Enum.Material.Grass)
        if p.route~=0 then
            local d0=zone.routes[p.route]
            local size=if d0.dx==0 then V(18,.055,p.r*1.7) else V(p.r*1.7,.055,18)
            part(island,"Central route inlay",V(p.x,6.10,p.z),size,if zone.id=="stormglass" then "9A9FF1" elseif isStorm then pal.trim else "E9B980",false,Enum.Material.WoodPlanks)
        end
        for i=0,7 do
            local a=(i+.5)*math.pi/4
            local rr=p.r*.86
            local x,z=p.x+math.cos(a)*rr,p.z+math.sin(a)*rr
            part(island,"Shore rock",V(x,6.7,z),V(5,2.5,4),pal.rock,false,Enum.Material.Slate,Enum.PartType.Ball)
        end
        landmark(island,p,pal,zone)
    end
    for _,b in ipairs(zone.bridges) do
        local bridgeModel=group(model,b.id)
        board(bridgeModel,"Walkable bridge",b.x,5.5,b.z,b.w,1,b.d,if zone.id=="stormglass" then "7779CD" elseif isStorm then palettes[zone.islands[1].palette].rock else "D99B55",true,
            if isStorm then Enum.Material.Slate else Enum.Material.WoodPlanks)
        local alongZ=b.dz~=0
        for _,s in ipairs({-1,1}) do
            local sx=b.x+(if alongZ then s*(b.w/2-.35) else 0)
            local sz=b.z+(if alongZ then 0 else s*(b.d/2-.35))
            board(bridgeModel,"Route fascia",sx,5.92,sz,if alongZ then .65 else b.w,.23,
                if alongZ then b.d else .65,if isStorm then "C39BFF" else "FFD847",false)
        end
        for _,s in ipairs({-.35,.35}) do
            local x=b.x+(if alongZ then 0 else s*b.w)
            local z=b.z+(if alongZ then s*b.d else 0)
            for _,side in ipairs({-1,1}) do
                local px=x+(if alongZ then side*(b.w/2-1) else 0)
                local pz=z+(if alongZ then 0 else side*(b.d/2-1))
                disc(bridgeModel,"Bridge piling",px,4,pz,1.0,6,"A96F43",false,Enum.Material.Wood)
                if isStorm then disc(bridgeModel,"Bridge nav cap",px,7.15,pz,1.1,.3,"D1A4FF",false)
                else part(bridgeModel,"Bridge nav cap",V(px,7.15,pz),V(2.2,1.1,2.2),"FFD847",false,Enum.Material.SmoothPlastic,Enum.PartType.Ball) end
            end
        end
    end
end
for _,zoneId in ipairs(M.ZoneOrder) do buildZone(M.Zones[zoneId]) end
-- Each half meets on one plane without a teleport gap.
local L=M.Link
local starterLink=group(root,"StarterLink")
local outerLink=group(root.outer,"LinkedHarborPromenade")
local function promenade(parent,a,b)
    local mid=(a+b)/2
    local support=board(parent,"Walkable promenade",0,5.5,mid,L.halfWidth*2,1,b-a,"DEA96B",true,Enum.Material.WoodPlanks)
    support.Transparency=1
    -- Keep collision precisely at Y6; one continuous visible wood layer
    -- tops out at Y6.08 rather than fighting old sand or the arrival plaza.
    -- Same physical footprint, full-height fascia down to Y5, no floating skin.
    board(parent,"Visible promenade deck",0,5.54,mid,L.halfWidth*2,1.08,b-a,"DEA96B",false,Enum.Material.WoodPlanks)
    for _,s in ipairs({-1,1}) do
        board(parent,"Honey edge rail",s*(L.halfWidth-.22),6.12,mid,.44,.18,b-a,"F8CE83",false,Enum.Material.Wood)
        board(parent,"Teal route ribbon",s*(L.halfWidth-.85),6.07,mid,.28,.07,b-a,"37D5C2",false,Enum.Material.Neon)
        for z=a+4,b-2,8 do
            disc(parent,"Promenade piling",s*(L.halfWidth-1.1),4,z,.77,5.5,"8A583F",false,Enum.Material.Wood)
            disc(parent,"Lantern cap",s*(L.halfWidth-1.1),7.05,z,.82,.36,"FFE9A3",false,Enum.Material.Neon)
        end
    end
    for z=a+6,b-2,12 do
        board(parent,"Route arrow stem",0,6.10,z,1.5,.035,2.5,"FFF1BD",false)
        beam(parent,"Arrow arm west",V(0,6.11,z+2),V(-1.6,6.11,z+.3),.4,"FFF1BD",Enum.Material.SmoothPlastic,.035)
        beam(parent,"Arrow arm east",V(0,6.11,z+2),V(1.6,6.11,z+.3),.4,"FFF1BD",Enum.Material.SmoothPlastic,.035)
    end
end
promenade(starterLink,L.startZ,L.seamZ)
promenade(outerLink,L.seamZ,L.endZ)
disc(outerLink,"Decorative lagoon rim",0,3.18,L.plazaZ,L.plazaR+4,.3,"62E1C8",false)
disc(outerLink,"Stone plaza skirt",0,3.8,L.plazaZ,L.plazaR+1,1.25,"A5AC92",false,Enum.Material.Slate)
disc(outerLink,"Walkable arrival plaza",0,4.55,L.plazaZ,L.plazaR,2.9,"F7DDA7",true,Enum.Material.Sand,1)
-- Mutually stagger the visible sand/inlay/wood surfaces (Y6.03/.06/.08).
-- The original north island is Y6. Preserve all actual collision below.
disc(outerLink,"Visible arrival plaza",0,4.565,L.plazaZ,L.plazaR,2.93,"F7DDA7",false,Enum.Material.Sand)
disc(outerLink,"Green plaza inlay",0,6.045,L.plazaZ,L.plazaR-3,.03,"9DD975",false,Enum.Material.Grass)
for _,s in ipairs({-1,1}) do
    local x=s*13
    palm(outerLink,x,L.plazaZ+5,"39CD84",true)
    disc(outerLink,"Flower bed",x,6.12,L.plazaZ-6,4.5,.22,"55BD93",false,Enum.Material.Grass)
    for i=0,4 do
        local a=i*math.pi*2/5
        part(outerLink,"Coral flower",V(x+math.cos(a)*2.4,6.9,L.plazaZ-6+math.sin(a)*2.4),V(.85,1.4,.85),
            "FF8888",false,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
    end
    board(outerLink,"Lookout bench",x,7.1,L.plazaZ-1,5,.75,1.7,"B98157",false,Enum.Material.WoodPlanks)
end
for _,s in ipairs({-1,1}) do
    local x=s*(L.halfWidth+1.7)
    board(starterLink,"Promenade arch column",x,12,L.startZ+3,1.7,12,1.7,"34666D",false,Enum.Material.Wood)
    disc(starterLink,"Promenade column lantern",x,18.8,L.startZ+3,1.1,1.7,"FFE5A4",false,Enum.Material.Neon)
end
beam(starterLink,"Promenade arch beam",V(-9.7,18,L.startZ+3),V(9.7,18,L.startZ+3),1.2,"2CA9AC",Enum.Material.Wood,1.9)
sign(starterLink,0,23,L.startZ+3,"WALK TO OUTER HARBOR","Free boardwalk / bank flock first","FFE3A6",135)
sign(outerLink,0,15,L.seamZ+15,"LINKED HARBOR / CORAL WATCH","Continue to exchange / bank before returning","FFE3A6",95)
sign(outerLink,0,14,L.endZ-2,"STARTER HARBOR BOARDWALK","Walk back north / bank flock first","FFE3A6",82)
-- The first marker is inside the legacy 44-stud player camera envelope,
-- not at the distant ferry. High anchor avoids covering a ground pickup.
sign(root,0,16,27,"SOUTH PIER / OPTIONAL","Walk to Outer or take south ferry","FFE3A6",85)
for _,s in ipairs({-1,1}) do
    board(root,"South promenade wayfinder",s*6.8,6.15,25,.5,.16,6,"37D5C2",false,Enum.Material.Neon)
    disc(root,"South promenade marker",s*7.2,7.4,27,.43,.5,"FFE9A3",false,Enum.Material.Neon)
end
-- Visible matched ferry vessels explain the short within-Main1 transit.
-- Both stay outside walkable surfaces, noninteractive until authority binds.
local function ferry(name,x,z)
    local boat=group(root,name)
    board(boat,"Ferry keel",x,3.3,z,7.7,1.8,19,"1B3D57",false,Enum.Material.Wood)
    board(boat,"Ferry hull",x,4.2,z,9,1.1,20,"29B0C6",false,Enum.Material.SmoothPlastic)
    board(boat,"Ferry deck",x,4.87,z,9.4,.26,20.3,"EDBE80",false,Enum.Material.WoodPlanks)
    board(boat,"Ferry cabin",x,6.4,z-3.5,6.4,2.8,6.8,"F0DFBA",false)
    board(boat,"Cabin windows",x,6.8,z-3.5,6.6,1.1,6.95,"5D9FBA",false,Enum.Material.Glass)
    part(boat,"Ferry roof",V(x,8.4,z-3.5),V(7.1,1.45,7.8),"FF7D65",false,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
    for _,s in ipairs({-1,1}) do
        board(boat,"Ferry railing",x+s*4.3,5.65,z+4.2,.18,.9,9,"F5D6A4",false,Enum.Material.Metal)
    end
    disc(boat,"Ferry nav light",x,8.65,z-3.5,.35,.5,"FFCC55",false,Enum.Material.Neon)
    sign(boat,x,11,z,"MAIN1 FERRY",if name=="Starter Outer Harbor Ferry Boat" then "Outer Harbor / free / bank first" else "Starter Harbor / free / bank first", "FFCC55",72)
end
ferry("Starter Outer Harbor Ferry Boat",-29,101)
ferry("Outer Harbor Return Ferry Boat",-43,M.Zones.outer.z-38)
-- Full-sized open arches. No opaque force-field plane, prompt, touch or remote.
-- The original starter gate is entirely noncollidable and placed off the
-- radial route centers; the visual frame is never movement authority.
for _,gate in ipairs(M.Gates) do
    local g=group(root,gate.id)
    g:SetAttribute("GateId",gate.id)
    g:SetAttribute("ZoneId",gate.from)
    g:SetAttribute("GateEnabled",false)
    local tint=if gate.to=="embervault" or gate.from=="embervault" then "FFAD65" elseif gate.to=="aurora" or gate.from=="aurora" then "AAF9FA" elseif gate.requiresEarnedUnlock or gate.from=="stormglass" then "D1A4FF" else "FFCC55"
    local ferryGate=gate.id==M.Ferry.PlazaGateId or gate.id==M.Ferry.ReturnGateId
    local center=V(gate.x,6,gate.z)
    local cf=CFrame.lookAt(center,center+V(gate.nx,0,gate.nz))
    local function localAt(x,y,z) return (cf*CFrame.new(x,y,z)).Position end
    local w,h=gate.width,gate.height
    for _,s in ipairs({-1,1}) do
        local x=s*(w/2-1.8)
        local at=localAt(x,(h-5)/2,0)
        part(g,"Gate column",at,V(3.6,h-5,3.5),if ferryGate then "D99B55" else "32458A",false,if ferryGate then Enum.Material.SmoothPlastic else Enum.Material.Metal,nil,cf*CFrame.new(x,(h-5)/2,0))
        local accent=localAt(x-s*.85,(h-5)/2,-1.79)
        part(g,"Column inlay",accent,V(.35,h-6,.15),tint,false,Enum.Material.Neon,nil,cf*CFrame.new(x-s*.85,(h-5)/2,-1.79))
        part(g,"Pier foot",localAt(x,1.0,0),V(4.2,2,4.2),if ferryGate then "FFE5A7" else "8792CD",false,if ferryGate then Enum.Material.SmoothPlastic else Enum.Material.Slate,nil,cf*CFrame.new(x,1,0))
    end
    local function archPoint(i)
        local a=math.pi*(1-i/8)
        return localAt((w/2-1.8)*math.cos(a),h-5+4*math.sin(a),0)
    end
    for i=0,7 do
        local a,b=archPoint(i),archPoint(i+1)
        if gate.from=="starter" or gate.from=="outer" then
            part(g,"Arch segment",(a+b)/2,V(3.2,3.2,(a-b).Magnitude+1.1),if ferryGate then "FF7D65" else "A075F5",false,Enum.Material.SmoothPlastic,Enum.PartType.Ball,CFrame.lookAt((a+b)/2,b))
        else beam(g,"Arch segment",a,b,2.5,"7483D2",Enum.Material.Metal,2.5) end
        beam(g,"Arch accent",a+V(0,.8,0),b+V(0,.8,0),.28,tint,Enum.Material.Neon)
    end
    if gate.walkthrough then
        -- Translucent non-queryable aperture: walk through its exact plane.
        local screen=part(g,"Portal aperture",localAt(0,(h-6)/2,0),V(w-7.2,h-6,.24),tint,false,
            Enum.Material.Neon,nil,cf*CFrame.new(0,(h-6)/2,0),.68)
        screen:SetAttribute("TransitVisualOnly",true)
        -- Thin diagonal filaments remain behind the doorway; no solid-looking
        -- prop obstructing the floor, no particles or collision/authority.
        for i=-2,2 do
            local a=localAt(i*(w-8)/5,2,.14)
            local b=localAt(i*(w-8)/5+2,h-8,.14)
            beam(g,"Portal shimmer",a,b,.12,tint,Enum.Material.Neon,.10).Transparency=.45
        end
    end
    local requirement=if gate.id=="main2_gate" then "400 physical / level 10 / jump 4 / 3 certificates / prestige 1"
        elseif gate.id=="ember_gate" then "650 rescues / level 23 / 9 Citadel sites"
        elseif gate.id=="aurora_gate" then "900 rescues / level 29 / 9 Embervault sites"
        else "Free travel / bank first"
    sign(g,gate.x,6+h+(if ferryGate then .8 else 3),gate.z,if gate.id=="main2_gate" then "STORMGLASS / EARNED ACCESS" else gate.title,
        requirement,tint,if ferryGate then 135 else 100)
end
root:SetAttribute("GeometryParts",pieces)
print("[Ducks] Linked harbor geometry ready",pieces,"parts; authority binds separately")
