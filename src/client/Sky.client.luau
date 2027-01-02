-- Day and night: 12 minutes each, from the shared DayNight clock, so friends always see the same sky. Looks only.
-- Other scripts read "Dusk" (lanterns and night life, 0 to 1) and "Moonlight" (0 in daylight, 1 under the moon).
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Net=Rep:WaitForChild("Dock")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local hex=Color3.fromHex
local air=Lighting:WaitForChild("CoastalAtmosphere")
local grade=Lighting:WaitForChild("IslandGrade")
local rays=Lighting:WaitForChild("LateSun")
local Shared=Rep:WaitForChild("Shared")
local Day=require(Shared:WaitForChild("DayNight"))
local Mood=require(Shared:WaitForChild("PlaceMood"))
local Clock=require(Shared:WaitForChild("SkyClock"))
local Weather=require(Shared:WaitForChild("Weather"))
local Events=require(Shared:WaitForChild("WorldEvents"))
local cover=nil
local density,fogEnd=air.Density or .285,Lighting.FogEnd or 570
-- Ordinary weather. Aurora and Embervault have their own air, so the harbor's clouds do not follow you there.
local sky={look=Weather.Kinds.clear,k=0,glow=0}
-- Exact owner-selected skybox, read from the saved Mac Studio reference
-- SHA256 6aeaa9caf77038d1dbeb899a52ba0cc66bc60f84fa7ad848946b76a9c64f6678.
-- Import only the six verified faces and orientation, not the template's
-- disabled celestial bodies or any unrelated model/scripts. Runtime owns
-- the existing sun/moon size, event eclipses, day/night and weather.
local skyFaces=table.freeze({
    SkyboxBk="rbxassetid://13107325341",
    SkyboxDn="rbxassetid://13107329809",
    SkyboxFt="rbxassetid://13107334845",
    SkyboxLf="rbxassetid://13107337703",
    SkyboxRt="rbxassetid://13107340396",
    SkyboxUp="rbxassetid://13107344387",
})
local function selectedSky(name,celestial)
    local sky=Instance.new("Sky")
    sky.Name,sky.CelestialBodiesShown=name,celestial
    sky.SkyboxOrientation=Vector3.new(0,0,0)
    for property,uri in pairs(skyFaces) do sky[property]=uri end
    return sky
