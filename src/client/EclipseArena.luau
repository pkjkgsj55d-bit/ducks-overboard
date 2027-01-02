-- The eclipse altar, driven entirely by the reveal clock. The viewport owns
-- every instance, including the debris, so destroying the overlay cancels it.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,rad=math.sin,math.cos,math.pi,math.rad
local hex=Color3.fromHex
local glow=Enum.Material.Neon
local dark,stone,edge=hex("100919"),hex("291024"),hex("57132B")
local hot,red,rose,white=hex("FF273B"),hex("D20520"),hex("FF566C"),hex("FFF1DD")
local upright=A(0,0,pi*.5)
local function ramp(a,b,t)
    local u=math.clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function block(parent,name,size,pose,color,mat,alpha)
    local p=Instance.new("Part")
    p.Name,p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=name,true,false,false,false,false
    p.Size,p.CFrame,p.Color=size,pose,color
    p.Material,p.Transparency=mat or Enum.Material.SmoothPlastic,alpha or 0
    p.Parent=parent
    return p
end
local function disk(parent,name,r,h,y,color,mat,alpha)
    local p=block(parent,name,V(h,2*r,2*r),C(0,y,0)*upright,color,mat,alpha)
    p.Shape=Enum.PartType.Cylinder
    return p
end
local function oval(parent,name,size,pose,color,mat,alpha)
    local p=block(parent,name,size,pose,color,mat,alpha)
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    return p
end
local function group(parent,name)
    local model=Instance.new("Model")
    model.Name=name
    model.Parent=parent
    return model
end
-- Local pivots are explicit. In particular the growing spires turn around
-- their feet, not the centre of the box enclosing their ornaments.
local function bind(model)
    local parts=model:GetChildren()
    local rest={}
    for i,p in ipairs(parts) do rest[i]=p.CFrame end
    local previous
    return function(cf)
        if cf==previous then return end
        previous=cf
        for i,p in ipairs(parts) do p.CFrame=cf*rest[i] end
    end
end
local function landscape(world)
    block(world,"Basalt",V(340,1,340),C(0,-1.14,0),hex("371136"))
    for x=-3,3 do
        for z=-3,3 do
            if (x+z)%2==0 and x*x+z*z>1 then
                block(world,"Flagstone",V(9,.08,9),C(x*9,-.66,z*9),hex("461538"))
            end
        end
    end
    -- Overlapping, tilted slabs form two broken ridgelines at different depths.
    for i=-10,10 do
        local a=i*.155
        local r=if i%2==0 then 78 else 66
        local h=18+10*(.5+.5*sin(5*i+1))
        block(world,"Crag",V(h,h,14),C(r*sin(a),-5,-r*cos(a))*A(0,-a,.77+.16*sin(i*3)),
            if i%2==0 then hex("370B21") else hex("13081A"))
    end
end
local function altar(world)
    disk(world,"Dais",14.6,.78,-.31,dark)
    local halo=disk(world,"Outer glow",14.15,.08,.105,red,glow,.62)
    local arc=disk(world,"Eclipse orbit",13.55,.09,.17,hot,glow)
    disk(world,"Slate",12.93,.1,.22,stone)
    disk(world,"Fine inlay",12.35,.07,.28,red,glow)
    disk(world,"Mirror",12.22,.07,.335,dark)
    disk(world,"Heart glow",6.14,.07,.39,red,glow,.55)
    local heart=disk(world,"Heart",5.78,.08,.45,red,glow)
    local rubies={}
    for i=0,11 do
        local cf=A(0,pi*i/6+.13,0)
        block(world,"Ray",V(.18,.065,7.55),cf*C(0,.41,9.39),red,glow)
        rubies[i+1]=block(world,"Ruby",V(.42,.42,.42),cf*C(0,.36,13.91)*A(0,0,.75),hot,glow)
    end
    local base=group(world,"Reliquary")
    disk(base,"Foot",4.7,.52,.26,dark)
    disk(base,"Ember",4.23,.22,.59,hot,glow)
    disk(base,"Column",3.74,2.55,1.89,stone)
    disk(base,"Cornice",4.18,.38,3.1,dark)
    disk(base,"Light",4.4,.51,3.49,hot,glow)
    disk(base,"Aureole",4.66,.67,3.49,red,glow,.66)
    disk(base,"Altar",4.22,.19,3.77,edge)
    local settled=false
    local function light(t)
        if t<10.3 or not settled then
            local u=ramp(8.43,9.02,t)
            arc.CFrame=C(0,.17-(1-u)*.15,0)*upright
            halo.Transparency=.95-.33*u
            for i,p in ipairs(rubies) do
                local delay=(i-1)*.092
                p.Transparency=1-ramp(8.59+delay,8.83+delay,t)
            end
            settled=t>=10.3
        end
        arc.Color=red:Lerp(rose,.22+.55*ramp(9.1,9.85,t)+.16*sin(t*8))
        heart.Color=red:Lerp(hot,.45+.3*sin(t*5))
    end
    return light,bind(base)
