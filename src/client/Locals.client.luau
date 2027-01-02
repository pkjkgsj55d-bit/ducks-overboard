-- Draws the animal that lives in the world you're in. It breathes, blinks and looks at you, and talks when you tap it.
-- Local only, and it can never be bumped into.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local List=require(Rep:WaitForChild("Shared"):WaitForChild("Locals"))(require(Rep.Shared:WaitForChild("Secrets")))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,pi=math.sin,math.pi
local hex=Color3.fromHex
local ink,white,orange=hex("22243A"),Color3.new(1,1,1),hex("FF9A3C")
local Talk,Near,See=6,34,260
-- Every animal faces -Z. "b" belongs to the body and "h" to the head, which turns around its own neck.
local draw={}
function draw.turtle(b,h,eye)
    local shell,skin=hex("4FA36B"),hex("A9D67A")
    b(shell,V(4.6,3,5),C(0,1.7,.3)) b(hex("FFF0C4"),V(4.9,.9,5.3),C(0,.95,.3))
    for _,q in ipairs({{0,3.05,.3,1.5},{-1.3,2.6,-.7,1.1},{1.3,2.6,-.7,1.1},{-1.3,2.6,1.4,1.1},{1.3,2.6,1.4,1.1}}) do b(hex("7CC987"),V(q[4],.5,q[4]),C(q[1],q[2],q[3])*A(q[3]*.35,0,-q[1]*.4)) end
    for _,x in ipairs({-1.8,1.8}) do b(skin,V(1.3,.9,1.6),C(x,.45,-1.7)) b(skin,V(1.2,.8,1.3),C(x,.4,2)) end
    h(0,1.9,-2.3)
    h(skin,V(1.9,1.8,2),C(0,.5,-.6)) h(skin,V(1,1.1,1.6),C(0,-.1,.3))
    h(hex("D9B45B"),V(2.9,.25,2.9),C(0,1.35,-.5)) h(hex("E8C873"),V(1.8,1.2,1.8),C(0,1.6,-.5)) h(hex("E0574F"),V(1.95,.35,1.95),C(0,1.45,-.5))
    eye(.55,.7,-1.45,.34) h(hex("F2A0A0"),V(.35,.2,.15),C(-.75,.3,-1.3)) h(hex("F2A0A0"),V(.35,.2,.15),C(.75,.3,-1.3))
end
function draw.pelican(b,h,eye)
    b(white,V(3.2,3.1,4.2),C(0,2.9,.3)*A(.25,0,0)) b(hex("DCE6EF"),V(.7,2,3.3),C(-1.5,3,.5)*A(.2,0,0)) b(hex("DCE6EF"),V(.7,2,3.3),C(1.5,3,.5)*A(.2,0,0))
    b(hex("3C4656"),V(1.4,.5,1.5),C(0,2.5,2.5))
    for _,x in ipairs({-.7,.7}) do b(orange,V(.3,1.4,.3),C(x,.8,.1)) b(orange,V(1,.25,1.5),C(x,.15,-.25)) end
    h(0,4.2,-1.2)
    h(white,V(1.1,2.4,1.1),C(0,.5,0)) h(white,V(1.9,1.7,1.9),C(0,1.9,-.2)) h(hex("FFD166"),V(.5,.9,1),C(0,2.8,.3)*A(-.5,0,0))
    h(hex("FFB347"),V(.9,.35,3.6),C(0,1.75,-2.3)*A(.12,0,0)) h(hex("FF9F6B"),V(.95,1.15,2.9),C(0,1.3,-2)*A(.15,0,0))
    eye(.62,2.15,-.95,.34)
end
function draw.owl(b,h,eye)
    local dusk,soft=hex("6E6BD6"),hex("E4E2FF")
    b(dusk,V(3.2,4,3),C(0,2.3,0)) b(soft,V(2.3,2.9,1),C(0,2.1,-1.15))
    for _,x in ipairs({-1.6,1.6}) do b(hex("5450B5"),V(.7,2.9,2),C(x,2.3,.2)) b(orange,V(.8,.35,1),C(x*.4,.2,-1)) end
    h(0,4.1,0)
    h(dusk,V(3.1,2.5,2.7),C(0,.7,0)) for _,x in ipairs({-.72,.72}) do h(soft,V(1.5,1.5,.5),C(x,.75,-1.15)) h(dusk,V(.6,1.3,.5),C(x*1.5,2,-.2)*A(0,0,-x*.5)) end
    h(hex("FFC24A"),V(.5,.65,.6),C(0,.3,-1.5)) eye(.72,.8,-1.42,.62)
    h(ink,V(2.1,.3,2.1),C(0,2.05,0)) h(ink,V(2.6,.12,2.6),C(0,2.3,0)) h(hex("FFD166"),V(.3,.9,.3),C(1.2,1.9,-.3))
