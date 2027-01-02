-- Sunny Toy Harbor, Figma frame 8:2. Local sculpted shore shells only.
-- These low cloud forms are deliberately below deck and never support a
-- player. Actual old rim, route, floor and all contact coordinates stay put.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local M=require(Rep:WaitForChild("Shared"):WaitForChild("MapExpansionPolicy"))
local V,C=Vector3.new,CFrame.new
local abs,cos,sin,pi=math.abs,math.cos,math.sin,math.pi
local hex=Color3.fromHex
local regions={starter={},outer={}}
local function circle(id,zone,x,z,r,tint)
    table.insert(regions[zone],{id=id,x=x,z=z,r=r,color=tint})
end
local function rect(id,zone,x,z,w,d,tint)
    table.insert(regions[zone],{id=id,x=x,z=z,w=w,d=d,color=tint})
end
for _,name in ipairs({"spawn","eggs","portals"}) do
    local d=M.Hub[name]
    circle(name,"starter",d.x,d.z,d.r,if name=="eggs" then "F6B573" elseif name=="portals" then "C49FEF" else "D99062")
end
circle("rescue_bank","starter",0,0,24,"D99062")
for i,dir in ipairs({{0,-1},{1,0},{0,1},{-1,0}}) do
    circle("beach_"..i,"starter",dir[1]*94,dir[2]*94,17,"E9AD75")
end
for _,cell in ipairs(M.RescueCells.StarterCells) do
    rect(cell.id,"starter",cell.x,cell.z,cell.w,cell.d,"D99062")
end
local vista=M.RescueCells.Vista
rect("vista","starter",vista.x,vista.z,vista.w,vista.d,"D99062")
for _,p in ipairs(M.Zones.outer.islands) do
    circle(p.id,"outer",p.x,p.z,p.r,"D99062")
end
circle("arrival_plaza","outer",0,M.Link.plazaZ,M.Link.plazaR,"E9AD75")

local function onDeck(x,z)
    return M.onWalkable("starter",x,z) or M.onWalkable("outer",x,z)
end
local function edgeDistance(q,at)
    local dx,dz=abs(at.X-q.x),abs(at.Z-q.z)
    if q.r then return math.max(0,math.sqrt(dx*dx+dz*dz)-q.r) end
    return math.sqrt(math.max(0,dx-q.w/2)^2+math.max(0,dz-q.d/2)^2)
end
-- Each lobe's center is at the real edge. Reject connected land/bridge
-- edges, so the clay scallops trace only actual water-facing shoreline.
local function plan(q,low)
    local out={}
    local function edge(x,z,nx,nz,span,seed)
        if not onDeck(x-nx*1,z-nz*1) or onDeck(x+nx*4,z+nz*4) then return end
        local width=math.clamp(span,7,23)
        local depth=if low then 6.4 else 9.2
        local tint=hex(q.color):Lerp(hex("FFE5A7"),(seed%3)*.095)
        local y=3.78+(seed%3)*.08
        table.insert(out,{x=x+nx*.7,z=z+nz*.7,y=y,span=width,depth=depth,tint=tint,nx=nx,nz=nz})
    end
    if q.r then
        local n=math.clamp(math.ceil(q.r*2*pi/(if low then 33 else 21)),if low then 6 else 8,if low then 11 else 24)
        for i=0,n-1 do
            local a=(i+.5)*2*pi/n
            local nx,nz=cos(a),sin(a)
            edge(q.x+nx*q.r,q.z+nz*q.r,nx,nz,q.r*2*pi/n*.95,i)
        end
    else
        -- Wide promenade uses broad cloud clusters, not a dense bead lattice.
        local nx=math.clamp(math.ceil(q.w/(if low then 47 else 24)),2,if low then 7 else 10)
        local nz=math.clamp(math.ceil(q.d/(if low then 47 else 24)),2,if low then 5 else 7)
        for i=0,nx-1 do
            local x=q.x-q.w/2+(i+.5)*q.w/nx
            for _,side in ipairs({-1,1}) do edge(x,q.z+side*q.d/2,0,side,q.w/nx*.94,i) end
        end
        for i=0,nz-1 do
            local z=q.z-q.d/2+(i+.5)*q.d/nz
            for _,side in ipairs({-1,1}) do edge(q.x+side*q.w/2,z,side,0,q.d/nz*.94,i+nx) end
        end
    end
    return out
end
local root=Instance.new("Folder")
root.Name="SunnyToyShoreShells"
root.Parent=workspace
local built={}
local sources={}
local function part(parent,name,size,at,tint,alpha)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame,p.Color,p.Transparency=name,size,at,tint,alpha
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
    p.Parent=parent
