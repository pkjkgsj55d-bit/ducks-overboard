-- Strict mocked Roblox execution of actual additive builder and local wave script.
-- No actual renderer, physics, or progression/teleport behavior.
VERBOSE=false
local module=Instance.new("Folder")
module.Name="MapExpansionPolicy"
module.Parent=Rep.Shared
raw[module].mod="MapExpansionPolicy"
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
            elseif p.Name=="Wade floor" then
                check(p.Transparency==1 and math.abs(p.Position.Y+p.Size.Y/2-1.6)<.001,"hidden floor")
            else error("unexpected collision "..p.Name) end
        else check(not p.CanQuery,"decorative query disabled") end
    end
end
check(parts==root:GetAttribute("GeometryParts") and parts<600,"bounded part budget")
check(walks==16 and solids==18,"nine islands, seven bridges, two wade floors")
for _,id in ipairs({"main2_gate","main1_ferry","outer_ferry_back","storm_return"}) do
    local gate=root:FindFirstChild(id)
    check(gate and gate:GetAttribute("GateEnabled")==false,"locked gate "..id)
    for _,p in ipairs(gate:GetDescendants()) do if p:IsA("BasePart") then check(not p.CanCollide and not p.CanQuery,"gate obstruction") end end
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
camera.CFrame=CFrame.new(0,20,1200)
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
print("PASS actual local wave scripts, zone budget, starter isolation, LowFX and camera cleanup")
