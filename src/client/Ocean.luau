-- Local presentation only. The server independently resolves pickups and hazards.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ocean = {}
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
        piece(m, navy, V(0.25,0.31,0.23), C(side*0.432,1.90,-1.105), ball)
        piece(m, wing, V(0.42,0.82,1.30), C(side*0.82,0.95,0.28)*A(-0.28,0,0), ball)
        piece(m, tips, V(0.30,0.46,1.12), C(side*0.88,0.78,0.56)*A(-0.34,side*0.10,0), ball)
        if not small then
            piece(m, white, V(0.10,0.10,0.07), C(side*0.432-0.045,1.98,-1.205), ball)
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
    if small then m:ScaleTo(0.72) end
    return m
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
        if gold.body then gold.body:Destroy() end
        gold.body = duck(config.Birds[config.Spots[index].kind], 1, false, true)
        gold.index = index
    end
    if gold.body then show(gold.body, open and folder or nil) end
    -- The far beam waits until a player has finished their first rescue.
    local beam = open and (player:GetAttribute("Saved") or 0) > 0
    show(gold.beam, beam and folder or nil)
    if not open then return nil end
    local spot = spots[index]
    gold.body:PivotTo(spot.face*C(0,0.25+(if low then 0 else 0.2*sin(t*3)),0)*A(0,t*1.4,0))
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
            bird:PivotTo(CFrame.lookAt(at, at+V(-sin(a),0,cos(a))))
        end
    end
end

local function moveSpots(config, spots, waves, taken, golden, folder, eye, t, low)
    for i, spot in spots do
        local state = taken:sub(i,i)
        local visible = i ~= golden and state ~= "1" and state ~= "2"
        local close = visible and (spot.base-eye).Magnitude < (if low then 42 else 80)
        if visible then
            local phase = t*3 + i*3.77
            local tilt = if close then 0.09*sin(phase) else 0
            local hop = if close then 0.12+0.11*cos(phase*2) else 0.05
            -- Waiting ducks ride up and over a passing breaker.
            local lane, along = config.locate(spot.base.X,spot.base.Z)
            local crest = waves[lane].distance
            local ride = if crest then math.max(0,1-((along-crest)/6)^2) else 0
            hop += ride*3.1
            tilt += ride*0.12*sin(phase*1.7)
            if close or ride > 0 or not spot.body.Parent or spot.wasClose then
                spot.body:PivotTo(spot.face*C(0,hop,0)*A(tilt*0.3,sin(phase*0.37)*0.4,tilt))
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
    local curve = {{-3.15,0},{-2.62,.62},{-2.36,1.42},{-2.34,2.20},{-2.62,2.80},{-1.70,2.98},{-.45,2.46},{1.15,1.40},{3.15,.05}}
    local foam, crest = Color3.fromHex("E4F1EC"), Color3.fromHex("FFFFFF")
    piece(body, colors[1], V(38,3.3,6.2), C(0,-1.66,0), nil, nil, .1)
    for s = -2,2 do
        -- Outer sections lag and drop a little, so the crest reads as one arc instead of a wall.
        local bend = C(s*7.6, 0, .14*s*s)*A(0,-s*.045,0)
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
    for i = -17,17 do
        -- Broken whitewater: small uneven clumps along the lip, with a few scraps spilling down the face.
        local x, n, k = i*1.09, math.noise(i*.73,4.2), math.noise(i*1.91,8.6)
        local z, y = .14*(x/7.6)^2, 2.86-.010*(x/2)^2
        piece(froth, if i%3 == 0 then foam else crest, V(1.45+1.5*math.abs(k),.42+.7*math.abs(n),.75+.7*math.abs(k)),
            C(x,y+.2*n,z-2.42+.55*k)*A(.3*n,.5*k,.25*n), ball)
        if i%2 == 0 then
            piece(froth, crest, V(.8+math.abs(n),.34+.4*math.abs(k),.6), C(x+k,y-.02-.3*math.abs(n),z-1.55+.5*n), ball)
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
    for i = -4,4 do
        -- Orange flags on the far horizon precede the first visible breaker.
        for _, sign in {-1,1} do
            piece(lights, warning, V(2.4,0.46,0.38), C(i*4+sign*0.9,0,0)*A(0,0,0.62*sign), nil, neon)
        end
    end
    local dir = V(lane.x,0,lane.z)
    local origin = V(0,floorY,0)
    return {body=body, froth=froth, spray=spray, lights=lights,
        cf=CFrame.lookAt(origin, origin-dir)}
end

-- Breakers come in sets: a clean one, a small one, then the big one. The hit box and jump height never change.
local sizes = {1,.92,1.1}
local function moveWave(w, distance, eta, number, t, folder, low)
    w.distance = distance
    if distance then
        if w.number ~= number then
            w.number = number
            for _, m in {w.body,w.froth,w.spray} do m:ScaleTo(sizes[number%3+1]) end
        end
        local cf = w.cf * C(0,0,distance)
        w.body:PivotTo(cf)
        if not low then
            w.froth:PivotTo(cf*C(0.22*sin(3.1*t),0.07*cos(4.3*t),0.10*sin(2.3*t)))
            w.spray:PivotTo(cf)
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
    for _,m in trail.birds do m:Destroy() end
    table.clear(trail.birds)
    table.clear(trail.path)
end

