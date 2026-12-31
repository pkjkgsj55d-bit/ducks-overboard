-- TEST BRANCH ONLY: matched Studio A/B model comparison, never ship.
-- No remotes, ownership/rewards, camera takeover, or gameplay state changes.
local Run=game:GetService("RunService")
if not Run:IsStudio() then return end
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local Visuals=require(script.Parent:WaitForChild("PetVisuals"))
local player=Players.LocalPlayer
local function make(cls,parent,props)
    local x=Instance.new(cls)
    for k,v in pairs(props) do x[k]=v end
    x.Parent=parent
    return x
end
local ink=Color3.fromRGB(15,25,38)
local light=Color3.fromRGB(237,230,212)
local teal=Color3.fromRGB(115,230,202)
local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{
    Name="CommonPetLab",ResetOnSpawn=false,DisplayOrder=100,IgnoreGuiInset=false,
})
local function button(parent,name,text,pos,size)
    return make("TextButton",parent,{
        Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=ink,TextColor3=light,
        Font=Enum.Font.GothamBold,TextScaled=true,BorderSizePixel=0,
    })
end
local launch=button(gui,"OpenLab","COMMON PET LAB  [F7]",UDim2.new(0,10,1,-72),UDim2.fromOffset(220,44))
local panel=make("Frame",gui,{
    Name="Panel",Position=UDim2.fromScale(.10,.05),Size=UDim2.fromScale(.80,.88),
    BackgroundColor3=ink,Visible=false,BorderSizePixel=0,
})
local title=make("TextLabel",panel,{
    Name="Title",Text="STUDIO ONLY  /  FOUR COMMON & RARE PETS  /  SAME FIXED VIEW",
    Position=UDim2.fromScale(.02,.01),Size=UDim2.fromScale(.96,.065),
    BackgroundTransparency=1,TextColor3=light,Font=Enum.Font.GothamBlack,TextScaled=true,
})
local specs={{"sproutling","Sproutling"},{"lantern","Lantern Wisp"},{"comet","Comet Duck"},{"gull","Moon Gull"}}
local cards={}
for i,spec in ipairs(specs) do
    local x=.02+((i-1)%2)*.49
    local y=.085+math.floor((i-1)/2)*.405
    local frame=make("Frame",panel,{
        Name="Card_"..spec[1],Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(.47,.39),
        BackgroundColor3=Color3.fromRGB(38,51,67),BorderSizePixel=0,
    })
    local viewport=make("ViewportFrame",frame,{
        Name="View",Position=UDim2.fromScale(.01,.01),Size=UDim2.fromScale(.98,.83),
        BackgroundColor3=Color3.fromRGB(45,60,74),BorderSizePixel=0,
    })
    local label=make("TextLabel",frame,{
        Name="Label",Position=UDim2.fromScale(.015,.85),Size=UDim2.fromScale(.97,.13),
        Text=spec[2],BackgroundTransparency=1,Font=Enum.Font.GothamBold,
        TextColor3=teal,TextScaled=true,
    })
    cards[i]={id=spec[1],name=spec[2],view=viewport,label=label}
end
local toggle=button(panel,"ToggleMotion","SHOW STILL",UDim2.fromScale(.02,.91),UDim2.fromScale(.46,.07))
local closeButton=button(panel,"Close","CLOSE",UDim2.fromScale(.51,.91),UDim2.fromScale(.47,.07))
local animation=true
local connection
local cleanups={}
local fixed=CFrame.lookAt(Vector3.new(5.25,4.35,-6.6),Vector3.new(0,1.1,0))
local function releaseViews()
    if connection then connection:Disconnect();connection=nil end
    for _,clean in ipairs(cleanups) do clean() end
    table.clear(cleanups)
end
local function update()
    for _,c in ipairs(cards) do
        local cam=c.view.CurrentCamera
        if cam then
            cam.CFrame=fixed;cam.FieldOfView=35
        end
        -- Report only observed actual mesh parts; disabled Mesh API remains an honest fallback.
        local n=0
        for _,p in ipairs(c.view:GetDescendants()) do if p:IsA("MeshPart") then n+=1 end end
        local msg=c.name.."  /  "..(if n>0 then "SCULPTED ("..n.." pieces)" else "PROCEDURAL / FALLBACK")
        if c.label.Text~=msg then c.label.Text=msg end
    end
end
local function showViews()
    releaseViews()
    toggle.Text=if animation then "SHOW STILL" else "PLAY IDLE"
    for _,c in ipairs(cards) do
        table.insert(cleanups,Visuals.mountPreview(c.view,c.id,animation,1.35))
    end
    update()
    local accumulated=0
    connection=Run.RenderStepped:Connect(function(dt)
        accumulated+=dt
        if accumulated>=.2 then accumulated=0;update() end
    end)
end
local function close()
    releaseViews();panel.Visible=false;launch.Visible=true
end
local function open()
    if panel.Visible then return end
    panel.Visible=true;launch.Visible=false;showViews()
end
launch.Activated:Connect(open)
closeButton.Activated:Connect(close)
toggle.Activated:Connect(function()
    if panel.Visible then animation=not animation;showViews() end
end)
Input.InputBegan:Connect(function(input,processed)
    if not processed and input.KeyCode==Enum.KeyCode.F7 then
        if panel.Visible then close() else open() end
    end
end)
player.CharacterAdded:Connect(close)
