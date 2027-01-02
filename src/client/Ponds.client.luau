-- Quiet pools beside the walkways of every world: koi, a turtle, and frogs that hop between lily pads. Local looks only.
-- The sea is solid color, so everything here swims with its back out of the water. Light effects turns it off.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local sea,show,hide=3,105,120
local Map=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MapExpansionPolicy"))
-- zone, x, z, the koi's two colors, the turtle's shell, the flowers
local calm={"FFFFFF","FF7A3C","4FA36B","FF9EC4"}
local pools={
    {"starter",62,-228,calm},{"starter",-62,-228,calm},{"starter",76,-34,calm},{"starter",-80,-34,calm},
    {"outer",55,475,calm},{"outer",-55,365,calm},
    {"stormglass",1764,1284,{"DDE6FF","6C7BFF","4C6FA8","9FF0FF"}},{"stormglass",1596,1116,{"DDE6FF","6C7BFF","4C6FA8","9FF0FF"}},
    {"embervault",4884,1284,{"FFE0A0","D8402E","8A4B3A","FFC04D"}},{"embervault",4716,1116,{"FFE0A0","D8402E","8A4B3A","FFC04D"}},
    {"aurora",7984,1284,{"F4FBFF","8FD3FF","5C8FB0","D9B8FF"}},{"aurora",7816,1116,{"F4FBFF","8FD3FF","5C8FB0","D9B8FF"}},
}
-- Refuse any future layout that overlaps the authored walking footprint.
-- Radius 12 covers the full pad and frog animation.
for i=#pools,1,-1 do
    local q=pools[i]
    local blocked=false
    for dx=-12,12,2 do for dz=-12,12,2 do
        if Map.onWalkable(q[1],q[2]+dx,q[3]+dz) then blocked=true end
    end end
    if blocked then table.remove(pools,i) end
