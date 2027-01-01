-- Message bottles, their notes, and the Captain's Log that gives the next clue. Looks only: the server decides what was found.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local R=require(script.Parent:WaitForChild("HarborRail"))
local S=require(Rep:WaitForChild("Shared"):WaitForChild("Secrets"))
local hex=Color3.fromHex
local Near=220
local art=Instance.new("Folder")
art.Name="SecretsArt"
art.Parent=workspace
local function part(parent,name,size,cf,color,material,shape)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,hex(color),material or Enum.Material.SmoothPlastic
    if shape then p.Shape=shape end
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Parent=parent
    return p
end
local up=CFrame.Angles(0,0,math.pi/2)
local function bottle(i)
    local at=S.List[i]
    local m=Instance.new("Model")
    m.Name="Bottle "..i
    -- Lying in a small nest of sand, half turned away.
    local base=CFrame.new(at.x,6,at.z)*CFrame.Angles(0,i*2.4,0)
    part(m,"Sand",Vector3.new(.3,3.2,3.2),base*CFrame.new(0,.12,0)*up,"F0DCAE",Enum.Material.Sand,Enum.PartType.Cylinder)
    local tilt=base*CFrame.new(0,.75,0)*CFrame.Angles(0,0,.35)
    local glass=part(m,"Glass",Vector3.new(1.5,.9,.9),tilt,"8FE3D2",Enum.Material.Glass,Enum.PartType.Cylinder)
    glass.Transparency=.35
    part(m,"Neck",Vector3.new(.6,.42,.42),tilt*CFrame.new(1,0,0),"8FE3D2",Enum.Material.Glass,Enum.PartType.Cylinder).Transparency=.25
    part(m,"Cork",Vector3.new(.3,.36,.36),tilt*CFrame.new(1.38,0,0),"B98555",Enum.Material.Wood,Enum.PartType.Cylinder)
    part(m,"Paper",Vector3.new(1,.42,.42),tilt,"FFF3D6",Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)

    m.Parent=art
    return m
end
-- The Captain's Log stands beside the plaza and always shows the next clue.
local log=Instance.new("Model")
log.Name="Captain's Log"
local stand=CFrame.lookAt(Vector3.new(-30,6,-216),Vector3.new(0,6,-192))
part(log,"Post",Vector3.new(.7,4.4,.7),stand*CFrame.new(-3,2.2,0),"8A5F3C",Enum.Material.Wood)
part(log,"Post",Vector3.new(.7,4.4,.7),stand*CFrame.new(3,2.2,0),"8A5F3C",Enum.Material.Wood)
local face=part(log,"Board",Vector3.new(8,4.2,.4),stand*CFrame.new(0,5.4,0),"A9764A",Enum.Material.Wood)
part(log,"Rope",Vector3.new(8.4,.3,.6),stand*CFrame.new(0,7.6,0),"E9D3A1",Enum.Material.Fabric)
log.Parent=art
local paper=Instance.new("SurfaceGui")
paper.Face=Enum.NormalId.Front
paper.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
paper.PixelsPerStud=50
paper.MaxDistance=90
paper.Parent=face
local sheet=Instance.new("TextLabel")
sheet.Size,sheet.Position=UDim2.fromScale(.92,.86),UDim2.fromScale(.04,.07)
sheet.BackgroundColor3,sheet.TextColor3=hex("FFF6E0"),hex("4A3524")
sheet.Font,sheet.TextScaled,sheet.TextWrapped=Enum.Font.GothamBold,true,true
sheet.BorderSizePixel=0
R.rim(sheet,R.Palette.ink,3)
UI.label(sheet,true)
sheet.TextStrokeTransparency=1
sheet.Parent=paper
local pad=Instance.new("UIPadding")
pad.PaddingLeft,pad.PaddingRight,pad.PaddingTop,pad.PaddingBottom=UDim.new(.05,0),UDim.new(.05,0),UDim.new(.06,0),UDim.new(.06,0)
pad.Parent=sheet
-- The note you just found.
local gui=Instance.new("ScreenGui")
gui.Name="SecretNote"
gui.ResetOnSpawn,gui.DisplayOrder,gui.Enabled=false,6,false
gui.Parent=player:WaitForChild("PlayerGui")
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local card=Instance.new("TextButton")
card.AnchorPoint,card.Position=Vector2.new(.5,1),UDim2.new(.5,0,1,-112)
card.Size=UDim2.new(.86,0,0,118)
card.BackgroundColor3,card.TextColor3=hex("FFF6E0"),hex("4A3524")
card.Font,card.TextSize,card.TextWrapped=Enum.Font.GothamMedium,15,true
card.AutoButtonColor=false
card.Parent=gui
local limit=Instance.new("UISizeConstraint")
limit.MaxSize=Vector2.new(430,118)
limit.Parent=card
local round=Instance.new("UICorner")
round.CornerRadius=UDim.new(0,12)
round.Parent=card
UI.card(card,"FFD847")
UI.label(card,false)
card.TextColor3=hex("FFFDF1")
local fits=true
local function layout()
    local q=UI.place(gui,card,math.min(350,math.max(170,gui.AbsoluteSize.X-16)),118,true)
    fits=q.visible
    card.TextSize=if q.w and q.w<200 then 12 else 15
