-- Exercise the optional artwork lifecycle. Byte-for-byte Zstd decode is verified
-- separately by the packer. The simulator supplies the engine codec boundary.
VERBOSE=false
local me=addPlayer("Cover",1404,918,2)
local original=game.GetService
local codec={}
function codec:Base64Decode(input)
    assert(buffer.len(input)==571552)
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
local env=envFor(ctx,"Loading",{Parent=parent})
env.os={clock=function() return clock end}
setfenv(f,env)
resume(coroutine.create(f),ctx)
local gui=me.PlayerGui.HarborLoading
setSize(gui,1404,918)
for _=1,9 do step(1/30) end
local art=gui.MidnightSea.HarborArt
assert(art:FindFirstChild("HarborRescue"),"no plate")
assert(art.HarborRescue.ImageContent.object)
local harbor=Instance.new("Model")
harbor.Name="Harbor"
harbor.Parent=workspace
me:SetAttribute("Saved",0)
ready=true
for _=1,9 do step(1/30) end
assert(not me.PlayerGui:FindFirstChild("HarborLoading"))
print("PASS optional plate mount, image buffer dimensions, readiness dismissal (codec stub)")
