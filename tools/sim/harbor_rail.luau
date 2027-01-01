-- Actual Dock/PetService and all four real client panels. Native hit testing
-- and optional mesh/cinematic assets remain mocked as in pet_menu_cursor.
VERBOSE=false
runScript("Dock",{});step(1/30)
local p,r,hu=addPlayer("Rail",844,390,2);raw[hu].p.MaxHealth=100;Players.PlayerAdded:Fire(p)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.3)
-- Actual mobile Sprint controls, same native mock boundary as carry_upgrade_touch_ui.
local UIS=svcget("UserInputService");raw[UIS].p.TouchEnabled=true;raw[UIS].p.KeyboardEnabled=false;raw[UIS].p.MouseBehavior=Enum.MouseBehavior.Default;raw[svcget("GuiService")].p.MenuIsOpen=false
raw[hu].p.MoveDirection=Vector3.zero;raw[hu].p.WalkSpeed=20;raw[hu].p.CameraOffset=Vector3.zero
local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,14,12),Vector3.new(10,9,0));cam.CameraType=Enum.CameraType.Custom;cam.FieldOfView=70;raw[workspace].p.CurrentCamera=cam
local ctx=petContext(p);local look=runScript("Lookout",ctx);local pet=runScript("PetClient",ctx);runScript("UpgradeClient",ctx);runScript("Sprint",ctx)
for _,n in ipairs({"FastTravelAction","FastTravelState"}) do if not net:FindFirstChild(n) then local q=Instance.new("RemoteEvent");q.Name=n;q.Parent=net end end
runScript("FastTravelClient",ctx)
-- No mock purchase; a local transport projection merely shows the already
-- independently verified FastTravel entitlement state in the real modal.
Rep.Dock.FastTravelState:FireClient(p,{revision=1,status="locked",owned=false,canPurchase=false,busy=false,destinations={},practice=true})
local pg=p.PlayerGui;local lg,pgui,ug,tg=pg.Lookout,pg.PetLookout,pg.UpgradeGui,pg.FastTravelGui
-- Same strict mock GUI defaults supplied in the original Egg Market fixture.
for _,o in ipairs(pgui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
local function find(g,n) for _,x in ipairs(g:GetDescendants()) do if x.Name==n then return x end end error("missing "..n) end
local shop=find(pgui,"HarborShopButton");local pets=find(pgui,"HarborPetsButton");local upgrades=find(ug,"UpgradeButton");local travel=find(tg,"FastTravelButton")
local wallet=find(lg,"HarborCurrencyRail")
local function amount(n) return find(find(wallet,"Harbor"..n),"CurrencyAmount").Text end
local function text(g,s) for _,x in ipairs(g:GetDescendants()) do if x:IsA("TextLabel") and x.Text==s then return x end end end
local buttons={shop,pets,upgrades,travel}
local function rect(b,w,h) local x=b.Position.X.Scale*w+b.Position.X.Offset-b.AnchorPoint.X*b.Size.X.Offset;local y=b.Position.Y.Scale*h+b.Position.Y.Offset-b.AnchorPoint.Y*b.Size.Y.Offset;return {x=x,y=y,w=b.Size.X.Offset,h=b.Size.Y.Offset} end
local function hit(a,b) return math.min(a.x+a.w,b.x+b.w)>math.max(a.x,b.x) and math.min(a.y+a.h,b.y+b.h)>math.max(a.y,b.y) end
local function size(w,h) for _,g in ipairs({lg,pgui,ug,tg,pg.Sprint}) do setSize(g,w,h) end;wait(.25) end
size(844,390);wait(.4)
assert(shop.Active,"actual earned shop projection not ready")
assert(amount("Rebirths")=="0" and amount("Credits")=="0" and amount("Gems")=="0","initial actual currency projection")
local before=petState.Rail.tokens
for _,s in ipairs({{280,500},{320,568},{390,500},{400,480},{430,520},{430,521},{390,844},{750,330},{844,332},{844,390},{940,410},{1024,445},{1200,545},{1100,545},{1100,549},{1100,550},{1024,768},{1920,1080},{3840,2160}}) do
 local w,h=s[1],s[2];size(w,h)
 local boxes={rect(wallet,w,h)};for _,b in ipairs(buttons) do assert(b.Visible and b.Selectable and b.Size.X.Offset>=44 and b.Size.Y.Offset>=44);local q=rect(b,w,h);assert(q.x>=0 and q.y>=0 and q.x+q.w<=w and q.y+q.h<=h);table.insert(boxes,q)
  local a=find(b,"HarborLabel");if b==upgrades and q.w<86 then assert(a.Position.Y.Scale==1 and a.TextWrapped==false,"narrow Upgrades must fit a single centered caption") end;assert(a.TextStrokeTransparency==0 and a.TextColor3~=nil and a.BackgroundTransparency==1)
 end
 for i,a in ipairs(boxes) do for j=i+1,#boxes do assert(not hit(a,boxes[j]),"actual rail overlaps") end end
 for _,b in ipairs(pg.Sprint:GetChildren()) do if b:IsA("TextButton") and b.Visible then
  for i,a in ipairs(boxes) do assert(not hit(a,rect(b,w,h)),("actual Sprint overlap %dx%d rail %d %s"):format(w,h,i,b.Text)) end
 end end
end
-- Wide short desktop and touch use the new peripheral column, not the compact row.
for _,dims in ipairs({{940,410},{1024,445},{1200,545},{1100,549},{1100,550},{1920,1080}}) do
 local w,h=dims[1],dims[2]
 raw[UIS].p.TouchEnabled=false;size(w,h)
 local q=rect(wallet,w,h);assert(wallet.Visible and q.x+q.w<=w*.30,"desktop wallet crosses the play area")
 for _,b in ipairs(buttons) do local bq=rect(b,w,h);assert(b.Visible and b.Selectable and bq.x+bq.w<=w*.30 and not hit(bq,q),("desktop rail overlaps %dx%d %s vis %s active %s x %.1f w %.1f wallet %.1f/%.1f"):format(w,h,b.Name,tostring(b.Visible),tostring(b.Active),bq.x,bq.w,q.x,q.w))
 end
 raw[UIS].p.TouchEnabled=true;size(w,h)
 q=rect(wallet,w,h);assert(wallet.Visible and q.x>=w*.70,"touch wallet crosses the play area")
end
local function hideRail() wait(.25);for _,b in ipairs(buttons) do assert(not b.Visible,"launcher survived modal") end;assert(not wallet.Visible,"wallet survived modal") end
local function showRail() wait(.25);for _,b in ipairs(buttons) do assert(b.Visible,"launcher failed to return "..b.Name) end;assert(wallet.Visible,"wallet failed to return") end
local function click(b) context=ctx;b.Activated:Fire();context=nil;wait(.25) end
local function key(code) context=ctx;UIS.InputBegan:Fire({KeyCode=code},false);context=nil;wait(.25) end
local function closePets() for _,b in ipairs(pgui:GetDescendants()) do if b:IsA("TextButton") and b.Text=="CLOSE" then click(b);return end end error("missing real close") end
-- Fresh player at zero Credits: first-fold wearable preview, then real
-- travel affordances and existing locked item rows (no synthetic purchases).
for _,dims in ipairs({{280,500},{320,568},{390,844},{620,304},{644,304},{750,330},{844,390},{940,410},{1024,768},{1366,768},{1920,1080}}) do
 size(dims[1],dims[2]);click(shop)
 local preview=find(pgui,"ShopStylePreview")
 local travelCard=find(pgui,"FastTravelStoreCard")
 local pin=find(pgui,"WearBuy_signal_pin")
 local scroller=preview.Parent
 local rows={}
 for _,o in ipairs(scroller:GetChildren()) do if o:IsA("Frame") and o.LayoutOrder then table.insert(rows,o) end end
 table.sort(rows,function(a,b)return a.LayoutOrder<b.LayoutOrder end)
 local y=4;local previewY,travelY,pinY
 for _,o in ipairs(rows) do
  if o==preview then previewY=y elseif o==travelCard then travelY=y elseif o==pin.Parent then pinY=y end
  y+=o.Size.Y.Offset+10
 end
 print("SHOP_FIRST_FOLD",dims[1],dims[2],scroller.Size.Y.Offset,previewY,preview.Size.Y.Offset,travelY,pinY)
 assert(previewY and previewY+preview.Size.Y.Offset<=scroller.Size.Y.Offset,"wearable previews clipped first fold")
 assert(travelY and pinY and travelY>previewY and pinY>travelY,"actual shop order")
 assert(p:GetAttribute("CreditedDucks")==0 and pin.Text=="LOCKED" and not pin.Active and not pin.Selectable,"fresh lock/credits changed")
 for _,id in ipairs({"copper_trail","cobalt_badge","prism_crest"}) do
  local art=find(preview,"ShopStyle_"..id);local label=find(preview,"ShopStyleLabel_"..id)
  assert(art:IsA("Frame") and not art.Active and not art.Selectable and #art:GetDescendants()>4 and label.Text~="","real style art/text missing")
  local colors=if id=="copper_trail" then {"C98050","F1B35B"} elseif id=="cobalt_badge" then {"5AA9E5","FFF1CF"} else {"17364D","B1A5F0","63E5D1","F1B35B"}
  for _,hex in ipairs(colors) do
   local target=Color3.fromHex(hex);local has=false
   for _,piece in ipairs(art:GetDescendants()) do if piece:IsA("Frame") then
    assert(not piece.Active and not piece.Selectable,"decorative preview stole input")
    local col=piece.BackgroundColor3
    if col and col.R==target.R and col.G==target.G and col.B==target.B then has=true end
   end end
   assert(has,"preview lost actual wearable palette "..id.." "..hex)
  end
  assert(art.Position.X.Offset>=0 and label.Position.X.Offset>=0 and label.Position.X.Offset+label.Size.X.Offset<=preview.Parent.Size.X.Offset,"style label outside row")
  assert(art.Position.Y.Offset+art.Size.Y.Offset<=label.Position.Y.Offset and label.Position.Y.Offset+label.Size.Y.Offset<=preview.Size.Y.Offset,"style art or caption overlaps")
 end
 local route=find(travelCard,"RouteOpen");local travelButton=find(travelCard,"FastTravelStoreOpen")
 assert(route.Active and route.Selectable and route.Size.Y.Offset>=44 and travelButton.Active and travelButton.Selectable and travelButton.Size.Y.Offset>=44,"travel affordance lost")
 assert(route.Position.X.Offset+route.Size.X.Offset<=travelButton.Position.X.Offset and travelButton.Position.X.Offset+travelButton.Size.X.Offset<=travelCard.Parent.Size.X.Offset,"travel controls overlap")
 closePets();showRail()
end
-- Resize while open, use actual new compact route and Fast Travel
-- controls, and reject disabled item clicks without any purchase.
size(390,844);click(shop);size(620,304)
local preview=find(pgui,"ShopStylePreview")
assert(preview.Size.Y.Offset==58,"open Shop resize did not compact style row")
local pin=find(pgui,"WearBuy_signal_pin")
local oldCredits=p:GetAttribute("CreditedDucks");local oldTokens=petState.Rail.tokens
click(pin);assert(p:GetAttribute("CreditedDucks")==oldCredits and petState.Rail.tokens==oldTokens and not pgui:FindFirstChild("ShopConfirm",true),"locked item click spent or opened quote")
click(find(pgui,"RouteOpen"));assert(find(pgui,"RoutePassHeader"),"actual compact map pass did not navigate")
click(find(pgui,"ExpeditionShop"));assert(find(pgui,"ShopStylePreview"),"Shop route return lost previews")
click(find(pgui,"FastTravelStoreOpen"));assert(tg.FastTravelModal.Visible,"new compact fast travel action did not open existing modal")
click(find(tg,"FastTravelClose"))
if p:GetAttribute("LocalPetPanelOpen") then closePets() end
showRail()
-- Explicit local presentation projection: never advertise removed rows,
-- and the existing unavailable Shop gate cannot be bypassed.
local live=petState.Rail
local off=table.clone(live);off.expedition=table.clone(live.expedition);off.expedition.purchasesEnabled=false
Rep.Dock.PetState:FireClient(p,off);wait(.2)
assert(not shop.Active and not shop.Selectable,"unavailable Shop launcher enabled")
click(shop);assert(not p:GetAttribute("LocalPetPanelOpen"),"unavailable Shop opened")
Rep.Dock.PetState:FireClient(p,live);wait(.2);click(shop)
local partial=table.clone(live);partial.expedition=table.clone(live.expedition);partial.expedition.catalog={}
for _,item in ipairs(live.expedition.catalog) do if item.id~="cobalt_badge" then table.insert(partial.expedition.catalog,item) end end
Rep.Dock.PetState:FireClient(p,partial);wait(.2)
assert(find(pgui,"ShopStyle_copper_trail") and not pgui:FindFirstChild("ShopStyle_cobalt_badge",true) and not pgui:FindFirstChild("WearBuy_cobalt_badge",true),"missing catalog row was advertised")
Rep.Dock.PetState:FireClient(p,live);wait(.2);closePets();showRail()
size(750,330);LASTINPUT=Enum.UserInputType.Touch
click(shop);assert(p:GetAttribute("LocalPetPanelOpen")==true,"shop did not open actual PetClient");assert(text(pgui,"PRACTICE / Earned shop / one item per slot"),"did not select real shop tab");hideRail();assert(petState.Rail.tokens==before,"shop opening spent tokens");closePets();showRail()
-- Closed shop must never be the destination of the PETS launcher or its shortcuts.
for _,open in ipairs({function() click(pets) end,function() key(Enum.KeyCode.P) end,function() key(Enum.KeyCode.ButtonL1) end}) do
 click(shop);assert(text(pgui,"PRACTICE / Earned shop / one item per slot"));assert(find(pgui,"PanelTitle").Text=="Shop");closePets();showRail()
 open();assert(p:GetAttribute("LocalPetPanelOpen")==true);assert(find(pgui,"EggCard_harbor"),"PETS reopened shop instead of eggs for a newcomer");assert(find(pgui,"PanelTitle").Text=="Companions");hideRail();closePets();showRail()
end
-- Actual Voyage tab title follows its page; returning to Pets never lands here.
click(shop);assert(find(pgui,"PanelTitle").Text=="Shop")
click(find(pgui,"ExpeditionVoyage"));assert(find(pgui,"PanelTitle").Text=="Voyage")
closePets();showRail();click(pets);assert(find(pgui,"PanelTitle").Text=="Companions" and find(pgui,"EggCard_harbor"));closePets();showRail()
-- Explicit local server-state projection fixture: actual PetClient handlers,
-- not a gameplay grant. All three openers must choose the actual collection.
local stateBefore=assert(petState.Rail)
local owned=table.clone(stateBefore)
local stack="sproutling|Normal|Normal"
owned.owned={sproutling=1};owned.inventoryVersion=2
owned.inventory={[stack]={species="sproutling",variant="Normal",tier="Normal",count=1}}
for _,equipped in ipairs({false,true}) do
 owned.equipped=if equipped then "sproutling" else ""
 owned.equippedSlots=if equipped then {stack} else {}
 for _,open in ipairs({function() click(pets) end,function() key(Enum.KeyCode.P) end,function() key(Enum.KeyCode.ButtonL1) end}) do
  click(shop);assert(find(pgui,"PanelTitle").Text=="Shop");closePets();showRail()
  Rep.Dock.PetState:FireClient(p,owned);wait(.1)
  open();assert(p:GetAttribute("LocalPetPanelOpen") and find(pgui,"CompanionCollection").Visible,"owned PETS did not reopen collection")
  assert(find(pgui,"PanelTitle").Text=="Companions");closePets();showRail()
  Rep.Dock.PetState:FireClient(p,stateBefore);wait(.1)
 end
end
click(upgrades);assert(ug.UpgradeModal.Visible and p:GetAttribute("LocalUpgradeOpen")==true);hideRail();click(find(ug,"UpgradeClose"));showRail()
click(travel);assert(tg.FastTravelModal.Visible and p:GetAttribute("LocalFastTravelOpen")==true);hideRail();click(find(tg,"FastTravelClose"));showRail()
assert(find(travel,"HarborStatus").Visible and find(travel,"HarborStatus").Text=="LOCK")
-- Hover, press, visible controller focus, no motion on LowFX.
local face=find(shop,"HarborLabel").Parent
local resting=face.Position;shop.MouseButton1Down:Fire();assert(face.Position.Y.Scale>resting.Y.Scale);shop.MouseButton1Up:Fire();assert(face.Position.Y.Scale==resting.Y.Scale)
p:SetAttribute("LowFX",true);shop.MouseButton1Down:Fire();assert(face.Position.Y.Scale==resting.Y.Scale,"LowFX press moved");shop.MouseButton1Up:Fire();p:SetAttribute("LowFX",false)
LASTINPUT=Enum.UserInputType.Gamepad1;shop.SelectionGained:Fire();click(shop);assert(p:GetAttribute("LocalPetPanelOpen"));closePets();showRail();shop.SelectionLost:Fire()
-- Actual earned credits/gems from a genuine physical route and server award.
local function move(x,z) local ox,oz=r.Position.X,r.Position.Z;local dx,dz=x-ox,z-oz;local n=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/(17/30)))
 for i=1,n do r.CFrame=CFrame.new(ox+dx*i/n,9,oz+dz*i/n);r.AssemblyLinearVelocity=Vector3.new(dx/n*30,0,dz/n*30);step(1/30) end;r.AssemblyLinearVelocity=Vector3.zero;wait(.1) end
