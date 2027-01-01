-- Real ReplicatedFirst client script with only engine/world readiness supplied by the strict mock.
VERBOSE=false
local loaded=false
local current
local mapModule=make("Folder");mapModule.Name="MapExpansionPolicy";data[mapModule].mod="MapExpansionPolicy"
local cells=shared:FindFirstChild("RescueCellLayout")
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
 local scriptObj={Parent=parent,Destroying=signal()}
 local env=envFor(ctx,"Loading",scriptObj)
 env.RaycastParams={new=function() return {} end}
 env.os={clock=function() return clock end}
 setfenv(f,env)
 resume(coroutine.create(f),ctx)
 return scriptObj
end
local function begin(name,w,h)
 local p,r=addPlayer(name,w,h,2)
 r.CFrame=CFrame.new(0,9,-192)
 current=p
 local scriptObj=runLoading(p)
 local gui=p.PlayerGui:FindFirstChild("HarborLoading")
 if gui then setSize(gui,w,h) end
 return p,gui,scriptObj,r
end
local function get(gui)
 local c=gui.MidnightSea.TitleAndStatus
 return c,c.StatusCard.Status,c.StatusCard.CompassSpinner,c.SkipLoading
end
-- Initial replication, actual harbor and actual rescue profile transitions.
local p,gui,scriptObj,r=begin("P",1404,918)
assert(gui and removeCalls==1,"loader missing")
local function color(v,hex)
 local want=Color3.fromHex(hex)
 return v and math.abs(v.R-want.R)<.0001 and math.abs(v.G-want.G)<.0001 and math.abs(v.B-want.B)<.0001
end
local viewports={{320,180},{390,844},{750,330},{844,390},{1024,768},{1366,768},{1920,1080},{3840,2160}}
local function inBounds(obj,w,h)
 local x,y=obj.Position.X.Offset,obj.Position.Y.Offset
 local a,b=obj.Size.X.Offset,obj.Size.Y.Offset
 assert(a>0 and b>0 and x>=0 and y>=0 and x+a<=w and y+b<=h,obj.Name.." outside viewport")
end
local c,status,spinner,skip=get(gui)
assert(c.StatusCard.CollectibleRim.Thickness==3 and color(c.StatusCard.CollectibleRim.Color,"152338"))
assert(c.StatusCard.FoamCap and c.StatusCard.LowerLip and color(spinner.BackgroundColor3,"3EC7DD"))
assert(c.GameTitle.Font==Enum.Font.GothamBlack and color(c.GameTitle.TextStrokeColor3,"152338"))
assert(gui.MidnightSea.HarborArt.ArtRim.Thickness==3)
assert(skip.ActionRim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and color(skip.BackgroundColor3,"3EC7DD") and skip.Selectable)
for _,v in ipairs(viewports) do
 setSize(gui,v[1],v[2]); inBounds(c,v[1],v[2])
 for _,child in ipairs({c.GameTitle,c.Subtitle,c.Tip,c.StatusCard,skip}) do
  if child.Visible or child==skip then inBounds(child,c.Size.X.Offset,c.Size.Y.Offset) end
 end
 assert(skip.Size.Y.Offset==44 and c.StatusCard.Position.Y.Offset+c.StatusCard.Size.Y.Offset<=skip.Position.Y.Offset)
 if gui.MidnightSea.HarborArt.Visible then inBounds(gui.MidnightSea.HarborArt,v[1],v[2]) end
