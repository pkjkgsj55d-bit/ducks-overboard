-- Sea and wind sounds, and gentle movement for palms, boats, buoys and ripples. Local and cosmetic.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local C=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local Net=Rep:WaitForChild("Dock")
local A=CFrame.Angles
local sin,cos=math.sin,math.cos

-- Sounds that ship with Roblox, slowed and softened. No uploaded audio.
local folder,lapping,wind=nil,nil,nil
local roars={}
local function loop(parent,file,speed,low,high)
    local s=Instance.new("Sound")
    s.SoundId="rbxasset://sounds/"..file
    s.Looped,s.PlaybackSpeed,s.Volume=true,speed,0
    local eq=Instance.new("EqualizerSoundEffect")
    eq.LowGain,eq.MidGain,eq.HighGain=low,-4,high
    eq.Parent=s
    s.Parent=parent
    s:Play()
    return s
end
local function startAudio()
    if folder then return end
    folder=Instance.new("Folder")
    folder.Name="Ambience"
    folder.Parent=workspace
    lapping=loop(folder,"action_swim.mp3",.42,2,-16)
    wind=loop(folder,"action_falling.mp3",.34,3,-22)
    -- Each breaker carries its own roar, so players can hear one coming.
    for i=1,#C.Lanes do
        local p=Instance.new("Part")
        p.Name="Breaker sound"
        p.Size=Vector3.new(1,1,1)
        p.Transparency=1
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Parent=folder
        local s=loop(p,"action_falling.mp3",.62,6,-14)
        s.RollOffMode=Enum.RollOffMode.InverseTapered
        s.RollOffMinDistance,s.RollOffMaxDistance=14,95
        roars[i]={part=p,sound=s}
    end
end
local function stopAudio()
    local function stop(s)
        if s then pcall(function() s.Volume=0;s:Stop() end) end
    end
    stop(lapping);stop(wind)
    for _,r in ipairs(roars) do stop(r.sound) end
    if folder then pcall(function() folder:Destroy() end) end
    folder,lapping,wind=nil,nil,nil
    table.clear(roars)
end
local function soundscape(t)
    local on=if player:GetAttribute("SoundOff")==true then 0 else 1
    -- Slow swells at different speeds never quite repeat.
    lapping.Volume=on*(.085+.035*sin(t*.42)+.02*sin(t*.97+1))
    wind.Volume=on*(.05+.022*sin(t*.23+2)+.012*sin(t*.61))
    for i,r in ipairs(roars) do
        local distance=C.wave(t,i)
        if distance then
            local lane=C.Lanes[i]
            r.part.CFrame=CFrame.new(lane.x*distance,C.Floor+1,lane.z*distance)
            r.sound.Volume=on*.55*math.clamp((115-distance)/12,0,1)
        else
            r.sound.Volume=0
        end
    end
end

-- Moving pieces: each keeps its built position and swings around a shared pivot.
local pieces,frames,movers={},{},{}
local originals={}
local function cosmetic(part)
    return part:IsA("BasePart") and part.CanCollide~=true and part.CanQuery~=true and part.CanTouch~=true
end
local function add(part,mover)
    if originals[part] or not cosmetic(part) then return end
    originals[part]=part.CFrame
    table.insert(pieces,part)
    table.insert(frames,part.CFrame)
    table.insert(movers,{pivot=mover,rest=mover.at:Inverse()*part.CFrame})
end
local function named(part,...)
    for _,name in ipairs({...}) do
        if part.Name:match("^"..name.."_%d+$") then return true end
    end
    return false
end
local pivots={}
local function pivot(at,kind,phase,parent,strength)
    local p={at=at,kind=kind,phase=phase,now=at,parent=parent,strength=strength or 1}
    table.insert(pivots,p)
    return p
