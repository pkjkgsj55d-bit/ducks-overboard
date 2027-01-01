-- Server-built, isolated parkour course. No client remotes, asset downloads,
-- public publish, or economy changes. Existing Dock must bind the session gate.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local O=require(Rep.Shared.SecretObby)
local C=require(Rep.Shared.Config)
local Gate=require(script.Parent.SecretObbySession)
local Pet=require(script.Parent.PetService)
local function now() return workspace:GetServerTimeNow() end
local function make(parent,class,properties)
    local object=Instance.new(class)
    for k,v in pairs(properties) do object[k]=v end
    object.Parent=parent
    return object
end
local model=make(workspace,"Folder",{Name="SecretTideSteps"})
local platforms=make(model,"Folder",{Name="CheckpointPlatforms"})
local deco=make(model,"Folder",{Name="OriginalScenery"})
local ink=Color3.fromHex("102B46")
local gold=Color3.fromHex("FFD781")
local pale=Color3.fromHex("DFF0FE")
local aqua=Color3.fromHex("5DE6D1")
local purple=Color3.fromHex("A49CEE")
local function block(parent,name,at,size,color,solid,material)
    return make(parent,"Part",{
        Name=name,Anchored=true,CanCollide=solid,CanQuery=solid,CanTouch=false,
        CastShadow=solid,Position=at,Size=size,Color=color,
        Material=material or Enum.Material.SmoothPlastic,
    })
end
local function label(parent,heading,detail,color,offset)
    local sign=make(parent,"BillboardGui",{
        Size=UDim2.fromOffset(200,56),StudsOffsetWorldSpace=offset or Vector3.new(0,3,0),
        MaxDistance=42,AlwaysOnTop=false,
    })
    local f=make(sign,"Frame",{Size=UDim2.fromScale(1,1),BorderSizePixel=0,BackgroundColor3=ink,BackgroundTransparency=.13})
    make(f,"UICorner",{CornerRadius=UDim.new(0,9)})
    make(f,"UIStroke",{Color=color,Thickness=2,Transparency=.2})
    make(f,"TextLabel",{Size=UDim2.new(1,-8,0,28),Position=UDim2.fromOffset(4,1),BackgroundTransparency=1,
        Font=Enum.Font.FredokaOne,TextStrokeColor3=Color3.fromHex("291B24"),TextStrokeTransparency=.12,TextColor3=color,TextSize=16,Text=heading})
    make(f,"TextLabel",{Size=UDim2.new(1,-8,0,22),Position=UDim2.fromOffset(4,29),BackgroundTransparency=1,
        Font=Enum.Font.FredokaOne,TextStrokeColor3=Color3.fromHex("291B24"),TextStrokeTransparency=.12,TextColor3=pale,TextSize=13,Text=detail})
end
local function ring(parent,center,radius,color,diagonal)
    -- Hand-authored neon inlay, no effects on global lighting or physics.
    local u=if diagonal then Vector3.new(.707,0,-.707) else Vector3.new(0,0,1)
    local function point(a)
        return center+u*(radius*math.cos(a))+Vector3.new(0,radius*math.sin(a),0)
    end
    for i=0,11 do
        local a,b=point(i*math.pi/6),point((i+1)*math.pi/6)
        local line=block(parent,"Luminous compass inlay",(a+b)/2,Vector3.new(.19,.19,(a-b).Magnitude),color,false,Enum.Material.Neon)
        line.CFrame=CFrame.lookAt((a+b)/2,b)
    end
