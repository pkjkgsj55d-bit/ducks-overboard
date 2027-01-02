-- Trees, swaying plants and small animals for the islands of the bigger map, themed to each island.
-- Local, never collidable, and clear of routes, shelters and duck spots. Trees show from afar. Plants and animals only on the nearest island.
-- Light effects keeps the trees and holds them still.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local policy=Shared:FindFirstChild("MapExpansionPolicy")
if not policy then return end -- this version has no outer islands
local M=require(policy)
local Config=require(Shared:WaitForChild("Config"))
local gladeModule=Shared:FindFirstChild("FireflyGlade") or Shared:WaitForChild("FireflyGlade",5)
local glade=if gladeModule then require(gladeModule) else nil
local function isGlade(island,zone)
    return glade~=nil and zone.id=="outer" and island.x==glade.Center.x and island.z==glade.Center.z
end
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos,abs=math.pi,math.sin,math.cos,math.abs
local ball,rod=Enum.PartType.Ball,Enum.PartType.Cylinder
local hex=Color3.fromHex
local up=A(0,0,pi/2) -- turns a cylinder upright
local floor=Config.Floor
local folder=Instance.new("Folder")
folder.Name="OuterLife"
folder.Parent=workspace
local function piece(parent,color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Life"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if shape==ball then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    else p.Shape=shape or Enum.PartType.Block end
    p.Material=material or Enum.Material.SmoothPlastic
    p.Color,p.Size,p.CFrame=color,size,cf
    p.Parent=parent
    return p
end
-- bark, three leaf colors, fruit or blossom, two flower colors, wings, animal and its belly.
local themes={
    harbor={"9A6B42",{"5DBB63","7CCB62","4CA65A"},"FF9EB5",{"FF7C8E","FFD24D"},"FFB03B","rabbit","C99A6B","FFF1DC"},
    coral={"A8744A",{"FF9A8B","FFB4A2","F47C7C"},"FFE1D6",{"FF6F7D","FFFFFF"},"FF8A5C","crab","E8674A","FFB59A"},
    market={"8C5F3A",{"6FB84F","8CCB55","5CA64A"},"FF9A2E",{"FFC02E","FFFBEF"},"4FB7F0","rabbit","E0B27A","FFF6E4"},
    mangrove={"75553B",{"2FA36B","48BE7C","258C5E"},"BFF0A0",{"8C6BE8","E7F7B0"},"37D0C8","frog","59C24E","E9F7B8"},
    moon={"D9CFEA",{"B79BEA","CDB6F5","9F84DB"},"FFF6C9",{"E9DDFF","FFF3B0"},"FFF0A8","rabbit","F3EEFB","FFFFFF"},
    storm={"3D4684",{"57C7F0","8E9BFF","45A9E8"},"D9B8FF",{"8CF0FF","C9A0FF"},"A9F4FF","frog","6E7BE0","C9D2FF"},
    ember={"6B4038",{"FF9A4D","FFB861","F0783F"},"FFE088",{"FF6A4D","FFD98A"},"FFC24D","crab","D9503A","FFC08A"},
    aurora={"E6F1FA",{"8FE3D4","A9D8FF","6FCFC4"},"FFFFFF",{"D6B8FF","F4FBFF"},"C9FFF2","rabbit","F7FBFF","DCEBFA"},
}
local function themeOf(island) return themes[island.palette] or themes.harbor end -- a new world still gets nature
-- Even, repeatable scatter: the same for every player and every visit.
local function hash(n) local v=sin(n*12.9898+4.1414)*43758.5453 return v-math.floor(v) end
local function clear(island,zone,x,z,gap)
    -- Gates and the ground people step onto from them.
    for _,g in ipairs(M.Gates) do
        local gx,gz=x-g.x,z-g.z
        if abs(gx*g.nx+gz*g.nz)<16+gap and abs(gx*g.nz-gz*g.nx)<g.width/2+4+gap then return false end
    end
    local dx,dz=x-island.x,z-island.z
    if island.route==0 then
        -- Bridges leave the hub in all four directions, with the exchange in the middle.
        return abs(dx)>14+gap and abs(dz)>14+gap
    end
    local d=zone.routes[island.route]
    local ahead,side=dx*d.dx+dz*d.dz,-dx*d.dz+dz*d.dx
    if abs(side)<11+gap then return false end
    if abs(ahead)<10+gap and abs(abs(side)-(island.r-17))<11+gap then return false end -- shore shelters
    if abs(ahead-island.r*.57)<11+gap and side>-26-gap and side<(if island.palette=="coral" then 46 else 26)+gap then return false end -- landmark
    return true
end
local function scatter(island,zone,spots,used,count,seed,gap,apart)
    local list={}
    local gladeIsland=isGlade(island,zone)
    for i=1,count*(if gladeIsland then 80 else 14) do
        if #list>=count then break end
        local a,r=(i+hash(seed)*9)*2.39996,island.r*(.3+.47*math.sqrt(hash(seed+i*1.7)))
        local x,z=island.x+r*cos(a),island.z+r*sin(a)
        local ok=clear(island,zone,x,z,gap) and (not gladeIsland or glade.artClear(x,z,gap))
        for _,q in ipairs(used) do if ok and (q.x-x)^2+(q.z-z)^2<(apart+q.gap)^2 then ok=false end end
        if ok then
            for _,id in ipairs(Config.nearby(spots,x,z,6+gap)) do
                local s=spots[id]
                if (s.x-x)^2+(s.z-z)^2<(6+gap)^2 then ok=false;break end
            end
        end
        if ok then
            table.insert(used,{x=x,z=z,gap=gap})
            table.insert(list,V(x,floor,z))
        end
    end
    return list
end
-- Everything that moves is a rig: parts held at fixed places around one moving frame.
local function put(rig,parent,color,size,rel,shape,material)
    local p=piece(parent,color,size,rig.rest*rel,shape,material)
    table.insert(rig.parts,{part=p,rel=rel})
    return p
end
local function tree(model,at,look,kind,seed)
    local height=8+3*hash(seed)
    local rest=C(at)*A(0,seed*2.1,0)
    local rig={rest=rest,parts={},bend=.018,phase=at.X*.05+at.Z*.04}
    local bark=hex(look[1])
    if kind=="mangrove" then
        for i=0,2 do put(rig,model,bark,V(4.6,.55,.55),A(0,i*2*pi/3,0)*C(1.2,1.6,0)*A(0,0,-1.05),rod,Enum.Material.Wood) end
        put(rig,model,bark,V(height-2.5,1.1,1.1),C(0,2.5+(height-2.5)/2,0)*up,rod,Enum.Material.Wood)
    else
        put(rig,model,bark,V(height,1.25,1.25),C(0,height/2,0)*A(0,0,.05)*up,rod,Enum.Material.Wood)
    end
    local wide=if kind=="mangrove" then 1.25 else 1
    for i,c in ipairs(look[2]) do
        local a=i*2.2
        local s=(7.4-i*1.1)*wide
        put(rig,model,hex(c),V(s,s*.72/wide,s),C(1.5*(i-1)*cos(a),height+(i-1)*1.35,1.5*(i-1)*sin(a)),ball)
    end
    local toy=kind=="harbor" or kind=="coral" or kind=="market" or kind=="mangrove" or kind=="moon"
    for i=1,5 do
        local a=i*2.5+seed
        -- Replace two tiny fruit with actual overlapping rounded crown lobes,
        -- same part budget, within the existing safe tree scatter radius.
        if toy and i<=2 then
            local size=3.6*wide
            put(rig,model,hex(look[2][i]),V(size,3.3,size),C(2.1*wide*cos(a),height+.8+i*.45,2.1*wide*sin(a)),ball)
        else
            put(rig,model,hex(look[3]),V(.7,.7,.7),C(3.2*wide*cos(a),height-.3+.35*i,3.2*wide*sin(a)),ball)
        end
    end
    return rig
end
local function clump(model,at,look,seed)
    local rest=C(at)*A(0,seed*1.3,0)
    local rig={rest=rest,parts={},bend=.07,phase=at.X*.13+at.Z*.1}
    for i=1,4 do
        local a=i*pi/2+hash(seed+i)
        put(rig,model,hex(look[2][i%3+1]),V(.24,2.0+.8*hash(seed*3+i),.6),A(0,a,0)*C(0,1.05,.55)*A(.32,0,0),nil,Enum.Material.Grass)
    end
    for i=1,2 do
        local a=i*pi+seed
        local h=1.9+.7*hash(seed+i*5)
        put(rig,model,hex("5FA04A"),V(h,.15,.15),C(.7*cos(a),h/2,.7*sin(a))*up,rod)
        put(rig,model,hex(look[4][i]),V(1.2,.66,1.2),C(.7*cos(a),h,.7*sin(a)),ball)
    end
    return rig
end
-- Claude's reef colors and coral silhouettes, fitted into the existing
-- eight-part plant budget. The scatter/LowFX/culling rules remain shared.
local function reefClump(model,at,look,seed)
    local rest=C(at)*A(0,seed*1.3,0)
    local rig={rest=rest,parts={},bend=.045,phase=at.X*.13+at.Z*.1}
    put(rig,model,hex("E9C7A2"),V(.18,2.1,2.1),C(0,.12,0)*up,rod,Enum.Material.Sand)
    put(rig,model,hex("D4B69E"),V(1.25,.5,1.2),C(0,.28,0),ball)
    for i=1,3 do
        local a=i*2*pi/3
        local h=1.35+.65*hash(seed+i)
        local tint=hex(look[4][i%2+1])
        put(rig,model,tint,V(h,.32,.32),A(0,a,0)*C(.48,h/2+.2,0)*A(0,0,-.22)*up,rod)
        put(rig,model,tint:Lerp(hex("FFF3DA"),.3),V(.57,.57,.57),A(0,a,0)*C(.7,h+.12,0),ball)
    end
    for _,q in ipairs(rig.parts) do q.part.Name="ReefCoral" end
    return rig
end
local function flyer(model,at,look,seed)
    local rig={rest=C(at+V(0,2,0)),parts={},home=at,seed=seed}
    put(rig,model,hex("3A2F3F"),V(.14,.14,.6),C(0,0,0),ball)
    for _,s in ipairs({-1,1}) do
        put(rig,model,hex(look[5]),V(.62,.05,.55),C(s*.33,0,0),ball)
        rig.parts[#rig.parts].wing=s
    end
    return rig
end
local navy=hex("22243A")
local function animal(model,at,look,seed)
    local kind=look[6]
    local fur,belly=hex(look[7]),hex(look[8])
    local rig={rest=C(at),parts={},home=at,seed=seed,kind=kind,eyes={}}
    local function eye(x,y,z,s) table.insert(rig.eyes,{part=put(rig,model,navy,V(s,s*1.15,s),C(x,y,z),ball),open=V(s,s*1.15,s)}) end
    if kind=="rabbit" then
        put(rig,model,fur,V(1.05,1.05,1.45),C(0,.62,.15),ball)
        put(rig,model,belly,V(.8,.75,1.1),C(0,.48,.02),ball)
        put(rig,model,fur,V(.85,.82,.85),C(0,1.3,-.55),ball)
        put(rig,model,belly,V(.42,.42,.42),C(0,.72,.92),ball)
        for _,s in ipairs({-1,1}) do
            put(rig,model,fur,V(.24,.95,.16),C(s*.2,2.0,-.42)*A(.18,0,-s*.14),ball)
            put(rig,model,fur,V(.36,.24,.6),C(s*.32,.14,-.25),ball)
            eye(s*.34,1.38,-.82,.16)
        end
    elseif kind=="frog" then
        put(rig,model,fur,V(1.2,.72,1.2),C(0,.44,.05),ball)
        put(rig,model,belly,V(.95,.42,.95),C(0,.3,-.12),ball)
        for _,s in ipairs({-1,1}) do
            put(rig,model,fur,V(.42,.42,.42),C(s*.32,.86,-.3),ball)
            put(rig,model,fur,V(.4,.3,.85),C(s*.62,.2,.25)*A(0,-s*.4,0),ball)
            put(rig,model,fur,V(.22,.16,.4),C(s*.42,.1,-.5),ball)
            eye(s*.34,.92,-.46,.2)
        end
    else
        put(rig,model,fur,V(1.25,.6,.9),C(0,.48,0),ball)
        put(rig,model,belly,V(1.0,.3,.7),C(0,.34,-.04),ball)
        for _,s in ipairs({-1,1}) do
            put(rig,model,fur,V(.5,.38,.36),C(s*.72,.5,-.5),ball)
            for i=-1,1 do put(rig,model,fur,V(.6,.1,.12),C(s*.72,.24,i*.26)*A(0,0,-s*.6),ball) end
            put(rig,model,fur,V(.1,.36,.1),C(s*.2,.82,-.28),ball)
            eye(s*.2,1.0,-.3,.2)
        end
    end
    return rig
end
local islands={}
for _,zone in pairs(M.Zones) do
    local module=Shared:FindFirstChild(if zone.id=="outer" then "OuterRescueRoute" else "StormglassRescueRoute")
    local route=if module then require(module) else {}
    local own=route.Extras and route.Extras[zone.id] -- the later worlds list their ducks here
    local spots=(own or route).Spots or {}
    for _,island in ipairs(zone.islands) do table.insert(islands,{island=island,zone=zone,spots=spots}) end
end
local function plantTrees(it)
    local model=Instance.new("Model")
    model.Name="Trees"
    it.used,it.trees,it.treeRigs={},model,{}
    local p=it.island
    local seed=p.x*.013+p.z*.017
    for i,at in ipairs(scatter(p,it.zone,it.spots,it.used,if p.route==0 then 4 else 7,seed,3,8)) do
        table.insert(it.treeRigs,tree(model,at,themeOf(p),p.palette,seed+i))
    end
end
local function fill(it)
    local model=Instance.new("Model")
    model.Name="Small"
    it.small,it.plants,it.flyers,it.animals=model,{},{},{}
    local used=table.clone(it.used) -- the trees' places, so a rebuilt island looks the same as before
    local p,look=it.island,themeOf(it.island)
    local seed=p.x*.011+p.z*.019+40
    -- Animals first, so they keep open ground to roam.
    for i,at in ipairs(scatter(p,it.zone,it.spots,used,3,seed+7,4.2,3)) do table.insert(it.animals,animal(model,at,look,seed+i*3)) end
    for i,at in ipairs(scatter(p,it.zone,it.spots,used,if p.route==0 then 10 else 20,seed,1,1.5)) do
        table.insert(it.plants,if p.id:match("^outer_rescue_") and i%2==0 then reefClump(model,at,look,seed+i) else clump(model,at,look,seed+i))
        if i%4==0 and (not isGlade(p,it.zone) or glade.flyerClear(at.X,at.Z)) then table.insert(it.flyers,flyer(model,at,look,seed+i)) end
    end
end
local parts,frames={},{}
local function place(rig,frame)
    for _,q in ipairs(rig.parts) do table.insert(parts,q.part) table.insert(frames,frame*q.rel) end
end
local function sway(rig,t)
    local push=rig.bend*(.5+sin(t*1.4-rig.phase)+.35*sin(t*3.3-rig.phase*2))
    place(rig,rig.rest*A(push,0,push*.5))
end
-- Wander: a few hops to a new spot near home, then a rest. Worked out from the clock, so friends see the same animal.
local function goal(rig,n) local a=hash(rig.seed+n*3.1)*2*pi local r=1+2.6*hash(rig.seed+n*7.7) return rig.home+V(r*cos(a),0,r*sin(a)) end
local function roam(rig,t)
    local time=t/6.5+hash(rig.seed)
    local n=math.floor(time)
    local k=math.clamp((time-n)*2.6,0,1)
    local from,to=goal(rig,n),goal(rig,n+1)
    local way=(to-from)*V(1,0,1)
    local facing=if way.Magnitude>.05 then math.atan2(-way.X,-way.Z) else 0
    local before=(from-goal(rig,n-1))*V(1,0,1)
    local old=if before.Magnitude>.05 then math.atan2(-before.X,-before.Z) else facing
    local turn=(facing-old+pi)%(2*pi)-pi
    facing=old+turn*math.min(1,k*5)
    local crab=rig.kind=="crab"
    if crab then facing+=pi/2 end
    local hops=math.max(1,math.ceil(way.Magnitude/1.6))
    local lift=if k<1 then abs(sin(k*hops*pi)) else 0
    local breathe=.02*sin(t*3+rig.seed)
    place(rig,C(from:Lerp(to,k)+V(0,lift*(if crab then .06 else .75)+breathe+.02,0))*A(0,facing,0)*A(if crab then 0 else .22*lift*(if k*hops%1<.5 then 1 else -1),0,0))
    local shut=(t+hash(rig.seed)*4)%3.9<.13
    if shut~=rig.shut then
        rig.shut=shut
        for _,e in ipairs(rig.eyes) do e.part.Size=if shut then e.open*V(1,.12,1) else e.open end
    end
end
local function flutter(rig,t)
    local function where(s) s+=rig.seed*3 return rig.home+V(2.4*sin(s*.7),2.1+.6*sin(s*1.3),2.4*cos(s*.53)) end
    local a,b=where(t),where(t+.1)
    local frame=CFrame.lookAt(a,V(b.X,a.Y+(b.Y-a.Y)*.3,b.Z))
    for _,q in ipairs(rig.parts) do
        table.insert(parts,q.part)
        table.insert(frames,if q.wing then frame*A(0,0,q.wing*(.25+.75*sin(t*17+rig.seed)))*q.rel else frame*q.rel)
    end
end
-- Free what is far behind, so a long trip never keeps every island in memory.
local function forget(it)
    if it.small then it.small:Destroy() it.small,it.plants,it.flyers,it.animals=nil,nil,nil,nil end
end
local near,last=nil,nil -- the island in use, and the one before it, kept for walking back
local nextLook,waited=0,0
Run.Heartbeat:Connect(function(dt)
    local low=player:GetAttribute("LowFX")==true
    nextLook-=dt
    if nextLook<=0 then
        nextLook=.4
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local best,away=nil,math.huge
        for _,it in ipairs(islands) do
            local d=if root then math.sqrt((root.Position.X-it.island.x)^2+(root.Position.Z-it.island.z)^2)-it.island.r else math.huge
            it.away=d
            if d<away then best,away=it,d end
        end
        -- At most one thing is built per look, so arriving never causes a hitch.
        -- The island underfoot comes first: its trees, then its small things, and only then trees farther off.
        local made=false
        if best and away<210 and not best.trees then plantTrees(best) made=true end
        local want=if away<45 and best.trees and not low then best else nil
        if want and not want.small and not made then fill(want) made=true end
        if want and not want.small then want=nil end
        for _,it in ipairs(islands) do
            local d=it.away
            local show=d<(if it.shown then 230 else 210)
            if show and not it.trees and not made then plantTrees(it) made=true end
            if it.trees and show~=it.shown then
                it.shown=show
                it.trees.Parent=if show then folder else nil
            end
            if it.trees and d>420 then
                forget(it)
                it.trees:Destroy()
                it.trees,it.treeRigs,it.used,it.shown=nil,nil,nil,nil
                if near==it then near=nil end
                if last==it then last=nil end
            end
        end
        if near~=want then
            if near then near.small.Parent=nil end
            if want then want.small.Parent=folder end
            if near then last=near end
            near=want
            for _,it in ipairs(islands) do if it.small and it~=near and it~=last then forget(it) end end
        end
    end
    waited+=dt
    if not near or waited<1/24 then return end
    waited%=1/24
    local t=workspace:GetServerTimeNow()%7200
    table.clear(parts) table.clear(frames)
    for _,rig in ipairs(near.treeRigs) do sway(rig,t) end
    for _,rig in ipairs(near.plants) do sway(rig,t) end
    for _,rig in ipairs(near.animals) do roam(rig,t) end
    for _,rig in ipairs(near.flyers) do flutter(rig,t) end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end)
