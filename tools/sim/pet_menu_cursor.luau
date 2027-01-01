-- Actual server-generated holder/shells and real PetClient. Mock UI and native mesh/cache boundaries only.
VERBOSE=false
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local actor=once("EggClient")
local p,r=actor.p,actor.r
wait(.5)
local holder=assert(workspace:FindFirstChild("PetEggs"))
local catalog=assert(loadstring(SRC.PetCatalog))()
local shells={}
for i,egg in ipairs(catalog.Eggs) do shells[i]=assert(holder:FindFirstChild(egg.name));assert(shells[i]:FindFirstChild("Egg plaque")) end
-- Strict API classes are backed by Roblox's real API dump. Add only fixture service behavior.
local cas=Instance.new("ContextActionService")
local oldService=game.GetService
game.GetService=function(g,n) if n=="ContextActionService" then return cas end return oldService(g,n) end
local actions={OtherAction=function()end}
local unrelated=actions.OtherAction
local otherGui=Instance.new("ScreenGui");otherGui.Name="UnrelatedHud";otherGui.Parent=p.PlayerGui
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
local ctx={player=p,cache={PetMeshes={get=function()return nil end,request=function()end,create=function()return nil end},HatchCinema={prepare=function()end}}}
local function check(ok,why) assert(ok,"PET CLIENT LIFECYCLE: "..why) end
LASTINPUT=Enum.UserInputType.Touch
local savedBefore=#p:GetAttributeChangedSignal("Saved").list
local hasBefore=#p:GetAttributeChangedSignal("HasPet").list
local equipBefore=#p:GetAttributeChangedSignal("EquippedPet").list
local slotsBefore=#p:GetAttributeChangedSignal("EquippedPetSlots").list
if SEED==2 then holder.Parent=nil end
local client=runScript("PetClient",ctx)
local gui=assert(p.PlayerGui:FindFirstChild("PetLookout"))
for _,o in ipairs(gui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
setSize(gui,844,390)
wait(.4)
if SEED==2 then
 wait(16);shells[2].Parent=nil;holder.Parent=workspace;wait(.5)
 assert(shells[1]:FindFirstChild("InspectEggClient"),"late holder did not bind first shell")
 shells[2].Parent=holder;wait(.5)
end
LASTINPUT=Enum.UserInputType.Keyboard
local UIS=svcget("UserInputService")
raw[UIS].p.TouchEnabled=false;raw[UIS].p.KeyboardEnabled=true;raw[UIS].p.MouseBehavior=Enum.MouseBehavior.Default;raw[UIS].p.MouseIconEnabled=true
raw[svcget("GuiService")].p.MenuIsOpen=false
raw[actor.h].p.MoveDirection=Vector3.zero
local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,14,12),Vector3.new(10,9,0));cam.CameraType=Enum.CameraType.Custom;cam.FieldOfView=70;raw[workspace].p.CurrentCamera=cam
local sprint=runScript("Sprint",ctx);setSize(p.PlayerGui.Sprint,844,390)
local function key(k) context=ctx;UIS.InputBegan:Fire({KeyCode=k},false);context=nil;step(1/30) end
local function lock(behavior,icon) UIS.MouseBehavior=behavior;UIS.MouseIconEnabled=icon end
local function assertMouse(behavior,icon,why) check(UIS.MouseBehavior==behavior and UIS.MouseIconEnabled==icon,why) end
local default,center,current=Enum.MouseBehavior.Default,Enum.MouseBehavior.LockCenter,Enum.MouseBehavior.LockCurrentPosition
local function visible(guiObj)
 local x=guiObj
 while x and x~=p.PlayerGui do
  if x:IsA("GuiObject") and not x.Visible then return false end
  if x:IsA("ScreenGui") and x.Enabled==false then return false end
  x=x.Parent
 end
 return x==p.PlayerGui
end
local function findText(s)
 for _,o in ipairs(gui:GetDescendants()) do if o:IsA("TextButton") and o.Text==s then return o end end
