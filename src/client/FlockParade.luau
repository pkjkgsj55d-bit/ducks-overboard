-- The line of ducks following a player turns into a parade: a waving flag from 5 ducks, balloons from 10, and a golden
-- flag with circling stars from 20. Looks only: the local owner parade follows existing visible flock poses. No extra reward, audio or remote.
local Parade={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local gold,cream,red,wood=hex("FFD044"),hex("FFFDF2"),hex("F4504E"),hex("8A5A3C")
local bright={hex("FF6B8B"),hex("3EC5F1"),hex("FFC93C"),hex("7ED957"),hex("A275F3"),hex("FF9A3D")}
Parade.Steps=table.freeze({5,10,20})
local Balloons,Stars=6,5
function Parade.step(total)
    local n=0
    for i,need in ipairs(Parade.Steps) do if total>=need then n=i end end
    return n
end
-- The step just reached when a line grows from one size to another, or nil.
function Parade.reached(before,after)
    local a,b=Parade.step(before),Parade.step(after)
    return if b>a then b else nil
end
local function part(parent,color,size,kind,neon)
    local p=Instance.new("Part")
    p.Name,p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow="Parade",true,false,false,false,false
    p.Material=if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
    p.Size,p.Color=size,color
    if kind=="ball" then
        local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=p
    elseif kind=="rod" then p.Shape=Enum.PartType.Cylinder end
    p.Parent=parent
    return p
end
local function build(step,low)
    local show={step=step,low=low,model=Instance.new("Model"),cloth={},balloons={},stars={}}
    show.model.Name="Flock parade"
    local color=if step>=3 then gold else red
    show.pole=part(show.model,wood,V(3.9,.13,.13),"rod")
    show.knob=part(show.model,gold,V(.34,.34,.34),"ball")
    for i=1,if low then 1 else 4 do
        -- Gets narrower towards its tip, with a pale stripe in the middle.
        show.cloth[i]=part(show.model,if i==2 then cream else color,V(if low then 1.8 else .52,1.3-.22*(i-1),.08))
    end
    if step>=2 then
        for i=1,if low then 2 else Balloons do
            show.balloons[i]={body=part(show.model,bright[i],V(1.05,1.25,1.05),"ball"),string=part(show.model,cream,V(1.9,.05,.05),"rod")}
        end
    end
    if step>=3 and not low then
        for i=1,Stars do show.stars[i]=part(show.model,gold,V(.3,.3,.3),"ball",true) end
    end
    return show
end
function Parade.clear(trail)
    if trail.parade then trail.parade.model:Destroy() trail.parade=nil end
end
-- frames[i] is where duck i stands this frame.
function Parade.draw(trail,total,frames,count,t,low)
    local step=if count>=2 and frames[2] then Parade.step(total) else 0
    local show=trail.parade
    if show and (show.step~=step or show.low~=low) then Parade.clear(trail) show=nil end
    if step==0 then return end
    if not show then show=build(step,low) trail.parade=show end
    -- Reduced effects keep the decoration still relative to the moving birds.
    if low then t=0 end
    -- The second duck carries the flag: the first one already has the number over it.
    local at=frames[2]*C(0,1.35,.55)*A(-.08,0,.04*sin(t*2.3))
    show.pole.CFrame=at*C(0,1.95,0)*A(0,0,pi/2)
    show.knob.CFrame=at*C(0,4,0)
    local wind=C((at*C(0,3.15,0)).Position)*A(0,.5+.12*sin(t*.7),0)
    if low then show.cloth[1].CFrame=wind*C(.95,0,0)
    else
        for i,cloth in ipairs(show.cloth) do
            local bend=.34*sin(t*5-i*.95)
            wind=wind*A(0,bend,0)*C(.26,0,0)
            cloth.CFrame=wind
            wind=wind*C(.26,0,0)
        end
    end
    for i,b in ipairs(show.balloons) do
        -- Every other duck holds one, starting behind the flag.
        local from=frames[i*2+1]
        local seen=i*2+1<=count and from~=nil
        b.body.Transparency,b.string.Transparency=if seen then 0 else 1,if seen then .2 else 1
        if seen then
            local knot=(from*C(0,1.3,.5)).Position
            local top=knot+V(.35*sin(t*1.1+i*1.7),2.35+.12*sin(t*1.9+i),.35*cos(t*.9+i*2.3))
            b.body.CFrame=C(top)*A(.1*sin(t+i),0,.1*cos(t*1.2+i))
            local foot=top-V(0,.6,0)
            b.string.Size=V((foot-knot).Magnitude,.05,.05)
            b.string.CFrame=CFrame.lookAt((foot+knot)/2,foot,V(1,0,0))*A(0,pi/2,0)
        end
    end
    for i,star in ipairs(show.stars) do
        local a=t*1.6+i*2*pi/Stars
        star.CFrame=C((at*C(0,4,0)).Position+V(1.15*cos(a),.25*sin(t*3+i),1.15*sin(a)))
    end
    -- Fully pose before parenting to avoid an origin flash on threshold / mode changes.
    if show.model.Parent~=workspace then show.model.Parent=workspace end
end
return Parade
