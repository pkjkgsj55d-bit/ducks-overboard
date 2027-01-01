-- Actual shipped modal scripts and strict Roblox API. The roster/reveal
-- projection below only exercises presentation; original pet_inventory,
-- expedition, earned_full_carry_expanse and main_spawn_hub verify authority.
VERBOSE=false
os=setmetatable({clock=function()return clock end},{__index=os})
runScript("Dock",{});step(1/30)
local p,r,hu=addPlayer("Modal",844,390,2);raw[hu].p.MaxHealth=100;Players.PlayerAdded:Fire(p)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.3)
local ctx=petContext(p);runScript("Lookout",ctx);local pet=runScript("PetClient",ctx);runScript("UpgradeClient",ctx)
for _,n in ipairs({"FastTravelAction","FastTravelState"}) do if not net:FindFirstChild(n) then local q=Instance.new("RemoteEvent");q.Name=n;q.Parent=net end end
runScript("FastTravelClient",ctx)
Rep.Dock.FastTravelState:FireClient(p,{revision=1,status="locked",owned=false,canPurchase=false,busy=false,destinations={{id="starter",name="Harbor",unlocked=true,current=true},{id="outer",name="Outer Harbor",unlocked=false,reason="Earn through portal"}},practice=true})
local pg=p.PlayerGui;local lg,pgui,ug,tg=pg.Lookout,pg.PetLookout,pg.UpgradeGui,pg.FastTravelGui
for _,o in ipairs(pgui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
local function named(g,n) for _,x in ipairs(g:GetDescendants()) do if x.Name==n then return x end end error("missing "..n) end
local function visible(o) local a=o;while a and a~=pg do if a:IsA("GuiObject") and not a.Visible then return false end;a=a.Parent end;return a==pg end
local function button(g,s) for _,x in ipairs(g:GetDescendants()) do if x:IsA("TextButton") and x.Text==s and visible(x) then return x end end error("missing visible button "..s) end
local function label(g,s) for _,x in ipairs(g:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find(s,1,true) and visible(x) then return x end end error("missing visible label "..s) end
local function click(b) context=ctx;b.Activated:Fire();context=nil;wait(.22) end
local function key(k) context=ctx;svcget("UserInputService").InputBegan:Fire({KeyCode=k},false);context=nil;wait(.22) end
local function chrome(o)
 local rim=o:FindFirstChild("HarborSurfaceRim");assert(rim and rim.Thickness>=2,"missing thick modal outline "..o.Name)
 local cap=o:FindFirstChild("HarborFoamCap");assert(cap and cap.Active==false and cap.Selectable==false,"missing noninteractive foam cap "..o.Name)
 local header=o:FindFirstChild("HarborHeaderBand");assert(header and not header.Active and not header.Selectable and header:FindFirstChildOfClass("UIGradient"),"missing noninteractive coral header "..o.Name)
 assert(o.BackgroundColor3.R==1 and o.BackgroundColor3.G==1 and o.BackgroundColor3.B==1,"gradient multiplied by dark base")
 local gradients,rims=0,0;for _,x in ipairs(o:GetChildren()) do if x:IsA("UIGradient") then gradients+=1 elseif x.Name=="HarborSurfaceRim" then rims+=1 end end
 assert(gradients==1 and rims==1,"duplicate major surface style")
end
local function action(b)
 local rim=b:FindFirstChild("HarborButtonRim");assert(rim and rim.Thickness==2.5 and rim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border,"missing real button rim "..b.Name)
 assert(b.Font==Enum.Font.FredokaOne and b.TextStrokeTransparency==0,"missing outlined action label")
 local gloss=b:FindFirstChild("HarborGloss");assert(gloss and gloss.Active==false and gloss.Selectable==false,"decorative control steals input")
 local directGrad,mainRims,glosses=0,0,0;for _,x in ipairs(b:GetChildren()) do if x:IsA("UIGradient") then directGrad+=1 elseif x.Name=="HarborButtonRim" then mainRims+=1 elseif x.Name=="HarborGloss" then glosses+=1 end end
 assert(directGrad==0 and mainRims==1 and glosses==1 and gloss:FindFirstChildOfClass("UIGradient"),"text tint or duplicate style constructor "..b.Name)
 assert(b.Size.Y.Offset>=44 and b.Size.X.Offset>=44,"action shrunk below touch minimum "..b.Name)
end
local function size(w,h) for _,g in ipairs({lg,pgui,ug,tg}) do setSize(g,w,h) end;wait(.25) end
size(844,390);wait(.4)
local panel=named(pgui,"ExpeditionTab").Parent;local journal=lg.RescueLog;local upgrade=ug.UpgradeModal;local travel=tg.FastTravelModal
local pets=named(pgui,"HarborPetsButton")
for _,g in ipairs({pets,named(pgui,"HarborShopButton"),ug.UpgradeButton,tg.FastTravelButton}) do assert(not g:FindFirstChild("HarborGloss"),"rail launcher was duplicated by modal skin") end
local base=assert(petState.Modal);local projection=table.clone(base)
local a,b="sproutling|Normal|Normal","lantern|Normal|Normal"
projection.owned={sproutling=4,lantern=1};projection.inventoryVersion=2;projection.inventory={[a]={species="sproutling",variant="Normal",tier="Normal",count=4},[b]={species="lantern",variant="Normal",tier="Normal",count=1}}
projection.equippedSlots={};projection.equipped="";projection.expedition=nil;projection.practiceOnly=nil
local outbound={};Rep.Dock.PetAction.OnServerEvent:Connect(function(_,actionName) if actionName~="State" then table.insert(outbound,actionName) end end)
local function project(s) Rep.Dock.PetState:FireClient(p,s);wait(.2) end
project(projection)
-- All original modal families, exact projected prices/odds and 44px hitboxes
-- across real scripts, not a parallel render or screenshot mock.
for _,s in ipairs({{280,500},{320,568},{390,844},{750,330},{844,390},{1366,768},{1920,1080}}) do
 size(s[1],s[2]);project(projection);click(pets);assert(panel.Visible);chrome(panel)
 click(button(panel,"EGGS"));for _,id in ipairs({"harbor","rift"}) do local card=named(panel,"EggCard_"..id);assert(card:FindFirstChild("HarborSurfaceRim"));local hatch=named(card,"HatchEgg");action(hatch);assert(hatch.Text:find(if id=="harbor" then "40 tokens" else "90 tokens",1,true));local odds=0;for _,x in ipairs(card:GetChildren()) do if x:IsA("TextLabel") and x.Text:sub(-1)=="%" then odds+=1 end end;assert(odds==10) end
 click(button(panel,"PETS"));local browse=named(panel,"Browse_sproutling");assert(browse:FindFirstChild("HarborButtonRim") and named(browse,"HarborPortraitRim"));click(browse);action(named(panel,"SelectedPetEquip"));assert(named(panel,"SelectedPetEquip").Active,"projected owned pet equip inactive at "..s[1].."x"..s[2])
 click(named(panel,"SelectedPetStacks"));local fuse=named(panel,"FuseStack1");action(fuse);assert(fuse.Active);click(fuse);local confirm=named(panel,"FusionConfirm");assert(confirm.Visible);chrome(confirm);label(confirm,"Consume 3 unequipped");local cancel=button(confirm,"CANCEL");action(cancel);click(cancel);assert(not confirm.Visible)
 if s[1]==844 then LASTINPUT=Enum.UserInputType.Gamepad1;click(fuse);assert(confirm.Visible and svcget("GuiService").SelectedObject==cancel);cancel.SelectionGained:Fire();key(Enum.KeyCode.ButtonB);assert(not confirm.Visible);LASTINPUT=Enum.UserInputType.Touch end
 click(button(panel,"PETS"));click(named(panel,"Browse_lantern"));click(named(panel,"SelectedPetStacks"));local denied=named(panel,"FuseStack1");assert(not denied.Active and not denied.Selectable and denied.Text=="NEED 3 FREE");action(denied);click(denied);assert(not confirm.Visible)
 click(button(panel,"TEAM"));for i=1,4 do local slot=named(panel,"TeamSlot"..i);assert(slot:FindFirstChild("HarborSurfaceRim"));action(named(slot,"ChooseSlot"..i)) end
 local settings=button(panel,"SETTINGS");action(settings);click(settings);local fx=button(panel,"FX Full");action(fx);click(fx);assert(p:GetAttribute("LowFX")==true);action(button(panel,"FX Light"));click(button(panel,"FX Light"));assert(p:GetAttribute("LowFX")==false);click(button(panel,"HIDE"));click(button(panel,"CLOSE"));assert(not panel.Visible)
 click(named(lg,"RescueJournalButton"));assert(journal.Visible);chrome(journal);action(button(journal,"CLOSE"));label(journal,"Rescue journal");action(button(journal,"SWAP"));click(button(journal,"CLOSE"));assert(not journal.Visible)
 click(ug.UpgradeButton);assert(upgrade.Visible);chrome(upgrade);local buy=named(upgrade,"CarryUpgradeBuy");action(buy);assert(not buy.Active,"poor actual carry quote became active");action(named(upgrade,"UpgradeRefresh"));click(named(upgrade,"UpgradeClose"));assert(not upgrade.Visible)
 click(tg.FastTravelButton);assert(travel.Visible);chrome(travel);local buyPass=named(travel,"FastTravelPurchase");action(buyPass);assert(not buyPass.Active);local dest=named(travel,"FastTravelTo_outer");action(dest);assert(not dest.Active and dest.Text=="AREA LOCKED");action(named(travel,"FastTravelRefresh"));click(named(travel,"FastTravelClose"));assert(not travel.Visible)
end
-- Initial discovery reveal styling from actual client effect path with a
-- synthetic signed-shape projection only. No server wallet or hatch grant.
size(390,844);project(projection);p:SetAttribute("LowFX",true);wait(.15)
Rep.Dock.PetEffect:FireClient(p,"Hatch",p,"sproutling",Vector3.new(0,9,0),{award={species="sproutling",key=a,variant="Normal",tier="Normal"}});wait(.15)
local skip=button(pgui,"SKIP REVEAL");action(skip);click(skip);wait(1.5)
local later=button(pgui,"Later");local reveal=later.Parent;chrome(reveal);action(later);label(reveal,"Sproutling");local add=button(reveal,"ADD TO TEAM");action(add)
-- The actual header is a scaled sibling. Its bottom must sit above the
-- rarity/name labels in both responsive orientations and leave actions 44px.
for _,dims in ipairs({{390,844},{320,568},{844,390},{1366,768}}) do
 size(dims[1],dims[2]);local header=reveal.HarborHeaderBand
 local rarity=label(reveal,"DISCOVERED");local name=label(reveal,"Sproutling")
 local bottom=(header.Position.Y.Scale+header.Size.Y.Scale)*reveal.Size.Y.Offset+header.Position.Y.Offset+header.Size.Y.Offset
 assert(rarity.Position.Y.Offset>=bottom+2,"rarity overlaps actual header band")
 assert(name.Position.Y.Offset>=rarity.Position.Y.Offset+rarity.Size.Y.Offset,"name overlaps rarity")
 local sc=reveal:FindFirstChildOfClass("UIScale").Scale
 assert(later.Size.Y.Offset*sc>=44 and add.Size.Y.Offset*sc>=44,"effective reveal action below 44px")
end
click(later);assert(not reveal.Visible)
p:SetAttribute("LowFX",false);wait(.2)
-- Nonempty team is an independent local projection; no equip action submitted.
local equipped=table.clone(projection);equipped.equippedSlots={a};equipped.equipped="sproutling";project(equipped)
click(pets);click(button(panel,"TEAM"));local first=named(panel,"TeamSlot1");assert(named(first,"HarborPortraitRim"));action(named(first,"RemoveSlot1"));click(button(panel,"CLOSE"));assert(#outbound==0,"styling/navigation emitted gameplay action "..table.concat(outbound,","))
-- Actual local hazard and cinematic priority from the unchanged HUD/rail.
r.CFrame=CFrame.new(0,4,0);wait(.2);assert(lg.DisplayOrder==5 and not ug.UpgradeButton.Visible and not tg.FastTravelButton.Visible and not pets.Visible);r.CFrame=CFrame.new(0,9,0);wait(.3)
print("PASS UI02 actual pet/egg/team/stacks/fusion/settings/reveal, journal, carry/travel, seven viewports, real inputs/LowFX/hazards, no economy action")
