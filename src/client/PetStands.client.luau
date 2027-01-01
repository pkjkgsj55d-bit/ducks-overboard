-- A small local companion gallery behind the Grand Plaza. It never changes
-- ownership, rewards, movement or portal/egg interactions.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local G=require(Shared:WaitForChild("PetGallery"))
local Catalog=require(Shared:WaitForChild("PetCatalog"))
local Visuals=require(script.Parent:WaitForChild("PetVisuals"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local root=nil
local stands={}
local tiers={Gold="FFD36A",Diamond="8FF1FF",Prismatic="FFC0F1"}
local variants={crimson="FF768C",slime="83EDAE",meteor="FFC889",celestial="B8B8FF",solar="FFD97D",eclipse="C6D2FF"}
local function disc(parent,name,color,wide,tall,y,at,material)
    local p=Instance.new("Part")
    p.Name,p.Shape=name,Enum.PartType.Cylinder
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Color,p.Material,p.Size=hex(color),material or Enum.Material.SmoothPlastic,V(tall,wide,wide)
    p.CFrame=C(at.x,y,at.z)*A(0,0,math.pi/2)
    p.Parent=parent
    return p
end
local function stand(i)
    local s=stands[i]
    if s then return s end
    local at=G.Spots[i]
    local model=Instance.new("Folder");model.Name="Companion stand "..i
    disc(model,"Ivory step","FFF1D6",G.PlinthRadius*2,.44,G.Floor+.22,at)
    disc(model,"Marine drum","167E84",6.15,.64,G.Floor+.76,at)
    local trim=disc(model,"Edition rim","FFD36A",6.65,.10,G.Floor+1.13,at,Enum.Material.Metal)
    local top=disc(model,"Warm top","FFF1D6",6.55,.12,G.Floor+G.Height-.06,at)
    local board=Instance.new("BillboardGui")
    board.Name,board.Size,board.StudsOffset,board.MaxDistance="Companion label",UDim2.fromOffset(172,54),V(0,7,0),65
    board.AlwaysOnTop=false;board.Parent=top
    local text=Instance.new("TextLabel")
    text.Name,text.Size,text.BackgroundTransparency="Who",UDim2.fromScale(1,1),.16
    text.BackgroundColor3=hex("153442");text.BorderSizePixel=0
    text.Font,text.TextSize,text.TextWrapped=Enum.Font.FredokaOne,14,true
    text.TextColor3,text.TextStrokeColor3,text.TextStrokeTransparency=hex("FFF4D7"),hex("291B24"),.12
    text.Parent=board
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=text
    local rim=Instance.new("UIStroke");rim.Name="HarborLabelRim";rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;rim.Color=hex("86DFF1");rim.Thickness=2;rim.Parent=text
    s={model=model,text=text,trim=trim,home=CFrame.lookAt(V(at.x,G.Floor+G.Height,at.z),V(0,G.Floor+G.Height,-192)),animated=false}
    stands[i]=s
    return s
end
local function clearPet(s)
    if s.pet then s.pet.destroy();s.pet=nil end
    s.key=nil;s.animated=false
end
local function clearStand(s)
    clearPet(s);s.owner=nil;s.model.Parent=nil
end
local function cleanup()
    for _,s in pairs(stands) do clearPet(s);s.model:Destroy() end
    table.clear(stands)
    if root then root:Destroy();root=nil end
end
local function show(i,id,plr,desc)
    local s=stand(i)
    local info=desc and Catalog.Pets[desc.species]
    local label=if info then G.label(plr.DisplayName or plr.Name,info.name,desc.tier,desc.variant,plr==player)
        else "Your companion here\nEquip one to display it"
    if s.text.Text~=label then s.text.Text=label end
    local key=info and table.concat({tostring(id),desc.species,desc.key,desc.tier,desc.variant},"|")
    if s.key~=key or (s.pet and not s.pet.sculpted and Visuals.sculptReady(desc.species)) then
        clearPet(s)
        if info then s.pet=Visuals.statue(desc.species,G.Scale,s.home,s.model,G.PetRadius,G.PetHeight) end
        s.key=key
    end
    s.owner=id
    local color=if info then variants[desc.variant] or tiers[desc.tier] or "FFD36A" else "88C9CB"
    if s.color~=color then s.color=color;s.trim.Color=hex(color) end
    if s.model.Parent~=root then s.model.Parent=root end
end
local function refresh()
    local people,ids,descs={},{},{}
    for _,plr in ipairs(Players:GetPlayers()) do
        local id=plr.UserId
        if type(id)=="number" then
            local desc=Visuals.primary(plr)
            if plr==player or (desc and Catalog.Pets[desc.species]) then
                people[id],descs[id]=plr,desc
                table.insert(ids,id)
            end
        end
    end
    local own=player.UserId
    if type(own)~="number" then return end
    people[own]=player
    show(1,own,player,descs[own])
    local assigned={[own]=true}
    -- Existing companions keep their stand when another player joins.
    for i=2,#G.Spots do
        local s=stands[i]
        if s and s.owner then
            local id=s.owner
            if people[id] and id~=own and not assigned[id] then
                show(i,id,people[id],descs[id]);assigned[id]=true
            else clearStand(s) end
        end
    end
    for _,id in ipairs(G.order(own,ids)) do
        if not assigned[id] then
            local empty
            for i=2,#G.Spots do if not stands[i] or not stands[i].owner then empty=i;break end end
            if not empty then break end
            show(empty,id,people[id],descs[id]);assigned[id]=true
        end
    end
end
local function position()
    local body=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local zone=player:GetAttribute("MapZone")
    local p=body and body.Position
    if p and (zone==nil or zone=="starter") and p.X*p.X+(p.Z+192)^2<=G.Near^2 then return p end
    return nil
end
local function selectMotion(p)
    local near={}
    if not player:GetAttribute("LowFX") then
        for i,s in pairs(stands) do
            if s.pet and s.model.Parent==root then
                local at=G.Spots[i];local d=(at.x-p.X)^2+(at.z-p.Z)^2
                if d<=G.AnimateNear^2 then table.insert(near,{i=i,d=d}) end
            end
        end
        table.sort(near,function(a,b) return a.d<b.d or (a.d==b.d and a.i<b.i) end)
    end
    local active={}
    for j=1,math.min(#near,G.AnimateMost) do active[near[j].i]=true end
    for i,s in pairs(stands) do
        if s.pet then
            local animate=active[i]==true
            if s.animated and not animate then s.pet.stand(.4) end
            s.animated=animate
        end
    end
end
local look,draw=1,0
local connections={}
table.insert(connections,Run.Heartbeat:Connect(function(dt)
    local p=position()
    if not p then
        if root then cleanup() end
        look=1;draw=0;return
    end
    if not root then root=Instance.new("Folder");root.Name="Pet gallery";root.Parent=workspace end
    look+=dt
    if look>=.4 then look=0;refresh();selectMotion(p) end
    if player:GetAttribute("LowFX") then return end
    draw+=dt
    if draw<1/12 then return end
    draw=0
    local t=workspace:GetServerTimeNow()
    for i,s in pairs(stands) do if s.pet and s.animated and s.model.Parent==root then s.pet.stand(t+i*1.7) end end
end))
table.insert(connections,player:GetAttributeChangedSignal("LowFX"):Connect(function()
    local p=position();if p and root then selectMotion(p) end
end))
table.insert(connections,player:GetAttributeChangedSignal("MapZone"):Connect(function()
    if not position() then cleanup();look=1;draw=0 end
end))
table.insert(connections,player.CharacterRemoving:Connect(function() cleanup();look=1;draw=0 end))
script.Destroying:Connect(function()
    for _,c in ipairs(connections) do c:Disconnect() end
    cleanup()
end)
