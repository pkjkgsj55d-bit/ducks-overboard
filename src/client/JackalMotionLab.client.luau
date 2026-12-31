-- TEST BRANCH ONLY. Identical Studio A/B fixture; never ship.
-- No server remotes, awards, ownership, character/camera or game-state modifications.
local Run=game:GetService("RunService")
if not Run:IsStudio() then return end
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local Meshes=require(script.Parent:WaitForChild("PetMeshes"))
local player=Players.LocalPlayer
local function make(cls,parent,props)
    local obj=Instance.new(cls)
    for k,v in pairs(props) do obj[k]=v end
    obj.Parent=parent
    return obj
end
local ink=Color3.fromRGB(18,24,34)
local ivory=Color3.fromRGB(242,234,210)
local teal=Color3.fromRGB(118,229,206)
local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{
    Name="JackalMotionLab",ResetOnSpawn=false,DisplayOrder=100,IgnoreGuiInset=false,
})
local function button(parent,name,text,pos,size)
    return make("TextButton",parent,{
        Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=ink,
        TextColor3=ivory,Font=Enum.Font.GothamBold,TextScaled=true,BorderSizePixel=0,
    })
end
local launcher=button(gui,"OpenLab","JACKAL MOTION LAB  [F7]",UDim2.new(0,10,1,-72),UDim2.fromOffset(210,44))
local panel=make("Frame",gui,{
    Name="Panel",Position=UDim2.fromScale(.14,.08),Size=UDim2.fromScale(.72,.82),
    BackgroundColor3=ink,BorderSizePixel=0,Visible=false,
})
local title=make("TextLabel",panel,{
    Name="Title",Position=UDim2.fromScale(.02,.02),Size=UDim2.fromScale(.96,.075),
    BackgroundTransparency=1,Font=Enum.Font.GothamBlack,TextColor3=ivory,TextScaled=true,
    Text="STUDIO ONLY  /  REDLINE JACKAL  /  SKILL MOTION A/B",
})
local viewport=make("ViewportFrame",panel,{
    Name="Scene",Position=UDim2.fromScale(.02,.105),Size=UDim2.fromScale(.96,.71),
    BackgroundColor3=Color3.fromRGB(34,42,57),BorderSizePixel=0,
    Ambient=Color3.fromRGB(168,180,204),LightColor=Color3.fromRGB(255,243,222),
    LightDirection=Vector3.new(-.5,-1,-.55),
})
local world=make("WorldModel",viewport,{Name="JackalTestWorld"})
local floor=make("Part",world,{
    Name="ContactFloor",Size=Vector3.new(7,.06,7),CFrame=CFrame.new(0,-.03,0),
    Color=Color3.fromRGB(69,80,95),Material=Enum.Material.SmoothPlastic,
    Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
})
local camera=make("Camera",viewport,{
    Name="LabCamera",FieldOfView=34,
    CFrame=CFrame.lookAt(Vector3.new(5.5,2.75,-2.9),Vector3.new(0,1.15,0)),
})
viewport.CurrentCamera=camera
local status=make("TextLabel",panel,{
    Name="Status",Position=UDim2.fromScale(.02,.82),Size=UDim2.fromScale(.96,.065),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextScaled=true,TextColor3=teal,
    Text="LOADING ACTUAL SCULPTED MODEL...",
})
local replay=button(panel,"Replay","REPLAY",UDim2.fromScale(.02,.90),UDim2.fromScale(.22,.075))
local hold=button(panel,"Hold","HOLD .44",UDim2.fromScale(.255,.90),UDim2.fromScale(.22,.075))
local release=button(panel,"Release","RELEASE",UDim2.fromScale(.49,.90),UDim2.fromScale(.22,.075))
local closeButton=button(panel,"Close","CLOSE",UDim2.fromScale(.745,.90),UDim2.fromScale(.235,.075))
local pet,connection
local mode,elapsed="replay",0
local sampleCount=0
local lastFraction=nil
local function close()
    if connection then connection:Disconnect(); connection=nil end
    if pet then pet.model:Destroy();pet=nil end
    panel.Visible=false; launcher.Visible=true
end
local function selectMode(m)
    mode=m; elapsed=0
end
local function show()
    if panel.Visible then return end
    panel.Visible=true;launcher.Visible=false;selectMode("replay")
    status.Text="LOADING ACTUAL SCULPTED MODEL..."
    Meshes.request("jackal")
    local loadElapsed=0
    connection=Run.RenderStepped:Connect(function(dt)
        if not pet then
            loadElapsed+=math.clamp(dt,0,.1)
            local kit=Meshes.get("jackal")
            if kit then
                pet=Meshes.create("jackal")
                if pet then
                    sampleCount=kit.clips.Skill[2]
                    pet.model.Name="ActualJackalSkill"
                    pet.model.Parent=world
                    elapsed=0; lastFraction=nil
                end
            end
            if not pet then
                if loadElapsed>=15 then status.Text="SCULPTED MESH UNAVAILABLE / CLOSE AND CHECK STUDIO MESH SETTINGS" end
                return
            end
        end
        elapsed+=math.clamp(dt,0,.1)
        local fraction,beat
        if mode=="hold" then fraction=.44;beat="AIM HOLD"
        elseif mode=="release" then
            local u=math.clamp(elapsed/1.35,0,1)
            fraction=.44+.56*u;beat=if u<1 then "RELEASE / RECOVERY" else "COMPLETE"
        elseif elapsed<.9 then fraction=.44*elapsed/.9;beat="WINDUP"
        elseif elapsed<2 then fraction=.44;beat="AIM HOLD"
        else
            local u=math.clamp((elapsed-2)/1.35,0,1)
            fraction=.44+.56*u;beat=if u<1 then "RELEASE / RECOVERY" else "COMPLETE"
        end
        if fraction~=lastFraction then
            Meshes.pose(pet,CFrame.identity,elapsed,false,{"Skill",fraction})
            lastFraction=fraction
        end
        local msg=string.format("%s   /   %.3f   /   %d TRACK SAMPLES",beat,fraction,sampleCount)
        if status.Text~=msg then status.Text=msg end
    end)
end
launcher.Activated:Connect(show)
closeButton.Activated:Connect(close)
replay.Activated:Connect(function() selectMode("replay") end)
hold.Activated:Connect(function() selectMode("hold") end)
release.Activated:Connect(function() selectMode("release") end)
Input.InputBegan:Connect(function(input,processed)
    if not processed and input.KeyCode==Enum.KeyCode.F7 then
        if panel.Visible then close() else show() end
    end
end)
player.CharacterAdded:Connect(close)
