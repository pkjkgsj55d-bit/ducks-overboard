-- A local readability aid for the four authored rescue plaques, never the lighthouse itself.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local user=Players.LocalPlayer
local NAME="DucksRescuePlaqueReadability"
local DIM=.80 -- never completely invisible; two overlapping plates transmit 64%.
local MAX_DISTANCE=50
local plaques={}
local tower=nil
local added,removing=nil,nil
local dirty=true
local lastScan=-math.huge
local SCAN_INTERVAL=.25
-- Discover only exact authored frame/enamel and DROP OFF label pairs. The
-- lighthouse may be absent or only partly replicated at any time.
local function candidates(model)
    local found={}
    for _,enamel in ipairs(model:GetChildren()) do
        local index=tonumber(enamel.Name:match("^Enamel_(%d+)$"))
        if index and enamel:IsA("BasePart") and not enamel.CanCollide then
            local frame=model:FindFirstChild(string.format("Frame_%03d",index-1))
            local paint=enamel:FindFirstChild("Paint")
            local word=paint and paint:FindFirstChild("Word")
            if frame and frame:IsA("BasePart") and not frame.CanCollide
                and word and word:IsA("TextLabel") and word.Text=="DROP OFF" then
                found[enamel]={frame=frame,word=word,paint=paint}
            end
        end
    end
    return found
end

local function slab(a,b,h,lo,hi)
    local d=b-a
    if math.abs(d)<1e-6 then
        if math.abs(a)>h then return 1,0 end
        return lo,hi
    end
    local t0,t1=(-h-a)/d,(h-a)/d
    if t0>t1 then t0,t1=t1,t0 end
    return math.max(lo,t0),math.min(hi,t1)
end

-- Segment vs the exact oriented frame or enamel box; no proximity margin.
local function intersects(inverse,h,eye,target)
    local a=(inverse*CFrame.new(eye)).Position
    local b=(inverse*CFrame.new(target)).Position
    local lo,hi=slab(a.X,b.X,h.X,0,1)
    if lo>hi then return false end
    lo,hi=slab(a.Y,b.Y,h.Y,lo,hi)
    if lo>hi then return false end
    lo,hi=slab(a.Z,b.Z,h.Z,lo,hi)
    return lo<=hi
end

local function blocks(p,eye,target)
    return intersects(p.frameInverse,p.frameHalf,eye,target)
        or intersects(p.enamelInverse,p.enamelHalf,eye,target)
end

local function setAlpha(object,key,value)
    -- A streamed-away or destroyed reference must never interrupt restoration
    -- of its still-present paired objects.
    pcall(function() object[key]=value end)
end
local function apply(p,dim)
    if p.dim==dim then return end
    p.dim=dim
    setAlpha(p.frame,"LocalTransparencyModifier",if dim then math.max(p.frameAlpha,DIM) else p.frameAlpha)
    setAlpha(p.enamel,"LocalTransparencyModifier",if dim then math.max(p.enamelAlpha,DIM) else p.enamelAlpha)
    setAlpha(p.word,"TextTransparency",if dim then math.max(p.wordAlpha,DIM) else p.wordAlpha)
end
local function clear()
    if added then added:Disconnect(); added=nil end
    if removing then removing:Disconnect(); removing=nil end
    for _,p in pairs(plaques) do apply(p,false) end
    table.clear(plaques)
end
local function valid(p)
    return p.frame.Parent==tower and p.enamel.Parent==tower and p.paint.Parent==p.enamel
        and p.word.Parent==p.paint and not p.frame.CanCollide and not p.enamel.CanCollide
        and p.word.Text=="DROP OFF"
end
local function reconcile()
    local found=candidates(tower)
    -- Restore every changed/incomplete pair before caching any replacement.
    for enamel,p in pairs(plaques) do
        local nextPair=found[enamel]
        if not nextPair or nextPair.frame~=p.frame or nextPair.word~=p.word or nextPair.paint~=p.paint then
            apply(p,false)
            plaques[enamel]=nil
        end
    end
    for enamel,pair in pairs(found) do
        if not plaques[enamel] then
            local frame,word=pair.frame,pair.word
            plaques[enamel]={
                frame=frame,enamel=enamel,word=word,paint=pair.paint,
                frameAlpha=frame.LocalTransparencyModifier,enamelAlpha=enamel.LocalTransparencyModifier,
                wordAlpha=word.TextTransparency,
                frameInverse=frame.CFrame:Inverse(),frameHalf=frame.Size*.5,
                enamelInverse=enamel.CFrame:Inverse(),enamelHalf=enamel.Size*.5,dim=false,
            }
        end
    end
end
local function refresh()
    local harbor=workspace:FindFirstChild("Harbor")
    local found=harbor and harbor:FindFirstChild("Lighthouse")
    if found~=tower then
        clear()
        tower=found
        dirty=true
        if tower then
            added=tower.DescendantAdded:Connect(function() dirty=true end)
            removing=tower.DescendantRemoving:Connect(function() dirty=true end)
        end
    end
    if not tower then return end
    for _,p in pairs(plaques) do
        if not valid(p) then dirty=true; break end
    end
    local now=workspace:GetServerTimeNow()
    -- Bounded fallback covers ancestry/property changes even if the event
    -- arrived during an incomplete subtree replication. Never scan per frame.
    if dirty or now-lastScan>=SCAN_INTERVAL then
        dirty=false; lastScan=now
        reconcile()
    end
end
local stopped=false
local function stop()
    if stopped then return end
    stopped=true
    Run:UnbindFromRenderStep(NAME)
    clear()
    tower=nil
end

-- One render callback survives stream-out/in; only script destruction unbinds.
Run:BindToRenderStep(NAME,Enum.RenderPriority.Camera.Value+1,function()
    if stopped then return end
    refresh()
    if not tower then return end
    local camera=workspace.CurrentCamera
    local avatar=user.Character
    local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
    local head=avatar and avatar:FindFirstChild("Head")
    if not camera or not root or not root:IsA("BasePart") then
        for _,p in pairs(plaques) do apply(p,false) end
        return
    end
    local eye=camera.CFrame.Position
    local focus=root.Position
    local delta=focus-eye
    local visible=delta.Magnitude<=MAX_DISTANCE and camera.CFrame.LookVector:Dot(delta)>0
    for _,p in pairs(plaques) do
        local exists=valid(p)
        local blocked=visible and exists and (blocks(p,eye,focus)
            or (head and head:IsA("BasePart") and blocks(p,eye,head.Position)))
        apply(p,blocked==true)
    end
end)
-- Explicit restoration when this client feature is torn down.
script.Destroying:Connect(stop)
