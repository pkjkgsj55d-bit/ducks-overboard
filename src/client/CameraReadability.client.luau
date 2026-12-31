-- A local readability aid for the four authored rescue plaques, never the lighthouse itself.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local user=Players.LocalPlayer
local tower=workspace:WaitForChild("Harbor"):WaitForChild("Lighthouse")
local NAME="DucksRescuePlaqueReadability"
local DIM=.80 -- never completely invisible; two overlapping plates transmit 64%.
local MAX_DISTANCE=50
local plaques={}
-- Fixed authored world model: only an Enamel/Frame pair with an exact DROP OFF label.
-- Cache bounding boxes and original values once, no instance creation or per-frame scans.
for _,enamel in ipairs(tower:GetChildren()) do
    local index=tonumber(enamel.Name:match("^Enamel_(%d+)$"))
    if index and enamel:IsA("BasePart") and not enamel.CanCollide then
        local frame=tower:FindFirstChild(string.format("Frame_%03d",index-1))
        local paint=enamel:FindFirstChild("Paint")
        local word=paint and paint:FindFirstChild("Word")
        if frame and frame:IsA("BasePart") and not frame.CanCollide
            and word and word:IsA("TextLabel") and word.Text=="DROP OFF" then
            table.insert(plaques,{
                frame=frame,enamel=enamel,word=word,
                frameAlpha=frame.LocalTransparencyModifier,enamelAlpha=enamel.LocalTransparencyModifier,
                wordAlpha=word.TextTransparency,
                frameInverse=frame.CFrame:Inverse(),frameHalf=frame.Size*.5,
                enamelInverse=enamel.CFrame:Inverse(),enamelHalf=enamel.Size*.5,dim=false,
            })
        end
    end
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

local function apply(p,dim)
    if p.dim==dim then return end
    p.dim=dim
    if p.frame.Parent then
        p.frame.LocalTransparencyModifier=if dim then math.max(p.frameAlpha,DIM) else p.frameAlpha
    end
    if p.enamel.Parent then
        p.enamel.LocalTransparencyModifier=if dim then math.max(p.enamelAlpha,DIM) else p.enamelAlpha
    end
    if p.word.Parent then
        p.word.TextTransparency=if dim then math.max(p.wordAlpha,DIM) else p.wordAlpha
    end
end

local stopped=false
local function stop()
    if stopped then return end
    stopped=true
    Run:UnbindFromRenderStep(NAME)
    for _,p in ipairs(plaques) do apply(p,false) end
end

Run:BindToRenderStep(NAME,Enum.RenderPriority.Camera.Value+1,function()
    if not tower.Parent then stop() return end
    local camera=workspace.CurrentCamera
    local avatar=user.Character
    local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
    local head=avatar and avatar:FindFirstChild("Head")
    if not camera or not root or not root:IsA("BasePart") then
        for _,p in ipairs(plaques) do apply(p,false) end
        return
    end
    local eye=camera.CFrame.Position
    local focus=root.Position
    local delta=focus-eye
    local visible=delta.Magnitude<=MAX_DISTANCE and camera.CFrame.LookVector:Dot(delta)>0
    for _,p in ipairs(plaques) do
        local exists=p.frame.Parent==tower and p.enamel.Parent==tower and p.word.Parent~=nil
        local blocked=visible and exists and (blocks(p,eye,focus)
            or (head and head:IsA("BasePart") and blocks(p,eye,head.Position)))
        apply(p,blocked==true)
    end
end)
-- Explicit restoration when this client feature is torn down.
script.Destroying:Connect(stop)
