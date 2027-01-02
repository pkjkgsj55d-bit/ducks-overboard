-- Silent local rain, snow, embers, mist and distant lightning. Sky owns lighting and publishes cosmetic weather only.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local mapModule=Shared:FindFirstChild("MapExpansionPolicy")
local Map=if mapModule then require(mapModule) else nil
local W=require(Shared:WaitForChild("Weather"))
local Config=require(Shared:WaitForChild("Config"))
local V,C=Vector3.new,CFrame.new
local hex=Color3.fromHex
local folder=Instance.new("Folder")
folder.Name="Local weather"
local function quiet(p)
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    return p
end
local above=quiet(Instance.new("Part"))
above.Name,above.Size,above.Transparency="Cloud",V(36,1,36),1
above.Parent=folder
local fall=Instance.new("ParticleEmitter")
fall.Name="Falling"
fall.EmissionDirection,fall.Enabled,fall.Rate=Enum.NormalId.Bottom,false,0
fall.Texture="rbxasset://textures/particles/smoke_main.dds"
fall.Parent=above
local looks={
    rain={color="DCEBFA",size=.95,squash=3,life=.62,speed=62,spread=2,clear=.12,light=.3,rate=420,low=130},
    snow={color="FFFFFF",size=.34,squash=0,life=7,speed=5,spread=24,clear=.1,light=.35,rate=26,low=7},
    -- Slow banks of mist over the water, and petals carried by the wind.
    mist={color="F4FAFF",size=15,squash=0,life=9,speed=.8,spread=180,clear=.93,light=.8,rate=4,low=2},
    fog={color="E8EFF5",size=19,squash=0,life=9,speed=.8,spread=180,clear=.89,light=.8,rate=7,low=3},
    breeze={color="FFC4D6",size=.3,squash=.6,life=6,speed=3,spread=50,clear=.05,light=.7,rate=14,low=5},
    embers={color="FFB066",size=.22,squash=0,life=7,speed=4,spread=40,clear=.15,light=0,rate=10,low=3},
}
local shown=nil
local function dress(name)
    if shown==name then return end
    shown=name
    local l=looks[name]
    fall.Color=ColorSequence.new(hex(l.color))
    fall.Size,fall.Squash=NumberSequence.new(l.size),NumberSequence.new(l.squash)
    fall.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.12,l.clear),NumberSequenceKeypoint.new(.85,l.clear),NumberSequenceKeypoint.new(1,1)})
    fall.Lifetime,fall.Speed=NumberRange.new(l.life*.85,l.life),NumberRange.new(l.speed*.9,l.speed)
    fall.SpreadAngle=Vector2.new(l.spread,l.spread)
    fall.LightInfluence,fall.LightEmission=l.light,if name=="embers" then .8 else .1
    fall.Orientation=if name=="rain" then Enum.ParticleOrientation.FacingCameraWorldUp else Enum.ParticleOrientation.FacingCamera
end
-- Long falling streaks close to you. Roblox thins out particles on low graphics, but never these.
local streaks,places={},{}
for i=1,44 do
    local p=quiet(Instance.new("Part"))
    p.Name,p.Material,p.Color,p.Size,p.Transparency="Rain streak",Enum.Material.SmoothPlastic,hex("EAF4FF"),V(.05,3.4,.05),.45
    p.Parent=folder
    streaks[i],places[i]=p,C(0,-60,0)
