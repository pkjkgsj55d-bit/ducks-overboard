-- The owner-selected Claude B meadow rhythm: raised houses, giant flowers,
-- mushrooms and colorful pinwheels in each genuine starter rescue field.
-- Deliberately no terrain repaint, route props, sound, triggers or new ducks.
local Players=game:GetService("Players")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout=require(Shared:WaitForChild("RescueCellLayout"))
local Secrets=require(Shared:WaitForChild("Secrets"))
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local up=A(0,0,math.pi/2)
local hex=Color3.fromHex
local model=Instance.new("Folder")
model.Name="Meadow"
local art={}
local stopped=false
local function piece(parent,name,color,size,cf,shape)
    local p=Instance.new("Part")
    p.Name,p.Color,p.Size,p.CFrame,p.Material=name,hex(color),size,cf,Enum.Material.SmoothPlastic
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape=="ball" then
        local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=p
    elseif shape=="rod" then p.Shape=Enum.PartType.Cylinder end
    p.Parent=parent
    return p
end
local offsets={{-29.75,-29.75},{29.75,-29.75},{-29.75,29.75},{29.75,29.75},{-19,40},{19,40},{-40,19},{40,19},{-19,-40},{19,-40},{-40,-19},{40,-19}}
local function site(cell,offset)
    local x,z=cell.x+offset[1],cell.z+offset[2]
    local radius=3.4
    if math.abs(offset[1])>46 or math.abs(offset[2])>46 or math.abs(offset[1])<10 or math.abs(offset[2])<10 then return nil end
    if offset[1]^2+offset[2]^2<(Layout.bankR+radius+2)^2 then return nil end
    if cell.near and z-radius<-135 then return nil end
    if math.abs(z)<17+radius then return nil end
    for _,s in ipairs(Layout.starterSpots(cell)) do
        if (s.x-x)^2+(s.z-z)^2<(radius+2.5)^2 then return nil end
    end
    for _,s in ipairs(Secrets.List) do
        if s.zone=="starter" and (s.x-x)^2+(s.z-z)^2<(radius+Secrets.Reach)^2 then return nil end
    end
    return C(x,6.22,z)*A(0,math.atan2(offset[1],offset[2]),0)
