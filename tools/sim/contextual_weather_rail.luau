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
local function rect(b,w,h) local x=b.Position.X.Scale*w+b.Position.X.Offset-(b.AnchorPoint or Vector2.zero).X*b.Size.X.Offset;local y=b.Position.Y.Scale*h+b.Position.Y.Offset-(b.AnchorPoint or Vector2.zero).Y*b.Size.Y.Offset;return {x=x,y=y,w=b.Size.X.Offset,h=b.Size.Y.Offset} end
local function hit(a,b) return math.min(a.x+a.w,b.x+b.w)>math.max(a.x,b.x) and math.min(a.y+a.h,b.y+b.h)>math.max(a.y,b.y) end
local function size(w,h) for _,g in ipairs({lg,pgui,ug,tg,pg.Sprint}) do setSize(g,w,h) end;wait(.25) end
size(844,390);wait(.4)
assert(shop.Active,"actual earned shop projection not ready")
assert(amount("Rebirths")=="0" and amount("Credits")=="0" and amount("Gems")=="0","initial actual currency projection")
-- Actual world event publisher and renderer share the actual mounted rail.
runScript("WorldEventsServer",{})
local weatherScript=runScript("WorldEventsClient",ctx)
local wg=pg.WorldEventLookout
local normal=wg.HarborWeather
local slime=wg.SlimeRain
local state=Rep.Dock.WorldEventState
local function jumpTo(t)
    clock=t-1000;step(0);wait(.6)
end
local function eventSize(w,h)
    size(w,h);setSize(wg,w,h);wait(.2)
end
local function checkCard(card,w,h)
    assert(card.Visible,"weather missing at "..w.."x"..h)
    local q=rect(card,w,h)
    assert(q.x>=0 and q.y>=0 and q.x+q.w<=w and q.y+q.h<=h,"weather outside viewport")
    assert(wallet.Visible,"wallet unexpectedly hidden")
    local boxes={rect(wallet,w,h)}
    for _,b in ipairs(buttons) do if b.Visible then table.insert(boxes,rect(b,w,h)) end end
    for _,b in ipairs(pg.Sprint:GetChildren()) do if b:IsA("TextButton") and b.Visible then table.insert(boxes,rect(b,w,h)) end end
    for i,b in ipairs(boxes) do assert(not hit(q,b),("actual weather overlap %dx%d box%d"):format(w,h,i)) end
end
local views={{750,330},{844,390},{844,410},{390,844},{320,568},{1024,768},{1366,768},{1920,1080},{3840,2160}}
jumpTo(1800)
assert(state:GetAttribute("EventId")~="slime_rain" and state:GetAttribute("ActiveCycle")==1)
for _,d in ipairs(views) do eventSize(d[1],d[2]);checkCard(normal,d[1],d[2]);assert(not slime.Visible) end
local ordinary=assert(workspace:FindFirstChild("LocalHarborPhenomena"))
for _,name in ipairs({"PortalTravel","HarborLoading"}) do
    local overlay=Instance.new("ScreenGui");overlay.Name=name;overlay.Parent=pg
    wait(.2)
    assert(not normal.Visible and ordinary.Parent==nil,"ordinary weather remains active during "..name)
    overlay:Destroy();wait(.2)
    assert(normal.Visible and workspace:FindFirstChild("LocalHarborPhenomena")==ordinary,"ordinary pooled weather failed resume")
end
jumpTo(9000)
assert(state:GetAttribute("EventId")=="slime_rain" and state:GetAttribute("ActiveCycle")==5)
assert(state:GetAttribute("VariantOddsBps")==2000 and state:GetAttribute("VariantsWired")==true)
for _,d in ipairs(views) do
    eventSize(d[1],d[2]);checkCard(slime,d[1],d[2]);assert(not normal.Visible)
    assert(slime.Headline.Text=="SLIME RAIN" and slime.Headline.TextSize>=15)
    assert(slime.Remaining.Text:match("^%d%d:%d%d$") and slime.Remaining.TextSize>=19)
    local compact=d[1]<940 or d[2]<330
    assert(slime.HatchHint.Text==(if compact then "20% SLIME HATCH ODDS" else "20% SLIME HATCH CHANCE") and slime.HatchHint.TextSize>=11)
    assert(slime.TimeRail.Visible==not compact,"original desktop-only meter")
    local base=rect(slime,d[1],d[2])
    for _,name in ipairs({"Headline","Remaining","HatchHint"}) do
        local l=slime[name];local q=rect(l,base.w,base.h)
        assert(q.x>=0 and q.y>=0 and q.x+q.w<=base.w and q.y+q.h<=base.h,"Slime text outside card")
    end
end
-- Existing weather must yield to each actual mount, not run screen spray and
-- pooled 3D weather during a portal/initial-loader transition.
local geometry=assert(workspace:FindFirstChild("LocalHarborPhenomena"))
for _,name in ipairs({"PortalTravel","HarborLoading"}) do
    local overlay=Instance.new("ScreenGui");overlay.Name=name;overlay.Parent=pg
    wait(.2)
    assert(not slime.Visible and not normal.Visible,"weather card survives overlay")
    print("overlay",name,"spray",wg.SlimeSpray.Visible,"geometry still attached",geometry.Parent~=nil)
    assert(not wg.SlimeSpray.Visible and geometry.Parent==nil,"weather FX remains visibly active during "..name)
    overlay:Destroy();wait(.2)
    assert(slime.Visible and wg.SlimeSpray.Visible and workspace:FindFirstChild("LocalHarborPhenomena")==geometry,"pooled weather failed resume")
end
p:SetAttribute("LowFX",true);wait(.2);assert(slime.Visible and not wg.SlimeSpray.Visible)
p:SetAttribute("LocalUpgradeOpen",true);wait(.2);assert(not slime.Visible)
p:SetAttribute("LocalUpgradeOpen",false);wait(.2);assert(slime.Visible)
r.CFrame=CFrame.new(0,4,0);wait(.2);assert(not slime.Visible and not normal.Visible,"urgent water loses priority")
r.CFrame=CFrame.new(0,9,0);wait(.2);assert(slime.Visible)
jumpTo(9480)
for _,d in ipairs(views) do eventSize(d[1],d[2]);checkCard(normal,d[1],d[2]);assert(not slime.Visible) end
weatherScript.Destroying:Fire();wait(.1);assert(not pg:FindFirstChild("WorldEventLookout"))
print("PASS actual WorldEvents/Slime and real wallet/nav/Sprint touch bounds at nine viewports, true clock/20% odds, LowFX/modal/water priority, expiry and teardown")
