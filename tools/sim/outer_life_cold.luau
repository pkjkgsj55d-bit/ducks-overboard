-- Exact OuterLife module, real generated four-map policy, actual local parts.
-- Three cold arrivals at each of the 17 islands, including LowFX and return.
-- This checks simulated allocation/readiness, not native streaming or FPS.
for _,n in ipairs({"MapExpansionPolicy","Main1HazardRules","JumpProgressionPolicy","OuterRescueRoute","StormglassRescueRoute"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
runScript("MapExpansion",{})
for _=1,120 do step(1/30) end
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local P,r=addPlayer("Cold",844,390,2)
runScript("OuterLife",{player=P})
local root=workspace:FindFirstChild("OuterLife")
assert(root)
local function stay(x,z,s)
    r.CFrame=CFrame.new(x,9,z)
    for _=1,math.ceil(s*30) do step(1/30) end
end
local function parts(root)
    local result={}
    for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") then table.insert(result,p) end end
    return result
end
local function groups(name)
    local out={}
    for _,m in ipairs(root:GetChildren()) do if m.Name==name then table.insert(out,m) end end
    return out
end
local function belongs(model,q)
    local ps=parts(model)
    return #ps>0 and (ps[1].Position.X-q.x)^2+(ps[1].Position.Z-q.z)^2<q.r^2
end
local visited=0
for round=1,3 do
    local low=round==2
    P:SetAttribute("LowFX",low)
    for _,id in ipairs(M.ZoneOrder) do
        local zone=M.Zones[id]
        for _,q in ipairs(zone.islands) do
            stay(-9000,-9000,2)
            assert(#parts(root)==0,"cold arrival test retained visible far-away art")
            stay(q.x,q.z,1)
            local trees=false
            for _,g in ipairs(groups("Trees")) do if belongs(g,q) then trees=true;break end end
            assert(trees,q.title.." underfoot trees missing after one second")
            local close=groups("Small")
            assert(#close==(if low then 0 else 1),q.title.." small group count on cold arrival")
            if not low then assert(belongs(close[1],q),q.title.." wrong nearest island details") end
            for _,p in ipairs(parts(root)) do
                assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,"new art became solid")
            end
            visited+=1
        end
    end
end
assert(visited==75,"exact four-zone 25 islands x3 arrival scenarios")
print("PASS",visited,"actual cold underfoot arrivals: Normal, LowFX, Normal return; no visible far-away art or physical changes")