end
local function build(cell,index,source)
    local f=Instance.new("Model")
    f.Name=cell.id
    local extra=Instance.new("Model") extra.Name="Petals" extra.Parent=f
    local blue=cell.x<0
    local color=if blue then "8E6BE8" else "FF934A"
    local cap=if blue then "6C9DF0" else "F36C68"
    local petal=if blue then "B98CFF" else "FFC93C"
    local spots={}
    for _,offset in ipairs(offsets) do
        local where=site(cell,offset)
        if where then table.insert(spots,where) end
        if #spots==8 then break end
    end
    local function flowers(at)
        for i=0,2 do
            local a=i*math.pi*2/3+.5
            local pos=at*C(2.35*math.cos(a),0,2.35*math.sin(a))
            piece(f,"Tuft","4FB45C",V(1.35,.8,1.2),pos*C(0,.28,0),"ball")
            piece(extra,"FlowerStem","3E9A52",V(.12,.85,.12),pos*C(0,.42,0))
            piece(extra,"Flower",petal,V(.84,.38,.84),pos*C(0,.92,0),"ball")
            piece(extra,"FlowerHeart","FFE89A",V(.35,.34,.35),pos*C(0,1.05,0),"ball")
        end
    end
    local at=spots[1]
    if at then
        flowers(at)
        -- Actual Claude house-on-post design, off the pickup lattice.
        piece(f,"HousePost","FFF3DA",V(7,.65,.65),at*C(0,3.5,0)*up,"rod")
        piece(f,"HouseSill","8A5A3C",V(4.6,.32,4.6),at*C(0,7,0))
        piece(f,"HouseBody","FFF3DA",V(3.8,3.15,3.6),at*C(0,8.7,0))
        for s=-1,1,2 do
            piece(f,"HouseRoof",color,V(3.2,.8,4.4),at*C(s*1.18,10.8,0)*A(0,0,-s*.72),"ball")
        end
        piece(f,"WindowRim","FFFFFF",V(.28,2.35,2.35),at*C(0,8.7,-1.85)*A(0,math.pi/2,0),"rod")
        piece(f,"Window","22243A",V(.33,1.79,1.79),at*C(0,8.7,-1.94)*A(0,math.pi/2,0),"rod")
        -- Tiny chick is part of the elevated house facade, not a collectible.
        piece(f,"Lodger","FFD94A",V(1.2,1.15,1.2),at*C(0,8.65,-2.18),"ball")
        piece(f,"LodgerBill","FF8A3C",V(.63,.22,.5),at*C(0,8.5,-2.79),"ball")
        for s=-1,1,2 do piece(f,"LodgerEye","22243A",V(.18,.28,.16),at*C(s*.33,8.87,-2.68),"ball") end
    end
    at=spots[2]
    if at then
        flowers(at)
        piece(f,"MushroomStem","FFF3DA",V(4.4,1,1),at*C(0,2.2,0)*up,"rod")
        piece(f,"MushroomCap",cap,V(4.8,3.0,4.8),at*C(0,4.9,0),"ball")
        piece(f,"MushroomGills","FFF3DA",V(.3,4.1,4.1),at*C(0,4.2,0)*up,"rod")
        for i=0,4 do
            local a=i*math.pi*.4
            piece(extra,"CapSpot","FFFFFF",V(.95,.4,.95),at*C(1.8*math.cos(a),5.95,1.8*math.sin(a)),"ball")
        end
    end
    -- B's readable meadow silhouettes: tall flowers and colorful pinwheels
    -- between pickup sites. No chime, tap, proximity trigger or reward logic.
    local tallColors=if blue then {"6E9BFF","B98CFF","FF9CC8","8FE3F0"} else {"FFC93C","FF8F5C","FF7FA8","FFF08A"}
    for i=3,#spots do
        local at=spots[i]
        local tint=tallColors[(i+index)%#tallColors+1]
        if i%3==0 then
            local h=5.1+(i%2)*.65
            piece(f,"TallFlowerStem","3E9A52",V(h,.34,.34),at*C(0,h/2,0)*up,"rod")
            for side=-1,1,2 do piece(f,"TallFlowerLeaf","4FB45C",V(1.8,.32,.8),at*C(side*.8,h*.48,0)*A(0,0,side*.5),"ball") end
            piece(f,"TallFlowerHeart","FFE89A",V(1.24,.85,1.24),at*C(0,h+.2,0),"ball")
            for j=0,5 do
                local a=j*math.pi/3
                piece(f,"TallPetal",tint,V(1.5,.48,1.1),at*C(1.12*math.cos(a),h+.12,1.12*math.sin(a))*A(0,-a,0),"ball")
            end
            for j=0,2 do
                local a=j*math.pi*2/3
                piece(extra,"MeadowBud",tint,V(.66,.4,.66),at*C(2*math.cos(a),.65,2*math.sin(a)),"ball")
            end
        elseif i%3==1 then
            local h=6.1
            piece(f,"PinwheelPost","FFF3DA",V(h,.4,.4),at*C(0,h/2,0)*up,"rod")
            local center=at*C(0,h,-.22)
            piece(f,"PinwheelHeart","FFD23F",V(.42,.84,.84),center*A(0,math.pi/2,0),"rod")
            for j=0,5 do
                local a=j*math.pi/3
                piece(f,"PinwheelBlade",tallColors[(i+j)%#tallColors+1],V(.9,1.65,.14),center*A(0,0,a)*C(.25,1.1,0)*A(0,.45,0))
            end
            piece(extra,"MeadowTuft","4FB45C",V(2,.8,1.6),at*C(0,.4,0),"ball")
        else
            local h=3.7+(i%2)*.6
            piece(f,"MushroomStem","FFF3DA",V(h,.8,.8),at*C(0,h/2,0)*up,"rod")
            piece(f,"MushroomCap",tint,V(4.35,2.7,4.35),at*C(0,h+.5,0),"ball")
            piece(f,"MushroomGills","FFF3DA",V(.3,3.7,3.7),at*C(0,h,0)*up,"rod")
            for j=0,4 do local a=j*math.pi*.4
                piece(extra,"CapSpot","FFFFFF",V(.78,.4,.78),at*C(1.55*math.cos(a),h+1.45,1.55*math.sin(a)),"ball")
            end
        end
    end
    return {model=f,extra=extra,source=source}
end
local function discard(f)
    f.extra:Destroy()
    f.model:Destroy()
end
local function clear()
    for i,f in pairs(art) do discard(f) art[i]=nil end
    model.Parent=nil
end
script.Destroying:Connect(function() stopped=true clear() model:Destroy() end)
while not stopped do
    local char=player.Character
    local body=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local zone=player:GetAttribute("MapZone") or "starter"
    local gui=player:FindFirstChild("PlayerGui")
    local harbor=workspace:FindFirstChild("Harbor")
    local support=harbor and harbor:FindFirstChild("StarterRescueExpanse")
    local active=support and root and body and body.Health>0 and zone=="starter"
        and player:GetAttribute("SecretObbyActive")~=true
        and not (gui and (gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading") or gui:FindFirstChild("HatchCinema")))
    if not active then clear() else
        local low=player:GetAttribute("LowFX")==true
        local list={}
        for i,cell in ipairs(Layout.StarterCells) do
            local d=(V(cell.x,root.Position.Y,cell.z)-root.Position).Magnitude
            if d<(if art[i] then 160 else 144) then
                local src=nil
                for _,p in ipairs(support:GetChildren()) do
                    if p.Name:match("^RescueCell"..i.."Walkable_%d+$") then src=p break end
                end
                if src then table.insert(list,{i=i,cell=cell,d=d,source=src}) end
            end
        end
        table.sort(list,function(a,b) if a.d==b.d then return a.i<b.i end return a.d<b.d end)
        local wanted={}
        for k=1,math.min(2,#list) do wanted[list[k].i]=list[k] end
        for i,f in pairs(art) do if not wanted[i] or wanted[i].source~=f.source then discard(f) art[i]=nil end end
        for i,q in pairs(wanted) do
            local f=art[i]
            if not f then f=build(q.cell,i,q.source) art[i]=f end
            f.extra.Parent=if low then nil else f.model
            f.model.Parent=model
        end
        model.Parent=if next(art) then workspace else nil
    end
    task.wait(.25)
end