end
function draw.salamander(b,h,eye)
    local coal,glow=hex("E0603A"),hex("FFC04D")
    b(coal,V(2.4,1.6,4.2),C(0,1.1,.2)) b(glow,V(1.9,.7,3.6),C(0,.6,.1))
    b(coal,V(1.4,1.1,2.4),C(.3,.9,2.9)*A(0,.35,0)) b(glow,V(.9,.8,1.7),C(.9,1,4.3)*A(.3,.6,0))
    for i=0,2 do b(glow,V(.5,.9,.7),C(0,1.95-.1*i,-.7+i*1.1)) end
    for _,x in ipairs({-1.3,1.3}) do b(coal,V(1,.6,.8),C(x,.4,-1)) b(coal,V(1,.6,.8),C(x,.4,1.3)) end
    h(0,1.5,-1.8)
    h(coal,V(2.6,1.7,2.3),C(0,.3,-.7)) h(glow,V(2.1,.6,1.9),C(0,-.2,-.85))
    for _,x in ipairs({-.8,.8}) do h(coal,V(.9,.9,.9),C(x,1.05,-.6)) end
    eye(.8,1.15,-1,.42)
end
function draw.penguin(b,h,eye)
    local night=hex("33457A")
    b(night,V(3.2,4,3),C(0,2.3,0)) b(white,V(2.5,3.3,1.3),C(0,2.05,-.98))
    for _,x in ipairs({-1.65,1.65}) do b(night,V(.5,2.4,1.3),C(x,2.4,0)*A(0,0,x*.16)) b(orange,V(1.1,.4,1.4),C(x*.42,.2,-.7)) end
    h(0,4,0)
    h(night,V(2.6,2.3,2.5),C(0,.75,0)) for _,x in ipairs({-.5,.5}) do h(white,V(1.1,1.3,.6),C(x,.7,-1)) end
    h(orange,V(.7,.4,.9),C(0,.45,-1.4)) eye(.5,.85,-1.27,.34)
    for _,x in ipairs({-1.3,1.3}) do h(hex("FF7FA8"),V(.6,1,1),C(x,.8,0)) end h(hex("FF7FA8"),V(2.5,.4,.5),C(0,1.86,0))
    b(hex("FF7FA8"),V(2.9,.6,2.8),C(0,3.75,0))
end
local folder,now=nil,nil
local function clear()
    if now and now.tap then now.tap:Disconnect() end
    if folder then folder:Destroy() end
    folder,now=nil,nil
end
local function sound(s,pitch)
    if player:GetAttribute("SoundOff")==true then return end
    local q=Instance.new("Sound")
    q.SoundId,q.Volume,q.PlaybackSpeed="rbxasset://sounds/electronicpingshort.wav",.3,pitch
    q.RollOffMaxDistance=60
    q.PlayOnRemove=true
    q.Parent=s.heart
    q:Destroy()