-- Use a calm lane window; original authority still accepts actual movement.
local C=assert(loadstring(SRC.Config))();local epoch=Rep.Dock:GetAttribute("Epoch")
for _=1,1200 do local dist,eta=C.wave(workspace:GetServerTimeNow()-epoch,2);if not dist and eta>12 then break end;step(1/30) end
move(29,0);move(43,0);move(55,-10);move(0,0);wait(.3)
assert(p:GetAttribute("CreditedDucks")==3 and amount("Credits")=="3","real physical bank did not update credits")
context={player=p};Rep.Dock.PetAction:FireServer("ClaimAchievement","first_light");context=nil;wait(.3)
assert(p:GetAttribute("ExpeditionGems")==1 and amount("Gems")=="1" and amount("Rebirths")=="0","real earned gem projection")
-- A clearly local-only rendering projection exercises display of long balances
-- and nonzero prestige; no action or economy credit is submitted.
p:SetAttribute("ExpeditionPrestige",12);p:SetAttribute("CreditedDucks",123456789);p:SetAttribute("ExpeditionGems",987);wait(.2)
assert(amount("Rebirths")=="12" and amount("Credits")=="123.4M" and amount("Gems")=="987")
-- Actual local hazard priority, not hidden by peripheral UI.
r.CFrame=CFrame.new(0,4,0);wait(.18);assert(lg.DisplayOrder==5);hideRail();for _,b in ipairs(buttons) do click(b) end
assert(not p:GetAttribute("LocalPetPanelOpen") and not ug.UpgradeModal.Visible and not tg.FastTravelModal.Visible)
r.CFrame=CFrame.new(0,9,0);wait(.25);showRail()
local cinema=Instance.new("ScreenGui");cinema.Name="HatchCinema";cinema.Parent=pg;hideRail();cinema:Destroy();showRail()
local loading=Instance.new("ScreenGui");loading.Name="HarborLoading";loading.Parent=pg;hideRail()
for _,k in ipairs({Enum.KeyCode.P,Enum.KeyCode.ButtonL1}) do key(k);assert(not p:GetAttribute("LocalPetPanelOpen"),"keyboard/controller opened during loading") end
for _,b in ipairs(buttons) do click(b) end;assert(not p:GetAttribute("LocalPetPanelOpen") and not ug.UpgradeModal.Visible and not tg.FastTravelModal.Visible)
loading:Destroy();showRail()
-- Normal keyboard and controller opening and closing use the same real action.
for _,k in ipairs({Enum.KeyCode.P,Enum.KeyCode.ButtonL1}) do key(k);assert(p:GetAttribute("LocalPetPanelOpen"));key(k);assert(not p:GetAttribute("LocalPetPanelOpen"));showRail() end
-- A mounted modal is cleared on genuine wrapper detachment; stale signals
-- may not reopen it even though the old HRP still exists as a child.
click(shop);assert(p:GetAttribute("LocalPetPanelOpen"));local char=r.Parent;char.Parent=nil;hideRail();assert(not p:GetAttribute("LocalPetPanelOpen"),"detached pet menu retained")
for _,b in ipairs(buttons) do click(b) end;for _,k in ipairs({Enum.KeyCode.P,Enum.KeyCode.ButtonL1}) do key(k) end
assert(not p:GetAttribute("LocalPetPanelOpen") and not ug.UpgradeModal.Visible and not tg.FastTravelModal.Visible)
char.Parent=workspace;showRail()
click(upgrades);assert(ug.UpgradeModal.Visible);hu.Health=0;hideRail();assert(not ug.UpgradeModal.Visible);click(shop);key(Enum.KeyCode.P);assert(not p:GetAttribute("LocalPetPanelOpen"));hu.Health=100;showRail()
click(travel);assert(tg.FastTravelModal.Visible);r:Destroy();hideRail();assert(not tg.FastTravelModal.Visible);local fake=Instance.new("Folder");fake.Name="HumanoidRootPart";fake.Parent=char
-- Check the actual module and stale click synchronously; a malformed named
-- Folder is not a legitimate mover for the unrelated legacy Sprint script.
assert(not ctx.cache.HarborRail.characterReady(p));context=ctx;for _,b in ipairs(buttons) do b.Activated:Fire() end;context=nil
assert(not p:GetAttribute("LocalPetPanelOpen") and not ug.UpgradeModal.Visible and not tg.FastTravelModal.Visible);fake:Destroy()
r=Instance.new("Part");r.Name="HumanoidRootPart";r.Size=Vector3.new(2,2,1);r.CFrame=CFrame.new(0,9,0);r.AssemblyLinearVelocity=Vector3.zero;r.Parent=char;showRail()
p:SetAttribute("SecretObbyActive",true);hideRail();p:SetAttribute("SecretObbyActive",false);showRail()
print("PASS actual HarborRail: 19 viewport Sprint clearance, four real panels, credits/gems, touch/controller/keyboard, LowFX, hazard/loading, invalid wrapper/dead/replaced root")