end
local function shell(q,low)
    local model=Instance.new("Model")
    model.Name=q.id
    model:SetAttribute("ShoreArtOnly",true)
    for _,a in ipairs(plan(q,low)) do
        local at=V(a.x,a.y,a.z)
        local facing=CFrame.lookAt(at,at+V(a.nx,0,a.nz))
        -- Clay cliff lobes are a full stud below true walking surface.
        part(model,"Clay cloud skirt",V(a.span,2.8,a.depth),facing,a.tint,0)
        if not low then
            local f=V(a.x+a.nx*(a.depth/2+.7),3.075,a.z+a.nz*(a.depth/2+.7))
            part(model,"Foam cloud edge",V(a.span*.86,.16,3.1),CFrame.lookAt(f,f+V(a.nx,0,a.nz)),hex("FFFDF1"),.18)
        end
    end
    model.Parent=root
    return model
end
local function clear()
    for id,model in pairs(built) do model:Destroy();built[id]=nil;sources[id]=nil end
end

-- Streaming must not show decorative shoreline for a missing real deck.
local function sourceFor(q,zone,harbor,expansion)
    local function named(group,prefix)
        if not group then return nil end
        for _,p in ipairs(group:GetChildren()) do
            if p:IsA("BasePart") and p.CanCollide and p.Name:sub(1,#prefix)==prefix then return p end
        end
        return nil
    end
    if zone=="outer" then
        local outer=expansion and expansion:FindFirstChild("outer")
        if q.id=="arrival_plaza" then
            return named(outer and outer:FindFirstChild("LinkedHarborPromenade"),"Walkable arrival plaza")
        end
        return named(outer and outer:FindFirstChild(q.id),"Walkable island")
    end
    local h=harbor and harbor:FindFirstChild("MainSpawnHub")
    if q.id=="spawn" then return named(h,"GrandWalkable") end
    if q.id=="eggs" then return named(h,"EggMarketWalkable") end
    if q.id=="portals" then return named(h,"PortalCourtWalkable") end
    if q.id=="rescue_bank" then return named(harbor and harbor:FindFirstChild("RescueStation"),"Apron") end
    if q.id=="vista" then return named(harbor and harbor:FindFirstChild("GrandRescueCoast"),"VistaWalkable") end
    local n=tonumber(q.id:match("^beach_(%d+)$"))
    if n then
        local lane=({"Poppy","Honey","Lilac","Bluebell"})[n]
        return named(harbor and harbor:FindFirstChild(lane),"Beach_")
    end
    n=tonumber(q.id:match("^starter_rescue_(%d+)$"))
    if n then return named(harbor and harbor:FindFirstChild("StarterRescueExpanse"),"RescueCell"..n.."Walkable") end
    return nil
end
local stopped=false
script.Destroying:Connect(function() stopped=true;clear();root:Destroy() end)
local lastZone,lastLow,lastSupport=nil,nil,nil
while not stopped do
    local char=player.Character
    local human=char and char:FindFirstChildOfClass("Humanoid")
    local body=char and char:FindFirstChild("HumanoidRootPart")
    local zone=player:GetAttribute("MapZone") or "starter"
    local low=player:GetAttribute("LowFX")==true
    local gui=player:FindFirstChild("PlayerGui")
    local harbor=workspace:FindFirstChild("Harbor")
    local expansion=workspace:FindFirstChild("MapExpansionPreview")
    local support=if zone=="starter" then harbor and harbor:FindFirstChild("MainSpawnHub") else expansion and expansion:FindFirstChild("outer")
    local active=regions[zone] and support and body and human and human.Health>0
        and player:GetAttribute("SecretObbyActive")~=true
        and not (gui and (gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading")))
    if not active or lastZone~=zone or lastLow~=low or lastSupport~=support then clear() end
    lastZone,lastLow,lastSupport=zone,low,support
    if active then
        local candidates={}
        for _,q in ipairs(regions[zone]) do
            local d=edgeDistance(q,body.Position)
            if d<(if built[q.id] then 180 else 155) then
                local source=sourceFor(q,zone,harbor,expansion)
                if source then table.insert(candidates,{q=q,d=d,source=source}) end
            end
        end
        table.sort(candidates,function(a,b) return a.d<b.d or (a.d==b.d and a.q.id<b.q.id) end)
        local wanted={}
        for i=1,math.min(if low then 2 else 5,#candidates) do wanted[candidates[i].q.id]=candidates[i] end
        for id,model in pairs(built) do if not wanted[id] or wanted[id].source~=sources[id] then model:Destroy();built[id]=nil;sources[id]=nil end end
        for id,q in pairs(wanted) do if not built[id] then built[id]=shell(q.q,low);sources[id]=q.source end end
    end
    task.wait(.32)
end