end
local MoonSize,SunSize=15,14
local heaven=selectedSky("Harbor sky",true)
heaven.StarCount,heaven.MoonAngularSize,heaven.SunAngularSize=4200,MoonSize,SunSize
local bare=nil -- a sky without sun and moon
local event={k=0,look=nil}
local nightAir=nil
local black=Color3.new(0,0,0)
local plainFog=Lighting.FogColor or hex("ADEAFF")
-- One owner of local Lighting. Preserve authored baseline for teardown.
local lightProps={"ClockTime","Brightness","GeographicLatitude","Ambient","OutdoorAmbient","ExposureCompensation","FogEnd","FogColor","ColorShift_Top"}
local before={}
for _,k in ipairs(lightProps) do before[k]=Lighting[k] end
local atmosphereBefore={Haze=air.Haze,Color=air.Color,Decay=air.Decay,Density=air.Density}
local gradeBefore={TintColor=grade.TintColor,Saturation=grade.Saturation,Contrast=grade.Contrast}
local rayBefore=rays.Intensity
local originalClouds=workspace.Terrain:FindFirstChildOfClass("Clouds")
local cloudBefore=originalClouds and {Color=originalClouds.Color,Cover=originalClouds.Cover}
local live=true
script.Destroying:Connect(function()
    live=false
    heaven:Destroy()
    if bare then bare:Destroy() end
    for k,v in pairs(before) do Lighting[k]=v end
    for k,v in pairs(atmosphereBefore) do air[k]=v end
    for k,v in pairs(gradeBefore) do grade[k]=v end
    if rayBefore~=nil then rays.Intensity=rayBefore end
    if originalClouds and originalClouds.Parent and cloudBefore then for k,v in pairs(cloudBefore) do originalClouds[k]=v end end
    for _,name in ipairs({"SkyEvent","SkyPower","SkyMoment","Moonlight","Dusk","Weather","WeatherPower","Rain","Cloudy","Windy"}) do player:SetAttribute(name,nil) end
end)
-- Studio only: TestEvent shows the light of one world event (its id). TestTime picks a moment in the day (0 to 1440), TestClock the hour of the Aurora evening.
local function trial(name) return if Run:IsStudio() then workspace:GetAttribute(name) else nil end
local function blend(second,twilight,own)
    local moon=Day.moonlight(second)
    local a,b,k=Day.between(second)
    local function n(key) return a[key]+(b[key]-a[key])*k end
    local function c(key) return hex(a[key]):Lerp(hex(b[key]),k) end
    local outdoor=c("outdoor")
    if twilight then
        Lighting.ClockTime,Lighting.Brightness=trial("TestClock") or twilight.clock,twilight.bright
        Lighting.GeographicLatitude=25
        Lighting.Ambient,outdoor=hex(twilight.ambient),hex(twilight.outdoor)
    else
        Lighting.ClockTime,Lighting.Brightness=n("clock")%24,trial("TestBright") or n("bright")*(1-sky.k*(.3*sky.look.cloud+.35*sky.look.dark))
        Lighting.GeographicLatitude=trial("TestLat") or n("lat")
        Lighting.Ambient=if own then c("ambient"):Lerp(hex(own.ambient),moon) else c("ambient")
        if own then outdoor=outdoor:Lerp(hex(own.outdoor),moon) end
    end
    Lighting.ExposureCompensation=if twilight then .08 else trial("TestExposure") or n("exp")+(if own then own.exp*moon else 0)
    if event.look and event.k>0 then
        outdoor=outdoor:Lerp(hex(event.look.outdoor),event.k*.6)
        Lighting.ColorShift_Top=black:Lerp(hex(event.look.shift),event.k)
    else Lighting.ColorShift_Top=black end
    Lighting.OutdoorAmbient=trial("TestOutdoor") or outdoor
    local fog=if twilight then plainFog else trial("TestFog") or c("fog")
    if own and not twilight then fog=fog:Lerp(hex(own.fog),moon) end
    if event.look and event.k>0 then
        local e=hex(event.look.air)
        local depth=if event.look.night then .4 else .9
        fog=fog:Lerp(Color3.new(e.R*depth,e.G*depth,e.B*depth),event.k*event.look.mix)
    end
    if sky.k>0 then
        local e,dark=hex(sky.look.air),1-.72*Day.moonlight(second)
        fog=fog:Lerp(Color3.new(e.R*dark,e.G*dark,e.B*dark),sky.k*.75)
    end
    Lighting.FogEnd=fogEnd-sky.k*sky.look.fog*190
    Lighting.FogColor=fog
    if twilight then
        if not bare then bare=selectedSky("Evening sky",false) end
        if heaven.Parent then heaven.Parent=nil end
        if bare.Parent~=Lighting then bare.Parent=Lighting end
    else
        if bare and bare.Parent then bare.Parent=nil end
        if heaven.Parent~=Lighting then heaven.Parent=Lighting end
    end
    -- Some events bring their own red moon or strange sun. The usual one shrinks away, so there are never two.
    local own=if event.look and event.look.own then event.k else 0
    heaven.MoonAngularSize=MoonSize*(if event.look and event.look.night then 1-own else 1)
    heaven.SunAngularSize=SunSize*(if event.look and not event.look.night then 1-own else 1)
    -- The evening world keeps the late afternoon air it was tuned with.
    if twilight then a=Day.Evening b=a end
    air.Haze,air.Color,air.Decay=n("haze"),c("air"),c("decay")
    grade.TintColor=c("tint")
    rays.Intensity=n("glow")
    local clouds=workspace.Terrain:FindFirstChildOfClass("Clouds")
    if clouds then
        cover=cover or clouds.Cover or .5
        clouds.Color=if event.look and event.k>0 then c("cloud"):Lerp(hex(event.look.air),event.look.mix*event.k) else c("cloud")
        -- Fewer clouds at night, so the moon and stars show.
        local open=cover*(1-.45*Day.moonlight(second))
        clouds.Cover=if twilight then twilight.cloud else open+(math.max(open,.9)-open)*sky.k*sky.look.cloud
    end
    return if twilight then 1 else n("dusk")
