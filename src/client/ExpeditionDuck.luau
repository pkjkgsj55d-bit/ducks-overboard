-- Waiting ducklings for the four expedition routes. Site visibility belongs
-- to the route renderer. These poses never move the authoritative pickup.
local Duck={}
Duck.__index=Duck
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local cream,ink=hex("FFF9E5"),hex("17283F")
local jewels={stormglass=hex("87E6FF"),embervault=hex("FFD17A"),aurora=hex("B9F7FF")}
local shoulder=C(0,1.28,-.22)
local open,shut=V(.25,.31,.23),V(.25,.065,.23)
local function piece(rig,group,name,color,size,at,gem)
    local p=Instance.new("Part")
    p.Name=name
    p.Size,p.Color=size,color
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=if gem then Enum.Material.Glass else Enum.Material.SmoothPlastic
    if not gem then
        if size.X==size.Y and size.Y==size.Z then
            p.Shape=Enum.PartType.Ball
        else
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Parent=p
        end
    end
    p.Parent=rig.model
    local i=#rig.parts+1
    rig.parts[i],rig.groups[i],rig.rest[i]=p,group,at
    return p
end

function Duck.new(bird,zone,title)
    local model=Instance.new("Model")
    model.Name=bird.name.." - "..(if zone=="outer" then "outer rescue" elseif zone=="stormglass" then "Stormglass rescue" else title)
    model.WorldPivot=CFrame.identity
    local rig=setmetatable({model=model,parts={},groups={},rest={},frames={},poses={},eyes={},lights={},closed=false},Duck)
    local coat=hex(bird.color)
    local feather=coat:Lerp(cream,.36)
    local tip=coat:Lerp(ink,.22)
    piece(rig,"body","Body",coat,V(1.85,1.46,2.18),C(0,.83,.16))
    piece(rig,"body","Bib",coat:Lerp(cream,.72),V(1.45,1.19,1.28),C(0,.81,-.43))
    piece(rig,"body","Tail",feather,V(.68,.47,1.05),C(0,1.14,1.02)*A(-.57,0,0))
    -- Head parts use neck space so the bill, eyes and crest tilt together.
    piece(rig,"head","Head",coat,V(1.59,1.59,1.59),C(0,.46,-.27))
    piece(rig,"head","Bill",hex("FF9B36"),V(1.04,.27,.83),C(0,.32,-.99)*A(-.07,0,0))
    piece(rig,"head","Lower bill",hex("D96825"),V(.85,.2,.65),C(0,.165,-.96)*A(.08,0,0))
    for i,s in ipairs({-1,1}) do
        rig.eyes[i]=piece(rig,"head","Eye",ink,open,C(s*.44,.62,-.895))
        rig.lights[i]=piece(rig,"head","Catchlight",cream,V(.095,.095,.095),C(s*.44-.03,.68,-.995))
        piece(rig,"head","Cheek",hex("FF917E"),V(.23,.12,.17),C(s*.58,.30,-.79)*A(0,-s*.58,0))
        local side=if s<0 then "left" else "right"
        piece(rig,side,"Wing",feather,V(.46,.83,1.37),C(s*.10,-.14,.28)*A(-.24,0,0))
        piece(rig,side,"Flight feather",tip,V(.32,.43,1.08),C(s*.18,-.28,.57)*A(-.37,s*.10,0))
    end
    if jewels[zone] then
        local name=if zone=="stormglass" then "Stormglass crest" else "Rescue district crest"
        piece(rig,"head",name,jewels[zone],V(.44,.54,.44),C(0,1.22,-.22)*A(0,math.pi/4,math.pi/4),true)
    end
    return rig
end

function Duck:assign(site,index,bank)
    -- Show the face on the approach from this island's own bank. Vary the
    -- resting angle slightly so neighboring birds don't look like a lineup.
    self.yaw=math.atan2(site.x-bank.x,site.z-bank.z)+.29*math.sin(index*2.4)
    self.site,self.index=site,index
    self.model:SetAttribute("RescueVisualSite",index)
end

function Duck:place(t,viewer)
    -- Only nearby birds react. Parked birds, distant birds and Light FX all
    -- settle once, including the eyelids, before skipping transform writes.
    local site,index=self.site,self.index
    local dx,dz=0,0
    if viewer then dx,dz=viewer.X-site.x,viewer.Z-site.z end
    local distance=math.sqrt(dx*dx+dz*dz)
    local weight=if viewer then math.clamp((32-distance)/10,0,1) else 0
    local moving=weight>0
    if not moving and not self.moving and self.model.Parent then return end
    self.moving=moving
    local yaw=self.yaw
    local lift,turn,tilt,raise=0,0,0,0
    local closed=false
    if moving then
        local phase=t+index*1.618
        local wave=math.max(0,math.sin(phase*1.55))^4
        local side=(dx*math.cos(yaw)-dz*math.sin(yaw))/math.max(distance,2)
        lift=weight*(.10+.065*math.sin(phase*3.1)+.025*wave)
        turn=weight*(.13*math.sin(phase*2.2)-.48*side)
        tilt=weight*(.07*math.sin(phase*2.7)+wave*.18)
        raise=weight*wave*(.45+.20*math.sin(phase*10))
        closed=weight>.5 and phase%4.3<.16
    end
    if self.closed~=closed then
        self.closed=closed
        for i,eye in ipairs(self.eyes) do
            eye.Size=if closed then shut else open
            self.lights[i].Transparency=if closed then 1 else 0
        end
    end
    local base=C(site.x,6.12+lift,site.z)*A(0,yaw,0)
    local poses=self.poses
    poses.body=base
    poses.head=base*shoulder*A(tilt,turn,-turn*.28)
    poses.left=base*C(-.72,1.08,.06)*A(-raise,0,-raise)
    poses.right=base*C(.72,1.08,.06)*A(-raise,0,raise)
    local frames=self.frames
    for i,rest in ipairs(self.rest) do frames[i]=poses[self.groups[i]]*rest end
    if self.model.Parent then
        workspace:BulkMoveTo(self.parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
    else
        -- Fully position recycled instances before making them visible.
        for i,p in ipairs(self.parts) do p.CFrame=frames[i] end
    end
    self.model.WorldPivot=base
end

return Duck