end
local portalPos=Vector3.new(O.Portal.x,O.Portal.y,O.Portal.z)
local portal=block(deco,"Weathered compass",portalPos,Vector3.new(1,1,1),aqua,false)
portal.Transparency=1
ring(deco,portalPos,1.55,purple,true)
local plinth=block(deco,"Weathered portstone",portalPos-Vector3.new(0,1.8,0),Vector3.new(2.4,.25,2.4),ink,false,Enum.Material.Slate)
plinth.CFrame=CFrame.new(plinth.Position)*CFrame.Angles(0,math.pi/4,0)
local prompt=make(portal,"ProximityPrompt",{
    ActionText="Investigate",ObjectText="Weathered compass",MaxActivationDistance=O.Portal.radius,
    RequiresLineOfSight=false,HoldDuration=.2,KeyboardKeyCode=Enum.KeyCode.E,
    GamepadKeyCode=Enum.KeyCode.ButtonX,
})

local pads={}
for i,p in ipairs(O.Pads) do
    local at=Vector3.new(p.x,p.y-.55,p.z)
    local pad=block(platforms,"Step "..i,at,Vector3.new(p.w,1.1,p.d),ink,true,Enum.Material.Slate)
    pad:SetAttribute("ObbyStep",i)
    pads[i]=pad
    local tint=if i==#O.Pads then gold elseif i%2==0 then purple else aqua
    block(deco,"Suspended underplate",at-Vector3.new(0,.7,0),Vector3.new(p.w-.45,.28,p.d-.45),tint,false,Enum.Material.Neon)
    -- Thin decorative raised-edge lines are visuals only, not invisible hazards.
    for _,sign in ipairs({-1,1}) do
        block(deco,"Edge line",Vector3.new(p.x,p.y+.025,p.z+sign*(p.d/2-.22)),
            Vector3.new(p.w-.3,.04,.12),tint,false,Enum.Material.Neon)
    end
    local heading=if i==1 then "HIDDEN TIDE STEPS" elseif i==#O.Pads then "FINISH" else ("CHECKPOINT %d/%d"):format(i-1,#O.Pads-2)
    local detail=if i==1 then "Jump across the relic bridge" elseif i==#O.Pads then "Land here to return" else "Fall? Retry from here"
    label(pad,heading,detail,tint,Vector3.new(0,3,0))
    if i==#O.Pads then ring(deco,Vector3.new(p.x+2,p.y+2.3,p.z),2.1,gold,false) end
end
local exit=make(pads[1],"ProximityPrompt",{
    ActionText="Return to harbor",ObjectText="Exit course",MaxActivationDistance=5,
    RequiresLineOfSight=false,HoldDuration=.4,KeyboardKeyCode=Enum.KeyCode.E,
    GamepadKeyCode=Enum.KeyCode.ButtonX,
})
local cast=RaycastParams.new()
cast.FilterType=Enum.RaycastFilterType.Include
cast.FilterDescendantsInstances={platforms}

local function notice(pl,text)
    if not pl.Parent then return end
    pl:SetAttribute("SecretObbyMessage",text)
    pl:SetAttribute("SecretObbyNotice",(pl:GetAttribute("SecretObbyNotice") or 0)+1)
end
local function body(pl)
    local char=pl.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health>0 and not root.Anchored then return char,hum,root end
    return nil,nil,nil
end
local function move(root,hum,x,y,z,face)
    local height=root.Position.Y-C.feet(root,hum)
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    local at=Vector3.new(x,y+height+.18,z)
    root.CFrame=if face then CFrame.lookAt(at,at+Vector3.new(1,0,0)) else CFrame.new(at)
end
local function teleportPad(entry,hum,root)
    local p=O.Pads[entry.run.checkpoint]
    move(root,hum,p.x,p.y,p.z,true)
    O.reposition(entry.run,now())
end
local function returnHarbor(pl,entry,text)
    if Gate.get(pl)~=entry or entry.returning then return end
    Gate.returnGrace(pl,entry)
    local _,hum,root=body(pl)
    if root then move(root,hum,0,C.Floor,0,false) end
    notice(pl,text)
