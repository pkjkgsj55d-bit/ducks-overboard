-- Real ReplicatedFirst client script with only engine/world readiness supplied by the strict mock.
VERBOSE=false
local loaded=false
local current
local removeCalls=0
local rf={RemoveDefaultLoadingScreen=function()
 assert(current and current.PlayerGui:FindFirstChild("HarborLoading"),"default removed before custom GUI mount")
 removeCalls+=1
end}
local getService=game.GetService
game.GetService=function(self,name)
 if name=="ReplicatedFirst" then return rf end
 return getService(self,name)
end
game.IsLoaded=function() return loaded end
local function advance(seconds)
 for _=1,math.ceil(seconds*30) do step(1/30) end
end
local function runLoading(p,missingPolicy)
 local parent={}
 function parent:WaitForChild(n) assert(not missingPolicy and SRC[n]); return {__mod=n,Parent=parent} end
 local ctx={player=p}
 local f=assert(loadstring(SRC.Loading,"Loading"))
 local env=envFor(ctx,"Loading",{Parent=parent})
 env.os={clock=function() return clock end}
 setfenv(f,env)
 resume(coroutine.create(f),ctx)
end
local function begin(name,w,h)
 local p=addPlayer(name,w,h,2)
 current=p
 runLoading(p)
 local gui=p.PlayerGui:FindFirstChild("HarborLoading")
 if gui then setSize(gui,w,h) end
 return p,gui
end
local function get(gui)
 local c=gui.MidnightSea.TitleAndStatus
 return c,c.StatusCard.Status,c.StatusCard.CompassSpinner,c.SkipLoading
end
-- Initial replication, actual harbor and actual rescue profile transitions.
local p,gui=begin("P",1404,918)
assert(gui and removeCalls==1,"loader missing")
local c,status,spinner,skip=get(gui)
assert(status.Text:find("Connecting") and not skip.Visible)
advance(.2); assert(spinner.Rotation>0,"spinner not animated")
p:SetAttribute("LowFX",true); advance(.2); assert(spinner.Rotation==0,"reduced motion not respected")
loaded=true; advance(.2); assert(status.Text:find("Charting"),"missing Harbor not reflected")
local harbor=Instance.new("Model"); harbor.Name="Harbor"; harbor.Parent=workspace
advance(.2); assert(status.Text:find("Finding"),"missing profile not reflected")
setSize(gui,390,844); assert(c.Position.Y.Offset>0 and skip.Size.Y.Offset==44,"portrait controls")
p:SetAttribute("Saved",0); advance(.2); assert(not p.PlayerGui:FindFirstChild("HarborLoading"),"ready did not dismiss")
advance(.3)
-- Fast start must not force an animation/minimum wait.
local ready=addPlayer("Ready",320,568,2); ready:SetAttribute("Saved",0); current=ready
runLoading(ready)
assert(removeCalls==2 and not ready.PlayerGui:FindFirstChild("HarborLoading"),"immediate ready blocked")
-- Slow engine: user override appears at 8 seconds; no readiness claim.
loaded=false
local slow,g2=begin("Slow",844,390)
assert(g2 and removeCalls==3)
local _,st2,_,sk2=get(g2)
advance(7.7); assert(not sk2.Visible)
advance(.6); assert(sk2.Visible and st2.Text:find("Connecting"),"slow skip missing")
sk2.Activated:Fire(); assert(not slow.PlayerGui:FindFirstChild("HarborLoading"),"skip did not clean up")
-- Missing world/profile timeout: no permanent overlay.
loaded=true; harbor.Parent=nil
local timed,g3=begin("Timed",320,180)
assert(g3 and removeCalls==4)
local _,st3,_,sk3=get(g3)
advance(8.3); assert(sk3.Visible and st3.Text:find("Charting"),"missing world status")
advance(10); assert(not timed.PlayerGui:FindFirstChild("HarborLoading"),"timeout stuck")
advance(1)
assert(removeCalls==4,"unexpected repeated default removal")
local missing=addPlayer("Missing",320,568,2); current=missing; runLoading(missing,true)
assert(removeCalls==4 and not missing.PlayerGui:FindFirstChild("HarborLoading"),"missing module removed default")
print("Real loading script mock passed: mount ordering, stages, immediate ready, reduced motion, responsive size, explicit skip, timeout, cleanup")
