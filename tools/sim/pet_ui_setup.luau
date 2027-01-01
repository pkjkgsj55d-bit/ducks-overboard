-- Strict API classes are backed by Roblox's real API dump. Add only fixture service behavior.
local cas=Instance.new("ContextActionService")
local oldService=game.GetService
game.GetService=function(g,n) if n=="ContextActionService" then return cas end return oldService(g,n) end
local actions={OtherAction=function()end}
function methods.BindAction(_,name,fn) actions[name]=fn end
function methods.UnbindAction(_,name) actions[name]=nil end
function methods.GetGuiInset() return Vector2.zero,Vector2.zero end
function methods.GetMouseLocation() return Vector2.zero end
function methods.GetGuiObjectsAtPosition() return {} end
task.defer=function(f) task.delay(0,f) end
local makeTween=methods.Create
methods.Create=function(...)
 local x=makeTween(...)
 x.Completed=signal()
 x.Cancel=function() end
 return x
end
-- Procedural PetVisuals module remains actual. Disable optional editable-mesh/native cinematic asset fetch.
local function petContext(p) return {player=p,cache={PetMeshes={get=function()return nil end,request=function()end,create=function()return nil end},HatchCinema={prepare=function()end}}} end
local function check(ok,why) assert(ok,"PET CLIENT LIFECYCLE: "..why) end
LASTINPUT=Enum.UserInputType.Touch