-- Keep samples at a fixed travel distance so retracing a corner is independent
-- of frame rate. Reuse the same short history when a new duck joins the line.
local function follow(config, trail, user, root, limit, t, folder, waves)
    local flock = user:GetAttribute("Flock") or ""
    local trim = user:GetAttribute("Trim") or 1
    local signature = flock..":"..trim..":"..limit
    local birds, path = trail.birds, trail.path
    if trail.signature ~= signature then
        local index = 0
        for number, shine in flock:gmatch("(%d+)(g?)") do
            local kind = config.Birds[tonumber(number)]
            if kind and index < limit then
                index += 1
                local name = kind.name..shine
                if not birds[index] or birds[index].Name ~= name or trim ~= trail.trim then
                    if birds[index] then birds[index]:Destroy() end
                    birds[index] = duck(kind,trim,true,shine == "g")
                    birds[index].Name = name
                end
            end
        end
        for i = #birds, index+1, -1 do
            birds[i]:Destroy()
            birds[i] = nil
        end
        trail.trim, trail.signature = trim, signature
    end
    local pos = root.Position
    local flat = V(pos.X, floorY+0.16, pos.Z)
    if not path[1] or (flat-path[1]).Magnitude > 12 or trail.root ~= root then
        table.clear(path)
        trail.root = root
        table.insert(path,flat)
    elseif (flat-path[1]).Magnitude >= 0.42 then
        table.insert(path,1,flat)
        path[40] = nil
    end
    if #birds == 0 then return end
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
        local crest = waves[lane].distance
        -- Ducks float beside a player who fell in.
        local lift = if config.onPath(along,side) then 0 else config.Sea-floorY-0.1
        if crest and side <= 19 then
            lift += math.max(0, 1-((along-crest)/7)^2)*3.82
        end
        local gait = 11*t-i*1.4
        local dest = CFrame.lookAt(point, point+forward) * C(0,lift+0.11*sin(gait),0)
            * A(0.05+lift*0.05,0,0.13*cos(gait))
        follower:PivotTo(dest)
        show(follower,folder)
    end
end

-- Fade the entire tower, including the diagonal supports. LocalTransparencyModifier leaves the
-- creator's materials intact and does not affect another player's view.
local function updateTower(cache, distance)
    local harbor = workspace:FindFirstChild("Harbor")
    local tower = harbor and harbor:FindFirstChild("Lighthouse")
    if not tower then return end
    if cache.tower ~= tower then
        cache.tower = tower
        if cache.added then cache.added:Disconnect() end
        if cache.removed then cache.removed:Disconnect() end
        local function dirty() cache.alpha = nil end
        cache.added = tower.DescendantAdded:Connect(dirty)
        cache.removed = tower.DescendantRemoving:Connect(dirty)
        dirty()
    end
    if not cache.alpha then
        table.clear(cache.parts)
        table.clear(cache.signs)
        for _, p in tower:GetDescendants() do
            if p:IsA("BasePart") then
                table.insert(cache.parts,p)
            elseif p:IsA("SurfaceGui") then
                table.insert(cache.signs,p)
            end
        end
    end
    local alpha = math.clamp((27-distance)/9,0,1)
    if cache.alpha == alpha then return end
    cache.alpha = alpha
    for _, p in cache.parts do p.LocalTransparencyModifier = alpha end
    for _, sign in cache.signs do sign.Enabled = alpha < 0.75 end
end

function Ocean.start(config, player, epoch)
    floorY = config.Floor
    local folder = Instance.new("Folder")
    folder.Name = "LocalSurf"
    folder.Parent = workspace
    local spots, waves, trails = {}, {}, {}
    local tower = {parts={}, signs={}}
    local gold = {beam=makeBeacon()}
    local lagoon = makeLagoon(config)
    local net = game:GetService("ReplicatedStorage"):WaitForChild("Dock")
    for i, spec in config.Spots do spots[i] = makeSpot(config,spec) end
    for i, lane in config.Lanes do waves[i] = makeWave(lane) end

    Players.PlayerRemoving:Connect(function(user)
        if trails[user] then clearTrail(trails[user]) end
        trails[user] = nil
    end)
    local elapsed = 0
    RunService.RenderStepped:Connect(function(dt)
        debug.profilebegin("Ocean")
        local t = workspace:GetServerTimeNow()-epoch
        local low = player:GetAttribute("LowFX") == true
        for i, w in waves do
            local distance, eta, number = config.wave(t,i)
            moveWave(w,distance,eta,number,t,folder,low)
        end
        -- Wave position always runs at display cadence. Cap decorative work.
        elapsed += dt
        local interval = if low then 1/15 else 1/30
        if elapsed >= interval then
            elapsed %= interval
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local eye = if root then root.Position else Vector3.zero
            updateTower(tower,math.sqrt(eye.X^2+eye.Z^2))
            local taken = player:GetAttribute("Taken") or ""
            local golden = moveGold(gold,config,spots,player,taken,folder,eye,t,low)
            moveSpots(config, spots, waves, taken, golden, folder, eye, t, low)
            moveLagoon(lagoon, net:GetAttribute("Tally") or 0, (net:GetAttribute("Bright") or 0) > t, t, folder, eye, low)
            for _, user in Players:GetPlayers() do
                local other = user.Character and user.Character:FindFirstChild("HumanoidRootPart")
                if other and (user == player or (other.Position-eye).Magnitude <= (if low then 38 else 74)) then
                    if not trails[user] then trails[user] = {birds={},path={}} end
                    local count = if user == player then config.Limit elseif low then 1 else 3
                    follow(config,trails[user],user,other,count,t,folder,waves)
                elseif trails[user] then
                    clearTrail(trails[user])
                    trails[user] = nil
                end
            end
        end
        debug.profileend()
    end)
end

return Ocean