end
prompt.Triggered:Connect(function(pl)
    if Gate.get(pl) then return end
    local char,hum,root=body(pl)
    if not root then return end
    local p=root.Position
    if not Gate.canEnter(pl) then
        if O.canEnter(true,0,p.X,p.Y,p.Z) then notice(pl,"Bank your flock first, or course unavailable.") end
        return
    end
    -- Gate callback validates actual server roster/no flock, then revalidate
    -- server-observed distance; prompt events alone aren't trust.
    if not O.canEnter(true,0,p.X,p.Y,p.Z) then return end
    local entry={run=O.new(Http:GenerateGUID(false),now()),character=char,returning=false,completing=false,misses=0}
    if not Gate.begin(pl,entry) then return end
    Pet.cancel(pl)
    hum.WalkSpeed=20
    hum.UseJumpPower=true
    hum.JumpPower=58
    pl:SetAttribute("SecretObbyCheckpoint",1)
    pl:SetAttribute("SecretObbyTotal",#O.Pads)
    teleportPad(entry,hum,root)
    notice(pl,if type(Pet.grantObbyCredits)=="function" then "Hidden Tide Steps - clear every checkpoint!"
        else "Hidden Tide Steps preview - credits not wired.")
end)
exit.Triggered:Connect(function(pl)
    local entry=Gate.get(pl)
    local _,_,root=body(pl)
    if not entry or entry.returning or entry.completing or not root then return end
    local p=O.Pads[1]
    if (root.Position-Vector3.new(p.x,p.y+3,p.z)).Magnitude<=6 then
        returnHarbor(pl,entry,"Returned to harbor. No completion credit.")
    end
end)
local function finish(pl,entry)
    if entry.completing or entry.returning then return end
    entry.completing=true
    task.spawn(function()
        local granted=false
        local available=type(Pet.grantObbyCredits)=="function"
        if available then
            for attempt=1,3 do
                if Gate.get(pl)~=entry or not pl.Parent then return end
                local ok,result=pcall(Pet.grantObbyCredits,pl,entry.run.id,O.Reward)
                if ok and result==true then granted=true; break end
                if attempt<3 then task.wait(.3) end
            end
        end
        if Gate.get(pl)~=entry or not pl.Parent then return end
        returnHarbor(pl,entry,if granted then "Course clear! +350 credited ducks."
            elseif available then "Course clear. Credit unavailable; not awarded."
            else "Course clear. Preview only; credits not wired.")
    end)
end
local function stageAt(root,hum)
    local feet=C.feet(root,hum)
    local depth=math.max(.2,root.Position.Y-feet+1.3)
    local hit=workspace:Raycast(root.Position,Vector3.new(0,-depth,0),cast)
    return feet,if hit then hit.Instance:GetAttribute("ObbyStep") else nil
end
local last=0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/25 then return end
    last=t
    for _,pl in ipairs(Players:GetPlayers()) do
        local entry=Gate.get(pl)
        if not entry or entry.returning or entry.completing then continue end
        local char,hum,root=body(pl)
        if not root or char~=entry.character then
            returnHarbor(pl,entry,"Course ended on reset. No completion credit.")
            continue
        end
        local feet,grounded=stageAt(root,hum)
        local pos=root.Position
        local result=O.sample(entry.run,t,pos.X,feet,pos.Z,grounded)
        if result=="reset" then
            teleportPad(entry,hum,root)
            entry.misses+=1
            -- Avoid repeated notices during bad replication; no reward cooldown.
            if entry.misses==1 or t-(entry.lastMiss or 0)>1 then
                notice(pl,"Try again from your last checkpoint.")
                entry.lastMiss=t
            end
        elseif result=="checkpoint" then
            pl:SetAttribute("SecretObbyCheckpoint",entry.run.checkpoint)
            notice(pl,("Checkpoint %d/%d"):format(entry.run.checkpoint-1,#O.Pads-2))
        elseif result=="complete" then
            pl:SetAttribute("SecretObbyCheckpoint",#O.Pads)
            finish(pl,entry)
        end
    end
end)
Players.PlayerRemoving:Connect(function(pl) Gate.clear(pl) end)
