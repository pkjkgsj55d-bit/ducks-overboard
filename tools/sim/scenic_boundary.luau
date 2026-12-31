-- Strict mock runs the actual static perimeter builder, not a renderer.
VERBOSE=false
local h=Instance.new("Folder")
h.Name="ScenicBoundaryPolicy"; h.Parent=Rep.Shared; raw[h].mod="ScenicBoundaryPolicy"
local B=assert(loadstring(SRC.ScenicBoundaryPolicy))()
local function check(ok,why) if not ok then error("BOUNDARY SIM FAILED: "..why) end end
runScript("ScenicBoundary",{})
for _=1,50 do step(1/30) end
local root=workspace:FindFirstChild("BrightCoastalBoundary")
check(root and root:GetAttribute("DecorativeParts")==168,"exact static budget")
local saved={}
local total=0
for _,zone in ipairs(B.Zones) do
    local model=root:FindFirstChild(zone.id)
    check(model and #model:GetChildren()==24,"complete ring")
    local segments,withFoliage=0,0
    for _,segment in ipairs(model:GetChildren()) do
        segments+=1
        local count=#segment:GetChildren()
        check(count==3 or count==5,"layered cliff budget")
        if count==5 then withFoliage+=1 end
        for _,p in ipairs(segment:GetChildren()) do
            check(p:IsA("BasePart") and p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow,"pure static scenic object")
            total+=1
            saved[p]=p.CFrame
            for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do for _,c in ipairs({-1,1}) do
                local delta=p.CFrame:VectorToWorldSpace(Vector3.new(a*p.Size.X/2,b*p.Size.Y/2,c*p.Size.Z/2))
                local corner=p.Position+delta
                check(corner.X>=zone.sea.minX-.05 and corner.X<=zone.sea.maxX+.05 and corner.Z>=zone.sea.minZ-.05 and corner.Z<=zone.sea.maxZ+.05,"actual geometry outside sea")
                check((corner.X-zone.x)^2+(corner.Z-zone.z)^2>zone.landRadius^2,"actual geometry inside play")
            end end end
        end
    end
    check(segments==24 and withFoliage==6,"varied tree/crystal clusters")
end
check(total==168,"actual part count")
for _=1,120 do step(1/30) end
for p,cf in pairs(saved) do check(p.CFrame==cf,"unexpected per-frame transform") end
print("PASS actual static builder: 168 parts, 48 cliff segments, 12 canopy/crystal clusters, all transforms stable/noncolliding, exact sea/play bounds")
