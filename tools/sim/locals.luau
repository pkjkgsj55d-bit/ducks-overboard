-- One animal per world: on real ground, out of the way, talks when tapped, and says only true things about the game.
VERBOSE=false
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
for _,n in ipairs({"MapExpansionPolicy","Main1HazardRules","JumpProgressionPolicy","OuterRescueRoute","StormglassRescueRoute"}) do
    if not shared:FindFirstChild(n) then local m=make("Folder");m.Name=n;m.Parent=shared;data[m].mod=n end
end
runScript("MapExpansion",{})
for _=1,80 do step(1/30) end
local hub=Instance.new("Model");hub.Name="GuideTestAuthoredHub";hub.Parent=workspace
for _,a in ipairs(HARBOR) do
    if a[1]=="MainSpawnHub" then
        local o=Instance.new(a[3]);o.Name=a[2];o.Size=Vector3.new(unpack(a[4]));local f=a[5]
        o.CFrame=CFrame.fromMatrix(Vector3.new(f[1],f[2],f[3]),Vector3.new(f[4],f[7],f[10]),Vector3.new(f[5],f[8],f[11]),Vector3.new(f[6],f[9],f[12]))
        if a[3]=="Part" then o.Shape=Enum.PartType[a[8]] end
        o.Transparency=a[9];o.CanCollide=a[10];o.CanQuery=a[11];o.CanTouch=a[12];o.Anchored=a[13];o.Parent=hub
    end
end
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local S=assert(loadstring(SRC.Secrets))()
local L=assert(loadstring(SRC.Locals))()(S)
local p=addPlayer("P",1100,620,2)
runScript("OuterLife",{player=p})
if SRC.CaptainsCove then runScript("CaptainsCove",{player=p}) end
local gone=signal()
local f=assert(loadstring(SRC.LocalsClient)) setfenv(f,envFor({player=p},"LocalsClient",{Parent=make("Folder"),Destroying=gone})) context={player=p} f() context=nil
local r=p.Character.HumanoidRootPart
local function go(s) for _=1,math.ceil(s*30) do step(1/30) end end
local build,pings=Instance.new,0 Instance.new=function(c,...) if c=="Sound" then pings+=1 end return build(c,...) end