end
local close=assert(findText("CLOSE"));local skip=assert(findText("SKIP REVEAL"));local later=assert(findText("Later"))
local launcher
for _,o in ipairs(gui:GetChildren()) do if o:IsA("TextButton") and (o.Text:find("COMPANIONS") or o.Text:find("PET TOKENS")) then launcher=o;break end end
launcher=assert(launcher)
-- Supply only mock input boundaries; native hit-testing is not simulated.
function methods.GetGuiInset() return Vector2.new(0,0),Vector2.new(0,0) end
function methods.GetMouseLocation() return setmetatable({X=800,Y=180},{__sub=function(a,b) return Vector2.new(a.X-b.X,a.Y-b.Y) end}) end
function methods.GetGuiObjectsAtPosition() return {launcher} end
-- Existing buttons, not invisible sentinels.
check(close.Modal==true and skip.Modal==true and later.Modal==true and not visible(close) and not visible(skip) and not visible(later),"only existing closed controls have modal")
key(Enum.KeyCode.LeftControl);assertMouse(center,false,"custom lock active")
-- Preserve original one-time release of our own lock on a cinematic transition.
cam.CameraType=Enum.CameraType.Scriptable;step(1/30);assertMouse(default,true,"owned lock released for cinematic")
lock(center,false);step(1/30);assertMouse(center,false,"later cinematic lock preserved")
cam.CameraType=Enum.CameraType.Custom;step(1/30);assertMouse(center,false,"owned lock restored after cinematic")
key(Enum.KeyCode.P);check(p:GetAttribute("LocalPetPanelOpen")==true and visible(close),"actual P opens")
assertMouse(default,true,"custom first frame release")
check(p:GetAttribute("ShiftLock")==false and actor.h.AutoRotate==true,"custom pose released")
for _,behavior in ipairs({center,current,default}) do
 lock(behavior,false);step(1/30);assertMouse(default,true,"reassertion while real panel opened")
end
-- RMB camera drag keeps both behavior and icon, then normal release resumes.
keys.MouseButton2=true;lock(current,false);step(1/30);assertMouse(current,false,"right drag preserved")
keys.MouseButton2=false;step(1/30);assertMouse(default,true,"right drag release")
for _,kind in ipairs({Enum.UserInputType.Gamepad1,Enum.UserInputType.Touch}) do
 LASTINPUT=kind;lock(center,false);step(1/30);assertMouse(center,false,"non-mouse ownership preserved")
end
LASTINPUT=Enum.UserInputType.MouseMovement;step(1/30);assertMouse(default,true,"mouse resumes")
cam.CameraType=Enum.CameraType.Scriptable;lock(center,false);step(1/30);assertMouse(center,false,"cinematic ownership preserved")
cam.CameraType=Enum.CameraType.Custom;step(1/30);assertMouse(default,true,"menu after cinematic")
key(Enum.KeyCode.P);check(p:GetAttribute("LocalPetPanelOpen")==false and not visible(close),"actual P closes");assertMouse(center,false,"custom lock resumes")
key(Enum.KeyCode.LeftControl);assertMouse(default,true,"custom unlock")
lock(center,false);step(1/30);assertMouse(center,false,"closed external lock untouched")
lock(default,true);launcher.Activated:Fire();step(1/30)
check(p:GetAttribute("LocalPetPanelOpen")==true and visible(close),"actual launcher Activated opens")
lock(center,false);step(1/30);assertMouse(default,true,"click-open recapture")
close.Activated:Fire();step(1/30);check(p:GetAttribute("LocalPetPanelOpen")==false and not visible(close),"actual CLOSE activation")
-- Other owner attributes are independently recognized; their real menu UI and
-- behavior is covered by existing dedicated scenes.
for _,a in ipairs({"LocalRescueJournalOpen","LocalFastTravelOpen","LocalUpgradeOpen"}) do
 p:SetAttribute(a,true);lock(current,false);step(1/30);assertMouse(default,true,a)
 p:SetAttribute(a,false);lock(current,false);step(1/30);assertMouse(current,false,a.." closed")
end
-- Actual controller menu normal selection is unchanged, with no repeated
-- mouse override. Trigger real ButtonL1 rather than assigning panel attributes.
LASTINPUT=Enum.UserInputType.Gamepad1;lock(default,true);key(Enum.KeyCode.ButtonL1)
check(p:GetAttribute("LocalPetPanelOpen")==true and visible(close),"controller opens real panel")
lock(current,false);step(1/30);assertMouse(current,false,"controller doesn't steal input")
LASTINPUT=Enum.UserInputType.Touch;step(1/30);assertMouse(current,false,"touch doesn't steal input")
LASTINPUT=Enum.UserInputType.Keyboard;step(1/30);assertMouse(default,true,"keyboard returns")
client.Destroying:Fire();step(1/30);check(p:GetAttribute("LocalPetPanelOpen")==false and not gui.Parent,"actual PetClient teardown")
lock(center,false);step(1/30);assertMouse(center,false,"closed after PetClient teardown")
-- Sprint destroys its render binding, not someone else's.
local other=function()end;binds.TestOther={f=other,ctx=ctx}
p:SetAttribute("LocalUpgradeOpen",true);sprint.Destroying:Fire();lock(center,false);step(1/30)
check(binds.DuckShiftLock==nil and binds.TestOther.f==other,"only owned render binding removed")
assertMouse(center,false,"destroyed Sprint no longer overrides")
print("PASS actual PetClient P/launcher/close/controller plus Sprint menu reassertion, right drag, nonmouse, cinematic, and teardown")