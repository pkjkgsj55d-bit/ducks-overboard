-- Full-screen anime hatch for the player who opened the egg. Drawn over the world and under
-- PetClient, so its Skip button and reveal card always stay on top. Everything is a pure function
-- of time, so skipping at any moment is safe. One bright flash only, never a strobe.
local AssetService=game:GetService("AssetService")
local Players=game:GetService("Players")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local Art=require(script.Parent:WaitForChild("HatchArt"))
local Cinema={Length=7,Reveal=3.2}
local hex=Color3.fromHex
local white,black=Color3.new(1,1,1),hex("06050C")
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local V2,Scale,Offset=Vector2.new,UDim2.fromScale,UDim2.fromOffset
local function ramp(t,a,b)
    local x=clamp((t-a)/(b-a),0,1)
    return x*x*(3-2*x)
end
local function out(t,a,b) return 1-(1-clamp((t-a)/(b-a),0,1))^3 end
local function between(t,a,b,c,d) return ramp(t,a,b)*(1-ramp(t,c,d)) end

-- Paint in the background, a few milliseconds a frame. Until a texture is ready it stays invisible.
local pictures,started={},false
function Cinema.prepare()
    if started then return end
    started=true
    task.spawn(function()
        local slice=os.clock()
        local function pause()
            if os.clock()-slice>.0025 then
                task.wait()
                slice=os.clock()
            end
        end
        for _,name in ipairs(Art.Names) do
            local image
            local ok,problem=pcall(function()
                local size=if name=="cracks" or name=="nebula" then 512 else 384
                local pixels=Art.paint(name,size,pause)
                image=AssetService:CreateEditableImage({Size=V2(size,size)})
                assert(image,"image memory")
                image:WritePixelsBuffer(Vector2.zero,V2(size,size),pixels)
                local content=Content.fromObject(image)
                local result,small=AssetService:CreateDataModelContentAsync(content)
                if result==Enum.CreateContentResult.Success then
                    pictures[name]=small
                    image:Destroy()
                else
                    pictures[name]=content
                end
            end)
            if not ok then
                if image then image:Destroy() end
                warn("[Ducks] Hatch art unavailable, using simple shapes:",problem)
                return
            end
        end
    end)
end

-- Heads in the previews' own space, for the eye close-up.
local faces={leviathan=Vector3.new(.03,2.02,-1.1),jackal=Vector3.new(0,1.80,-1.40),moth=Vector3.new(0,1.32,-.52),hydra=Vector3.new(0,2.22,-1.05)}
local function make(parent,class,props)
    local i=Instance.new(class)
    for k,v in pairs(props) do i[k]=v end
    i.Parent=parent
    return i
end
local function sound(file,speed,volume)
    if player:GetAttribute("PetMuted")==true then return nil end
    local s=make(workspace,"Sound",{SoundId="rbxasset://sounds/"..file,PlaybackSpeed=speed,Volume=volume})
    s:Play()
    Debris:AddItem(s,4)
    return s
end
-- scope lists everything a scene has touched, so it can be undone from any point, even half built.
local function release(scope)
    for _,clean in ipairs(scope.cleanups) do pcall(clean) end
    for _,s in ipairs(scope.sounds) do if s.Parent then s:Destroy() end end
    for _,other in ipairs(scope.hidden) do if other.Parent then other.Enabled=true end end
    if scope.gui then scope.gui:Destroy() end
end

