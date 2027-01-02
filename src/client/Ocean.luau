-- Local presentation only. The server independently resolves pickups and hazards.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local FlockParade = require(script.Parent:WaitForChild("FlockParade"))

local Ocean = {}
local activeStop
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local white, navy = Color3.fromHex("FFFDF2"), Color3.fromHex("162C48")
local orange, blush = Color3.fromHex("FF882E"), Color3.fromHex("FF8972")
local sun, mint = Color3.fromHex("FFD044"), Color3.fromHex("8CFFF4")
local surf, deep = Color3.fromHex("1FD4E4"), Color3.fromHex("1077CE")
local warning = Color3.fromHex("FF693D")
local ball, disc = Enum.PartType.Ball, Enum.PartType.Cylinder
local neon = Enum.Material.Neon
local floorY = 6

local function piece(parent, color, size, cf, shape, material, alpha)
    local p = Instance.new("Part")
    p.Name = "Detail"
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    -- A Ball part only draws true spheres. A sphere mesh follows every axis, so ducks keep their shape.
    if shape == ball and not (size.X == size.Y and size.Y == size.Z) then
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Parent = p
    else
        p.Shape = shape or Enum.PartType.Block
    end
    p.Material = material or Enum.Material.SmoothPlastic
    p.Size, p.CFrame, p.Color = size, cf, color
    p.Transparency = alpha or 0
    p.Parent = parent
    return p
end

local function model(name)
    local m = Instance.new("Model")
    m.Name = name
    -- Author all shapes in their own local coordinate system.
    m.WorldPivot = CFrame.identity
    return m
end

local function disk(parent, color, y, width, depth, alpha)
    return piece(parent, color, V(0.05, depth, width), C(0,y,0)*A(0,0,pi/2), disc, nil, alpha)
end

