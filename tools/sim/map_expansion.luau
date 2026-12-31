-- Strict mocked Roblox execution of actual additive builder and local wave script.
-- No actual renderer, physics, or progression/teleport behavior.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","Main1HazardRules","JumpProgressionPolicy"}) do
    local module=Instance.new("Folder");module.Name=n;module.Parent=Rep.Shared;raw[module].mod=n
end
local function check(ok,why) if not ok then error("MAP EXPANSION SIM FAILED: "..why) end end
runScript("MapExpansion",{})
for _=1,80 do step(1/30) end
local root=workspace:FindFirstChild("MapExpansionPreview")
check(root and root:GetAttribute("PortalsWired")==false and root:GetAttribute("HazardsWired")==false,"disabled flags")
local P=assert(loadstring(SRC.MapExpansionPolicy))()
local expected={}
for _,zone in pairs(P.Zones) do for _,p in ipairs(zone.islands) do expected[p.id]=p end for _,b in ipairs(zone.bridges) do expected[b.id]=b end end
local parts,solids,walks=0,0,0
for _,p in ipairs(root:GetDescendants()) do
    if p:IsA("BasePart") then
        parts+=1
        check(p.Anchored and not p.CanTouch,"anchored non-touch geometry")
        if p.CanCollide then
            solids+=1
            check(p.CanQuery,"solid query")
            if p.Name=="Walkable island" then
                walks+=1
                check(p.Shape==Enum.PartType.Cylinder,"island cylinder")
                check(math.abs(p.Position.Y+p.Size.X/2-6)<.001,"island top")
                local q=expected[p.Parent.Name]
                check(q and p.Position.X==q.x and p.Position.Z==q.z and p.Size.Y==q.r*2 and p.Size.Z==q.r*2,"island exact geometry")
            elseif p.Name=="Walkable bridge" then
                walks+=1
                check(math.abs(p.Position.Y+p.Size.Y/2-6)<.001,"bridge top")
                local q=expected[p.Parent.Name]
                check(q and p.Position.X==q.x and p.Position.Z==q.z and p.Size.X==q.w and p.Size.Z==q.d,"bridge exact geometry")
            elseif p.Name=="Walkable promenade" or p.Name=="Walkable arrival plaza" then
                walks+=1
                local top=if p.Name=="Walkable arrival plaza" then p.Position.Y+p.Size.X/2 else p.Position.Y+p.Size.Y/2
                check(math.abs(top-6)<.001,"linked support top")
            elseif p.Name=="Wade floor" then
                check(p.Transparency==1 and math.abs(p.Position.Y+p.Size.Y/2-1.6)<.001,"hidden floor")
            else error("unexpected collision "..p.Name) end
        else check(not p.CanQuery,"decorative query disabled") end
    end
end
check(parts==root:GetAttribute("GeometryParts") and parts<650,"bounded part budget")
check(walks==19 and solids==21,"nine islands, seven bridges, two promenade spans, arrival plaza, two wade floors")
for _,id in ipairs({"main2_gate","main1_ferry","outer_ferry_back","storm_return"}) do
    local gate=root:FindFirstChild(id)
    check(gate and gate:GetAttribute("GateEnabled")==false,"locked gate "..id)
    for _,p in ipairs(gate:GetDescendants()) do if p:IsA("BasePart") then check(not p.CanCollide and not p.CanQuery,"gate obstruction") end end
end
local function textCount(scope,t)
    local n=0
    for _,d in ipairs(scope:GetDescendants()) do if d:IsA("TextLabel") and d.Text==t then n+=1 end end
    return n
end
check(textCount(root,"BANK RESCUED DUCKS")==2,"both actual bank hub signs")
check(textCount(root,"Coastal landmark")==14 and textCount(root,"Rescue route / bank your flock")==7,"all island route/shelter signs")
check(textCount(root,"Outer Harbor / free / bank first")==1 and textCount(root,"Starter Harbor / free / bank first")==1,"actual ferry labels")
check(textCount(root.main2_gate,"STORMGLASS / EARNED ACCESS")==1 and textCount(root.main2_gate,"3 certificates + jump 4 / free gate")==1,"earned signage, no false locked title")
for _,d in ipairs(root:GetDescendants()) do
    if d:IsA("TextLabel") then check(not string.find(string.lower(d.Text),"preview",1,true) and not string.find(string.lower(d.Text),"future wave bypass",1,true),"no stale preview or fake shelter protection") end
end
print("PASS actual builder",parts,"parts",walks,"walkable surfaces",solids,"total solids, four locked gates")
local player=addPlayer("Preview",844,390,2)
local camera=Instance.new("Camera")
camera.CameraType=Enum.CameraType.Custom
camera.CFrame=CFrame.new(0,12,0)
raw[workspace].p.CurrentCamera=camera
local ctx={player=player}
local f=assert(loadstring(SRC.MapExpansionWaves,"MapExpansionWaves"))
setfenv(f,envFor(ctx,"MapExpansionWaves",{Destroying={Connect=function() end}}))
resume(coroutine.create(f),ctx)
step(.05)
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"starter has no extra waves")
camera.CFrame=CFrame.new(0,20,420)
clock=24 -- mocked server UTC 1024 = exact 64s cycle start
step(.05)
local folder=workspace:FindFirstChild("LocalLargeWaveScalePreview")
check(folder and #folder:GetChildren()==16,"outer local wave budget")
local visible=0
for _,p in ipairs(folder:GetChildren()) do
    check(not p.CanCollide and not p.CanTouch and not p.CanQuery,"non-interactive local wave")
    if p.Transparency<1 then
        visible+=1
        if p.Name=="Foam crest" then local top=p.Position.Y+p.Size.Y/2; check(top==20 or top==30 or top==44,"actual giant clearance scale") end
    end
end
check(visible>0,"visible huge wave at active phase")
player:SetAttribute("LowFX",true)
step(.05)
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"LowFX cleanup")
player:SetAttribute("LowFX",false)
camera.CFrame=CFrame.new(1680,20,1200)
step(.05)
folder=workspace:FindFirstChild("LocalLargeWaveScalePreview")
check(folder and #folder:GetChildren()==12,"second zone wave budget")
camera.CameraType=Enum.CameraType.Scriptable
step(.05)
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"cinematic cleanup")
-- Live one-lane essential shape remains visible under LowFX.
root:SetAttribute("HazardsWired",true)
player:SetAttribute("MapZone","outer")
player:SetAttribute("LowFX",true)
camera.CameraType=Enum.CameraType.Custom
camera.CFrame=CFrame.new(0,20,560)
clock=42
step(.05)
folder=workspace:FindFirstChild("LocalLargeWaveScalePreview")
check(folder and #folder:GetChildren()==4,"one live south lane only")
local seen=0
for _,part in ipairs(folder:GetChildren()) do
    check(not part.CanQuery and not part.CanCollide,"local only")
    if part.Transparency<1 then
        seen+=1
        check(part.Size.Z==6.4 and part.Size.X==104,"exact giant band")
        check(math.abs(part.Position.Y+part.Size.Y/2-20)<.001,"exact giant top")
        check(part.Position.Z>620,"south lane only")
    end
end
check(seen==2,"essential LowFX body and crest")
player:SetAttribute("LowFX",false)
step(.05)
check(folder==workspace:FindFirstChild("LocalLargeWaveScalePreview"),"stable no rebuild on LowFX toggle")
player:SetAttribute("MapZone","starter")
camera.CFrame=CFrame.new(0,20,0)
step(.05)
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"live route return cleanup")
print("PASS actual local wave scripts, preview budget, live one lane, exact LowFX crest and cleanup")