-- spec: id, name, rarity, colors {dark,mid,bright}, epic, mount(viewport) -> cleanup
local function compose(spec,scope)
    Cinema.prepare()
    local dark,mid,bright=spec.colors[1],spec.colors[2],spec.colors[3]
    local host=player:WaitForChild("PlayerGui")
    local gui=make(host,"ScreenGui",{Name="HatchCinema",ResetOnSpawn=false,DisplayOrder=3,ScreenInsets=Enum.ScreenInsets.None,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    scope.gui=gui
    -- Clear the rescue HUD for the scene. The player is inside the safe ring while hatching.
    local hidden=scope.hidden
    if spec.epic then
        for _,name in ipairs({"Lookout","Sprint","Stamina"}) do
            local other=host:FindFirstChild(name)
            if other and other.Enabled then
                other.Enabled=false
                table.insert(hidden,other)
            end
        end
    end
    local stage=make(gui,"Frame",{Size=Scale(1,1),BackgroundTransparency=1})
    local function sheet(color,z)
        return make(stage,"Frame",{Size=Scale(1.1,1.1),Position=Scale(-.05,-.05),BackgroundColor3=color,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z})
    end
    local pending={}
    local function picture(parent,name,color,z)
        local i=make(parent,"ImageLabel",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.5),BackgroundTransparency=1,ImageTransparency=1,ImageColor3=color,ZIndex=z,Visible=false})
        pending[i]=name
        return i
    end
    local function use(image,name)
        if pictures[name] and image:GetAttribute("Art")~=name then
            image:SetAttribute("Art",name)
            image.ImageContent=pictures[name]
        end
    end
    local function draw(image,alpha,size,turn)
        image.Visible=alpha>.01
        if not image.Visible then return end
        image.ImageTransparency=1-math.min(alpha,1)
        image.Size=Offset(size,size)
        image.Rotation=turn or 0
    end
    local night=sheet(black,1)
    local sky=sheet(white,2)
    local wash=make(sky,"UIGradient",{Color=ColorSequence.new(mid:Lerp(black,.35),dark:Lerp(black,.45)),Rotation=65})
    local nebula=picture(stage,"nebula",bright,3)
    local dots=picture(stage,"halftone",mid,4)
    local rays=picture(stage,"linesA",white,5)
    local rings={}
    for i=1,3 do rings[i]=picture(stage,"ring",if i==2 then white else bright,6) end
    local flare=picture(stage,"flare",bright,7)
    local core=picture(stage,"flare",white,8)
    local hero=make(stage,"ViewportFrame",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.5),Size=Scale(1,1),BackgroundTransparency=1,ImageTransparency=1,Visible=false,ZIndex=9})
    local shards={}
    for i=1,if spec.epic then 26 else 10 do
        local s=make(stage,"Frame",{AnchorPoint=V2(.5,.5),BackgroundColor3=({bright,white,mid})[i%3+1],BorderSizePixel=0,Visible=false,ZIndex=10+i%2*4})
        make(s,"UIGradient",{Color=ColorSequence.new(white,mid),Rotation=i*47})
        shards[i]=s
    end
    local cracks=picture(stage,"cracks",white,11)
    local slashes={}
    for i=1,5 do slashes[i]=picture(stage,"slash",if i%2==0 then white else bright,12) end
    -- Eye cut-in: a widescreen strip that slams across.
    local strip=make(stage,"Frame",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.5),Size=Scale(1.1,.3),BackgroundColor3=dark,BorderSizePixel=0,ClipsDescendants=true,Visible=false,ZIndex=15})
    make(strip,"UIGradient",{Color=ColorSequence.new(mid,black),Rotation=90})
    local stripRays=picture(strip,"linesB",bright,1)
    local eyes=make(strip,"ViewportFrame",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.5),Size=Scale(1,1),BackgroundTransparency=1,ZIndex=2})
    for _,y in ipairs({0,1}) do
        make(strip,"Frame",{AnchorPoint=V2(0,y),Position=Scale(0,y),Size=UDim2.new(1,0,0,5),BackgroundColor3=white,BorderSizePixel=0,ZIndex=3})
    end
    local flash=sheet(white,16)
    local ink=picture(stage,"linesA",black,17)
    local bars={}
    for i=0,1 do
        bars[i+1]=make(gui,"Frame",{AnchorPoint=V2(0,i),Position=Scale(0,i),Size=Scale(1,0),BackgroundColor3=black,BorderSizePixel=0,ZIndex=20})
    end
    -- Slanted title over a brush stroke, printed three times for an off-register manga look.
    local card=make(stage,"Frame",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.735),Size=Scale(.94,.25),BackgroundTransparency=1,Rotation=-5,Visible=false,ZIndex=18})
    local stroke=picture(card,"slash",black,1)
    stroke.ScaleType=Enum.ScaleType.Stretch
    local words={}
    for i,color in ipairs({mid,bright,white}) do
        words[i]=make(card,"TextLabel",{AnchorPoint=V2(.5,.5),Position=Scale(.5,.5),Size=Scale(1,.82),BackgroundTransparency=1,Text=string.upper(spec.name),TextScaled=true,
            Font=Enum.Font.Bangers,TextColor3=color,ZIndex=1+i})
    end
    make(words[3],"UIStroke",{Color=black,Thickness=4})
    local rank=make(card,"TextLabel",{AnchorPoint=V2(.5,1),Position=Scale(.30,.10),Size=Scale(.4,.30),BackgroundTransparency=1,Text=string.upper(spec.rarity),TextScaled=true,
        Font=Enum.Font.Bangers,TextColor3=bright,ZIndex=5})
    make(rank,"UIStroke",{Color=black,Thickness=2.5})

    local cleanups=scope.cleanups
    local mounted,watched,beat,stopped=false,false,0,false
    local beats=if spec.epic then {
        {.05,"action_falling.mp3",.42,.20},{1.2,"impact_water.mp3",.55,.22},{2.0,"action_jump.mp3",.62,.5},
        {3.0,"impact_water.mp3",.30,.6},{3.22,"action_falling.mp3",1.3,.28},{3.55,"impact_water.mp3",.42,.55},{3.6,"volume_slider.ogg",.55,.4},
    } else {{.42,"volume_slider.ogg",1.7,.3}}
    local function mount(viewport)
        local ok,clean=pcall(spec.mount,viewport)
        if ok and type(clean)=="function" then table.insert(cleanups,clean) end
        return ok
    end
    local function shake(t,power)
        stage.Position=Offset(power*(sin(t*71)+.6*sin(t*113)),power*(cos(t*83)+.6*sin(t*97)))
    end
    local self={}
    function self.update(t)
        if stopped then return end
        for image,name in pairs(pending) do
            if pictures[name] then
                use(image,name)
                pending[image]=nil
            end
        end
        while beats[beat+1] and t>=beats[beat+1][1] do
            beat+=1
            local made=sound(beats[beat][2],beats[beat][3],beats[beat][4])
            if made then table.insert(scope.sounds,made) end
        end
        local view=gui.AbsoluteSize
        local W,H=math.max(view.X,1),math.max(view.Y,1)
        local big,small=math.max(W,H),math.min(W,H)
        local frame=math.floor(t*12) -- line art moves "on twos", like hand-drawn animation
        if pictures.linesA and pictures.linesB then
            local name=if frame%2==0 then "linesA" else "linesB"
            use(rays,name)
            use(stripRays,if frame%2==0 then "linesB" else "linesA")
        end
        if not spec.epic then
            -- Everyday eggs: a quick ink burst, then straight back to play.
            local pop=between(t,.36,.46,.55,.88)
            draw(rays,.75*pop,big*1.25,frame*37)
            rays.ImageColor3=bright
            draw(flare,.9*pop,small*(.5+.9*out(t,.40,.85)),t*40)
            draw(rings[1],1-ramp(t,.45,.88)*1 ,small*(.15+1.5*out(t,.42,.88)))
            if t<.42 then rings[1].Visible=false end
            for i,s in ipairs(shards) do
                local k=out(t,.42,.88)
                s.Visible=t>.42 and t<.88
                local a=i*2.399
                s.Position=UDim2.new(.5,cos(a)*small*.55*k,.5,sin(a)*small*.45*k+small*.2*k*k)
                s.Size=Offset(small*.03*(1-k*.6),small*.012)
                s.Rotation=i*50+t*500
                s.BackgroundTransparency=k
            end
            return
        end
        local R=Cinema.Reveal
        local leave=1-ramp(t,5.0,5.55)
        local after=t>=R
        -- Letterbox and darkness
        local bar=.085*between(t,0,.35,5.1,5.6)
        bars[1].Size,bars[2].Size=Scale(1,bar),Scale(1,bar)
        night.BackgroundTransparency=1-(if after then leave else .30*ramp(t,0,.4)+.58*ramp(t,.5,2.2)+.12*ramp(t,2.7,2.8))
        local hush=if after then 1 else 1-ramp(t,2.72,2.80) -- a held breath before the impact
        -- Charge, then burst
        sky.BackgroundTransparency=1-(if after then .92*leave else 0)
        wash.Rotation=65+t*9
        local charge=ramp(t,.3,2.5)
        nebula.ImageColor3=if after then bright else mid
        draw(nebula,(if after then .72*leave else .85*charge*hush),big*(if after then 1.35+.12*(t-R) else .45+.75*charge),(if after then t*16 else -t*t*26))
        draw(dots,if after then .38*leave else 0,big*1.15,0)
        rays.ImageColor3=if after then white else bright
        draw(rays,(if after then .55*leave else (.18+.7*charge)*hush),big*(1.28-.10*charge+(frame%3)*.02),(frame*61)%360)
        local throb=.5+.5*sin(t*(7+5*charge))
        draw(flare,(if after then .95*between(t,R-.01,R,4.2,5.2) else charge*hush),small*(if after then 1.5+1.4*out(t,R,3.9) else .25+.65*charge+.12*throb),t*24)
        draw(core,(if after then 1-ramp(t,R,3.75) else charge*hush*.9),small*(if after then 2.6 else .12+.30*charge+.08*throb),-t*31)
        for i,ring in ipairs(rings) do
            if after then
                local a=R+(i-1)*.13
                draw(ring,1-ramp(t,a+.15,a+.85),big*(.1+1.75*out(t,a,a+.85)),i*40)
                if t<a then ring.Visible=false end
            else -- rings fall inward, feeding the egg
                local k=(t*1.1+i/3)%1
                draw(ring,charge*hush*k*.8,small*(1.7-1.55*k),i*50+t*30)
            end
        end
        -- The shell cracks across the whole screen
        local split=ramp(t,1.15,2.55)
        draw(cracks,if after then 1-ramp(t,R,3.42) else split*(if t>2.72 then 1 else .9),big*(.35+.95*split+(if after then .5*out(t,R,3.5) else 0)),0)
        cracks.ImageColor3=if t>2.72 and not after then white else bright:Lerp(white,.5)
        -- Slashes: two before the cut-in, three on the reveal
        local marks={{1.55,-32,-.12,-.10},{1.85,28,.10,.10},{R+.02,-24,0,-.16},{R+.08,-20,.04,.02},{R+.14,-27,-.05,.20}}
        for i,image in ipairs(slashes) do
            local m=marks[i]
            local k=out(t,m[1],m[1]+.13)
            draw(image,k*(1-ramp(t,m[1]+.16,m[1]+.42)),big*(.5+1.0*k),m[2])
            image.Position=Scale(.5+m[3]+.35*(k-1),.5+m[4])
            if image.Visible then image.Size=Offset(big*(.5+1.0*k),big*.17*(1.2-.5*k)) end
        end
        -- Eye cut-in
        if t>1.7 and not watched then
            watched=true
            if mount(eyes) and eyes.CurrentCamera then
                local face=faces[spec.id] or Vector3.new(0,1.5,-.8)
                eyes.CurrentCamera.CFrame=CFrame.lookAt(face+Vector3.new(1.25,.12,-2.4),face)
                eyes.CurrentCamera.FieldOfView=9.5
            end
        end
        strip.Visible=t>2.0 and t<2.74
        if strip.Visible then
            local enter,leaveStrip=out(t,2.0,2.14),ramp(t,2.62,2.74)
            strip.Position=Scale(.5+1.15*(1-enter)-1.15*leaveStrip,.5)
            strip.Size=Scale(1.1,.30+.03*sin(t*40)*(1-ramp(t,2.1,2.3)))
            draw(stripRays,.8,big*1.1,(frame*83)%360)
        end
        -- Impact: one white frame with black ink, one black beat, then color
        local hit=t>=3.0 and t<3.1
        flash.BackgroundTransparency=if hit then .06 elseif after then clamp(.12+(t-R)/.30,0,1) else 1
        draw(ink,if hit then 1 else 0,big*1.15,20)
        -- Hero shot
        if t>2.85 and not mounted then
            mounted=true
            if mount(hero) and hero.CurrentCamera then -- low and close, so the pet towers
                local c=hero.CurrentCamera
                local aim=(faces[spec.id] or Vector3.new(0,1.5,0))*Vector3.new(0,.70,.25)
                local side=(c.CFrame.Position-aim)*Vector3.new(1,0,1)
                c.CFrame=CFrame.lookAt(aim+side*.86+Vector3.new(0,.35,0),aim)
            end
        end
        hero.Visible=after and t<5.55
        if hero.Visible then
            local zoom=1+.75*(1-out(t,R,3.5))+.05*(t-R)
            hero.Size=Scale(zoom,zoom)
            hero.Position=Scale(.5,.47)
            hero.ImageColor3=black:Lerp(white,ramp(t,R+.10,R+.24)) -- silhouette first, then the pet
            hero.ImageTransparency=1-leave
        end
        for i,s in ipairs(shards) do
            local k=out(t,R,R+1.5+i%4*.2)
            s.Visible=after and k<.995
            if s.Visible then
                local a=i*2.399
                local far=.25+.9*((i*.618)%1)
                s.Position=UDim2.new(.5,cos(a)*big*.75*far*k,.5,sin(a)*big*.55*far*k+H*.22*k*k)
                local size=small*(.05+.09*((i*.377)%1))*(1+k)
                s.Size=Offset(size,size*(.07+.11*((i*.71)%1)))
                s.Rotation=i*61+t*(180+i*23)
                s.BackgroundTransparency=ramp(k,.6,1)
            end
        end
        -- Title slam
        card.Visible=t>3.55 and t<5.55
        if card.Visible then
            local land=out(t,3.55,3.70)
            local size=1+1.5*(1-land)
            card.Size=Scale(.94*size,.25*size)
            draw(stroke,.92*land*leave,W,0)
            stroke.Size=Scale(1.12*land,1.35)
            local slip=small*.007*(1+2.5*(1-ramp(t,3.7,3.95)))
            words[1].Position=UDim2.new(.5,-slip,.5,slip)
            words[2].Position=UDim2.new(.5,slip,.5,-slip*.6)
            for _,w in ipairs(words) do w.TextTransparency=1-leave end
            rank.TextTransparency=1-leave*ramp(t,3.8,3.95)
            for _,w in ipairs({words[3],rank}) do w:FindFirstChildOfClass("UIStroke").Transparency=w.TextTransparency end
        end
        shake(t,small*(.0045*charge*charge*hush*(if after then 0 else 1)+(if after then .022*math.exp(-(t-R)*6) else 0)+.012*(if t>3.6 then math.exp(-(t-3.6)*9) else 0)))
    end
    function self.stop()
        if stopped then return end
        stopped=true
        release(scope)
    end
    return self
end
function Cinema.play(spec)
    local scope={cleanups={},sounds={},hidden={}}
    local ok,result=pcall(compose,spec,scope)
    if ok then return result end
    release(scope)
    error(result,0)
end
return Cinema