end
local function collect(harbor)
    local sea=harbor:FindFirstChild("OpenSea")
    local boats,buoys={},{}
    for i=1,#C.Lanes do
        -- Same spots as tools/world.py: a boat at 130 studs and a buoy at 65 on each diagonal.
        local a=(i-.5)*math.pi/2
        local b=a+.24
        boats[i]=pivot(CFrame.new(sin(b)*130,3,-cos(b)*130)*A(0,-b,0),"boat",i*1.9)
        buoys[i]=pivot(CFrame.new(sin(a)*65,3,-cos(a)*65),"buoy",i*2.3)
    end
    local function nearest(list,at)
        local best,far=nil,24
        for _,p in ipairs(list) do
            local d=((p.at.Position-at)*Vector3.new(1,0,1)).Magnitude
            if d<far then best,far=p,d end
        end
        return best
    end
    for i,part in ipairs(if sea then sea:GetChildren() else {}) do
        if cosmetic(part) then
            if named(part,"Keel","Hull","Deck","Spar","Sail","Burgee") then
                local p=nearest(boats,part.Position)
                if p then add(part,p) end
            elseif named(part,"Buoy","Band","Cap","Pole","Light") then
                local p=nearest(buoys,part.Position)
                if p then add(part,p) end
            elseif named(part,"Ripple") then
                add(part,pivot(part.CFrame,"ripple",i*.83))
            end
        end
    end
    for index,lane in ipairs(C.Lanes) do
        local route=harbor:FindFirstChild(lane.name)
        if not route then continue end
        -- Palm fronds swing from the crown, which is where each frond begins.
        local fronds,crown={},Vector3.zero
        for _,part in ipairs(route:GetChildren()) do
            if cosmetic(part) and named(part,"Frond","Leaf") then table.insert(fronds,part) end
        end
        for _,part in ipairs(fronds) do crown+=part.Position/#fronds end
        -- The whole palm leans with the wind from its foot, and the fronds ride along on top.
        local foot,low=nil,math.huge
        for _,part in ipairs(route:GetChildren()) do
            if cosmetic(part) and named(part,"Bark") and part.Position.Y<low then foot,low=part,part.Position.Y end
        end
        local trunk=if foot then pivot(CFrame.new(foot.Position.X,C.Floor,foot.Position.Z),"trunk",index*1.3) else nil
        for _,part in ipairs(route:GetChildren()) do
            if cosmetic(part) then
                if trunk and named(part,"Bark","Coconut") then add(part,trunk) end
                if named(part,"ParasolPole") then
                    local shade=pivot(CFrame.new(part.Position.X,C.Floor,part.Position.Z),"parasol",index*2.1)
                    for _,top in ipairs(route:GetChildren()) do
                        if cosmetic(top) and named(top,"Parasol","ParasolPole") then add(top,shade) end
                    end
                end
            end
        end
        for i,part in ipairs(fronds) do
            local out=(part.Position-crown)*Vector3.new(1,0,1)
            local facing=if out.Magnitude>.1 then CFrame.lookAt(crown,crown+out) else CFrame.new(crown)
            add(part,pivot(facing,"frond",index*1.3+math.floor((i-1)/2)*.55,trunk))
        end
    end
end
-- Any map, now or later: a part or model with a number attribute "Sway" (1 is normal) leans in the wind from its base.
local function plant(thing)
    local strength=thing:GetAttribute("Sway")
    if type(strength)~="number" or strength~=strength or math.abs(strength)==math.huge then return end
    local parts={}
    if thing:IsA("BasePart") then
        if cosmetic(thing) and not originals[thing] then parts={thing} end
    else
        for _,p in ipairs(thing:GetDescendants()) do
            if cosmetic(p) and not originals[p] then table.insert(parts,p) end
        end
    end
    if #parts==0 then return end
    local middle,bottom=Vector3.zero,math.huge
    for _,p in ipairs(parts) do
        middle+=p.Position/#parts
        bottom=math.min(bottom,p.Position.Y-p.Size.Y/2)
    end
    local at=pivot(CFrame.new(middle.X,bottom,middle.Z),"plant",middle.X*.05+middle.Z*.08,nil,math.clamp(strength,0,3))
    for _,p in ipairs(parts) do add(p,at) end
end
local harbor=nil
local dirty=true
local function sway(t)
    local gust=.65+.35*sin(t*.37)+.2*sin(t*.83+1)
    for _,p in ipairs(pivots) do
        local f=t+p.phase
        if p.kind=="boat" then
            p.now=p.at*CFrame.new(0,.28*sin(f*.8),0)*A(.035*sin(f*.7),0,.05*sin(f*.55+1))
        elseif p.kind=="buoy" then
            p.now=p.at*CFrame.new(0,.3*sin(f*1.1),0)*A(.10*sin(f*.9),0,.10*cos(f*.75))
        elseif p.kind=="ripple" then
            p.now=p.at*CFrame.new(1.6*sin(f*.3),.02*sin(f*.9),.5*sin(f*.45))
        elseif p.kind=="trunk" then
            p.now=p.at*A(.014*sin(f*.8)*gust,0,(.012+.016*sin(f*.65))*gust)
        elseif p.kind=="parasol" then
            p.now=p.at*A(.018*sin(f*1.1)*gust,0,.02*sin(f*.9)*gust)
        elseif p.kind=="plant" then
            p.now=p.at*A(.045*sin(f*1.2)*gust*p.strength,0,(.02+.04*sin(f*.9))*gust*p.strength)
        else
            -- Fronds flutter fast in a gust and droop slowly between them.
            local at=if p.parent then p.parent.now*p.parent.at:Inverse()*p.at else p.at
            p.now=at*A((.08*sin(f*1.4)+.045*sin(f*2.6)+.02*sin(f*5.3))*gust,.03*sin(f*1.9)*gust,.045*sin(f*1.1)*gust)
        end
    end
    for i,m in ipairs(movers) do
        local part=pieces[i]
        -- A stream-out/deferred ancestry event must never reach BulkMoveTo.
        if not part:IsDescendantOf(harbor) or not cosmetic(part) then dirty=true;return end
        frames[i]=m.pivot.now*m.rest
    end
    if #pieces>0 then workspace:BulkMoveTo(pieces,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end