for _,zone in ipairs({"starter","outer","stormglass","embervault","aurora"}) do
    local info=L[zone] check(info,"nobody lives in "..zone)
    for a=0,7 do
        local x,z=info.x+3*math.cos(a*math.pi/4),info.z+3*math.sin(a*math.pi/4)
        check(if zone=="starter" then M.onStarter(x,z) else M.onWalkable(zone,x,z),info.name.." hangs over the edge")
    end
    local actualSupport=false
    local supports=if zone=="starter" then hub else workspace.MapExpansionPreview:FindFirstChild(zone)
    check(supports,"actual zone geometry missing")
    for _,o in ipairs(supports:GetDescendants()) do
        if o:IsA("Part") and o.Shape==Enum.PartType.Cylinder and o.CanCollide and o.CanQuery then
            local r=o.Size.Y/2
            local top=o.Position.Y+o.Size.X/2
            if math.abs(top-6)<.15 and math.sqrt((o.Position.X-info.x)^2+(o.Position.Z-info.z)^2)+4<r then actualSupport=true end
        end
    end
    check(actualSupport,info.name.." lacks actual generated dry footprint")
    for _,b in ipairs(S.List) do check(b.zone~=zone or (b.x-info.x)^2+(b.z-info.z)^2>64,info.name.." sits on a bottle") end
    for _,line in ipairs(info.says) do
        check(#line<=100,"too long for the bubble: "..line)
        if line:find("hidden in") then
            local n=line:match("^(%d+) bottles are hidden") or (line:match("^One bottle is hidden") and "1")
            check(tonumber(n)==S.size(zone),info.name.." counts the bottles wrong")
        end
    end
    p:SetAttribute("MapZone",zone) r.CFrame=CFrame.new(info.x+400,9,info.z) go(.3) check(not workspace:FindFirstChild("Locals"),"drawn from far away")
    r.CFrame=CFrame.new(info.x+60,9,info.z) go(.3)
    local g=workspace:FindFirstChild("Locals") check(g,"no "..info.name)
    local parts,tap,words={},nil,nil
    for _,q in ipairs(g:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts,q) elseif q:IsA("ClickDetector") then tap=q elseif q:IsA("TextLabel") then words=q end end
    check(#parts<=50,"too many parts") check(not words.Visible,"bubble shouts across the map")
    for _,q in ipairs(parts) do
        local v=q.CFrame.Position
        check(q.Anchored and not q.CanCollide and not q.CanTouch,"can be bumped into")
        check((v.X-info.x)^2+(v.Z-info.z)^2<36 and v.Y>6 and v.Y<14,info.name.." is in pieces")
    end
    r.CFrame=CFrame.new(info.x+9,9,info.z+2) go(1)
    check(words.Visible and words.Text:find("Tap me",1,true),"no hint to tap")
    -- Actual authored expanded static geometry and currently rendered nature
    -- must leave the guide clear, including animated part extents.
    local function ext(q)
        local s,c=q.Size,q.CFrame
        return (math.abs(c.r[1])*s.X+math.abs(c.r[2])*s.Y+math.abs(c.r[3])*s.Z)/2,
            (math.abs(c.r[4])*s.X+math.abs(c.r[5])*s.Y+math.abs(c.r[6])*s.Z)/2,
            (math.abs(c.r[7])*s.X+math.abs(c.r[8])*s.Y+math.abs(c.r[9])*s.Z)/2
    end
    local gap=math.huge
    for phase=1,4 do
        go(.75)
        local radius=0
        for _,q in ipairs(parts) do
            local v=q.Position;local hx,_,hz=ext(q)
            radius=math.max(radius,math.sqrt((v.X-info.x)^2+(v.Z-info.z)^2)+math.sqrt(hx*hx+hz*hz))
        end
        local containers={hub,workspace.MapExpansionPreview,workspace.OuterLife}
        local cove=workspace:FindFirstChild("CaptainsCove")
        if cove then table.insert(containers,cove) end
        for _,container in ipairs(containers) do
            for _,q in ipairs(container:GetDescendants()) do
                if q:IsA("BasePart") and q.Transparency<1 then
                    local v,s=q.Position,q.Size;local hx,hy,hz=ext(q)
                    if v.Y+hy>6.75 and v.Y-hy<14 and math.max(s.X,s.Y,s.Z)<40 then
                        local dx=math.max(0,math.abs(v.X-info.x)-hx)
                        local dz=math.max(0,math.abs(v.Z-info.z)-hz)
                        gap=math.min(gap,math.sqrt(dx*dx+dz*dz)-radius)
                    end
                end
            end
        end
    end
    check(gap>.2,"guide overlaps actual art: "..zone.." "..gap)
    print("NPC_ART_CLEARANCE",zone,gap)
    local said={} for i=1,#info.says do tap.MouseClick:Fire(p) tap.MouseClick:Fire(p) go(.8) said[words.Text]=true check(words.Text==info.says[i],"says "..words.Text) end
    go(6.5) check(words.Text:find("Tap me",1,true),"never stops talking")
    if zone=="starter" then
        check(pings==2*#info.says,"one tap, one double note: "..pings)
        p:SetAttribute("SoundOff",true) tap.MouseClick:Fire(p) go(.5) check(pings==2*#info.says,"speaks while muted") check(words.Text~="" and not words.Text:find("Tap me",1,true),"muted players can't read it") p:SetAttribute("SoundOff",false)
        p:SetAttribute("LowFX",true) go(8) local a=parts[1].CFrame.Position go(2) check((parts[1].CFrame.Position-a).Magnitude<1e-6,"moves with Light effects")
        tap.MouseClick:Fire(p) go(.3) check(words.Visible,"silent with Light effects") p:SetAttribute("LowFX",false)
        p:SetAttribute("SecretObbyActive",true) go(.2) check(not workspace:FindFirstChild("Locals"),"shown in the secret course") p:SetAttribute("SecretObbyActive",false)
    end
end
Instance.new=build
gone:Fire() go(.2) check(not workspace:FindFirstChild("Locals"),"left behind")
print("PASS locals")