end
assert(color(c.StatusCard.Stage1.BackgroundColor3,"83D5F6") and color(c.StatusCard.Stage2.BackgroundColor3,"83D5F6"))
assert(status.Text:find("Connecting") and not skip.Visible)
advance(.2); assert(spinner.Rotation>0,"spinner not animated")
p:SetAttribute("LowFX",true); advance(.2); assert(spinner.Rotation==0,"reduced motion not respected")
loaded=true; advance(.2); assert(status.Text:find("Charting"),"missing Harbor not reflected")
assert(color(c.StatusCard.Stage1.BackgroundColor3,"FFC348") and color(c.StatusCard.Stage2.BackgroundColor3,"83D5F6"))
local harbor=Instance.new("Model"); harbor.Name="Harbor"; harbor.Parent=workspace
local hub=Instance.new("Model");hub.Name="MainSpawnHub";hub.Parent=harbor
local seabedGroup=Instance.new("Model");seabedGroup.Name="HubShallows";seabedGroup.Parent=harbor
-- Exact generated current spawn pad/deck, distant deck and water bed.
local function authored(prefix,parent)
 for _,h in ipairs(HARBOR) do
  if h[2]:sub(1,#prefix)==prefix then
   local q=Instance.new(h[3]);q.Name=h[2];q.Size=Vector3.new(unpack(h[4]))
   local f=h[5];q.CFrame=CFrame.fromMatrix(Vector3.new(f[1],f[2],f[3]),Vector3.new(f[4],f[7],f[10]),Vector3.new(f[5],f[8],f[11]),Vector3.new(f[6],f[9],f[12]))
   q.Transparency=h[9];q.CanCollide=h[10];q.CanQuery=h[11];q.CanTouch=h[12];q.Anchored=h[13]
   if h[3]=="Part" then q.Shape=Enum.PartType[h[8]] end
   q.Parent=parent
   return q
  end
 end
 error("missing generated part "..prefix)
end
local floor=authored("GrandWalkable_",nil)
local deck=authored("GrandDeck_",hub)
local marker=authored("GrandSpawn_",hub)
local distant=authored("EggMarketWalkable_",hub)
local seabed=authored("HubSeabed_",seabedGroup)
assert(floor.Position.Z==-192 and seabed.Position.Y==1.1 and floor.CanCollide and not deck.CanQuery and not marker.CanCollide)
local unrelated=Instance.new("Part");unrelated.Name="UnrelatedFloor";unrelated.Size=Vector3.new(30,1,30);unrelated.CFrame=CFrame.new(0,5.5,-192);unrelated.Anchored=true;unrelated.CanCollide=true;unrelated.CanQuery=true;unrelated.Parent=workspace
local rayChecks=0
local function geometryRay(from,ray,params)
 assert(params.FilterType==Enum.RaycastFilterType.Include and params.RespectCanCollide==true,"exact included collider support")
 rayChecks+=1
 local best
 for _,model in ipairs(params.FilterDescendantsInstances) do
  assert(model==harbor or model.Name=="StarterLink" or model.Name=="outer","unrelated support root")
  for _,part in ipairs(model:GetDescendants()) do
   if part:IsA("BasePart") and part.CanQuery and part.CanCollide then
    local x,z=from.X-part.Position.X,from.Z-part.Position.Z
    local s,c=part.Size,part.CFrame
    local rr=c.r
    local top,inside
    if part:IsA("Part") and part.Shape==Enum.PartType.Cylinder then top=part.Position.Y+s.X/2;inside=x*x+z*z<=(s.Y/2)^2+1e-6
    else top=part.Position.Y+s.Y/2;inside=math.abs(x*rr[1]+z*rr[7])<=s.X/2 and math.abs(x*rr[3]+z*rr[9])<=s.Z/2 end
    if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then best={Instance=part,Position=Vector3.new(from.X,top,from.Z)} end
   end
  end
 end
 return best
end
function methods.Raycast(_,from,ray,params) return geometryRay(from,ray,params) end
advance(.2)

setSize(gui,390,844); assert(c.Position.Y.Offset>0 and skip.Size.Y.Offset==44,"portrait controls")
p:SetAttribute("Saved",0); advance(.2)
assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"PARTIAL WORLD FALSE READY despite profile, HRP, Harbor, SpawnLocation, visible paint, wade floor and remote same-height deck")
assert(status.Text:find("Charting"),"partial world status")
mapModule.Parent=shared;cells.Parent=nil
advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui and rayChecks==0,"late pure layout module safely waits")
cells.Parent=shared
advance(.2); assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui and rayChecks>0,"actual wade floor cannot count")
floor.Parent=hub
p:SetAttribute("Saved",nil);advance(.2);assert(status.Text:find("Finding"),"missing profile not reflected")
p:SetAttribute("Saved",0)
floor.CanQuery=false;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"non-queryable floor not ready")
floor.CanQuery=true;floor.Anchored=false;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"unanchored floor not ready")
floor.Anchored=true;floor.CanCollide=false;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"noncolliding floor not ready")
floor.CanCollide=true
hub.Parent=nil;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"detached support subtree not ready")
hub.Parent=harbor
r.CFrame=CFrame.new(0,40,-192);advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"distant vertical root not ready")
r.CFrame=CFrame.new(0,9,-192)
p.Character.Parent=nil;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"detached current character not ready")
p.Character.Parent=workspace
r.Parent=nil;advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"missing current root not ready")
r.Parent=p.Character
p:SetAttribute("MapZone","outer");advance(.2);assert(p.PlayerGui:FindFirstChild("HarborLoading")==gui,"foreign zone cannot count starter deck")
p:SetAttribute("MapZone","starter")
advance(.2);assert(not p.PlayerGui:FindFirstChild("HarborLoading"),"real local deck and current character/profile did not dismiss")
advance(.3)
-- Fast start must not force an animation/minimum wait.
local ready,rr=addPlayer("Ready",320,568,2); rr.CFrame=CFrame.new(106,9,-192); ready:SetAttribute("Saved",0); current=ready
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
-- Teardown during partial replication cannot remount or leak render listeners.
harbor.Parent=workspace;floor.Parent=nil
local stopped,g4,obj=begin("Stopped",390,844)
assert(g4 and removeCalls==5)
obj.Destroying:Fire();advance(.2);assert(not stopped.PlayerGui:FindFirstChild("HarborLoading"),"script destroy did not clean")
floor.Parent=hub;stopped:SetAttribute("Saved",0);advance(.2)
assert(not stopped.PlayerGui:FindFirstChild("HarborLoading"),"destroyed loader remounted")
-- A failed presentation witness must not strand the player.
floor.Parent=nil
local failing,g5=begin("RayError",844,390)
assert(g5 and removeCalls==6)
function methods.Raycast() error("fixture transient ray error") end
advance(.2);assert(not failing.PlayerGui:FindFirstChild("HarborLoading"),"failed presentation trapped player")
function methods.Raycast(_,from,ray,params) return geometryRay(from,ray,params) end
print("PASS actual exported spawn/distant/wade support, missing Shared modules, partial/detached/foreign rejection, immediate ready, reduced motion, responsive size, explicit skip, timeout, error and teardown")
