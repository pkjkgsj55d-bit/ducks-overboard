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
check(parts==root:GetAttribute("GeometryParts") and parts<1400,"bounded part budget")
local signs=0
for _,d in ipairs(root:GetDescendants()) do
    if d:IsA("BillboardGui") and d.Name=="Wayfinding" then
        signs+=1
        local box=d:FindFirstChildOfClass("Frame")
        local count=0
        check(not d.AlwaysOnTop and box:FindFirstChildOfClass("UIStroke").Thickness==2,"actual sign visibility and rim")
        for _,word in ipairs(box:GetChildren()) do
            if word:IsA("TextLabel") then
                count+=1
                check(word.TextScaled and word.Font==Enum.Font.FredokaOne and word.TextStrokeTransparency==.12 and #word.Text>0,"actual sign style and text")
            end
        end
        check(count==2 and box:FindFirstChild("GateStatus"),"exact gate status contract")
    end
end
check(signs>0,"actual generated district signs")
check(walks==49 and solids==53,"25 islands (17 original + 8), 21 bridges (13 original + 8), two promenade spans, arrival plaza, four wade floors")
-- Actual visible overlap correction, separate from the exact collision layer.
-- Two boards meet at the exact seam rather than occupying the same footprint.
local link=root.outer.LinkedHarborPromenade
local deckA,deckB=root.StarterLink["Visible promenade deck"],link["Visible promenade deck"]
local function near(a,b) return math.abs(a-b)<.001 end
for _,pair in ipairs({{root.StarterLink,deckA},{link,deckB}}) do
    local physical,visible=pair[1]["Walkable promenade"],pair[2]
    check(physical.Transparency==1 and physical.CanCollide and physical.CanQuery,"hidden exact support")
    check(visible.Transparency==0 and not visible.CanCollide and not visible.CanQuery,"visual deck not authority")
    check(near(physical.Size.X,visible.Size.X) and near(physical.Size.Z,visible.Size.Z)
        and near(physical.Position.X,visible.Position.X) and near(physical.Position.Z,visible.Position.Z),"same deck footprint")
    check(near(physical.Position.Y+physical.Size.Y/2,6) and near(visible.Position.Y+visible.Size.Y/2,6.08)
        and near(visible.Position.Y-visible.Size.Y/2,5),"render layer raised .08 with full body to Y5")
    local ribbon=pair[1]:FindFirstChild("Teal route ribbon")
    local arrow=pair[1]:FindFirstChild("Route arrow stem")
    check(ribbon and ribbon.Position.Y+ribbon.Size.Y/2>6.08 and arrow and arrow.Position.Y+arrow.Size.Y/2>6.08,"wayfinding remains above rendered wood")
end
check(near(deckA.Position.Z+deckA.Size.Z/2,P.Link.seamZ) and near(deckB.Position.Z-deckB.Size.Z/2,P.Link.seamZ),"exact visible seam no gap/overlap")
local plaza,art,green=link["Walkable arrival plaza"],link["Visible arrival plaza"],link["Green plaza inlay"]
check(plaza.CanCollide and plaza.CanQuery and plaza.Transparency==1 and near(plaza.Position.Y+plaza.Size.X/2,6),"plaza original physical top Y6")
check(not art.CanCollide and not art.CanQuery and art.Transparency==0 and near(art.Position.Y+art.Size.X/2,6.03)
    and near(art.Position.Y-art.Size.X/2,3.1) and art.Size.Y==plaza.Size.Y and art.Size.Z==plaza.Size.Z
    and art.Position.X==plaza.Position.X and art.Position.Z==plaza.Position.Z,"visible sand body same footprint, full original depth")
check(near(green.Position.Y+green.Size.X/2,6.06) and not green.CanCollide and not green.CanQuery,"inlay separate height")
check(not link:FindFirstChild("Promenade plaza center path"),"no redundant overlapping center path")
local north=P.Zones.outer.islands[2]
local tower=root.outer.outer_north["Coral watch base"]
check(tower and not tower.CanCollide and not tower.CanQuery,"decorative Coral Watch base")
local dx,dz=tower.Position.X-north.x,tower.Position.Z-north.z
local rad=tower.Size.Y/2
check(math.sqrt(dx*dx+dz*dz)+rad<north.r-1,"tower complete base within actual island")
check(math.abs(tower.Position.X)-rad>P.Link.halfWidth+12,"tower clear of the center entry route")
for j,d in ipairs({105,145,190}) do
    local x,z=(j-2)*9,P.Zones.outer.z-d
    check(math.sqrt((tower.Position.X-x)^2+(tower.Position.Z-z)^2)>rad+4.7+5,"tower clear of north rescue spots")
end
for _,name in ipairs({"Coral watch tower","Coral watch band","Watch light"}) do
    local part=root.outer.outer_north[name]
    check(part and near(part.Position.X,tower.Position.X) and near(part.Position.Z,tower.Position.Z),"entire decorative tower shifted together")
end
print("PASS linked render heights 6.03/6.06/6.08, no board overlap, actual Y6 support, relocated tower clear of route/pickups")
for _,id in ipairs({"main2_gate","main1_ferry","outer_ferry_back","storm_return","ember_gate","ember_return","aurora_gate","aurora_return"}) do
    local gate=root:FindFirstChild(id)
    check(gate and gate:GetAttribute("GateEnabled")==false,"locked gate "..id)
    for _,p in ipairs(gate:GetDescendants()) do if p:IsA("BasePart") then check(not p.CanCollide and not p.CanQuery,"gate obstruction") end end
end
local function textCount(scope,t)
    local n=0
    for _,d in ipairs(scope:GetDescendants()) do if d:IsA("TextLabel") and d.Text==t then n+=1 end end
    return n
end
check(textCount(root,"BANK RESCUED DUCKS")==12,"four prior bank signs plus eight authentic new local banks")
for _,cell in ipairs(P.RescueCells.OuterCells) do
    local m=root.outer:FindFirstChild(cell.id)
    check(m and textCount(m,cell.title)==1 and textCount(m,"BANK RESCUED DUCKS")==1,"exact new bank label")
    local rim=m:FindFirstChild("Local bank rim")
    check(rim and rim.Position.X==cell.x and rim.Position.Z==cell.z and rim.Size.Y==36 and rim.Size.Z==36 and not rim.CanCollide,"local bank visual receipt perimeter")
end
check(textCount(root,"Coastal landmark")==26 and textCount(root,"Rescue route / bank your flock")==13,"all island route/shelter signs")
check(textCount(root,"Outer Harbor / free / bank first")==1 and textCount(root,"Starter Harbor / free / bank first")==1,"actual ferry labels")
check(textCount(root.main2_gate,"STORMGLASS / EARNED ACCESS")==1 and textCount(root.main2_gate,"400 physical / level 10 / jump 4 / 3 certificates / prestige 1")==1,"earned signage, no false locked title")
for _,d in ipairs(root:GetDescendants()) do
    if d:IsA("TextLabel") then check(not string.find(string.lower(d.Text),"preview",1,true) and not string.find(string.lower(d.Text),"future wave bypass",1,true),"no stale preview or fake shelter protection") end
end
print("PASS actual builder",parts,"parts",walks,"walkable surfaces",solids,"total solids, eight initially locked gates")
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
Rep.Dock:SetAttribute("HazardsWired",true)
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