-- Every duck is posed part by part: the head looks around, wings flap, the tail wags and the eyes blink.
local rigs = {}
local bulk = Enum.BulkMoveMode.FireCFrameChanged
local neck, rump = C(0,1.30,-0.20), C(0,1.10,0.70)
local seeds = 0
local function rig(m, small)
    local k = if small then 0.72 else 1
    local parts, rest, groups, eyes = {}, {}, {}, {}
    for _, p in m:GetDescendants() do
        if p:IsA("BasePart") then
            local at = p.CFrame.Position
            local group = "body"
            if p.Name == "Eye" then
                group = "head"
                table.insert(eyes, {part=p, open=p.Size*k})
            elseif math.abs(at.X) < 1.02 and at.Z < 0.2 and at.Y > 1.35 then group = "head"
            elseif at.Z > 0.8 and at.Y > 1 then group = "tail"
            elseif math.abs(at.X) > 0.78 and at.Y < 1 and at.Z > 0.2 and p.Material ~= neon then
                group = if at.X > 0 then "right" else "left"
            end
            table.insert(parts, p)
            table.insert(groups, group)
        end
    end
    if small then m:ScaleTo(k) end
    for i, p in parts do rest[i] = p.CFrame end
    seeds += 1
    rigs[m] = {parts=parts, rest=rest, groups=groups, eyes=eyes, frames=table.create(#parts), k=k, seed=seeds*0.618%1*20, shut=false}
    return m
end
local function drop(m)
    rigs[m] = nil
    m:Destroy()
end
-- Quick turns with still pauses between them, which is how birds really look around.
local function spotAt(n, seed) return (sin(n*12.9898+seed*78.233)*43758.5453)%1*2-1 end
local function glance(t, seed)
    local x = t/2.4+seed
    local n = math.floor(x)
    local u = math.min(1,(x-n)*7)
    u = u*u*(3-2*u)
    return spotAt(n-1,seed)+(spotAt(n,seed)-spotAt(n-1,seed))*u
end
-- Uneven blinks, with a quick double now and then.
local function blinking(t, seed)
    local span = 2.7+seed%2.3
    local u = (t+seed*3.7)%span
    return u < 0.14 or (u > 0.30 and u < 0.42 and math.floor((t+seed*3.7)/span)%3 == 0)
end
local function setEyes(r, shut)
    if r.shut == shut then return end
    r.shut = shut
    for _, e in r.eyes do
        e.part.Size = if shut then V(e.open.X,e.open.Y*0.14,e.open.Z) else e.open
    end
end
local function place(m, parts, frames)
    -- Bulk moves only reach parts that are in the world.
    if m.Parent then workspace:BulkMoveTo(parts,frames,bulk)
    else for i, p in parts do p.CFrame = frames[i] end end
end
-- mood: nil keeps a still pose. look is a point to watch, walk is a stride phase.
local function pose(m, cf, t, mood, look, walk)
    local r = rigs[m]
    if not r then m:PivotTo(cf) return end
    local head, left, right, tail = cf, cf, cf, cf
    if mood then
        local seed = r.seed
        local yaw, nod = glance(t,seed)*0.75, 0.10*glance(t*0.8,seed+5)
        if look then
            local d = (cf:Inverse()*C(look)).Position
            if d.Z < 1.5 then yaw = math.clamp(math.atan2(-d.X,-d.Z),-1,1) end
        end
        local flap, wag = 0, 0.10*sin(t*2.1+seed)
        if walk then
            -- Walking birds hold the head steady, then snap it forward.
            yaw *= 0.35
            nod += 0.10*sin(walk*2)
            flap = 0.10+0.10*sin(walk*2)
            wag = 0.22*sin(walk)
        end
        -- Every so often: a stretch and a shake from bill to tail.
        local fuss = (t+seed*2.3)%(9+seed%5)
        if fuss < 0.9 then
            local ease = sin(pi*fuss/0.9)
            flap += ease*(0.55+0.45*sin(t*34))
            wag += ease*0.45*sin(t*30)
            nod -= ease*0.14
        end
        r.yaw = (r.yaw or yaw)+(yaw-(r.yaw or yaw))*0.45
        local k = r.k
        local n, b = C(neck.Position*k), C(rump.Position*k)
        head = cf*n*A(nod,r.yaw,-r.yaw*0.12)*n:Inverse()
        tail = cf*b*A(0.05*sin(t*1.7+seed),wag,0)*b:Inverse()
        local l, w = C(-0.70*k,1.15*k,0), C(0.70*k,1.15*k,0)
        left = cf*l*A(0,0,-flap)*l:Inverse()
        right = cf*w*A(0,0,flap)*w:Inverse()
        setEyes(r,blinking(t,seed))
    else
        setEyes(r,false)
    end
    for i, g in r.groups do
        local base = if g == "body" then cf elseif g == "head" then head elseif g == "left" then left elseif g == "right" then right else tail
        r.frames[i] = base*r.rest[i]
    end
    place(m,r.parts,r.frames)
end

-- One signature item per species, so every duck has its own character. Hats replace anything worn on the head.
local gear = {}
function gear.Sunny(m)
    for _, side in {-1,1} do
        piece(m, navy, V(0.62,0.42,0.16), C(side*0.37,1.95,-1.20)*A(0.08,-side*0.24,0), ball, Enum.Material.Glass).Reflectance = 0.3
        piece(m, navy, V(0.09,0.10,0.95), C(side*0.74,1.98,-0.72)*A(0,side*0.1,0))
    end
    piece(m, navy, V(0.24,0.09,0.09), C(0,2.0,-1.27))
end
function gear.Plum(m)
    piece(m, Color3.fromHex("5B3FA8"), V(1.42,0.42,1.36), C(0,1.24,-0.40)*A(0.14,0,0), ball)
    piece(m, Color3.fromHex("7A58CF"), V(0.36,0.95,0.16), C(0.42,0.90,-0.98)*A(-0.12,0,0.16))
end
function gear.Midnight(m, bare)
    for i = 1, 7 do
        local a = i*2.4
        piece(m, if i%3 == 0 then mint else white, V(0.09,0.09,0.09),
            C(0.93*cos(a)*0.96,0.98+0.10*(i%4),0.2+1.04*sin(a)), ball, neon)
    end
    if bare then
        for i = -2, 2 do
            piece(m, sun, V(0.17,0.17,0.17), C(0.40*sin(i*0.62),2.62-0.05*i*i,-0.98+0.03*i*i), ball, neon)
        end
    end
end
function gear.Pip(m, bare)
    if not bare then return end
    local shell = Color3.fromHex("FFF1D6")
    piece(m, shell, V(1.38,0.78,1.36), C(0,2.32,-0.44)*A(-0.08,0,0.06), ball)
    for i = 0, 6 do
        local a = i*2*pi/7
        piece(m, shell, V(0.36,0.36,0.12), C(0.63*cos(a),2.20,-0.45+0.63*sin(a))*A(0,-a+pi/2,0)*A(0,0,pi/4))
    end
end
function gear.Guava(m, bare)
    if not bare then return end
    for i = 0, 4 do
        local a = i*2*pi/5
        piece(m, Color3.fromHex("FFF1F3"), V(0.40,0.40,0.14), C(0.62,2.30,-0.62)*A(0,-0.9,0)*C(0.24*cos(a),0.24*sin(a),0), ball)
    end
    piece(m, sun, V(0.22,0.22,0.2), C(0.70,2.30,-0.68), ball)
end
function gear.Sprout(m, bare)
    if not bare then return end
    local leaf = Color3.fromHex("3FA564")
    piece(m, leaf, V(0.10,0.55,0.10), C(0,2.66,-0.45))
    for _, side in {-1,1} do
        piece(m, leaf, V(0.72,0.14,0.36), C(side*0.32,2.98,-0.45)*A(0,0,side*0.42), ball)
    end
end
function gear.Skipper(m, bare)
    if not bare then return end
    piece(m, white, V(0.30,1.34,1.34), C(0,2.40,-0.44)*A(0,0,pi/2), disc)
    piece(m, white, V(1.02,0.55,1.02), C(0,2.56,-0.44), ball)
    piece(m, Color3.fromHex("2456A6"), V(0.12,1.39,1.39), C(0,2.36,-0.44)*A(0,0,pi/2), disc)
end
function gear.Mango(m, bare)
    if not bare then return end
    for i = -3, 3 do
        piece(m, navy, V(0.34,0.16,0.26), C(0.88*sin(i*0.46),1.74+0.94*cos(i*0.46),-0.44)*A(0,0,-i*0.46))
    end
    for _, side in {-1,1} do
        piece(m, Color3.fromHex("25C7B7"), V(0.30,0.68,0.68), C(side*0.86,1.80,-0.44), ball)
    end
end
-- Local -Z is forward. A pale breast, layered wing feathers, a split bill and an upturned tail
-- keep the silhouette recognizable both head on and from the chase camera.
-- Golden birds keep their own color on the wings, so each one is still recognizable.
local function duck(bird, trim, small, golden)
    local m = model(bird.name)
    local coat = Color3.fromHex(bird.color)
    local wing = if golden then coat else coat:Lerp(white, 0.30)
    local tips = coat:Lerp(navy, 0.16)
    if golden then
        coat = Color3.fromHex("FFC21A")
        for i = 1,4 do
            local a = pi/2*i+pi/4
            piece(m, white, V(0.2,0.62,0.2), C(1.5*cos(a),1.1+0.7*(i%2),1.5*sin(a)), ball, neon)
        end
    end
    local body = piece(m, coat, V(1.85,1.46,2.18), C(0,0.83,0.16), ball)
    local head = piece(m, coat, V(1.60,1.55,1.56), C(0,1.74,-0.49), ball)
    piece(m, coat:Lerp(white, if golden then 0.25 else 0.45), V(1.42,1.16,1.30), C(0,0.80,-0.42), ball)
    piece(m, orange, V(1.01,0.27,0.80), C(0,1.60,-1.20)*A(-0.06,0,0), ball)
    piece(m, orange:Lerp(navy, 0.18), V(0.80,0.20,0.58), C(0,1.44,-1.13)*A(0.10,0,0), ball)
    piece(m, coat, V(0.72,0.50,1.02), C(0,1.10,1.02)*A(-0.55,0,0), ball)
    piece(m, wing, V(0.40,0.28,0.78), C(0,1.42,1.24)*A(-0.95,0,0), ball)
    for _, side in {-1,1} do
        piece(m, navy, V(0.25,0.31,0.23), C(side*0.432,1.90,-1.105), ball).Name = "Eye"
        piece(m, wing, V(0.42,0.82,1.30), C(side*0.82,0.95,0.28)*A(-0.28,0,0), ball)
        piece(m, tips, V(0.30,0.46,1.12), C(side*0.88,0.78,0.56)*A(-0.34,side*0.10,0), ball)
        if not small then
            piece(m, white, V(0.10,0.10,0.07), C(side*0.432-0.045,1.98,-1.205), ball).Name = "Eye"
            piece(m, blush, V(0.24,0.13,0.19), C(side*0.575,1.60,-0.96), ball)
            piece(m, orange, V(0.50,0.12,0.66), C(side*0.42,0.10,-0.20)*A(0,-side*0.25,0), ball)
        end
    end
    if gear[bird.name] and not golden then gear[bird.name](m, trim == 1) end
    if trim == 2 then
        -- Lifeguard visor
        piece(m, warning, V(1.58,0.58,1.49), C(0,2.29,-0.46), ball)
        piece(m, warning, V(1.6,0.14,1.1), C(0,2.25,-1.02), ball)
        piece(m, white, V(0.28,0.25,0.10), C(0,2.4,-1.16), ball)
    elseif trim == 3 then
        -- Brass crown
        piece(m, sun, V(0.32,1.05,1.05), C(0,2.49,-0.49)*A(0,0,pi/2), disc)
        for i = 1, 5 do
            local a = 2*pi*i/5
            piece(m, sun, V(0.22,0.42,0.22), C(0.42*cos(a),2.70,-0.49+0.42*sin(a)), ball)
        end
    elseif trim == 4 then
        -- Knitted beanie
        piece(m, Color3.fromHex("F4504E"), V(1.52,1.00,1.48), C(0,2.32,-0.45), ball)
        piece(m, white, V(0.30,1.50,1.50), C(0,2.20,-0.46)*A(0,0,pi/2), disc)
        piece(m, white, V(0.52,0.52,0.52), C(0,2.94,-0.45), ball)
    elseif trim == 5 then
        -- Party hat
        for i, width in {1.12,0.84,0.56,0.30} do
            piece(m, if i%2 == 0 then sun else Color3.fromHex("A275F3"),
                V(0.34,width,width), C(0,2.32+i*0.31,-0.45)*A(0,0,pi/2), disc)
        end
        piece(m, white, V(0.34,0.34,0.34), C(0,3.86,-0.45), ball)
    elseif trim == 6 then
        for i = 1, 10 do
            local a = 2*pi*i/10
            piece(m, sun, V(0.42,0.17,0.42), C(0.72*cos(a),3.05,-0.45+0.72*sin(a)), ball, neon)
        end
    elseif golden or bird.name == "Sunny" or bird.name == "Plum" then
        piece(m, wing, V(0.35,0.57,0.34), C(-0.05,2.48,-0.40)*A(-0.6,0,0.36), ball)
    end
    if golden then
        -- Polished metal separates a golden bird from ordinary yellow Sunny.
        for _, p in {body,head} do
            p.Material = Enum.Material.Metal
            p.Reflectance = 0.32
        end
    end
    return rig(m, small)
end

local function makeSpot(config, spot)
    local marker = model("Rescue marker")
    disk(marker, navy, 0, 2.8, 2.35, 0.72)
    -- A rotating pair of thin, four-point glints. Keep the face clear.
    local glint = model("Glint")
    local tint = if spot.kind == 1 then white else sun
    for _, angle in {0, pi/2} do
        piece(glint, tint, V(0.15,0.81,0.15), A(0,0,angle), ball, neon)
    end
    local base = V(spot.x,floorY+0.055,spot.z)
    marker:PivotTo(C(base))
    return {
        body = duck(config.Birds[spot.kind], 1, false),
        marker = marker, glint = glint, base = base,
        face = CFrame.lookAt(base, V(0,base.Y,0)),
    }
end

local function show(obj, folder)
    if obj.Parent ~= folder then obj.Parent = folder end
end

local function makeBeacon()
    local m = model("Golden beam")
    piece(m, sun, V(70,3.4,3.4), C(0,38,0)*A(0,0,pi/2), disc, neon, 0.58)
    piece(m, white, V(70,1,1), C(0,38,0)*A(0,0,pi/2), disc, neon, 0.25)
    disk(m, sun, 0.03, 7.4, 0.04, 0.45)
    return m
end

local function moveGold(gold, config, spots, player, taken, folder, eye, t, low)
    local index, _, number = config.golden(t)
    local open = index and (player:GetAttribute("GoldDone") or 0) ~= number and taken:sub(index,index) ~= "2"
    if index and gold.index ~= index then
        if gold.body then drop(gold.body) end
        gold.body = duck(config.Birds[config.Spots[index].kind], 1, false, true)
        gold.index = index
    end
    if gold.body then show(gold.body, open and folder or nil) end
    -- The far beam waits until a player has finished their first rescue.
    local beam = open and (player:GetAttribute("Saved") or 0) > 0
    show(gold.beam, beam and folder or nil)
    if not open then return nil end
    local spot = spots[index]
    pose(gold.body,spot.face*C(0,0.25+(if low then 0 else 0.2*sin(t*3)),0)*A(0,t*1.4,0),t,"calm")
    if beam then gold.beam:PivotTo(C(spot.base)) end
    return index
end

-- The crew total, alive. One duckling joins the lagoon for every rescue toward the shared goal.
local function makeLagoon(config)
    local birds = {}
    for i = 1, config.Goal do
        local m = model("Lagoon duckling")
        local coat = Color3.fromHex(config.Birds[(i-1)%#config.Birds+1].color)
        piece(m, coat, V(1.25,0.95,1.55), C(0,0.30,0.10), ball)
        piece(m, coat, V(0.98,0.98,0.98), C(0,0.98,-0.42), ball)
        piece(m, orange, V(0.56,0.22,0.5), C(0,0.90,-0.92), ball)
        local eyes = {}
        for _, side in {-1,1} do
            local e = piece(m, navy, V(0.15,0.20,0.14), C(side*0.27,1.08,-0.81), ball)
            table.insert(eyes, {part=e, open=e.Size})
        end
        rigs[m] = {eyes=eyes, shut=false}
        birds[i] = m
    end
    return birds
end

local function moveLagoon(birds, count, party, t, folder, eye, low)
    local near = V(eye.X,0,eye.Z).Magnitude < 90
    local limit = if low then 12 else #birds
    birds.turn = 1-(birds.turn or 0)
    for i, bird in ipairs(birds) do
        local visible = near and i <= limit and (party or i <= count)
        show(bird, visible and folder or nil)
        -- Half the ducklings move on each pass, which is plenty for a slow paddle.
        if visible and (party or i%2 == birds.turn) then
            local a = t*0.16+i*2*pi/#birds
            local r = 14.8 -- One parade around the rim, clear of the egg altars.
            local at = V(r*cos(a), floorY+0.02+0.05*sin(t*3+i), r*sin(a))
            if party and not low then at += V(0,1.5*math.abs(sin(t*6+i*0.8)),0) end
            -- Little paddles: a nose dip with each kick, and blinks of their own.
            bird:PivotTo(CFrame.lookAt(at, at+V(-sin(a),0,cos(a)))*A(0.05*sin(t*5+i),0.10*sin(t*2.5+i),0.06*sin(t*2.5+i*2)))
            setEyes(rigs[bird],not low and blinking(t,i*2.7%20))
        end
    end
end

local function moveSpots(config, spots, waves, taken, golden, folder, eye, t, low)
    spots.pass = (spots.pass or 0)+1
    local ids={}
    local core=config.CoreSpotCount or #config.Spots
    for i=1,core do table.insert(ids,i) end
    local active=spots.active
    local visibleIds=config.nearest(config.Spots,eye.X,eye.Z,if low then 58 else 95,
        if low then 14 else 36,function(i)
            local state=taken:sub(i,i)
            return i>core and i~=golden and state~="1" and state~="2"
        end)
    local selected={}
    for _,i in ipairs(visibleIds) do selected[i]=true;table.insert(ids,i) end
    -- Bound complete models, not just visible ones. Departed/taken models are
    -- reclaimed; never allocate descriptors or iterate all 423 per frame.
    for i in pairs(active) do
        if not selected[i] then
            local spot=spots[i]
            drop(spot.body);spot.marker:Destroy();spot.glint:Destroy()
            spots[i]=nil;active[i]=nil
        end
    end
    for _,i in ipairs(ids) do
        local spot=spots[i]
        if not spot then
            spot=makeSpot(config,config.Spots[i]);spot.extra=true;spots[i]=spot
            spot.body:SetAttribute("SupplyExtraSpot",i)
            active[i]=true
        end
        local state=taken:sub(i,i)
        local away=(spot.base-eye).Magnitude
        local visible=i~=golden and state~="1" and state~="2" and away<130
        if spot.extra then visible=visible and selected[i] end
        local close = visible and away < (if low then 42 else 80)
        if visible then
            local phase = t*3 + i*3.77
            local tilt = if close then 0.09*sin(phase) else 0
            local hop = if close then 0.12+0.11*cos(phase*2) else 0.05
            -- Waiting ducks ride up and over a passing breaker.
            local lane, along = config.locate(spot.base.X,spot.base.Z)
            local crest = if config.Spots[i].cell then nil else waves[lane].distance
            local ride = if crest then math.max(0,1-((along-crest)/6)^2) else 0
            hop += ride*3.1
            tilt += ride*0.12*sin(phase*1.7)
            -- Ducks near you bob every pass. The rest take turns, and settle once out of range.
            local turn = if away < 30 then 1 elseif ride > 0 then 2 else 4
            if not spot.body.Parent or spot.wasClose ~= close or ((close or ride > 0 or spot.riding) and (spots.pass+i)%turn == 0) then
                spot.riding = ride > 0
                -- Up close they blink, look around and watch you come over.
                pose(spot.body,spot.face*C(0,hop,0)*A(tilt*0.3,sin(phase*0.37)*0.4,tilt),t,
                    if away < 34 then "calm" else nil, if away < 16 then eye else nil)
            end
            if close and not low then
                spot.glint:PivotTo(spot.face*C(0,3.40+0.15*sin(phase),0)*A(0,t*2,0.28*sin(phase)))
            end
        end
        spot.wasClose = close
        show(spot.body, visible and folder or nil)
        show(spot.marker, close and folder or nil)
        show(spot.glint, close and not low and folder or nil)
    end
end

local function makeWave(lane)
    local body, froth, spray = model("Breaker"), model("Whitewater"), model("Spray")
    local lights = model("Surf alert")
    -- A curling face, a leaning lip and a long back, inside the same 6.4-stud gameplay footprint.
    -- Points run from the foot of the face (-Z, toward the harbor) over the lip and down the back.
    local colors = {}
    for i, h in {"1F5F78","2C8296","46A9B4","7FD0CF","BFE9DF","5FB9BF","3A93A3","2A7288"} do colors[i] = Color3.fromHex(h) end
    local curve = {{-2.86,0},{-2.44,.62},{-2.20,1.42},{-2.18,2.20},{-2.44,2.80},{-1.55,2.98},{-.40,2.46},{1.05,1.40},{2.78,.05}}
    local foam, crest = Color3.fromHex("E4F1EC"), Color3.fromHex("FFFFFF")
    piece(body, colors[1], V(38,3.3,6.2), C(0,-1.66,0), nil, nil, .1)
    for s = -2,2 do
        -- Outer sections lag and drop a little, so the crest reads as one arc instead of a wall.
        local bend = C(s*7.6, 0, .035*s*s)*A(0,-s*.010,0)
        local tall = 1-.045*s*s
        piece(body, colors[2], V(7.9,1.5*tall,4.4), bend*C(0,.72*tall,.15), nil, nil, .06)
        piece(body, colors[3], V(7.9,1.1*tall,2.3), bend*C(0,1.95*tall,-.95), nil, nil, .1)
        for i = 1, #curve-1 do
            local a, b = curve[i], curve[i+1]
            local dz, dy = b[1]-a[1], (b[2]-a[2])*tall
            local slab = piece(body, colors[i], V(7.95,.26,math.sqrt(dz*dz+dy*dy)+.16),
                bend*C(0,(a[2]+b[2])/2*tall,(a[1]+b[1])/2)*A(-math.atan2(dy,dz),0,0), nil, nil, if i == 4 or i == 5 then .16 else .05)
            slab.Reflectance = .06
        end
    end
    for i = -13,13 do
        -- Broken whitewater: small uneven clumps along the lip, with a few scraps spilling down the face.
        local x, n, k = i*1.42, math.noise(i*.73,4.2), math.noise(i*1.91,8.6)
        local z, y = .035*(x/7.6)^2, 2.86-.010*(x/2)^2
        piece(froth, if i%3 == 0 then foam else crest, V(1.85+1.7*math.abs(k),.42+.7*math.abs(n),.75+.7*math.abs(k)),
            C(x,y+.2*n,z-2.42+.55*k)*A(.3*n,.5*k,.25*n), ball)
        if i%2 == 0 then
            piece(froth, crest, V(1+math.abs(n),.34+.4*math.abs(k),.6), C(x+k,y-.02-.3*math.abs(n),z-1.55+.5*n), ball)
            piece(froth, foam, V(.22+.3*math.abs(k),.5+1.1*math.abs(n),.16), C(x+n,2.15+.7*k,z-2.44), ball, nil, .35)
        end
        if i%4 == 0 then
            piece(froth, foam, V(2.2+2*n,.07,.34), C(x-.5,1.62+.5*k,z+.75-.8*k)*A(.62,.3*n,0), nil, nil, .4)
            -- Foam left on the water behind the wave.
            piece(froth, foam, V(3.4+2.4*n,.05,1.0+k), C(x+n,.09,4.1+1.8*k)*A(0,.5*n,0), ball, nil, .5)
        end
    end
    local mist = piece(spray, crest, V(34,.4,.6), C(0,3.05,-2.2), nil, nil, 1)
    local fly = Instance.new("ParticleEmitter")
    fly.Texture = "rbxasset://textures/particles/smoke_main.dds"
    fly.Color = ColorSequence.new(crest,foam)
    fly.Size = NumberSequence.new(.55,1.7)
    fly.Transparency = NumberSequence.new(.72,1)
    fly.Lifetime = NumberRange.new(.35,.8)
    fly.Speed = NumberRange.new(2,5)
    fly.Acceleration = V(0,-9,0)
    fly.Rate = 42
    fly.Parent = mist
    -- A dark board behind the flags keeps them readable against bright water and sky.
    piece(lights, navy, V(36,1.9,0.16), C(0,0,0.30))
    piece(lights, white, V(36.4,2.3,0.10), C(0,0,0.42))
    for i = -4,4 do
        -- Orange flags on the far horizon precede the first visible breaker.
        for _, sign in {-1,1} do
            piece(lights, warning, V(2.4,0.46,0.38), C(i*4+sign*0.9,0,0)*A(0,0,0.62*sign), nil, neon)
        end
    end
    local dir = V(lane.x,0,lane.z)
    local origin = V(0,floorY,0)
    return {body=body, froth=froth, spray=spray, fly=fly, lights=lights, moved=0,
        cf=CFrame.lookAt(origin, origin-dir)}
end

-- Breakers come in sets: a clean one, a calm one, then a foamy one. Only foam and spray vary. The water itself
-- always matches the server's hit box and jump height, so what looks dangerous is dangerous.
local sets = {{lift=0,spray=42},{lift=-.12,spray=16},{lift=.24,spray=80}}
local function moveWave(w, distance, eta, number, t, folder, low, eye)
    local appeared = distance and not w.distance
    w.distance = distance
    if distance then
        local set = sets[number%3+1]
        if w.number ~= number then
            w.number = number
            w.fly.Rate = set.spray
        end
        local cf = w.cf * C(0,0,distance)
        -- Nearby waves move every frame. Distant ones need far fewer updates to look smooth.
        if appeared or t-w.moved >= 1/20 or t < w.moved or (cf.Position-eye).Magnitude < 60 then
            w.moved = t
            w.body:PivotTo(cf)
            if not low then
                w.froth:PivotTo(cf*C(0.22*sin(3.1*t),set.lift+0.07*cos(4.3*t),0.10*sin(2.3*t)))
                w.spray:PivotTo(cf)
            end
        end
    end
    local imminent = not distance and eta > 0 and eta <= 3
    if imminent then
        w.lights:PivotTo(w.cf*C(0,4.5+0.45*cos(6*t),112))
    end
    show(w.body, distance and folder or nil)
    show(w.froth, distance and not low and folder or nil)
    show(w.spray, distance and not low and folder or nil)
    show(w.lights, imminent and folder or nil)
end

local function clearTrail(trail)
    FlockParade.clear(trail)
    for _,m in trail.birds do drop(m) end
    table.clear(trail.birds)
    table.clear(trail.path)
    if trail.summary then trail.summary:Destroy();trail.summary=nil;trail.summaryText=nil end
end

local function flockSummary(trail,root,total,visible)
    if total<=visible then
        if trail.summary then trail.summary:Destroy();trail.summary=nil;trail.summaryText=nil end
        return
    end
    if trail.summary and trail.summary.Parent~=root then
        trail.summary:Destroy();trail.summary=nil;trail.summaryText=nil
    end
    if not trail.summary then
        local gui=Instance.new("BillboardGui")
        gui.Name="Flock overflow";gui.Size=UDim2.fromOffset(172,32);gui.StudsOffset=V(0,4.9,0);gui.MaxDistance=70
        gui.AlwaysOnTop=true;gui.Parent=root
        local text=Instance.new("TextLabel");text.Name="Actual flock count"
        text.Size=UDim2.fromScale(1,1);text.BackgroundColor3=navy;text.BackgroundTransparency=.16
        text.TextColor3=white;text.TextSize=14;text.Font=Enum.Font.FredokaOne;text.TextStrokeColor3=Color3.fromHex("291B24");text.TextStrokeTransparency=.12;text.Parent=gui
        local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=text
        local rim=Instance.new("UIStroke");rim.Name="HarborLabelRim";rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;rim.Color=Color3.fromHex("86DFF1");rim.Thickness=2;rim.Parent=text
        trail.summary=gui;trail.summaryText=text
    end
    local text=tostring(total).." ducks  /  +"..tostring(total-visible).." more"
    if trail.summaryText.Text~=text then trail.summaryText.Text=text end
end

-- Keep samples at a fixed travel distance so retracing a corner is independent
-- of frame rate. Reuse the same short history when a new duck joins the line.
local function follow(config, trail, user, root, limit, t, folder, waves, map, isLocal, low)
    local flock = user:GetAttribute("Flock") or ""
    local trim = user:GetAttribute("Trim") or 1
    local signature = flock..":"..trim..":"..limit
    local birds, path = trail.birds, trail.path
    if trail.signature ~= signature then
        local index,total = 0,0
        for number, shine in flock:gmatch("(%d+)(g?)") do
            local kind = config.Birds[tonumber(number)]
            if kind then total+=1 end
            if kind and index < limit then
                index += 1
                local name = kind.name..shine
                if not birds[index] or birds[index].Name ~= name or trim ~= trail.trim then
                    if birds[index] then drop(birds[index]) end
                    birds[index] = duck(kind,trim,true,shine == "g")
                    birds[index].Name = name
                end
            end
        end
        for i = #birds, index+1, -1 do
            drop(birds[i])
            birds[i] = nil
        end
        trail.trim, trail.signature,trail.total = trim, signature,total
    end
    if isLocal then flockSummary(trail,root,trail.total or 0,#birds) end
    local pos = root.Position
    local flat = V(pos.X, floorY+0.16, pos.Z)
    if not path[1] or (flat-path[1]).Magnitude > 12 or trail.root ~= root then
        table.clear(path)
        trail.root = root
        table.insert(path,flat)
    elseif (flat-path[1]).Magnitude >= 0.42 then
        table.insert(path,1,flat)
        local maxPath=if #birds>6 then 116 else 40
        for i=maxPath,#path do path[i]=nil end
    end
    if #birds == 0 then FlockParade.clear(trail);return end
    -- The sole owner parade borrows exact follower poses; no additional rig,
    -- input handling, or public/peer render expansion. Reuse one frame table.
    local paradeFrames
    if isLocal and (trail.total or 0)>=5 then
        trail.paradeFrames=trail.paradeFrames or {}
        paradeFrames=trail.paradeFrames
    end
    local look = root.CFrame.LookVector
    local forward = V(look.X,0,look.Z)
    forward = if forward.Magnitude > 0.01 then forward.Unit else V(0,0,-1)
    local cursor, nextIndex, traveled = flat, 1, 0
    for i, follower in birds do
        local target = 2.55+(i-1)*1.93
        while nextIndex <= #path do
            local step = cursor-path[nextIndex]
            local length = step.Magnitude
            if length > 0.01 then forward = step.Unit end
            if traveled + length >= target then break end
            cursor = path[nextIndex]
            traveled += length
            nextIndex += 1
        end
        local point = cursor-forward*(target-traveled)
        -- Float over the crest in sequence even if the player has already landed.
        local lane,along,side = config.locate(point.X,point.Z)
        local userZone=user:GetAttribute("MapZone") or "starter"
        local crest = if userZone=="starter" then waves[lane].distance else nil
        -- Expanded-zone followers must use their physical island support, not
        -- the old starter pier envelope. Client presentation only.
        local onDeck=if map then map.onWalkable(userZone,point.X,point.Z)
            elseif userZone=="starter" then config.onPath(along,side) else true
        local lift = if onDeck then 0 else config.Sea-floorY-0.1
        if crest and side <= 19 then
            lift += math.max(0, 1-((along-crest)/7)^2)*3.82
        end
        local gait = 11*t-i*1.4
        local dest = CFrame.lookAt(point, point+forward) * C(0,lift+0.11*sin(gait),0)
            * A(0.05+lift*0.05,0,0.13*cos(gait))
        local pace = (point-(trail.points[i] or point)).Magnitude
        trail.points[i] = point
        if paradeFrames then paradeFrames[i]=dest end
        pose(follower,dest,t,"calm",nil,if pace > 0.12 then gait else nil)
        show(follower,folder)
    end
    if paradeFrames then FlockParade.draw(trail,trail.total,paradeFrames,#birds,t,low)
    elseif trail.parade then FlockParade.clear(trail) end
end

-- The central lighthouse stays visible. Its authored geometry/materials and the default camera remain untouched.
local function liveRoot(user)
    local character = user.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") and root:IsDescendantOf(workspace) then return root end
    return nil
end

function Ocean.start(config, player, epoch)
    if activeStop then activeStop() end
    floorY = config.Floor
    local folder = Instance.new("Folder")
    folder.Name = "LocalSurf"
    folder.Parent = workspace
    local spots, waves, trails = {}, {}, {}
    local gold = {}
    local lagoon = makeLagoon(config)
    local rep=game:GetService("ReplicatedStorage")
    local net = rep:WaitForChild("Dock")
    -- Optional for old scene fixtures; actual game has this shared policy.
    local hasMap,map=pcall(function() return require(rep.Shared.MapExpansionPolicy) end)
    if not hasMap then map=nil end
    spots.active={}
    -- Original route retains its models and golden lookup. Additional
    -- sites have no individual Instances until spatial selection is nearby.
    local starterCount=if hasMap then 0 else (config.CoreSpotCount or #config.Spots)
    if starterCount>0 then gold.beam=makeBeacon() end
    for i=1,starterCount do
        spots[i]=makeSpot(config,config.Spots[i])
    end
    for i, lane in config.Lanes do waves[i] = makeWave(lane) end

    local elapsed = 0
    local main1WasVisible=nil
    local function hideStarter()
        for _,w in ipairs(waves) do
            show(w.body,nil);show(w.froth,nil);show(w.spray,nil);show(w.lights,nil)
            w.distance=nil
        end
        for i=1,starterCount do
            local spot=spots[i]
            show(spot.body,nil);show(spot.marker,nil);show(spot.glint,nil)
        end
        for i in pairs(spots.active) do
            local spot=spots[i]
            drop(spot.body);spot.marker:Destroy();spot.glint:Destroy()
            spots[i]=nil;spots.active[i]=nil
        end
        if gold.body then show(gold.body,nil) end
        if gold.beam then show(gold.beam,nil) end
        for _,bird in ipairs(lagoon) do show(bird,nil) end
    end
    local render,leaving,destroying
    local stopped=false
    local function stop()
        if stopped then return end
        stopped=true
        if render then render:Disconnect() end
        if leaving then leaving:Disconnect() end
        if destroying then destroying:Disconnect() end
        hideStarter()
        for user,trail in pairs(trails) do clearTrail(trail);trails[user]=nil end
        for i=1,starterCount do
            local spot=spots[i]
            drop(spot.body);spot.marker:Destroy();spot.glint:Destroy()
        end
        for _,w in ipairs(waves) do
            w.body:Destroy();w.froth:Destroy();w.spray:Destroy();w.lights:Destroy()
        end
        if gold.body then drop(gold.body) end
        if gold.beam then gold.beam:Destroy() end
        for _,bird in ipairs(lagoon) do drop(bird) end
        folder:Destroy()
        if activeStop==stop then activeStop=nil end
    end
    activeStop=stop
    leaving=Players.PlayerRemoving:Connect(function(user)
        if user==player then stop();return end
        if trails[user] then clearTrail(trails[user]) end
        trails[user]=nil
    end)
    if script.Destroying then destroying=script.Destroying:Connect(stop) end
    render=RunService.RenderStepped:Connect(function(dt)
        if stopped then return end
        debug.profilebegin("Ocean")
        local t = workspace:GetServerTimeNow()-epoch
        local low = player:GetAttribute("LowFX") == true
        local body=liveRoot(player)
        -- A streamed/missing local character is not a visit to world origin.
        -- Pause the presentation until a live root is actually available.
        if not body then
            if main1WasVisible~=false then hideStarter() end
            main1WasVisible=false
            for user,trail in pairs(trails) do clearTrail(trail);trails[user]=nil end
            elapsed=0
            debug.profileend()
            return
        end
        local near=body.Position
        local current=player:GetAttribute("MapZone") or "starter"
        local main1=current=="starter" or current=="outer"
        if main1 then
            for i, w in waves do
                local distance, eta, number = config.wave(t,i)
                moveWave(w,distance,eta,number,t,folder,low,near)
            end
        elseif main1WasVisible~=false then
            hideStarter()
        end
        main1WasVisible=main1
        -- Wave position always runs at display cadence in Main1 only. Cap decorative work.
        elapsed += dt
        local interval = if low then 1/15 else 1/30
        if elapsed >= interval then
            elapsed %= interval
            local eye=near
            if main1 then
                if starterCount>0 then
                    local taken = player:GetAttribute("Taken") or ""
                    local golden = moveGold(gold,config,spots,player,taken,folder,eye,t,low)
                    moveSpots(config, spots, waves, taken, golden, folder, eye, t, low)
                end
                moveLagoon(lagoon, net:GetAttribute("Tally") or 0, (net:GetAttribute("Bright") or 0) > t, t, folder, eye, low)
            end
            for _, user in Players:GetPlayers() do
                local other=liveRoot(user)
                if other and (user == player or (other.Position-eye).Magnitude <= (if low then 38 else 74)) then
                    if not trails[user] then trails[user] = {birds={},path={},points={}} end
                    -- A representative visible flock plus exact overflow count
                    -- keeps up to 120 actual held ducks honest without 120 rigs.
                    -- Peers remain inexpensive; capacity changes never drop held.
                    local isLocal=user==player
                    local count = if isLocal then (if low then 12 else 24) elseif low then 1 else 3
                    follow(config,trails[user],user,other,count,t,folder,waves,map,isLocal,low)
                elseif trails[user] then
                    clearTrail(trails[user])
                    trails[user] = nil
                end
            end
        end
        debug.profileend()
    end)
    return stop
end

return Ocean
