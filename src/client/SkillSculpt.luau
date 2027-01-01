-- Curved, three-dimensional companion signatures. One invisible carrier per
-- moving lobe keeps each cubic's control points in its own local coordinates.
local Run = game:GetService("RunService")
local viewer = game:GetService("Players").LocalPlayer
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local gold = Color3.fromHex("FFE784")
local white = Color3.fromHex("FFFDE7")
local ink = Color3.fromHex("142044")
local sides = {-1,1}
local active = {}

local styles = {
    sproutling = {"11B989","B8FF61"},
    lantern = {"F15F22","FFCE46"},
    comet = {"376BFF","72F9FF"},
    gull = {"8373E9","DEEDFF"},
    tidecrab = {"0689B4","7AFFE3"},
    ray = {"A44FFD","5EEFFF"},
    nautilus = {"E76624","FFD458"},
    oracle = {"A535EE","FF61C8"},
    leviathan = {"2744CC","6CEAFF"},
    moth = {"FF6AAE","FFD583"},
    jackal = {"B81738","FF564E"},
    hydra = {"008E9E","63FFD8"},
}

local function solid(parent,name)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored,p.CastShadow = true,false
    p.CanCollide,p.CanTouch,p.CanQuery = false,false,false
    p.Size = V(.06,.06,.06)
    p.Transparency = 1
    p.Parent = parent
    return p
end

local function handle(carrier,position,tangent)
    local x = tangent.Unit
    local normal = if math.abs(x.Z)>.95 then V(0,1,0) else V(0,0,1)
    local node = Instance.new("Attachment")
    node.CFrame = CFrame.fromMatrix(position,x,normal:Cross(x).Unit)
    node.Parent = carrier
    return node
end

