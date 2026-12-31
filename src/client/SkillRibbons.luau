-- Local cast choreography. All contacts and route samples come from PetService.
-- One render connection per release, no instances created by the render callback.
local Run = game:GetService("RunService")
local viewer = game:GetService("Players").LocalPlayer
local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local tau = 2*pi
local function polar(angle, radius, height)
    return V(cos(angle)*radius, height, sin(angle)*radius)
end

-- Curves start in the local frame at the server's aim. Each ribbon describes
-- a separate stroke. Paired strokes mirror each other across the casting axis.
local curves = {}
function curves.sproutling(t, angle)
    local open = sin(pi*t)
    return polar(angle + .6*sin(tau*t), 4.4*open, 2.7*open*open)
end
function curves.lantern(t, angle)
    return polar(angle + tau*t, 3.1*sin(pi*t), 5*t*t)
end
function curves.comet(t, angle)
    return V(9*(t-1), 5*(1-t)^2, 1.7*sin(angle+tau*t)*(1-t))
end
function curves.gull(t, _, side, lane)
    return V(side*5*sin(pi*t), (.9+.48*lane)*(1-cos(tau*t)), 4*t-2)
end
function curves.tidecrab(t, _, side, lane)
    return V(side*(3.4+.45*lane)*sin(pi*t), .28*lane+.8*sin(pi*t), -4.8*cos(pi*t))
end
function curves.ray(t, angle)
    return V(10*t-5, 2.1+1.7*sin(tau*t+angle), 2.4*cos(tau*t+angle))
end
function curves.nautilus(t, angle)
    return polar(angle+tau*t, 4.3*t, t*(2+2.1*cos(5*tau*t)))
end
function curves.oracle(t, angle, side, lane)
    -- The upper and lower lids close on a vertical pupil.
    if lane == 3 then return polar(angle+tau*t, .5*sin(pi*t), 4*t) end
    return V(10*t-5, 2+side*(2.15-.48*lane)*sin(pi*t), .5*sin(angle+tau*t))
end
function curves.leviathan(t, angle, side)
    local sweep = angle+side*tau*t
    local radius = 5.4*(1-t*t)
    return V(radius*cos(sweep), 2.6+2.1*sin(sweep)*side, radius*sin(sweep))
end
function curves.moth(t, _, side, lane)
    local wing = sin(pi*t)
    return V(side*(6-.7*lane)*wing, 2+wing*(4.1-1.7*lane+1.2*cos(pi*t)), 1.3*sin(tau*t))
end
local styles = {
    sproutling = {"50EF97","F1FF91",5},
    lantern = {"FF832C","FFF198",4},
    comet = {"1B82FF","8BF9FF",5},
    gull = {"9E87FF","FCF6FF",4},
    tidecrab = {"00CFC7","AFFFEF",6},
    ray = {"9B55FF","55FFF4",5},
    nautilus = {"FF9228","FFED84",5},
    oracle = {"F337A4","C687FF",6},
    leviathan = {"456AFF","6EFCFF",6},
    moth = {"FFAA38","FF92DE",6},
    jackal = {"FF1A45","FF8A56",4},
    hydra = {"02E7A1","5BE8FF",3},
}

local function routePosition(origin, route, t)
    if #route==0 then return origin end
    local sample = math.min(t*#route, #route-.00001)
    local index = math.floor(sample)+1
    return (route[index-1] or origin):Lerp(route[index], sample-index+1)
end

local function stroke(parent, color, accent, width)
    local head = Instance.new("Part")
    head.Name = "CastStar"
    head.Anchored, head.CastShadow = true, false
    head.CanCollide, head.CanQuery, head.CanTouch = false, false, false
    head.Material, head.Color = Enum.Material.Neon, accent
    head.Size = V(.21,.21,.21)
    head.Transparency = 1
    local a, b = Instance.new("Attachment"), Instance.new("Attachment")
    a.Position, b.Position = V(0,width/2,0), V(0,-width/2,0)
    a.Parent, b.Parent = head, head
    local trail = Instance.new("Trail")
    trail.Attachment0, trail.Attachment1 = a, b
    trail.Color = ColorSequence.new(accent,color)
    trail.FaceCamera = true
    trail.LightEmission, trail.LightInfluence = .73, 0
    trail.Lifetime, trail.MinLength = .27, .025
    trail.WidthScale = NumberSequence.new(1,0)
    trail.Transparency = NumberSequence.new(.06,1)
    trail.Enabled = false
    trail.Parent = head
    head.Parent = parent
    return head,trail
end

local function release(folder, id, origin, target, route, owner)
    local style = styles[id]
    if not style or viewer:GetAttribute("LowFX") then return end
    local count = if owner==viewer then style[3] else 2
    local color, accent = Color3.fromHex(style[1]), Color3.fromHex(style[2])
    local heads, trails = {}, {}
    for i=1,count do
        heads[i],trails[i] = stroke(folder, color, if i%2==0 then color else accent, .48+.09*(i%3))
    end
    local delta = target-origin
    local right = if delta.Magnitude>.05 then V(-delta.Z,0,delta.X).Unit else V(1,0,0)
    local forward = V(right.Z,0,-right.X)
    local elapsed = 0
    local connection
    connection = Run.RenderStepped:Connect(function(dt)
        if not folder.Parent then connection:Disconnect() return end
        elapsed += dt
        local done = true
        local reduced = viewer:GetAttribute("LowFX")
        for i,head in ipairs(heads) do
            local side = if i%2==1 then 1 else -1
            local lane = math.ceil(i/2)
            local angle = tau*(i-1)/count
            local t = (elapsed-.016*(i-1))/.74
            if id=="hydra" then t=(elapsed-.36*(i-1))/1.3 end
            if not reduced and t<1 then
                done = false
                if t<0 then continue end
                local position
                if id=="jackal" then
                    local center = if #route>0 then routePosition(origin,route,t) else origin:Lerp(target,t)
                    position = center + right*(side*.3*lane) + V(0,.7+lane*math.abs(sin(pi*t*math.max(1,#route))),0)
                elseif id=="hydra" then
                    position = routePosition(origin,route,t) + V((i-2)*.65,1+.25*sin(tau*t*3+angle),0)
                else
                    local offset = curves[id](t,angle,side,lane)
                    local base = if id=="leviathan" or id=="moth" then origin:Lerp(target,t*t) else target
                    position = base + right*offset.X + forward*offset.Z + V(0,.45+offset.Y,0)
                end
                head.CFrame = CFrame.new(position)*CFrame.Angles(0,angle,pi*.25+t*pi)
                head.Transparency = math.clamp((t-.8)*5,0,1)
                trails[i].Enabled = true
            else
                trails[i].Enabled = false
                head.Transparency = 1
            end
        end
        if done then connection:Disconnect() end
    end)
end
return release
