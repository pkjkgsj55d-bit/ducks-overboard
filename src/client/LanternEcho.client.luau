-- Lantern Echo's tiles, paper lanterns, chimes and sign. Local looks only; the server runs the game.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local E=require(Rep:WaitForChild("Shared"):WaitForChild("LanternEcho"))
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local board=Rep:WaitForChild("LanternEcho")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local ball,rod=Enum.PartType.Ball,Enum.PartType.Cylinder
local neon,smooth,wood=Enum.Material.Neon,Enum.Material.SmoothPlastic,Enum.Material.Wood
local navy,cream=hex("162C48"),hex("FFF6DF")
local floorY=Config.Floor+.16
local folder=Instance.new("Folder")
folder.Name="LanternEchoArt"
folder.Parent=workspace
local function piece(color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Echo"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape==ball then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    else p.Shape=shape or Enum.PartType.Block end
    p.Material,p.Color,p.Size,p.CFrame=material or smooth,color,size,cf
    p.Parent=folder
    return p
end
local function disc(color,x,z,y,width,material)
    return piece(color,V(.08,width,width),C(x,y,z)*A(0,0,math.pi/2),rod,material)
end
local middle=V(E.Center.x,floorY,E.Center.z)
disc(navy,middle.X,middle.Z,floorY,2.5)
local heart=disc(cream,middle.X,middle.Z,floorY+.04,1.9)
-- Four colors, four shapes and four notes, so nobody needs to tell colors apart.
local looks={
    {color=hex("FF5A5F"),note=1},{color=hex("FFC02E"),note=1.125},{color=hex("2FCB8A"),note=1.3333},{color=hex("3D9BFF"),note=1.5},
}
local lamps={}
for i,p in ipairs(E.Pads) do
    local look=looks[i]
    local out=(V(p.x,0,p.z)-V(E.Center.x,0,E.Center.z)).Unit
    local turn=math.atan2(-out.X,-out.Z)
    disc(navy,p.x,p.z,floorY,2.5)
    local tile=disc(look.color,p.x,p.z,floorY+.04,2.1)
    for n=1,i do piece(cream,V(.22,.06,.62),C(p.x,floorY+.09,p.z)*A(0,turn,0)*C((n-(i+1)/2)*.36,0,0)) end
    local foot=C(p.x+out.X*1.75,Config.Floor,p.z+out.Z*1.75)*A(0,turn,0)
    piece(hex("7A5236"),V(3.4,.2,.2),foot*C(0,1.7,0)*A(0,0,math.pi/2),rod,wood)
    piece(hex("7A5236"),V(.16,.16,1.0),foot*C(0,3.3,.42),nil,wood)
    local hang=foot*C(0,2.45,.85)
    piece(navy,V(.16,.7,.7),hang*C(0,.66,0)*A(0,0,math.pi/2),rod)
    piece(navy,V(.16,.6,.6),hang*C(0,-.66,0)*A(0,0,math.pi/2),rod)
    local paper=piece(look.color,V(1.25,1.35,1.25),hang,ball)
    local glow=Instance.new("PointLight")
    glow.Color,glow.Range,glow.Brightness,glow.Shadows,glow.Enabled=look.color,13,2.2,false,false
    glow.Parent=paper
    local chime=Instance.new("Sound")
    chime.SoundId="rbxasset://sounds/electronicpingshort.wav"
    chime.PlaybackSpeed,chime.Volume=.62*look.note,.35
    chime.RollOffMaxDistance=60
    chime.Parent=paper
    lamps[i]={paper=paper,tile=tile,glow=glow,chime=chime,rest=hang,color=look.color,size=paper.Size,heat=0}
end
local sign=Instance.new("BillboardGui")
sign.Size,sign.StudsOffset,sign.MaxDistance=UDim2.fromOffset(230,58),V(0,5.4,0),46
sign.Parent=heart
local frame=Instance.new("Frame")
frame.Size,frame.BackgroundColor3,frame.BackgroundTransparency=UDim2.fromScale(1,1),navy,.12
frame.BorderSizePixel=0
frame.Parent=sign
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,12)
corner.Parent=frame
UI.card(frame,"FFD847")
local function label(y,height,size,font,color)
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1
    l.Position,l.Size=UDim2.new(0,8,0,y),UDim2.new(1,-16,0,height)
    l.TextSize,l.Font,l.TextColor3,l.TextWrapped=size,font,color,true
    UI.label(l,size>=18)
    l.Text=""
    l.Parent=frame
    return l
end
local title=label(5,24,18,Enum.Font.GothamBold,cream)
local detail=label(29,24,14,Enum.Font.GothamMedium,hex("CFE6F5"))
local function words()
    local phase,round=board:GetAttribute("Phase"),board:GetAttribute("Round") or 0
    local mine=board:GetAttribute("Player")==player.Name
    local best=player:GetAttribute("EchoBest") or 0
    if phase=="Watch" then
        title.Text,detail.Text="Watch the lanterns",if mine then "Pattern of "..round else board:GetAttribute("Player").." is playing"
    elseif phase=="Walk" then
        title.Text,detail.Text=if mine then "Now walk it back" else "Lantern Echo",if mine then "Step on the tiles in the same order" else board:GetAttribute("Player").." is playing"
    elseif phase=="Over" then
        title.Text=if round==0 then "Good try" else "Remembered "..round
        detail.Text=if mine and round>0 and round>=best then "Your best so far" else "Step off, then back on to play"
    else
        title.Text,detail.Text="Lantern Echo",if best>0 then "Your best: "..best..". Stand in the middle" else "Stand in the middle to play"
    end
end
local connections={}
for _,name in ipairs({"Phase","Round","Player"}) do table.insert(connections,board:GetAttributeChangedSignal(name):Connect(words)) end
table.insert(connections,player:GetAttributeChangedSignal("EchoBest"):Connect(words))
words()
local flashing=board:GetAttributeChangedSignal("Flash"):Connect(function()
    local lamp=lamps[board:GetAttribute("Lit")]
    if not lamp then return end
    lamp.heat=1
    if player:GetAttribute("SoundOff")~=true then lamp.chime:Play() end
end)
local drawing=Run.RenderStepped:Connect(function(dt)
    local t=os.clock()
    local lit=board:GetAttribute("Lit")
    local low=player:GetAttribute("LowFX")==true
    for i,l in ipairs(lamps) do
        local goal=if lit==i then 1 else 0
        local was=l.heat
        l.heat+=(goal-l.heat)*(1-math.exp(-dt*(if goal==1 then 22 else 7)))
        if math.abs(l.heat-goal)<.01 then l.heat=goal end
        if was~=l.heat or not l.drawn then
            l.drawn=true
            local bright=l.color:Lerp(Color3.new(1,1,1),l.heat*.45)
            l.paper.Color,l.tile.Color=bright,bright
            l.paper.Material=if l.heat>.3 then neon else smooth
            l.tile.Material=if l.heat>.3 then neon else smooth
            l.paper.Size=l.size*(1+.16*l.heat)
            l.glow.Enabled=l.heat>.05 and not low
            l.glow.Brightness=2.2*l.heat
        end
        if not low then l.paper.CFrame=l.rest*A(.05*math.sin(t*1.3+i),0,.07*math.sin(t*1.1+i*2)) end
    end
end)

script.Destroying:Connect(function()
    for _,conn in ipairs(connections) do conn:Disconnect() end
    flashing:Disconnect();drawing:Disconnect();folder:Destroy()
end)