end
local folder=Instance.new("Folder")
folder.Name="Ponds"
folder.Parent=workspace
local pads={} -- two frogs, three pads each, so they never share one
for i=0,5 do pads[i+1]={a=i*pi/3+.25*sin(i*2.3),r=8.2+.5*cos(i*1.7),s=2.3+.35*sin(i*1.9)} end
local function build(q)
    local look=q[4]
    local s={at=C(q[2],sea,q[3]),parts={},frames={},rest={},group={},eyes={}}
    s.model=Instance.new("Model")
    s.model.Name="Pond"
    s.model:SetAttribute("PoolX",q[2]);s.model:SetAttribute("PoolZ",q[3])
    local function put(group,color,size,rest,shape)
        local p=Instance.new("Part")
        p.Name="Pond life"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material,p.Color,p.Size=Enum.Material.SmoothPlastic,hex(color),size
        if shape=="pad" then p.Shape=Enum.PartType.Cylinder
        else local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=p end
        p.Parent=s.model
        table.insert(s.parts,p) table.insert(s.rest,rest) table.insert(s.group,group)
        return p
    end
    local function eye(group,x,y,z,r)
        for side=-1,1,2 do table.insert(s.eyes,{part=put(group,"162C48",V(r,r,r),C(side*x,y,z)),size=V(r,r,r),seed=#group}) end
    end
    for i=1,5 do
        local k,t="koi"..i,"tail"..i
        local base,mark=look[i%2+1],look[2-i%2]
        put(k,base,V(.78,.5,2.3),C(0,0,0))
        put(k,mark,V(.6,.3,.8),C(.05,.14,-.35))
        put(k,mark,V(.5,.26,.55),C(-.06,.12,.55))
        put(k,mark,V(.1,.42,.8),C(0,.24,.1))
        put(t,base,V(.16,.4,1.1),C(0,.06,.5))
    end
    put("turtle",look[3],V(2.5,1.3,2.9),C(0,.1,0))
    for _,p in ipairs({{0,.68,0},{-.62,.5,-.55},{.62,.5,-.55},{-.62,.5,.6},{.62,.5,.6}}) do put("turtle","8FD08A",V(.85,.22,.85),C(p[1],p[2],p[3])) end
    put("neck","A9D67A",V(.85,.75,1.1),C(0,.28,-.4)) eye("neck",.3,.45,-.72,.17)
    put("finL","A9D67A",V(1.5,.2,.7),C(-.75,0,0)) put("finR","A9D67A",V(1.5,.2,.7),C(.75,0,0))
    for i=1,2 do
        local f="frog"..i
        put(f,"66C653",V(1,.62,1.05),C(0,.34,.05)) put(f,"E9F7B8",V(.8,.36,.8),C(0,.24,-.12))
        for side=-1,1,2 do put(f,"66C653",V(.36,.36,.36),C(side*.27,.7,-.25)) put(f,"66C653",V(.34,.26,.74),C(side*.5,.16,.2)*A(0,-side*.4,0)) end
        eye(f,.29,.76,-.39,.18)
    end
    for i,p in ipairs(pads) do
        put("pad"..i,if i%2==0 then "4FB45C" else "3E9A52",V(.1,p.s,p.s),A(0,0,pi/2),"pad")
        if i%3==0 then for k=0,4 do put("pad"..i,look[4],V(.34,.24,.72),C(.85,.2,.75)*A(0,k*pi*.4,0)*C(0,0,-.3)*A(.5,0,0)) end put("pad"..i,"FFE15C",V(.34,.3,.34),C(.85,.3,.75)) end
    end
    return s
end
local function padAt(i,t)
    local p=pads[i]
    return V(p.r*cos(p.a),.1+.05*sin(t*1.3+i),p.r*sin(p.a))
end
-- Swimmers ease off and speed up but never turn back, and lean away from anyone in the water beside them.
local function swim(s,t,phase,speed,radius,sway,who)
    local function at(u)
        local a=phase+u*speed+.3*sin(u*speed*2+phase)
        local r=radius+sway*sin(u*speed*3+phase*2)
        return V(r*cos(a),0,r*sin(a))
    end
    local here,next=at(t),at(t+.1)
    if who then
        local away=here-who
        local d=away.Magnitude
        if d<5 and d>.01 then here+=away/d*(5-d)*.5 next+=away/d*(5-d)*.5 end
    end
    return CFrame.lookAt(here,next)
end
local function pose(s,t,who)
    local g={}
    for i=1,5 do
        local wag=sin(t*5+i*1.9)
        g["koi"..i]=s.at*swim(s,t,i*pi*.4,.17,5,.8,who)*C(0,.04+.05*sin(t*.9+i*2),0)*A(0,wag*.07,0)
        g["tail"..i]=g["koi"..i]*C(0,0,.95)*A(0,-wag*.45,0)
    end
    local body=s.at*swim(s,t,1,.12,1.5,.3,who)*C(0,.03*sin(t*1.1),0)
    local stroke=sin(t*1.5)
    g.turtle=body
    g.neck=body*C(0,0,-1.35)*A(.06*sin(t*.6),.35*sin(t*.43),0)
    g.finL=body*C(-.95,-.02,-.7)*A(0,.35*stroke,.12*stroke) g.finR=body*C(.95,-.02,-.7)*A(0,-.35*stroke,-.12*stroke)
    for i=1,2 do
        -- Sit for a while, turn, then hop to the next of its three pads.
        local span=9+i*2
        local n,u=math.floor(t/span),t%span
        local from,to=padAt((i-1)*3+n%3+1,t),padAt((i-1)*3+(n+1)%3+1,t)
        local k=math.clamp((u-span+.7)/.7,0,1)
        local last=padAt((i-1)*3+(n-1)%3+1,t)
        local old,new=math.atan2(-(from-last).X,-(from-last).Z),math.atan2(-(to-from).X,-(to-from).Z)
        local turn=math.clamp((u-span+1.6)/.6,0,1)
        local d=(new-old+pi)%(2*pi)-pi
        g["frog"..i]=s.at*C(from:Lerp(to,k)+V(0,2.6*sin(k*pi),0))*A(0,old+d*turn,0)*A(if k>0 and k<1 then .5*cos(k*pi) else .03*sin(t*3+i),0,0)
    end
    for i,p in ipairs(pads) do g["pad"..i]=s.at*C(padAt(i,t)-V(0,.05,0))*A(0,p.a+.06*sin(t*.5+i),0) end
    for i,rest in ipairs(s.rest) do s.frames[i]=g[s.group[i]]*rest end
    workspace:BulkMoveTo(s.parts,s.frames,Enum.BulkMoveMode.FireCFrameChanged)
    for _,e in ipairs(s.eyes) do
        local shut=(t+e.seed*1.3)%4.1<.15
        if e.shut~=shut then e.shut=shut e.part.Size=if shut then V(e.size.X,e.size.Y*.15,e.size.Z) else e.size end
    end
end
local built,due={},0
local beat=Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<due and due-t<1 then return end
    due=t+1/30
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    local zone=player:GetAttribute("MapZone") or "starter"
    local pg=player:FindFirstChildOfClass("PlayerGui")
    local off=not root or not humanoid or humanoid.Health<=0 or (pg and (pg:FindFirstChild("PortalTravel") or pg:FindFirstChild("HarborLoading"))) or player:GetAttribute("LowFX")==true or player:GetAttribute("SecretObbyActive")==true
    local wanted={}
    local nearest={}
    if not off then
        for i,q in ipairs(pools) do
            if q[1]==zone then
                local d=math.sqrt((root.Position.X-q[2])^2+(root.Position.Z-q[3])^2)
                if d<(if built[i] then hide else show) then table.insert(nearest,{i=i,d=d}) end
            end
        end
        table.sort(nearest,function(a,b) return a.d<b.d or (a.d==b.d and a.i<b.i) end)
        for k=1,math.min(2,#nearest) do wanted[nearest[k].i]=nearest[k].d end
    end
    -- Remove old pools first; no transient third model during zone or range changes.
    for i in pairs(built) do
        if not wanted[i] then built[i].model:Destroy() built[i]=nil end
    end
    for i,q in ipairs(pools) do
        local s=built[i]
        local d=wanted[i]
        if d then
            if not s then s=build(q) built[i]=s s.model.Parent=folder end
            local wet=d<16 and root.Position.Y<7
            pose(s,t%7200,if wet then V(root.Position.X-q[2],0,root.Position.Z-q[3]) else nil)
        end
    end
end)
script.Destroying:Connect(function() beat:Disconnect() folder:Destroy() end)