end
local function obelisk(world,x,z,height,start)
    local m=group(world,"Sundial")
    block(m,"Socket",V(3.1,1.36,3.1),C(0,.68,0),stone)
    block(m,"Gold seal",V(2.82,.18,2.82),C(0,1.37,0),red,glow)
    block(m,"Needle",V(1.91,height,1.95),C(0,height/2,0),dark)
    block(m,"Face",V(1.59,height-1.7,.15),C(0,height/2+.8,1),edge)
    local seam=block(m,"Fire",V(.24,height-2,.1),C(0,height/2+.8,1.12),hot,glow)
    block(m,"Finial",V(1.35,1.35,1.88),C(0,height,0)*A(0,0,pi/4),stone)
    block(m,"Prism",V(.57,.57,.65),C(0,height-.77,1)*A(0,0,pi/4),rose,glow)
    local move=bind(m)
    local last=nil
    local base=C(x,0,z)*A(0,-math.atan2(x,-z)*.75,0)
    return function(t)
        local u=ramp(start,start+.62,t)
        if last~=u then
            last=u
            move(base*C(0,-(1-u)*(height+2),0))
        end
        seam.Color=red:Lerp(rose,.5+.5*sin(t*5+x))
    end
end
local Identity=require(script.Parent:WaitForChild("EggIdentity"))
local function makeEgg(world,shell,trim,egg)
    local m=group(world,"Bloodmoon")
    -- Use the same shell and trim as the egg selected in the shop.
    -- Sculpted ovoid with a slightly wider base and a fine equatorial seam.
    oval(m,"Crown",V(5.06,6.82,5.06),C(),shell)
    oval(m,"Bowl",V(5.13,5.39,5.13),C(0,-.68,0),shell)
    disk(m,"Seal",2.582,.083,-.48,trim,glow)
    disk(m,"Seal lip",2.59,.055,-.56,trim:Lerp(dark,.36))
    oval(m,"Reflected fire",V(3.86,1.33,3.86),C(0,-2.48,0),red,glow,.64)
    Identity.wrap(m,egg,2.3)
    local move=bind(m)
    local eye=group(world,"Solstice")
    local function face(name,r,z,c,opacity)
        local p=block(eye,name,V(.066,2*r,2*r),C(0,.12,z)*A(0,pi/2,0),c,glow,opacity)
        p.Shape=Enum.PartType.Cylinder
        return p
    end
    face("Bloom",1.42,2.54,red,.68)
    face("Corona",1.24,2.59,hot)
    face("Eclipse",1.04,2.64,hex("6A071B"))
    face("Heart",.74,2.69,red)
    block(eye,"Iris",V(.94,.94,.07),C(0,.12,2.75)*A(0,0,pi/4),dark)
    block(eye,"Slit",V(.11,.69,.08),C(0,.12,2.82),white,glow)
    for j=1,7 do
        local a=1.86+j*.32
        block(eye,"Crescent",V(.145,.405,.10),C(1.15*cos(a),.12+1.15*sin(a),2.73)*A(0,0,a),white,glow)
    end
    local showEye=bind(eye)
    -- Trace the shell in latitude and longitude instead of painting straight
    -- lines on the camera. Each fissure follows the egg as it twists.
    local cracks={}
    for i=1,6 do
        local strand=group(world,"Fault")
        local a=i*pi/3+.27
        local last=nil
        for step=0,5 do
            local b=a+.093*sin(i+step*2.42)
            local c=.45+step*.197
            local x,y=cos(b)*sin(c),sin(b)*sin(c)
            local z=cos(c)
            local pt=V(x*2.61,y*3.5,z*2.61)
            if y<0 then
                local lowerRadius=2.63*math.sqrt(math.max(0,1-((pt.Y+.68)/2.695)^2))
                local factor=math.max(1,lowerRadius/math.max(.01,math.sqrt(pt.X^2+pt.Z^2)))
                pt=V(pt.X*factor,pt.Y,pt.Z*factor)
            end
            if last then
                local w=.19-step*.019
                block(strand,"Rift",V(w,w,(pt-last).Magnitude+.12),CFrame.lookAt((pt+last)*.5,pt),
                    if step==1 then white else hot,glow)
            end
            last=pt
        end
        cracks[i]=bind(strand)
    end
    local below=C(0,-180,0)
    return function(t,cf)
        local live=t>=418/30 and t<603/30
        move(if live then cf else below)
        showEye(if live and t>=16.28 then cf else below)
        for i,draw in ipairs(cracks) do
            draw(if live and t>=18.12+i*.225 then cf else below)
        end
    end