local function sculpt(folder,id,origin,target,owner,variant)
    local style = styles[id]
    if owner~=viewer or not style or viewer:GetAttribute("LowFX") then return end
    -- Manual and automatic abilities can overlap. Retire the oldest signature
    -- first; its authoritative cast, indicators and marks continue separately.
    if #active>=2 then active[1]() end
    local group = Instance.new("Folder")
    group.Name = "Signature_"..id
    group.Parent = folder
    local primary,light = Color3.fromHex(style[1]),Color3.fromHex(style[2])
    local slime = variant=="slime"
    if slime then primary,light=Color3.fromHex("18BB63"),Color3.fromHex("D7FF56") end
    local carriers,beams,jewels = {},{},{}
    local function lobe(side)
        local carrier = solid(group,"ArcPivot")
        table.insert(carriers,{part=carrier,side=side or 0})
        return carrier
    end
    local center = lobe()
    local function arc(root,a,b,c,d,width,tip,tint)
        local beam = Instance.new("Beam")
        beam.Attachment0 = handle(root,a,b-a)
        beam.Attachment1 = handle(root,d,d-c)
        beam.CurveSize0,beam.CurveSize1 = (b-a).Magnitude,(d-c).Magnitude
        beam.Segments = 24
        beam.FaceCamera = true
        beam.LightInfluence,beam.LightEmission = 0,.38
        beam.Color = ColorSequence.new(tint or primary,light)
        beam.Transparency = NumberSequence.new(.09,.28)
        beam.Width0,beam.Width1 = 0,0
        beam.Parent = root
        table.insert(beams,{beam=beam,base=width,tip=tip})
    end
    local function pearl(at,size,color,rotation)
        local gem = solid(group,"Pearl")
        gem.Material = if color==ink then Enum.Material.SmoothPlastic else Enum.Material.Neon
        gem.Color = color
        gem.Size = size
        local surface = Instance.new("SpecialMesh")
        surface.MeshType = Enum.MeshType.Sphere
        surface.Parent = gem
        table.insert(jewels,{part=gem,offset=C(at)*A(0,0,rotation or 0)})
    end
    local function ellipse(radius,height,tilt,width,color)
        local function point(x,y)
            return V(x*radius,y*height*cos(tilt),y*height*sin(tilt))
        end
        for j=0,3 do
            local t = j*pi/2
            local x,y = cos(t),sin(t)
            local a,d = point(x,y),point(-y,x)
            arc(center,a,a+d*.552285,d-a*.552285,d,width,width,color)
        end
    end
    local zero = V(0,0,0)
    if id=="sproutling" then
        -- Five unfurling leaves with a raised center vein and dew.
        for j=0,4 do
            local angle = 2*pi*j/5
            local function leaf(r,h,z)
                return V(r*cos(angle)-h*sin(angle),r*sin(angle)+h*cos(angle),z)
            end
            for _,s in sides do
                arc(center,zero,leaf(.8,s*1.1,.15),leaf(1.5,s*.52,.55),leaf(2.1,0,.1),.38,.035)
            end
            arc(center,zero,leaf(.5,0,.3),leaf(.8,.2,.45),leaf(1.7,0,.35),.09,.02,white)
        end
        pearl(V(0,0,.3),V(.65,.65,.6),gold)
    elseif id=="lantern" then
        -- A suspended golden cage and double flame.
        for j=0,7 do
            local a = j*pi/4
            local rim = V(1.65*cos(a),0,1.65*sin(a))
            arc(center,V(0,1.65,0),rim+V(0,1.2,0),rim-V(0,1.2,0),V(0,-1.35,0),.14,.07,gold)
        end
        pearl(zero,V(1.25,1.7,1.25),primary)
        pearl(V(0,-.14,.49),V(.7,1,.4),white)
        for j=1,3 do pearl(V(0,-1.24-j*.22,0),V(.18,.36,.18),light) end
    elseif id=="comet" then
        for j=0,7 do
            local a = j*pi/4
            local spoke = V(cos(a),sin(a),0)
            local tail = V(-sin(a),cos(a),.5)
            arc(center,zero,spoke*.8+tail*.44,spoke*1.2,spoke*(if j%2==0 then 2.25 else 1.42),.56,.02)
        end
        for j=-2,2 do
            arc(center,zero,V(-1,j*.3,-1),V(-2,1+j*.5,-2),V(-3.5,1.6+j*.5,-4),.24,.025,light)
        end
        pearl(zero,V(.94,.94,.94),white)
    elseif id=="gull" or id=="ray" or id=="moth" then
        for _,s in sides do
            local wing = lobe(s)
            if id=="gull" then
                for j=0,5 do
                    arc(wing,zero,V(s*.85,1,.5),V(s*1.55,1.5-.23*j,0),V(s*(3.6-.32*j),.95-.24*j,-.8),.4,.015,white)
                end
                arc(wing,zero,V(s*.5,-.86,0),V(s*.32,-1.36,.4),V(s*.94,-1.8,0),.33,.02)
            elseif id=="ray" then
                for j=0,6 do
                    arc(wing,V(0,.75-.26*j,0),V(s*1.1,1-.16*j,1),V(s*2,.48-.33*j,.2),V(s*3.4,1.05,-.8),.25,.035,if j%2==1 then light else primary)
                end
            else
                for j=0,2 do
                    local span = 3.9-.75*j
                    arc(wing,zero,V(s*span,4.1-j,-.4),V(s*span,-.35,.8),zero,.28,.09,if j==1 then white else primary)
                    arc(wing,zero,V(s*span,.1,.4),V(s*span*.42,-3.4+.8*j,.1),zero,.25,.06,if j==1 then gold else primary)
                end
                arc(wing,zero,V(s*.18,.9,.15),V(s*.6,1.6,.14),V(s*.86,1.32,0),.09,.02,white)
            end
        end
        if id=="ray" then arc(center,zero,V(.2,-2,.5),V(2,-1.4,0),V(1,-2,-2),.26,.01) end
        pearl(zero,V(.5,1.5,.54),white)
    elseif id=="tidecrab" then
        for _,s in sides do
            local claw = lobe(s)
            for j=0,2 do
                arc(claw,V(s*.3,-.56,0),V(s*3.9,-1,.25),V(s*3.1,2.7-j*.35,0),V(s*.68,1.39,-.4),.38,.06)
                arc(claw,V(s*2,-.4,0),V(s*1.65,.26,.4),V(s*1.3,.35*j,.25),V(s*.37,.34,.2),.33,.02,white)
            end
            pearl(V(s*.31,-.35,.2),V(.5,.56,.5),light)
        end
    elseif id=="nautilus" then
        -- Logarithmic spiral with continuous cubic tangents.
        for j=0,7 do
            local a,r = j*pi/2,.19*1.305^j
            local u,v = V(cos(a),sin(a),0),V(-sin(a),cos(a),0)
            arc(center,u*r,(u+v*.59)*r,(v-u*.52)*r*1.305,v*r*1.305,.12+.022*j,.15+.022*j)
        end
        for j=-2,2 do
            local tip = V(j*.75,if j%2==0 then 1.98 else 1.54,.28)
            arc(center,V(j*.45,.65,.16),V(j*.47,1,.2),tip-V(0,.48,0),tip,.36,.08,gold)
            pearl(tip,V(.26,.26,.26),white)
        end
    elseif id=="oracle" then
        for _,s in sides do
            for j=0,2 do
                local h = s*(1.36+.38*j)
                arc(center,V(-2.85,0,0),V(-.8,h,.35),V(.8,h,.35),V(2.85,0,0),.14,.07,if j==1 then white else primary)
            end
        end
        ellipse(1.14,1.14,0,.17,light)
        pearl(V(0,0,.35),V(1.8,1.8,.75),primary)
        pearl(V(0,0,.79),V(.44,1.55,.19),ink)
        pearl(V(.28,.46,.9),V(.29,.29,.22),white)
    elseif id=="leviathan" then
        for j=-1,1 do ellipse(2.65,2.15,1.57+j*.66,.095,if j==0 then gold else primary) end
        pearl(zero,V(1.93,1.93,1.93),ink)
        ellipse(1.11,1.11,0,.22,light)
        for j=0,4 do pearl(V(2.65*cos(j*1.2566),0,2.15*sin(j*1.2566)),V(.23,.23,.23),light) end
    elseif id=="jackal" then
        for _,s in sides do
            local ear = V(s*1.85,2.27,0)
            arc(center,V(s*.58,.69,0),V(s*1.05,1.37,0),V(s*1.59,1.46,.3),ear,.42,.02)
            arc(center,ear,V(s*1.44,.3,.38),V(s*2.37,.2,0),V(0,-1.65,.81),.03,.28)
            arc(center,V(s*.28,0,.64),V(s*.75,.03,.67),V(s*1,.6,.58),V(s*1.35,.53,.58),.28,.02,white)
        end
        for j=-2,2 do
            arc(center,V(j*.73-1,-1.46,-.41),V(j*.73,.15,-.62),V(j*.73,.45,-.6),V(j*.73+1,1.63,-.6),.19,.015)
        end
        pearl(V(0,-1.32,.77),V(.51,.36,.38),ink)
    elseif id=="hydra" then
        for j=-1,1 do
            local head = V(j*1.82,1.6-.69*math.abs(j),.41)
            for s=-1,1 do
                arc(center,V(s*.2,-1.58,0),V(j*3+s*.15,-.94,-1),V(j*.6+s*.12,.35,.35),head+V(s*.17,0,0),.27,.13,if s==0 then light else primary)
            end
            pearl(head,V(.99,.87,.94),primary)
            for _,s in sides do pearl(head+V(s*.23,.11,.41),V(.16,.31,.18),white,-s*.45) end
        end
    end
    if slime then
        for j=-2,2 do
            pearl(V(j*.84,-1-.4*cos(j*2),.42),V(.25,.68-.12*math.abs(j),.25),light)
        end
    end
    local camera = workspace.CurrentCamera
    local eye = if camera then camera.CFrame.Position else origin
    local facing = V(eye.X-target.X,0,eye.Z-target.Z)
    local basis = if facing.Magnitude>.05 then CFrame.lookAt(target,target-facing) else C(target)
    local connection
    local function stop()
        connection:Disconnect()
        local index = table.find(active,stop)
        if index then table.remove(active,index) end
        if group.Parent then group:Destroy() end
    end
    local elapsed = 0
    local function update(dt)
        elapsed += dt
        if elapsed>=1 or not group.Parent or viewer:GetAttribute("LowFX") then stop() return end
        local pulse = math.clamp(math.min(elapsed/.14,(1-elapsed)/.34),0,1)
        local lift = 1-(1-math.min(elapsed/.38,1))^3
        local yaw = if id=="leviathan" or id=="lantern" then elapsed*3.7 else .16*sin(elapsed*5)
        local roll = if id=="comet" or id=="sproutling" then elapsed*1.8 else .07*sin(elapsed*6)
        local pose = basis*C(0,1.65+lift+.36*elapsed,0)*A(-.34,yaw,roll)
        for _,entry in carriers do
            local flap = entry.side*(.28+.45*sin(elapsed*10))
            entry.part.CFrame = pose*A(0,flap,0)
        end
        for _,entry in beams do
            entry.beam.Width0 = entry.base*pulse
            entry.beam.Width1 = entry.tip*pulse
        end
        for _,entry in jewels do
            entry.part.CFrame = pose*entry.offset
            entry.part.Transparency = 1-.91*pulse
        end
    end
    connection = Run.RenderStepped:Connect(update)
    table.insert(active,stop)
    update(0)
end

return sculpt
