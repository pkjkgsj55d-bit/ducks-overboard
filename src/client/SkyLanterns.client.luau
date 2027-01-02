-- When the crew meets its rescue goal, a paper lantern rises for each friend who helped. Local looks only, and no rewards.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local S=require(Rep:WaitForChild("Shared"):WaitForChild("SkyLanterns"))
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local Net=Rep:WaitForChild("Dock")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local function now() return workspace:GetServerTimeNow()-epoch end
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local papers={hex("FFB44A"),hex("FF8F6B"),hex("FFD66E"),hex("F7A8B8"),hex("9FE3C4")}
local gold=hex("FFE27A")
local folder=Instance.new("Folder")
folder.Name="SkyLanterns"
folder.Parent=workspace
local function piece(parent,color,size,shape,material)
    local p=Instance.new("Part")
    p.Name="Paper"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Shape,p.Color,p.Size,p.Material=shape,color,size,material
    p.Parent=parent
    return p
end
local function lantern(color,name,mine)
    local m=Instance.new("Model")
    m.Name="Lantern"
    local upright=A(0,0,math.pi/2)
    local body=piece(m,color,V(2.3,1.9,1.9),Enum.PartType.Cylinder,Enum.Material.Neon)
    local ring=piece(m,hex("7A4A2C"),V(.16,1.98,1.98),Enum.PartType.Cylinder,Enum.Material.Wood)
    local parts={{part=body,rest=upright},{part=ring,rest=C(0,-1.15,0)*upright}}
    local label=nil
    if name then
        local board=Instance.new("BillboardGui")
        board.Size,board.StudsOffset,board.MaxDistance,board.AlwaysOnTop=UDim2.fromOffset(170,28),V(0,2.1,0),130,false
        label=Instance.new("TextLabel")
        label.BackgroundTransparency,label.Size=1,UDim2.fromScale(1,1)
        label.Font,label.TextSize,label.Text=Enum.Font.GothamBold,if mine then 20 else 17,name
        label.TextColor3,label.TextStrokeColor3,label.TextStrokeTransparency=if mine then gold else hex("FFF8EE"),hex("162C48"),.25
        label.TextTruncate=Enum.TextTruncate.AtEnd
        label.Parent=board
        board.Parent=body
    end
    m.Parent=folder
    return {model=m,parts=parts,label=label}
end
local release=nil
local function clear()
    if release then for _,l in ipairs(release.list) do if l then l.model:Destroy() end end end
    release=nil
end
local base={}
local function crew()
    local list={}
    for _,who in ipairs(Players:GetPlayers()) do
        table.insert(list,{id=who.Name,name=if who==player then "You" else who.DisplayName,saved=who:GetAttribute("Saved")})
    end
    return list
end
local function begin(start)
    clear()
    local helpers=S.helpers(base,crew())
    local low=player:GetAttribute("LowFX")==true
    -- Named lanterns are spread around the rim with plain ones between them.
    local n=#helpers+(if low then 0 else S.Extra)
    if n==0 then return end
    local slots={}
    for i,who in ipairs(helpers) do slots[math.floor((i-1)*n/#helpers)+1]=who end
    local list={}
    for i=1,n do
        local who=slots[i]
        local mine=who~=nil and who.id==player.Name
        list[i]=lantern(if mine then gold else papers[i%#papers+1],who and who.name,mine)
        for _,p in ipairs(list[i].parts) do p.part.Transparency=1 end
        if list[i].label then list[i].label.Visible=false end
    end
    release={start=start,list=list,shown={},plain=not low}
    if player:GetAttribute("SoundOff")~=true then
        for i,pitch in ipairs({.6,.75,.9}) do
            local chime=Instance.new("Sound")
            chime.SoundId="rbxasset://sounds/electronicpingshort.wav"
            chime.Volume,chime.PlaybackSpeed=.22,pitch
            chime.Parent=folder
            task.delay((i-1)*.28,function() chime:Play() end)
            task.delay(3,function() chime:Destroy() end)
        end
    end
end
local met=Net:GetAttribute("Bright") or 0 -- a goal met before we joined is not ours to replay
local due=nil
local nextLook,nextDraw=0,0
Run.RenderStepped:Connect(function()
    local t=now()
    local bright=Net:GetAttribute("Bright") or 0
    if bright>met then
        met=bright
        due=t+.6 -- let everyone's rescue counts arrive first
    end
    if due and t>=due then
        due=nil
        begin(met-Config.Boost)
    elseif not due and t>=nextLook then
        nextLook=t+1
        local here={}
        for _,who in ipairs(crew()) do here[who.id]=true S.see(base,who.id,who.saved) end
        for id in pairs(base) do if not here[id] then base[id]=nil end end
    end
    if not release or t<nextDraw then return end
    nextDraw=t+(if player:GetAttribute("LowFX")==true then 1/15 else 1/30)
    if release.plain and player:GetAttribute("LowFX")==true then
        -- Light effects was just turned on: keep only the lanterns with names.
        release.plain=false
        for i,l in ipairs(release.list) do if not l.label then l.model:Destroy() release.list[i]=false end end
    end
    local age=t-release.start
    if age>=S.Life then clear() return end
    for i,l in ipairs(release.list) do
        local at=l and S.place(i,#release.list,age)
        if at then
            local cf=C(at.x,Config.Floor+at.y,at.z)*A(0,-at.turn,0)*A(at.tilt,0,at.tilt*.6)
            for _,p in ipairs(l.parts) do p.part.CFrame=cf*p.rest end
            if release.shown[i]~=at.fade then
                release.shown[i]=at.fade
                for _,p in ipairs(l.parts) do p.part.Transparency=.08+.92*at.fade end
                if l.label then
                    l.label.Visible=true
                    l.label.TextTransparency=at.fade
                    l.label.TextStrokeTransparency=.25+.75*at.fade
                end
            end
        end
    end
end)