end
local function beam(world)
    local streak=group(world,"Moonlight")
    for i,v in ipairs({{3.1,.84,red},{1.9,.48,hot},{.76,.12,rose},{.22,0,white}}) do
        local p=block(streak,"Light"..i,V(45,v[1],v[1]),C(22.5,0,0),v[3],glow,v[2])
        p.Shape=Enum.PartType.Cylinder
    end
    return bind(streak)
end
local function debris(world,shell,trim)
    local rocks,shards={},{}
    for i=1,15 do
        local w=.48+.73*(.5+.5*sin(49*i))
        rocks[i]=block(world,"Cinder",V(w,w*.91,w*.73),C(),if i%3==0 then edge else stone)
    end
    for i=1,22 do
        local size=.31+.63*(.5+.5*cos(i*3))
        local p=block(world,"Shell fragment",V(size*.67,size,.27),C(),if i%3==0 then trim else shell,if i%3==0 then glow else nil)
        p.Transparency=1
        shards[i]=p
    end
    return function(t,egg)
        for i,p in ipairs(rocks) do
            local a=i*2.4+t*.19
            local r=if t<10.3 then 3+i*.41 else 8+(i%6)*1.36
            local y=(2+((i*7)%13)+1.5*sin(t*1.4+i))*ramp(8.43,9.65,t)
            p.CFrame=C(cos(a)*r,y,sin(a)*r-4)*A(a+t*.48,i+t,t*.6+i)
        end
        local d=t-603/30
        for i,p in ipairs(shards) do
            if d>=0 then
                local a=i*2.4
                local r=1.3+d*(6+9*(.5+.5*sin(i)))
                p.CFrame=C(egg+V(r*cos(a),r*sin(a)-5*d*d,(1+5*d)*sin(i*7)))*A(i+d*8,d*5,i+d*6)
                p.Transparency=ramp(.42,.95,d)
            elseif p.Transparency~=1 then p.Transparency=1 end
        end
    end
end