end
-- Where you are and what is happening tint the light. It fades over about a second and a half, never jumps.
local C=require(Shared:WaitForChild("Config"))
local mapModule=Shared:FindFirstChild("MapExpansionPolicy")
local Map=if mapModule then require(mapModule) else nil
local base={sat=grade.Saturation or 0,con=grade.Contrast or 0}
local now={tint=Color3.new(1,1,1),air=Color3.new(1,1,1),mix=0,haze=0,sat=0,con=0,exp=0}
local day={tint=Color3.new(1,1,1),air=Color3.new(1,1,1),decay=Color3.new(1,1,1),haze=0,exp=0}
local function times(a,b) return Color3.new(a.R*b.R,a.G*b.G,a.B*b.B) end
local moonlight=0
local function tell(id) if player:GetAttribute("SkyEvent")~=id then player:SetAttribute("SkyEvent",id) end end
-- The server's event folder says what is on. Times come with it, so joining halfway looks the same as being there from the start.
local function readEvent(server)
    local state=Net:FindFirstChild("WorldEventState")
    -- Like WeatherPresentation: trust the schedule only with the server's
    -- commit marker, not halfway-replicated metadata or preview attributes.
    local scheduled=Events.at(server)
    local id=if state and scheduled.event and state:GetAttribute("ActiveCycle")==scheduled.cycle then scheduled.event.id else ""
    event.look=Mood.Events[id]
    event.k=if event.look then Mood.eventStrength(id,server,scheduled.startTime,scheduled.endTime,moonlight) else 0
    local power=math.floor(event.k*50+.5)/50
    if player:GetAttribute("SkyPower")~=power then player:SetAttribute("SkyPower",power) end
    tell(if event.k>0 then id else "")
