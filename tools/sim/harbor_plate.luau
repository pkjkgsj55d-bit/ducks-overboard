-- Exercise the optional artwork lifecycle. Byte-for-byte Zstd decode is verified
-- separately by the packer. The simulator supplies the engine codec boundary.
VERBOSE=false
local me,root=addPlayer("Cover",1404,918,2)
local original=game.GetService
local codec={}
local decodes=0
function codec:Base64Decode(input)
    assert(buffer.len(input)==571552)
    decodes+=1
    return input
end
function codec:DecompressBuffer(_,algorithm)
    assert(algorithm==Enum.CompressionAlgorithm.Zstd)
    return buffer.create(512*288*4)
end
local rf={RemoveDefaultLoadingScreen=function() end}
game.GetService=function(self,name)
    if name=="ReplicatedFirst" then return rf end
    if name=="EncodingService" then return codec end
    return original(self,name)
end
local ready=false
game.IsLoaded=function() return ready end
local parent={}
function parent:WaitForChild(n) return {__mod=n,Parent=parent} end
parent.FindFirstChild=parent.WaitForChild
local ctx={player=me}
local f=assert(loadstring(SRC.Loading,"Loading"))
local env=envFor(ctx,"Loading",{Parent=parent,Destroying=signal()})
env.os={clock=function() return clock end}
env.RaycastParams={new=function() return {} end}
setfenv(f,env)
resume(coroutine.create(f),ctx)
local gui=me.PlayerGui.HarborLoading
setSize(gui,1404,918)
for _=1,9 do step(1/30) end
local art=gui.MidnightSea.HarborArt
assert(art:FindFirstChild("HarborRescue"),"no plate")
local image=assert(art.HarborRescue.ImageContent.object)
assert(data[image].size.X==512 and data[image].size.Y==288 and decodes==1)
local harbor=Instance.new("Model")
harbor.Name="Harbor"
harbor.Parent=workspace
-- Mount actual generated Harbor data in phases, not an unconditional
-- raycast result or synthetic floor. The visual plate must survive partial
-- replication, then dispose only after the actual authored dry support arrives.
local hub=Instance.new("Model");hub.Name="MainSpawnHub";hub.Parent=harbor
local shallows=Instance.new("Model");shallows.Name="HubShallows";shallows.Parent=harbor
local function authored(prefix,group)
    for _,h in ipairs(HARBOR) do
        if h[2]:sub(1,#prefix)==prefix then
            local part=Instance.new(h[3]);part.Name=h[2];part.Size=Vector3.new(unpack(h[4]))
            local c=h[5]
            part.CFrame=CFrame.fromMatrix(Vector3.new(c[1],c[2],c[3]),Vector3.new(c[4],c[7],c[10]),Vector3.new(c[5],c[8],c[11]),Vector3.new(c[6],c[9],c[12]))
            part.CanCollide=h[10];part.CanQuery=h[11];part.CanTouch=h[12];part.Anchored=h[13];part.Transparency=h[9]
            if h[3]=="Part" then part.Shape=Enum.PartType[h[8]] end
            part.Parent=group
            return part
        end
    end
    error("missing actual authored part "..prefix)
end
local marker=authored("GrandSpawn_",hub)
authored("GrandDeck_",hub)
local dry=authored("GrandWalkable_",nil)
local wet=authored("HubSeabed_",shallows)
root.CFrame=CFrame.new(marker.Position.X,9,marker.Position.Z)
local map=make("Folder");map.Name="MapExpansionPolicy";data[map].mod="MapExpansionPolicy";map.Parent=shared
assert(shared:FindFirstChild("RescueCellLayout") and dry.Shape==Enum.PartType.Cylinder and dry.Position.Y+dry.Size.X/2==6 and wet.Position.Y+wet.Size.Y/2==1.6)
local rays=0
function methods.Raycast(_,from,ray,params)
    assert(params.FilterType==Enum.RaycastFilterType.Include and params.RespectCanCollide and #params.FilterDescendantsInstances==1 and params.FilterDescendantsInstances[1]==harbor)
    assert(ray.Y==-16)
    rays+=1
    local best
    for _,part in ipairs(harbor:GetDescendants()) do
        if part:IsA("BasePart") and part.CanQuery and part.CanCollide then
            local dx,dz=from.X-part.Position.X,from.Z-part.Position.Z
            local s,c=part.Size,part.CFrame
            local r=c.r
            local top,inside
            if part:IsA("Part") and part.Shape==Enum.PartType.Cylinder then
                top=part.Position.Y+s.X/2;inside=dx*dx+dz*dz<=(s.Y/2)^2+1e-6
            else
                top=part.Position.Y+s.Y/2;inside=math.abs(dx*r[1]+dz*r[7])<=s.X/2 and math.abs(dx*r[3]+dz*r[9])<=s.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=part,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
me:SetAttribute("Saved",0)
ready=true
for _=1,9 do step(1/30) end
assert(me.PlayerGui:FindFirstChild("HarborLoading")==gui and art.HarborRescue.ImageContent.object==image and not data[image].dead and rays>0,"plate survives partial Harbor with real wade support only")
dry.Parent=hub
for _=1,9 do step(1/30) end
assert(not me.PlayerGui:FindFirstChild("HarborLoading"))
assert(data[image].dead and decodes==1,"owned artwork released once after actual dry support")
print("PASS optional plate mount, image buffer dimensions, readiness dismissal (codec stub)")
