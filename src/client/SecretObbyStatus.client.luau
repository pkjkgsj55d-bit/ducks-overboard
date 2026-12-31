-- Lightweight personal progress/status without hiding or mutating other GUIs.
local Player=game:GetService("Players").LocalPlayer
local Run=game:GetService("RunService")
local function make(parent,class,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local gui=make(Player:WaitForChild("PlayerGui"),"ScreenGui",{Name="SecretObbyStatus",ResetOnSpawn=false,
    DisplayOrder=6,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local card=make(gui,"Frame",{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,246),
    Size=UDim2.fromOffset(246,54),BackgroundColor3=Color3.fromHex("102B46"),BackgroundTransparency=.12,
    BorderSizePixel=0,Visible=false,Active=false})
make(card,"UICorner",{CornerRadius=UDim.new(0,10)})
make(card,"UIStroke",{Color=Color3.fromHex("5DE6D1"),Thickness=1,Transparency=.2})
local heading=make(card,"TextLabel",{Position=UDim2.fromOffset(8,4),Size=UDim2.fromOffset(230,18),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextColor3=Color3.fromHex("C4FFE9"),TextSize=13,
    Text="SECRET TIDE STEPS"})
local detail=make(card,"TextLabel",{Position=UDim2.fromOffset(8,23),Size=UDim2.fromOffset(230,27),
    BackgroundTransparency=1,Font=Enum.Font.Gotham,TextColor3=Color3.fromHex("FFF8EE"),TextSize=12,
    TextWrapped=true,Text=""})
local size=make(card,"UIScale",{Scale=1})
local function resize()
    local v=gui.AbsoluteSize
    if v.X<100 or v.Y<100 then return end
    size.Scale=math.clamp((v.X-16)/246,.7,1)
    if v.X>=940 then
        card.AnchorPoint=Vector2.new(0,0)
        card.Position=UDim2.fromOffset(12,181)
    elseif v.Y<=440 and v.X>=540 then
        card.AnchorPoint=Vector2.new(0,0)
        card.Position=UDim2.fromOffset(12,207)
        size.Scale=math.min(size.Scale,.83)
    else
        card.AnchorPoint=Vector2.new(.5,0)
        card.Position=UDim2.new(.5,0,0,math.min(246,math.floor(v.Y*.43)))
    end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local expires=0
local function notice()
    detail.Text=Player:GetAttribute("SecretObbyMessage") or ""
    expires=os.clock()+4
end
Player:GetAttributeChangedSignal("SecretObbyNotice"):Connect(notice)
Player:GetAttributeChangedSignal("SecretObbyMessage"):Connect(notice)
local connection=Run.Heartbeat:Connect(function()
    local active=Player:GetAttribute("SecretObbyActive")==true
    local stage=Player:GetAttribute("SecretObbyCheckpoint") or 1
    local total=Player:GetAttribute("SecretObbyTotal") or 7
    local fresh=os.clock()<expires
    card.Visible=active or fresh
    local text=if active then ("TIDE STEPS  %d/%d"):format(stage,total) else "TIDE STEPS"
    if heading.Text~=text then heading.Text=text end
    if active and not fresh then
        detail.Text="Land on each checkpoint. Reset to exit."
    end
end)
script.Destroying:Connect(function() connection:Disconnect(); gui:Destroy() end)