end
local voices={turtle=.3,pelican=.55,owl=.42,salamander=.7,penguin=.62}
local function arrive(zone)
    local info=List[zone]
    if not info then return end
    folder=Instance.new("Folder") folder.Name="Locals"
    local s={zone=zone,info=info,parts={},rest={},head={},frames={},eyes={},neck=C(),hit=-99,line=0,fresh=true}
    local function part(color,size,rest,head)
        local p=Instance.new("Part")
        p.Name,p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow="Local",true,false,false,false,false
        p.Material,p.Color,p.Size=Enum.Material.SmoothPlastic,color,size
        local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=p
        p.Parent=folder
        table.insert(s.parts,p) s.rest[#s.parts],s.head[#s.parts]=rest,head==true
        return p
    end
    local function body(...) local p=part(...) s.heart=s.heart or p return p end
    local function head(a,size,rest) if type(a)=="number" then s.neck=C(a,size,rest) else part(a,size,rest,true) end end
    local function eye(x,y,z,r)
        for side=-1,1,2 do
            table.insert(s.eyes,{part=part(ink,V(r,r*1.25,r*.6),C(side*x,y,z),true),size=V(r,r*1.25,r*.6)})
            part(white,V(r*.35,r*.35,r*.3),C(side*x-r*.15,y+r*.3,z-r*.28),true)
        end
    end
    draw[info.kind](body,head,eye)
    local floorY=if zone=="starter" then 6.33 else 6.06 -- the start lawn is thicker than the other decks
    s.home=CFrame.lookAt(V(info.x,floorY,info.z),V(info.look.x,floorY,info.look.z))
    local gui=Instance.new("BillboardGui")
    gui.Name,gui.Size,gui.StudsOffsetWorldSpace,gui.MaxDistance,gui.LightInfluence="Says",UDim2.fromOffset(250,92),V(0,6.4,0),Near+16,0
    local bubble=Instance.new("TextLabel")
    bubble.Name,bubble.AnchorPoint,bubble.Position,bubble.Size="Words",Vector2.new(.5,1),UDim2.fromScale(.5,1),UDim2.fromScale(1,1)
    bubble.BackgroundColor3,bubble.TextColor3,bubble.Font,bubble.TextSize,bubble.TextWrapped=hex("FFFDF4"),hex("24405A"),Enum.Font.GothamBold,16,true
    local round=Instance.new("UICorner") round.CornerRadius=UDim.new(0,16) round.Parent=bubble
    local pad=Instance.new("UIPadding") pad.PaddingLeft,pad.PaddingRight=UDim.new(0,12),UDim.new(0,12) pad.Parent=bubble
    bubble.Parent=gui
    gui.Parent=s.heart
    s.gui,s.bubble=gui,bubble
    s.heart.CanQuery=true
    local tap=Instance.new("ClickDetector")
    tap.MaxActivationDistance=Near
    tap.Parent=s.heart
    s.tap=tap.MouseClick:Connect(function()
        local t=workspace:GetServerTimeNow()
        if t-s.hit<.6 and t>=s.hit then return end
        s.hit=t
        s.line=s.line%#info.says+1
        sound(s,voices[info.kind])
        task.delay(.14,function() if now==s then sound(s,voices[info.kind]*1.19) end end)
    end)
    now=s
end
local due=0
local beat=Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<due and due-t<1 then return end
    due=t+1/30
    local zone=player:GetAttribute("MapZone") or "starter"
    local me=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local info=List[zone]
    local d=if me and info then math.sqrt((me.Position.X-info.x)^2+(me.Position.Z-info.z)^2) else math.huge
    if d>See or player:GetAttribute("SecretObbyActive")==true then clear() return end
    if not now or now.zone~=zone then clear() arrive(zone) end
    local s=now
    local low=player:GetAttribute("LowFX")==true
    local since=t-s.hit
    local talking=s.line>0 and since>=0 and since<Talk
    -- What it says, or a small hint that it can be tapped.
    local text=if talking then s.info.says[s.line] else s.info.name.."\nTap me!"
    local shown=talking or d<22
    if s.bubble.Visible~=shown then s.bubble.Visible=shown end
    if s.text~=text then
        s.text=text s.bubble.Text=text
        s.gui.Size=if talking then UDim2.fromOffset(250,92) else UDim2.fromOffset(150,46)
    end
    local still=low and not (since>=0 and since<1)
    if (still and s.still and not s.fresh) or (d>90 and not s.fresh) then return end
    s.still,s.fresh=still,false
    -- It looks at you when you're near, and around when you're not.
    local want=if still then 0 else .5*sin(t*.37)
    if d<30 and not still and me then
        local to=(s.home:Inverse()*C(me.Position)).Position
        want=math.clamp(math.atan2(-to.X,-to.Z),-1.1,1.1)
    end
    s.turn=(s.turn or 0)+(want-(s.turn or 0))*.14
    if still then s.turn=0 end
    local hop=if since>=0 and since<.5 then 1.3*sin(pi*since*2) else 0
    local body=s.home*C(0,hop,0)*A(0,0,if still then 0 else .02*sin(t*1.7))
    local nod=if talking and not still then .07*sin(t*11) else 0
    local head=body*s.neck*C(0,if still then 0 else .07*sin(t*1.7),0)*A(nod,s.turn,0)
    for i,rest in ipairs(s.rest) do s.frames[i]=(if s.head[i] then head else body)*rest end
    local shut=not still and t%4.3<.15
    if s.shut~=shut then
        s.shut=shut
        for _,e in ipairs(s.eyes) do e.part.Size=if shut then e.size*V(1.1,.14,1) else e.size end
    end
    if not folder.Parent then folder.Parent=workspace end
    workspace:BulkMoveTo(s.parts,s.frames,Enum.BulkMoveMode.FireCFrameChanged)
end)
script.Destroying:Connect(function() beat:Disconnect() clear() end)