end
local function skipFlash()
    local cam=workspace.CurrentCamera
    local gui=player:FindFirstChild("PlayerGui")
    return player:GetAttribute("LowFX")==true or player:GetAttribute("SecretObbyActive")==true
        or not cam or cam.CameraType==Enum.CameraType.Scriptable
        or (gui and (gui:FindFirstChild("HatchCinema") or gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading")))
end
local function readWeather(server,zone)
    local id,look,k=Weather.at(server)
    local pick=trial("TestWeather")
    if Weather.Kinds[pick or ""] then id,look,k=pick,Weather.Kinds[pick],1 end
    if Weather.Own[zone or ""] then id,look,k="clear",Weather.Kinds.clear,0 end
    sky.look,sky.k,sky.glow=look,k,if look.storm and not skipFlash() then Weather.glow(server,k>=1) else 0
    local function put(name,value) if player:GetAttribute(name)~=value then player:SetAttribute(name,value) end end
    put("Weather",id)
    put("WeatherPower",math.floor(k*20+.5)/20)
    put("Rain",math.floor(look.rain*k*20+.5)/20)
    put("Cloudy",math.floor(look.cloud*k*20+.5)/20)
    put("Windy",math.floor(look.wind*k*20+.5)/20)
end
local function readDay()
    day.tint,day.air,day.decay,day.haze,day.exp=grade.TintColor,air.Color,air.Decay,air.Haze,Lighting.ExposureCompensation
end
local function waveClose(x,z,t)
    if x*x+z*z<30^2 or not C.onPath then return false end
    local lane,along,side=C.locate(x,z)
    if side>19 or along>118 then return false end
    local front=C.wave(t,lane)
    return front~=nil and front>along-4 and front-along<34
end
local function aim(t)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local x,z=if root then root.Position.X else 0,if root then root.Position.Z else 0
    local zone=if Map then Map.visualZone(x,z) else nil
    local place=Mood.Places[Mood.place(zone,if Map and not zone then Map.hubDistrict(x,z) else nil)]
    local _,ducks=(player:GetAttribute("Flock") or ""):gsub("%d+","")
    local moment=Mood.moment({
        wave=root~=nil and not zone and waveClose(x,z,t),trial=player:GetAttribute("SecretObbyActive")==true,
        glade=player:GetAttribute("GladeIn")==true,bright=(Net:GetAttribute("Bright") or 0)>t,ducks=ducks,
    })
    return place,if moment then Mood.Moments[moment] else nil,moment
end
local function mood(t,dt)
    local place,extra,name=aim(t)
    if player:GetAttribute("SkyMoment")~=(name or "") then player:SetAttribute("SkyMoment",name or "") end
    local k=1-math.exp(-dt/.6)
    now.tint=now.tint:Lerp(if extra then times(hex(place.tint),hex(extra.tint)) else hex(place.tint),k)
    now.air=now.air:Lerp(hex(place.air),k)
    now.mix+=(place.mix-now.mix)*k
    now.haze+=(place.haze-now.haze)*k
    for _,key in ipairs({"sat","con","exp"}) do now[key]+=(place[key]+(if extra then extra[key] else 0)-now[key])*k end
    grade.TintColor=times(day.tint,now.tint)
    grade.Saturation,grade.Contrast=base.sat+now.sat,base.con+now.con
    -- A place's bright daytime air would turn the night milky, so it counts for less under the moon.
    local mix=now.mix*(1-.6*moonlight)
    air.Color=day.air:Lerp(now.air,mix)
    air.Decay=day.decay:Lerp(now.air,mix*.6)
    air.Haze=day.haze+now.haze*(1-.4*moonlight)
    Lighting.ExposureCompensation=day.exp+now.exp
    if nightAir and moonlight>0 then
        local tone=hex(nightAir)
        air.Color,air.Decay=air.Color:Lerp(tone,.7*moonlight),air.Decay:Lerp(tone,.7*moonlight)
    end
    air.Density=density+sky.k*sky.look.fog*.2
    if sky.k>0 then
        local w,dark=sky.look,1-.72*moonlight
        local tone=hex(w.air)
        tone=Color3.new(tone.R*dark,tone.G*dark,tone.B*dark)
        grade.TintColor=grade.TintColor:Lerp(times(grade.TintColor,hex(w.tint)),sky.k)
        air.Color=air.Color:Lerp(tone,sky.k*(.25+.5*w.cloud))
        air.Decay=air.Decay:Lerp(tone,sky.k*(.25+.5*w.cloud))
        air.Haze+=sky.k*(w.fog*2.4+w.cloud*.4)
        -- Dark clouds by day. The night is dark enough already.
        Lighting.ExposureCompensation-=sky.k*w.dark*.55*(1-.85*moonlight)
        -- Lightning far out at sea: the whole sky swells a little, once. Never with Light effects.
        Lighting.ExposureCompensation+=if skipFlash() then 0 else sky.glow*.36
    end
    local e,k2=event.look,event.k
    if e and k2>0 then
        grade.TintColor=grade.TintColor:Lerp(times(grade.TintColor,hex(e.tint)),k2)
        grade.Saturation+=e.sat*k2
        grade.Contrast+=e.con*k2
        air.Color=air.Color:Lerp(hex(e.air),e.mix*k2)
        air.Decay=air.Decay:Lerp(hex(e.air),e.mix*k2*.7)
        air.Haze+=e.haze*k2
        Lighting.ExposureCompensation+=e.exp*k2
    end
end
local nextSun=0
local evening,lastZone=nil,nil
while live do
    local server=workspace:GetServerTimeNow()
    local t=server-epoch
    local low=player:GetAttribute("LowFX")==true
    -- A world with its own evening sky switches as you arrive, while the portal still covers the view.
    local zone=player:GetAttribute("MapZone")
    if zone~=lastZone then lastZone,nextSun=zone,0 end
    local own=Mood.Places[zone or ""]
    own=own and own.twilight
    if own~=evening then evening,nextSun=own,0 end
    local second,racing=Clock.at(server)
    if type(trial("TestTime"))=="number" then second,racing=trial("TestTime"),false end
    readWeather(server,player:GetAttribute("MapZone"))
    nightAir=if evening then nil else (Mood.Nights[zone or ""] or {}).air
    -- Events fade in small steps even when the sun itself moves rarely.
    if not evening then readEvent(server) end
    if t>=nextSun or nextSun-t>20 or trial("TestTime")~=nil then
        moonlight=if evening then 0 else Day.moonlight(second)
        if evening then event.look,event.k=nil,0 player:SetAttribute("SkyPower",0) tell("") end
        local dusk=blend(second,evening,Mood.Nights[zone or ""])
        readDay()
        -- In an eclipse the lanterns and the fireflies think it is evening.
        if event.look and player:GetAttribute("SkyEvent")=="eclipse" then dusk=math.max(dusk,event.k) end
        dusk=math.max(dusk,sky.k*math.max(sky.look.dark,sky.look.fog*.75)) -- lamps come on in a storm, heavy rain and fog
        player:SetAttribute("Dusk",math.floor(dusk*100+.5)/100)
        player:SetAttribute("Moonlight",math.floor(moonlight*50+.5)/50)
        -- Moving the sun makes the engine redo its shadows. Small steps look smooth; Light effects has no shadows and steps rarely.
        nextSun=t+(if racing then (if low then .5 else .1) elseif low and (event.k<=0 or event.k>=1) then 4 else .5)
    end
    -- Color and haze are cheap, and small steps keep the fade smooth.
    local step=if low and sky.glow<=0 then .5 else .1
    mood(t,step)
    task.wait(step)
end
