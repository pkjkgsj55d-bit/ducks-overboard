-- The moon stays in screen space behind the 3D altar. Sizes are relative to
-- the shorter side so the eclipse remains circular on phones and wide screens.
local hex=Color3.fromHex
local white,rose,red,night=hex("FFF5EC"),hex("FF8097"),hex("F41122"),hex("060522")
local S,U=UDim2.fromScale,UDim2.fromOffset
local function ease(f,a,b)
    local u=math.clamp((f-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function witness(parent,ui)
    local make=ui.make
    local view=make(parent,"ViewportFrame",{Name="Witness",AnchorPoint=Vector2.new(.5,1),BackgroundTransparency=1,
        Ambient=hex("544259"),LightColor=hex("FF9797"),LightDirection=Vector3.new(.6,-.4,1),ZIndex=3})
    local cam=make(view,"Camera",{CFrame=CFrame.lookAt(Vector3.new(-1,3,10),Vector3.new(0,3,0)),FieldOfView=35})
    view.CurrentCamera=cam
    local function block(x,y,z,w,h,d,angle,color)
        make(view,"Part",{Name="Silhouette",Size=Vector3.new(w,h,d),CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,angle,0),
            Color=hex(color),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
    end
    block(0,3,0,2,2,1,0,"100E19")
    for _,s in ipairs({-1,1}) do
        block(s*1.5,3,0,1,2,1,0,"110F17")
        block(s*.5,1,0,1,2,1,0,"0B0914")
    end
    block(0,4.62,0,1.23,1.22,1.17,-.3,"392335")
    block(0,5.04,0,1.42,.65,1.32,-.3,"0D0912")
    block(.1,4.8,-.35,1.42,.12,1.95,-.3,"170E1B")
    return view
end
return function(parent,ui,awardColor)
    local make,box=ui.make,ui.box
    local sky=box(parent,"Sky",white,.5,.5,1,1)
    local grad=make(sky,"UIGradient",{Rotation=90})
    local cloud=ui.art(sky,"nebula",rose)
    cloud.Size=S(1.3,1.3)
    local moon=box(sky,"Moon",white,.5,.5,1,1)
    moon.BackgroundTransparency=1
    local rays={}
    for i=1,32 do
        local a=i*math.pi/16
        local len=if i%4==0 then .47 elseif i%2==0 then .24 else .15
        local ray=box(moon,"Corona",red,.5+(.40+len/2)*math.cos(a),.5+(.40+len/2)*math.sin(a),len,.006+(i%3)*.003)
        ray.Rotation=i*11.25
        rays[i]=ray
    end
    local haze={}
    for i=1,6 do
        local d=1.49-i*.08
        haze[i]=box(moon,"Glow",red,.5,.5,d,d,.5)
        haze[i].BackgroundTransparency=.92
    end
    local rim=box(moon,"Photosphere",rose,.5,.5,1,1,.5)
    local disc=box(moon,"Disc",white,.5,.5,.83,.83,.5)
    local shadow=box(moon,"Transit",night,.5,.5,.81,.81,.5)
    local light=ui.art(moon,"flare",rose)
    light.Size=S(2.2,2.2)
    local horizon=box(sky,"Horizon",night,.5,1,1,.20)
    local figure=witness(parent,ui)
    local dayTop,dayBottom=hex("104489"),hex("E8C5B6")
    local darkTop,darkBottom=hex("080535"),hex("930B24")
    return function(f,w,h)
        sky.Visible=f>=98
        figure.Visible=false
        if f<98 then return end
        local side=math.min(w,h)
        local dusk=ease(f,148,209)
        local fade=ease(f,98,116)
        grad.Color=ColorSequence.new(night:Lerp(dayTop,fade):Lerp(darkTop,dusk),night:Lerp(dayBottom,fade):Lerp(darkBottom,dusk))
        cloud.ImageTransparency=.52+.08*math.sin(f*.034)
        cloud.Position=S(.48+.06*math.sin(f*.015),.53)
        cloud.ImageColor3=white:Lerp(red,dusk)
        local x,y,d=.55,.93-.62*ease(f,105,157),.55+.09*ease(f,110,161)
        if f>=165 then
            x,y,d=.51,.52,.74+.20*ease(f,165,242)-.37*ease(f,243,253)
        end
        moon.Visible=f<253 or (f>=309 and f<348) or (f>=484 and f<532) or f>=603
        if f>=603 then
            x,y,d=.5,.40,.98-.33*ease(f,611,671)
        elseif f>=484 then
            x,y,d=.58,.16,.64
        elseif f>=309 then
            x,y,d=.09,.24,.65
        end
        if moon.Visible then
            moon.Position=S(x,y)
            moon.Size=U(side*d,side*d)
            local eclipse=ease(f,176,205)
            local ignition=ease(f,204,221)
            local hot=ease(f,174,207)
            local ember=red:Lerp(awardColor,.68*ease(f,603,646))
            rim.BackgroundColor3=hex("F2CBD9"):Lerp(ember,hot)
            disc.BackgroundColor3=white:Lerp(rose,hot):Lerp(ember,ignition)
            shadow.Visible=f>=174 and f<223
            shadow.Position=S(-.47+.97*eclipse,-.30+.80*eclipse)
            shadow.BackgroundTransparency=ignition
            shadow.BackgroundColor3=night:Lerp(ember,ignition)
            light.ImageTransparency=1-.55*ignition
            for i,ray in ipairs(rays) do
                ray.BackgroundTransparency=1-ignition*(.70+.21*math.sin(i*2.4+f*.14))
            end
            for _,ring in ipairs(haze) do ring.BackgroundColor3=rose:Lerp(ember,hot) end
        end
        horizon.Visible=f<165
        horizon.Position=S(.5,1+.22*ease(f,124,159))
        local function place(px,py,height)
            figure.Visible=true
            figure.Position=S(px,py)
            figure.Size=U(side*height*.88,side*height)
        end
        if f<165 then
            local pan=ease(f,105,164)
            place(.20-.13*pan,1.18+.55*pan,.59+.39*pan)
        elseif f>=348 and f<418 then
            place(.27+.45*ease(f,348,418),.94,.28)
        elseif f>=484 and f<532 then
            place(.33,.99,.48)
        end
    end
end
