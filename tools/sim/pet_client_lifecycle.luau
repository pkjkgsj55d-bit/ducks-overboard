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
local function inspect(shell)
 local out={}
 for _,q in ipairs(shell:GetChildren()) do if q:IsA("ProximityPrompt") and q.Name=="InspectEggClient" then table.insert(out,q) end end
 check(#out==1,"expected exactly one active local prompt at "..shell.Name..", got "..#out)
 local q=out[1]
 check(q.ActionText=="Inspect odds" and q.MaxActivationDistance==15 and q.RequiresLineOfSight==false and q.HoldDuration==0 and q.KeyboardKeyCode==Enum.KeyCode.E and q.GamepadKeyCode==Enum.KeyCode.ButtonR3,"original prompt interaction settings changed")
 for i,egg in ipairs(catalog.Eggs) do if egg.name==shell.Name then check(q.ObjectText==egg.name.."  /  "..egg.cost.." tokens","original prompt price copy changed") end end
 return q
end
local first=inspect(shells[1]);local second=inspect(shells[2])
local visuals=assert(ctx.cache.PetVisuals)
local plaque=shells[1]:FindFirstChild("Egg plaque")
check(not first.Enabled and not second.Enabled,"locked first-rescue prompts")
p:SetAttribute("Saved",1)
check(first.Enabled and second.Enabled,"replicated saved state enables")
-- An authored-disabled late plaque must not be turned on by local binding.
plaque.Parent=nil;wait(.3)
local disabled=Instance.new("BillboardGui");disabled.Name="Egg plaque";disabled.Enabled=false;disabled.Parent=shells[1]
wait(.3);check(not disabled.Enabled,"authored disabled plaque became visible")
first.PromptShown:Fire();first.PromptHidden:Fire()
check(not disabled.Enabled,"prompt hide lost disabled baseline")
shells[1].LocalTransparencyModifier=.15
visuals.hatch("sproutling",shells[1].Position,true,true,p);visuals.skip()
wait(.3);check(not disabled.Enabled,"hatch cancel lost disabled baseline")
disabled:Destroy();plaque.Parent=shells[1];wait(.3)
-- Late replacement during active shell hatch, including detach/reentry.
visuals.hatch("sproutling",shells[1].Position,true,true,p)
check(not plaque.Enabled,"actual hatch plaque hidden")
plaque.Parent=nil
local lateHatch=Instance.new("BillboardGui");lateHatch.Name="Egg plaque";lateHatch.Enabled=true;lateHatch.Parent=shells[1]
wait(.3);check(not lateHatch.Enabled and not first.Enabled,"late active hatch plaque exposed")
lateHatch.Parent=nil;wait(.3);check(lateHatch.Enabled,"detached late hatch plaque baseline not restored")
lateHatch.Parent=shells[1];wait(.3);check(not lateHatch.Enabled,"same replacement exposed during hatch")
visuals.skip();wait(.3);check(lateHatch.Enabled and plaque.Enabled,"late/original hatch plaque not restored")
lateHatch:Destroy();plaque.Parent=shells[1];wait(.3)
-- Full replacement shell identity during the same actual ongoing hatch.
local originalShell=shells[1]
originalShell.LocalTransparencyModifier=.15
visuals.hatch("sproutling",originalShell.Position,true,true,p)
originalShell.Parent=nil
local function fresh(alpha)
    local shell=Instance.new("Part");shell.Name=originalShell.Name;shell.Size=originalShell.Size;shell.CFrame=originalShell.CFrame
    shell.Shape=originalShell.Shape;shell.LocalTransparencyModifier=alpha;shell.Parent=holder
    local label=Instance.new("BillboardGui");label.Name="Egg plaque";label.Enabled=true;label.Parent=shell
    return shell,label
end
local firstFresh,firstLabel=fresh(.21)
wait(.3);local freshPrompt=inspect(firstFresh)
check(firstFresh.LocalTransparencyModifier==1 and not firstLabel.Enabled and not freshPrompt.Enabled,"fresh shell exposed during active hatch")
check(second.Enabled,"unrelated second station suppressed")
firstFresh.Parent=nil
local secondFresh,secondLabel=fresh(.32)
wait(.3);local nextPrompt=inspect(secondFresh)
check(firstFresh.LocalTransparencyModifier==.21 and firstLabel.Enabled and originalShell.LocalTransparencyModifier==.15,"detached wrapper baselines not restored")
check(secondFresh.LocalTransparencyModifier==1 and not secondLabel.Enabled and not nextPrompt.Enabled,"rapid second fresh shell exposed")
local active=false
for _,child in ipairs(workspace.PetPresentation.Effects:GetChildren()) do if child.Name:match("^Hatch_") then active=true end end
check(active and p:GetAttribute("LocalEggHatchStation")==originalShell.Name,"replacement interrupted actual hatch")
visuals.skip();wait(.3)
check(secondFresh.LocalTransparencyModifier==.32 and secondLabel.Enabled and nextPrompt.Enabled and p:GetAttribute("LocalEggHatchStation")==nil,"fresh final baseline/prompt station not restored")
secondFresh:Destroy();firstFresh:Destroy();originalShell.Parent=holder;wait(.3)
first=inspect(originalShell)
if SEED==3 then
 -- Existing exact hatch renderer must restore detached shell even if skip occurs off-world.
 shells[1].LocalTransparencyModifier=.15
 visuals.hatch("sproutling",shells[1].Position,true,true,p)
 check(shells[1].LocalTransparencyModifier==1 and plaque:GetAttribute("LocalHatching")==true,"actual local hatch hide")
 shells[1].Parent=nil;visuals.skip()
 check(shells[1].LocalTransparencyModifier==.15 and plaque:GetAttribute("LocalHatching")==false,"detached hatch shell not restored")
 shells[1].Parent=holder;wait(.5)
end
if SEED==4 then
 p:SetAttribute("EquippedPetSlots",nil);p:SetAttribute("EquippedPet","sproutling");wait(.5)
 local followers=workspace.PetPresentation.Followers
 check(#followers:GetChildren()==1,"actual local rig equipped")
 local char=p.Character;char.Parent=nil;wait(.5)
 check(#followers:GetChildren()==0,"detached character retained local rig")
 char.Parent=workspace;wait(.5);check(#followers:GetChildren()==1,"same character returned local rig")
end
first=inspect(shells[1])
first.PromptShown:Fire();check(not plaque.Enabled and plaque:GetAttribute("LocalPromptShown")==true,"show plaque hides")
shells[1].Parent=nil;wait(.8)
check(not first.Parent and plaque.Enabled and plaque:GetAttribute("LocalPromptShown")~=true,"detached shell leaves stale local prompt/plaque")
first.Triggered:Fire();check(p:GetAttribute("LocalPetPanelOpen")~=true,"stale prompt opened the actual UI")
shells[1].Parent=holder;wait(.8)
local replacement=inspect(shells[1]);check(replacement~=first and replacement.Enabled,"reshell not reattached once")
replacement.PromptShown:Fire()
local originalPlaque=plaque
originalPlaque.Parent=nil;wait(.3)
check(originalPlaque.Enabled and originalPlaque:GetAttribute("LocalPromptShown")~=true,"detached plaque not restored")
local late=Instance.new("BillboardGui");late.Name="Egg plaque";late.Parent=shells[1];wait(.3)
check(late:GetAttribute("LocalPromptShown")==true and not late.Enabled,"late replacement plaque not bound")
replacement.PromptHidden:Fire();check(late.Enabled,"new plaque did not restore")
late:Destroy();originalPlaque.Parent=shells[1];plaque=originalPlaque;wait(.3)
-- Actual hide must remain suppressed during hatching despite Saved/HasPet changes.
shells[1].LocalTransparencyModifier=.15
visuals.hatch("sproutling",shells[1].Position,true,true,p)
check(not replacement.Enabled and not plaque.Enabled,"hatch hidden")
p:SetAttribute("Saved",0);p:SetAttribute("HasPet",false);visuals.skip()
check(not replacement.Enabled,"locked hatch cancel briefly reopened prompt")
replacement.Triggered:Fire();check(p:GetAttribute("LocalPetPanelOpen")~=true,"locked hatch cancel triggered inspect")
p:SetAttribute("Saved",1);visuals.hatch("sproutling",shells[1].Position,true,true,p)
p:SetAttribute("Saved",2);wait(.4)
check(not replacement.Enabled and not plaque.Enabled,"prompt enabled while hatching")
shells[1].Parent=nil;wait(.3)
visuals.skip();check(shells[1].LocalTransparencyModifier==.15 and plaque:GetAttribute("LocalHatching")==false,"detached hatch shell not restored")
shells[1].Parent=holder;wait(.5)
replacement=inspect(shells[1]);check(replacement.Enabled and plaque.Enabled,"hatch shell return")
-- Fresh server shell replacement identity, old callbacks disconnected.
local original=shells[1];original.Parent=nil;wait(.3)
local new=Instance.new("Part");new.Name=original.Name;new.Size=original.Size;new.CFrame=original.CFrame;new.Shape=original.Shape;new.Parent=holder
local newLabel=Instance.new("BillboardGui");newLabel.Name="Egg plaque";newLabel.Parent=new
wait(.4);local np=inspect(new);check(np.Enabled and #replacement.Triggered.list==0,"fresh identity bound, old callback disconnected")
np.Triggered:Fire();wait(.1);check(p:GetAttribute("LocalPetPanelOpen")==true,"genuine active prompt opens actual panel")
p:SetAttribute("LocalRescueJournalOpen",true);check(p:GetAttribute("LocalPetPanelOpen")==false,"actual panel closes")
p:SetAttribute("LocalRescueJournalOpen",false)
holder.Parent=nil;wait(.4)
check(not np.Parent and not second.Parent,"whole holder detach cleans both prompts")
np.Triggered:Fire();check(p:GetAttribute("LocalPetPanelOpen")==false,"detached holder callback")
holder.Parent=workspace;wait(.4);np=inspect(new);second=inspect(shells[2])
check(np.Enabled and second.Enabled,"whole holder returns")
-- Begin actual local hatch while the entire station holder is absent.
new.LocalTransparencyModifier=.41
local origin=new.Position
holder.Parent=nil;wait(.3)
visuals.hatch("sproutling",origin,true,true,p)
check(p:GetAttribute("LocalEggHatchStation")==new.Name,"absent initial station not resolved from actual catalog")
local freshHolder=Instance.new("Folder");freshHolder.Name="PetEggs"
new.Parent=freshHolder;shells[2].Parent=freshHolder;freshHolder.Parent=workspace
wait(.3);np=inspect(new);second=inspect(shells[2])
check(new.LocalTransparencyModifier==1 and not np.Enabled and not newLabel.Enabled and second.Enabled,"whole fresh holder exposed active station")
freshHolder.Parent=nil;wait(.3)
check(new.LocalTransparencyModifier==.41 and newLabel.Enabled,"whole holder detach did not restore wrapper")
freshHolder.Parent=workspace;wait(.3);np=inspect(new);second=inspect(shells[2])
check(new.LocalTransparencyModifier==1 and not np.Enabled and not newLabel.Enabled,"whole holder reentry exposed active station")
visuals.skip();wait(.3)
check(new.LocalTransparencyModifier==.41 and np.Enabled and newLabel.Enabled and p:GetAttribute("LocalEggHatchStation")==nil,"whole holder finish not restored")
-- Local rig ownership and external connections disappear on actual script teardown.
p:SetAttribute("EquippedPetSlots",nil);p:SetAttribute("EquippedPet","sproutling");wait(.5)
local followers=workspace.PetPresentation.Followers
check(#followers:GetChildren()==1,"actual follower mounted")
visuals.hatch("sproutling",new.Position,true,true,p)
check(new.LocalTransparencyModifier==1 and p:GetAttribute("LocalEggHatchStation")==new.Name,"active hatch before teardown")
local beforeState=#Rep.Dock.PetState.OnClientEvent.list;local beforeEffects=#Rep.Dock.PetEffect.OnClientEvent.list
client.Destroying:Fire();wait(.2)
check(#Rep.Dock.PetState.OnClientEvent.list==beforeState-1 and #Rep.Dock.PetEffect.OnClientEvent.list==beforeEffects-1,"external remote listener leak")
check(not gui.Parent and not np.Parent and not second.Parent and #followers:GetChildren()==0,"teardown retained GUI/prompt/rig")
check(p:GetAttribute("LocalEggHatchStation")==nil and new.LocalTransparencyModifier==.41 and newLabel.Enabled,"teardown retained active hatch suppression")
check(#p:GetAttributeChangedSignal("Saved").list==savedBefore and #p:GetAttributeChangedSignal("HasPet").list==hasBefore,"prompt signal leak")
check(#p:GetAttributeChangedSignal("EquippedPet").list==equipBefore and #p:GetAttributeChangedSignal("EquippedPetSlots").list==slotsBefore,"follower signal leak")
check(actions.OtherAction==unrelated and actions.PetCast==nil and actions.PetRouteCommit==nil and actions.PetUndoRoute==nil and otherGui.Parent==p.PlayerGui and p:GetAttribute("LocalPetPanelOpen")==false,"teardown retained own actions/panel or touched unrelated UI/action")
p:SetAttribute("Saved",3);p:SetAttribute("EquippedPet","lantern");wait(.5)
check(not new:FindFirstChild("InspectEggClient") and #followers:GetChildren()==0,"post-teardown recreated instances")
print("PASS actual PetClient late/replaced shell+plaque, hatch restore, single callback, UI and follower teardown")