end
local streaming=false
local function pour(eye,ahead,now,share,wind,low)
    if share<=0 and not streaming then return end
    streaming=share>0
    local many=math.min(if low then 14 else #streaks,math.ceil(#streaks*math.min(1,.35+.65*share)))
    for i=1,#streaks do
        if share<=0 or i>many then places[i]=C(0,-60,0) streaks[i].Transparency=1
        else
            streaks[i].Transparency=.45
            -- Each streak falls again and again, in a new spot every time.
            local run=(now%10000)*2.1+i*.618034
            local lap=math.floor(run)
            local a,far=(lap*7+i)*2.399963,5+25*((lap*.7548+i*.5698)%1)
            local drop=1-(run-lap)
            places[i]=C(eye.X+ahead.X+math.cos(a)*far+wind*2*(1-drop),eye.Y-12+30*drop,eye.Z+ahead.Z+math.sin(a)*far)*CFrame.Angles(0,0,wind*.07)
        end
    end
    workspace:BulkMoveTo(streaks,places,Enum.BulkMoveMode.FireCFrameChanged)
end
-- Rings where drops land, on the sea and on the decks around you.
local rings={}
for i=1,26 do
    local p=quiet(Instance.new("Part"))
    p.Name,p.Shape,p.Material="Ripple ring",Enum.PartType.Cylinder,Enum.Material.SmoothPlastic
    p.Color,p.Transparency,p.Size=hex("E6FAFF"),1,V(.04,.3,.3)
    p.Parent=folder
    rings[i]={part=p,born=-9,at=V(0,-50,0),life=.8+.05*(i%5)}
end
-- A forked bolt ahead of the camera, left and right in turn so the goal panel never covers it, fading over half a second.
-- Near enough that the lowest graphics setting still draws it.
local bolt={}
for i=1,7 do
    local p=quiet(Instance.new("Part"))
    p.Name,p.Material,p.Color,p.Transparency="Lightning",Enum.Material.Neon,hex("F2F4FF"),1
    p.Parent=folder
    bolt[i]=p
end
local random=Random.new()
local function strike(n,from,look)
    local a=math.atan2(look.Z,look.X)+(if n%2==0 then 1 else -1)*(.25+.3*((n*.6180339)%1))
    local base=V(from.X+math.cos(a)*150,0,from.Z+math.sin(a)*150)
    local at,y=base+V(0,112,0),112
    for i,p in ipairs(bolt) do
        local start=if i==6 then bolt[2].Position else at
        y=if i>5 then start.Y-15 else y-21
        local to=V(start.X+random:NextNumber(-9,9)+(if i>5 then 12 else 0),y,start.Z+random:NextNumber(-9,9))
        p.Size=V(if i>5 then .8 else 1.5,if i>5 then .8 else 1.5,(to-start).Magnitude)
        p.CFrame=CFrame.lookAt((start+to)/2,to)
        at=if i<=5 then to else at
    end
end
local covered,nextRoof,nextRing=false,0,1
local lastStrike,drawnStrike=nil,nil
local since,ringDue=0,0
local beat=Run.Heartbeat:Connect(function(dt)
    since+=dt
    if since<1/20 then return end
    local step=math.min(since,.25)
    since=0
    local camera=workspace.CurrentCamera
    local zone=player:GetAttribute("MapZone")
    local own=W.Own[zone or ""]
    local gui=player:FindFirstChild("PlayerGui")
    local character=player.Character
    local body=character and character:FindFirstChildOfClass("Humanoid")
    local hidden=not body or body.Health<=0 or player:GetAttribute("SecretObbyActive")==true or camera==nil or (camera and camera.CameraType==Enum.CameraType.Scriptable)
        or (gui and (gui:FindFirstChild("HatchCinema") or gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading")))
    local rain=if own or hidden then 0 else player:GetAttribute("Rain") or 0
    local wind=if own or hidden then 0 else player:GetAttribute("Windy") or 0
    local low=player:GetAttribute("LowFX")==true
    local name=if hidden then nil elseif own then own elseif rain>0 then "rain" elseif looks[player:GetAttribute("Weather") or ""] then player:GetAttribute("Weather") else nil
    if hidden or (not name and wind<=0 and rain<=0) then
        fall.Enabled=false
        if folder.Parent then folder.Parent=nil end
        streaming=false
        lastStrike,drawnStrike=nil,nil
        for _,p in ipairs(streaks) do p.Transparency=1 end
        for _,p in ipairs(bolt) do p.Transparency=1 end
        for _,r in ipairs(rings) do r.on=false; r.born=-9; r.part.Transparency=1 end
        return
    end
    if folder.Parent~=workspace then folder.Parent=workspace nextRoof=0 end
    local now=workspace:GetServerTimeNow()
    local eye=if camera then camera.CFrame.Position else V(0,20,0)
    -- No rain under a roof. One short look up, twice a second.
    if name and (now>=nextRoof or nextRoof-now>1) then
        nextRoof=now+.5
        local skip=RaycastParams.new()
        skip.FilterType=Enum.RaycastFilterType.Exclude
        skip.FilterDescendantsInstances={folder,player.Character}
        covered=workspace:Raycast(eye,V(0,40,0),skip)~=nil
    end
    if name then
        dress(name)
        local l=looks[name]
        -- In front of you, where you are looking, so no drop is wasted behind your back.
        local look=camera.CFrame.LookVector
        local flat=V(look.X,0,look.Z)
        flat=if flat.Magnitude>.05 then flat.Unit else V(0,0,0)
        above.CFrame=C(eye+flat*13+V(0,if name=="rain" then 22 elseif name=="mist" or name=="fog" then 0 else 15,0))
        fall.Acceleration=if name=="breeze" then V(3.2,0,1.4) else V(wind*9,0,wind*4)
        fall.Rate=math.floor((if low then l.low else l.rate)*(if name=="rain" then rain elseif own then 1 else player:GetAttribute("WeatherPower") or 1)+.5)
        fall.Enabled=not covered or name~="rain"
    elseif fall.Enabled then fall.Enabled=false end
    pour(eye,if camera then camera.CFrame.LookVector*18 else V(0,0,0),now,if covered then 0 else rain,wind,low)
    -- Rings on the sea near you, only where there is sea.
    local sea=(zone==nil or zone=="starter" or zone=="outer")
    ringDue+=if sea then rain*step*(if low then 8 else 18) else 0
    while ringDue>=1 do
        ringDue-=1
        local r=rings[nextRing]
        nextRing=nextRing%#rings+1
        local a,far=random:NextNumber(0,2*math.pi),random:NextNumber(5,34)
        local x,z=eye.X+math.cos(a)*far,eye.Z+math.sin(a)*far
        -- Only on open water, never on decks, pickups or wave geometry.
        if not (Map and Map.onWalkable(zone or "starter",x,z)) then r.at,r.born=V(x,Config.Sea+.09,z),now end
    end
    for _,r in ipairs(rings) do
        local k=(now-r.born)/r.life
        if k>=0 and k<1 then
            local wide=.3+2*k
            r.part.Size=V(.04,wide,wide)
            r.part.CFrame=C(r.at)*CFrame.Angles(0,0,math.pi/2)
            r.part.Transparency=.35+.65*k
            r.on=true
        elseif r.on then r.on=false r.part.Transparency=1 end
    end
    -- Lightning far away, then thunder that takes its time.
    local n,age=nil,nil
    if player:GetAttribute("Weather")=="storm" and not hidden then n,age=W.strike(now,(player:GetAttribute("Cloudy") or 0)>=1) end
    if n and age<.55 and (n~=lastStrike or low) then
        lastStrike=n
        if low then
            drawnStrike=nil
            for _,p in ipairs(bolt) do p.Transparency=1 end
        elseif age<.15 then strike(n,eye,camera.CFrame.LookVector) drawnStrike=n end
    end
    -- Never show an unplaced or skipped bolt. A player who just switched out
    -- of LowFX should wait for the next strike, not get a mid-flash surprise.
    local lit=if not low and n and n==drawnStrike and age<.55 then .12+.88*(age/.55)^2 else 1
    if bolt[1].Transparency~=lit then for _,p in ipairs(bolt) do p.Transparency=lit end end
end)
script.Destroying:Connect(function()
    beat:Disconnect()
    folder:Destroy()
end)
