-- Real generated static hub + Dock/PetService/MapTransit/FirstTrail, in strict Roblox mock.
-- No production authority bypass and no seeded tokens/profile.
assert(SRC.Dock and SRC.MapExpansion and SRC.MapTransit and #HARBOR>0)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","FirstTrail"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local haul=Instance.new("Model");haul.Name="Harbor";haul.Parent=workspace
local groups={}
local spawnPos
for _,h in ipairs(HARBOR) do
    local group=groups[h[1]]
    if not group then group=Instance.new("Model");group.Name=h[1];group.Parent=haul;groups[h[1]]=group end
    local p=Instance.new(h[3]);p.Name=h[2]
    p.Size=Vector3.new(unpack(h[4]))
    local f=h[5]
    p.CFrame=CFrame.fromMatrix(Vector3.new(f[1],f[2],f[3]),Vector3.new(f[4],f[7],f[10]),Vector3.new(f[5],f[8],f[11]),Vector3.new(f[6],f[9],f[12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13]
    p.Parent=group
    if h[3]=="SpawnLocation" then assert(not spawnPos);spawnPos=p.Position end
end
assert(spawnPos and spawnPos.Z==M.Hub.spawn.z and spawnPos.X==M.Hub.spawn.x)
-- Raycast against actual generated BaseParts, not an omnipresent support mock.
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local best=nil
    for _,model in ipairs(params.FilterDescendantsInstances) do
        for _,p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
                local px,pz=from.X-p.Position.X,from.Z-p.Position.Z
                local s,c=p.Size,p.CFrame
                local top,inside
                if p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then
                    top=p.Position.Y+s.X/2;inside=px^2+pz^2<=(s.Y/2)^2+1e-6
                else
                    local rr=c.r
                    local lx=px*rr[1]+pz*rr[7]
                    local lz=px*rr[3]+pz*rr[9]
                    top=p.Position.Y+(math.abs(rr[4])*s.X+math.abs(rr[5])*s.Y+math.abs(rr[6])*s.Z)/2
                    inside=math.abs(lx)<=s.X/2+1e-6 and math.abs(lz)<=s.Z/2+1e-6
                end
                if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                    best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
                end
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN SPAWN HUB SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit")
local function once(n)
    local p,r,h=addPlayer(n,844,390,2)
    r.CFrame=CFrame.new(spawnPos.X,9,spawnPos.Z)
    Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end
