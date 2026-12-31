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
    p.Shape = shape or Enum.PartType.Block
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

-- Local -Z is forward. Rounded wings, split bill, inset eyes and an upturned tail
-- keep the silhouette recognizable both head on and from the chase camera.
local function duck(bird, trim, small)
    local m = model(bird.name)
    local coat = Color3.fromHex(bird.color)
    local wing = coat:Lerp(white, 0.32)
    piece(m, coat, V(1.85,1.46,2.18), C(0,0.83,0.16), ball)
    piece(m, coat, V(1.60,1.55,1.56), C(0,1.74,-0.49), ball)
    piece(m, orange, V(1.01,0.33,0.78), C(0,1.55,-1.19), ball)
    piece(m, wing, V(0.67,0.45,0.96), C(0,1.12,1.04)*A(-0.48,0,0), ball)
    for _, side in {-1,1} do
        piece(m, navy, V(0.23,0.28,0.23), C(side*0.432,1.90,-1.105), ball)
        piece(m, wing, V(0.42,0.85,1.40), C(side*0.82,0.92,0.34)*A(-0.28,0,0), ball)
        if not small then
            piece(m, white, V(0.079,0.079,0.064), C(side*0.432-0.035,1.96,-1.205), ball)
            piece(m, blush, V(0.24,0.13,0.19), C(side*0.575,1.60,-0.96), ball)
        end
    end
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
    else
        piece(m, wing, V(0.35,0.57,0.34), C(-0.05,2.48,-0.40)*A(-0.6,0,0.36), ball)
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

local function moveSpots(spots, taken, folder, eye, t, low)
    for i, spot in spots do
        local visible = taken:sub(i,i) ~= "1"
        local close = visible and (spot.base-eye).Magnitude < (if low then 42 else 80)
        if visible then
            local phase = t*3 + i*3.77
            local tilt = if close then 0.09*sin(phase) else 0
            local hop = if close then 0.12+0.11*cos(phase*2) else 0.05
            if close or not spot.body.Parent or spot.wasClose then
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
    -- Sculpted low crest with the same 6.4-stud gameplay footprint.
    -- Use restrained foam, not broad emissive strips, so the wave is readable in daylight.
    local waveDark=Color3.fromHex("254D68")
    local waveBody=Color3.fromHex("3B7D92")
    local waveFace=Color3.fromHex("72B1BD")
    local foam=Color3.fromHex("D7E8DF")
    local crest=Color3.fromHex("EEF1E4")
    piece(body, waveDark, V(38,3.5,6.35), C(0,-1.50,0), nil, nil, 0.12)
    piece(body, waveBody, V(38,1.62,6.40), C(0,.76,0), nil, nil, 0.14)
    piece(body, waveFace, V(38,.82,4.30), C(0,1.72,-.42)*A(.22,0,0), nil, nil, .18)
    piece(body, waveBody, V(38,1.12,2.35), C(0,2.08,-1.80)*A(.18,0,0), nil, nil, .08)
    piece(body, foam, V(38,.11,.32), C(0,.15,-3.12), nil, nil, .10)
    piece(body, foam, V(38,.12,.30), C(0,.15,3.12), nil, nil, .16)
    piece(body, crest, V(38,.21,1.62), C(0,2.63,-1.70), nil, nil, .08)
    for i = -6,6 do
        local x = i*2.85
        piece(froth, if i%3 == 0 then foam else crest,
            V(4.05,.66+.15*cos(i*11),1.55), C(x,2.67+.10*cos(i*4),-1.90+.16*sin(i*2)), ball)
        piece(spray, crest, V(.23,.46,.24), C(x,3.22+.34*sin(i*5),-1.8+.9*cos(i)), ball, nil, .18)
    end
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

local function moveWave(w, distance, eta, t, folder, low)
    w.distance = distance
    if distance then
        local cf = w.cf * C(0,0,distance)
        w.body:PivotTo(cf)
        if not low then
            w.froth:PivotTo(cf*C(0.28*sin(5*t),0.10*cos(6*t),0))
            w.spray:PivotTo(cf*C(0,0.56*sin(7*t),0.47*cos(7*t)))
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
        for number in flock:gmatch("%d+") do
            local kind = config.Birds[tonumber(number)]
            if kind and index < limit then
                index += 1
                if not birds[index] or birds[index].Name ~= kind.name or trim ~= trail.trim then
                    if birds[index] then birds[index]:Destroy() end
                    birds[index] = duck(kind,trim,true)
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
        local lift = 0
        if crest and side <= 19 then
            lift = math.max(0, 1-((along-crest)/7)^2)*3.82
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
            local distance, eta = config.wave(t,i)
            moveWave(w,distance,eta,t,folder,low)
        end
        -- Wave position always runs at display cadence. Cap decorative work.
        elapsed += dt
        local interval = if low then 1/15 else 1/30
        if elapsed >= interval then
            elapsed %= interval
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local eye = if root then root.Position else Vector3.zero
            updateTower(tower,math.sqrt(eye.X^2+eye.Z^2))
            moveSpots(spots, player:GetAttribute("Taken") or "", folder, eye, t, low)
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