return function(parent,shell,trim,egg)
    local view=Instance.new("ViewportFrame")
    view.Name,view.Size,view.BackgroundTransparency,view.Visible="EclipseArena",UDim2.fromScale(1,1),1,false
    view.ZIndex=2
    view.Ambient,view.LightColor,view.LightDirection=hex("A986A4"),hex("FF8375"),V(-.45,-.44,-.78).Unit
    local camera=Instance.new("Camera")
    local world=Instance.new("WorldModel")
    camera.Parent,world.Parent=view,view
    view.CurrentCamera=camera
    view.Parent=parent
    -- Spread the hidden set over early frames. No background task survives
    -- Skip. A seek across the first camera cut must finish the set immediately.
    local light,podium,drawEgg,drawBeam,drawDebris
    local pillars={}
    local sites={{8,-11,16,10.38},{-14,1,12,11.67},{14,1,12,11.90},
        {-10,-9.8,16,12.16},{-4,-13.8,12,12.42},{3,-14,13,12.67},{-14.2,-5,11,12.95},{13,-6,14,13.18}}
    local stage=0
    local function prepare()
        stage+=1
        if stage==1 then landscape(world)
        elseif stage==2 then light,podium=altar(world)
        elseif stage<=10 then
            local i=stage-2
            pillars[i]=obelisk(world,table.unpack(sites[i]))
        elseif stage==11 then drawEgg=makeEgg(world,shell,trim,egg)
        elseif stage==12 then drawBeam=beam(world)
        else drawDebris=debris(world,shell,trim) end
    end
    local unlit=C(0,-160,0)
    return function(t,aspect)
        local live=t>=253/30 and t<21.1
        if not drawDebris and t>=.25 and t<21.1 then
            repeat prepare() until drawDebris or not live
        end
        view.Visible=live
        if not live then return end
        local charge=ramp(17.733,20.1,t)
        local impact=t-603/30
        local lift=ramp(418/30,15.48,t)
        local rise=ramp(15.68,17.34,t)
        local shake=charge*charge*(1-ramp(20.08,20.22,t))
        local egg=V(0,-3.24+10.65*lift+2.9*rise+.13*sin(3.9*t)*lift,0)
        local eye,aim,fov,roll
        if t<309/30 then
            local u=ramp(253/30,10.37,t)
            local radius=48-27*u
            local a=.64-.54*u
            eye=V(radius*sin(a),43-32*u,radius*cos(a))
            aim,fov=V(0,.17,0),46+7*u
        elseif t<348/30 then
            local u=ramp(10.3,11.6,t)
            eye,aim,fov=V(4+5*u,1.6+3*u,1),V(8,6+6*u,-11),54
        elseif t<418/30 then
            local u=ramp(11.6,13.95,t)
            local a=-.43+.78*u
            eye,aim,fov=V(31*sin(a),6.2+2.5*u,31*cos(a)),V(0,5.5,0),51
        elseif t<484/30 then
            local u=ramp(418/30,16.13,t)
            eye=V(-4.8+9.1*u,2.45+2.9*u,14.5+2.3*u)
            aim,fov=V(0,1+5.75*lift,0),43
        elseif t<532/30 then
            local u=ramp(484/30,532/30,t)
            eye,aim,fov=V(-4+8*u,2.75,28-4*u),V(0,14.1,0),55
        else
            local u=ramp(532/30,20.15,t)
            local a=-.35+.68*sin(pi*u)
            local distance=19.5-7*u+7*ramp(20.1,21.1,t)
            eye,aim,fov=egg+V(distance*sin(a),-1.8+1.9*u,distance*cos(a)),egg,45
            roll=.08*sin(2*pi*u)+shake*.02*sin(97*t)
        end
        local ratio=math.clamp(aspect or 1,.38,1)
        camera.FieldOfView=math.min(104,math.deg(2*math.atan(math.tan(rad(fov*.5))/ratio)))
        local lens=CFrame.lookAt(eye,aim)*A(.005*shake*sin(t*113),.005*shake*cos(t*105),roll or 0)
        camera.CFrame=lens
        light(t)
        for _,draw in ipairs(pillars) do draw(t) end
        podium(C(0,-4.6+5.07*ramp(14.54,15.51,t),0))
        drawEgg(t,C(egg)*A(.03*sin(7*t),.11*sin(t*3)+shake*.08*sin(47*t),.08*sin(3*t)+shake*.055*sin(81*t)))
        if t>=532/30 and impact<0 then
            local axis=lens:VectorToWorldSpace(V(-.59,1,-.49)).Unit
            drawBeam(CFrame.fromMatrix(egg,axis,axis:Cross(lens.LookVector).Unit))
        else drawBeam(unlit) end
        drawDebris(t,egg)
        view.ImageTransparency=ramp(20.55,21.1,t)
    end
end