local function restoreMotion()
    for part,cf in pairs(originals) do
        -- Detached live wrappers retain their authored pose on later arrival.
        pcall(function() if cosmetic(part) then part.CFrame=cf end end)
    end
    table.clear(originals);table.clear(pieces);table.clear(frames)
    table.clear(movers);table.clear(pivots)
end
local function signature(root)
    -- Only relevant models, named decorative pieces and explicit Sway plants
    -- are observed. Unrelated streamed geometry never rebuilds motion.
    local result={}
    local function group(model,sea)
        if not model then return end
        result[model]=true
        for _,part in ipairs(model:GetChildren()) do
            if cosmetic(part) and (if sea then named(part,"Keel","Hull","Deck","Spar","Sail","Burgee","Buoy","Band","Cap","Pole","Light","Ripple")
                else named(part,"Frond","Leaf","Bark","Coconut","Parasol","ParasolPole")) then result[part]=model.Name.."|"..part.Name end
        end
    end
    group(root:FindFirstChild("OpenSea"),true)
    for _,lane in ipairs(C.Lanes) do group(root:FindFirstChild(lane.name),false) end
    for _,thing in ipairs(root:GetDescendants()) do
        local strength=thing:GetAttribute("Sway")
        if type(strength)=="number" and strength==strength and math.abs(strength)<math.huge then
            if thing:IsA("BasePart") then
                -- A tagged part can become authoritative between snapshots.
                -- Its eligibility must be part of the signature, otherwise
                -- the stale guard repeats forever and stalls every other prop.
                if cosmetic(thing) then
                    result[thing]=tostring(result[thing] or "").."|Sway:"..tostring(strength)
                end
            else
                result[thing]=strength
                for _,part in ipairs(thing:GetDescendants()) do
                    if cosmetic(part) and result[part]==nil then result[part]=thing end
                end
            end
        end
    end
    return result
end
local observed={}
local function reconcile()
    if not harbor then return end
    local current=signature(harbor)
    local changed=false
    for object,value in pairs(current) do if observed[object]~=value then changed=true;break end end
    if not changed then for object in pairs(observed) do if current[object]==nil then changed=true;break end end end
    dirty=false
    if not changed then return end
    restoreMotion()
    observed=current
    collect(harbor)
    for _,thing in ipairs(harbor:GetDescendants()) do plant(thing) end
end
local added,removing
local stopped=false
local moving,heard,scan=0,0,0
local function activeRoot()
    local zone=player:GetAttribute("MapZone")
    local epoch=Net:GetAttribute("Epoch")
    if (zone~=nil and zone~="starter" and zone~="outer") or type(epoch)~="number" or epoch~=epoch or math.abs(epoch)==math.huge then return nil end
    return workspace:FindFirstChild("Harbor"),epoch
end
local function clearRoot()
    if added then added:Disconnect();added=nil end
    if removing then removing:Disconnect();removing=nil end
    restoreMotion()
    table.clear(observed)
    stopAudio()
    moving,heard,scan=0,0,0
end
local function refreshRoot()
    local found,epoch=activeRoot()
    if found~=harbor then
        clearRoot()
        harbor=found
        dirty=true
        if harbor then
            added=harbor.DescendantAdded:Connect(function() dirty=true end)
            removing=harbor.DescendantRemoving:Connect(function() dirty=true end)
        end
    end
    if harbor and (not folder or folder.Parent~=workspace) then
        stopAudio();startAudio();heard=0
    end
    return epoch
end
local zone=player:GetAttributeChangedSignal("MapZone"):Connect(function()
    if not stopped then refreshRoot() end
end)
local heartbeat=Run.Heartbeat:Connect(function(dt)
    if stopped then return end
    local epoch=refreshRoot()
    if not harbor then return end
    scan+=dt
    if dirty or scan>=.5 then
        scan=0
        reconcile()
    end
    local t=workspace:GetServerTimeNow()-epoch
    heard+=dt
    if heard>=.1 then
        heard=0
        soundscape(t)
    end
    if player:GetAttribute("LowFX")==true then moving=0;return end
    moving+=dt
    if moving>=1/24 then
        moving%=1/24
        sway(t)
    end
end)
script.Destroying:Connect(function()
    if stopped then return end
    stopped=true
    zone:Disconnect();heartbeat:Disconnect()
    clearRoot();harbor=nil
end)
refreshRoot()