end
local resizing=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout);layout()
local inset=pad:Clone()
inset.Parent=card
local noticeClock=0
local live=true
local drawer=Run.RenderStepped:Connect(function(dt)
    if not gui.Enabled then return end
    local obscured=UI.blocked(player,gui,false) or (gui.AbsoluteSize.X<372 and UI.activity(gui,true))
    card.Visible=fits and not obscured
    if card.Visible then noticeClock+=dt end
    if noticeClock>=12 then gui.Enabled=false end
end)
card.Activated:Connect(function() gui.Enabled=false end)
local function sound()
    if player:GetAttribute("SoundOff")==true then return end
    local s=Instance.new("Sound")
    s.SoundId,s.Volume,s.PlaybackSpeed="rbxasset://sounds/volume_slider.ogg",.45,1.9
    s.PlayOnRemove=true
    s.Parent=gui
    s:Destroy()
end
local function mask() return player:GetAttribute("Secrets") or "" end
local function found(m) return select(2,m:gsub("1","")) end
local function refresh(m)
    if #m~=#S.List then sheet.Text="CAPTAIN'S LOG\nReady when your pet profile is available.";return end
    local i=S.next(m)
    sheet.Text="CAPTAIN'S LOG   "..found(m).."/"..#S.List.." secrets\n"..(if i then "Next clue: "..S.List[i].hint else "You found them all. Thank you, Captain!")
end
local before=mask()
refresh(before)
local discovery=player:GetAttributeChangedSignal("Secrets"):Connect(function()
    local m=mask()
    refresh(m)
    for i,at in ipairs(S.List) do
        if #before==#S.List and m:sub(i,i)=="1" and before:sub(i,i)=="0" then
            local nextOne=S.next(m)
            card.Text="\u{201C}"..at.note.."\u{201D}\n\nSecret "..found(m).." of "..#S.List.."   +"..S.Each.." pet tokens"
                ..(if nextOne then "\nNext clue: "..S.List[nextOne].hint else "")
            noticeClock=0
            gui.Enabled=true
            card.BackgroundTransparency=0
            sound()

        end
    end
    before=m
end)
-- Only bottles close by exist at all, so fifteen secrets cost next to nothing.
local built={}
script.Destroying:Connect(function() live=false;drawer:Disconnect();discovery:Disconnect();resizing:Disconnect();gui:Destroy();art:Destroy();log:Destroy() end)
while live do
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local m=mask()
    log.Parent=if player:GetAttribute("MapZone")=="starter" then art else nil
    for i,at in ipairs(S.List) do
        local close=root~=nil and player:GetAttribute("MapZone")==at.zone and m:sub(i,i)=="0" and (root.Position.X-at.x)^2+(root.Position.Z-at.z)^2<Near^2
        if close and not built[i] then built[i]=bottle(i)
        elseif built[i] and not close then built[i]:Destroy() built[i]=nil end
    end
    task.wait(1)
end
