-- Actual Lookout + FastTravel modal + PetClient/HatchCinema + portal loader.
-- Client-only receipt/result projections exercise real presentation lifecycle,
-- not a server grant or native screenshot. Real server authority tested separately.
VERBOSE=false
os=setmetatable({clock=function()return clock end},{__index=os})
local p,r,hu=addPlayer("LossLifecycle",844,330,2)
raw[hu].p.MaxHealth=100
net:SetAttribute("Epoch",0);net:SetAttribute("Tally",0);net:SetAttribute("Bright",0)
p:SetAttribute("MapZone","starter");p:SetAttribute("Saved",1);p:SetAttribute("PetMuted",true)
local ctx=petContext(p);ctx.cache.HatchCinema=nil
local cam=Instance.new("Camera");cam.CFrame=CFrame.new(0,14,0);raw[workspace].p.CurrentCamera=cam;raw[cam].p.ViewportSize=Vector2.new(844,330)
local map=make("Folder");map.Name="MapExpansionPolicy";map.Parent=shared;data[map].mod="MapExpansionPolicy"
for _,n in ipairs({"FastTravelAction","FastTravelState"}) do
 if not net:FindFirstChild(n) then local q=Instance.new("RemoteEvent");q.Name=n;q.Parent=net end
end
runScript("Lookout",ctx);runScript("FastTravelClient",ctx);runScript("PetClient",ctx)
local pg=p.PlayerGui;local lg,tg,petGui=pg.Lookout,pg.FastTravelGui,pg.PetLookout
for _,o in ipairs(petGui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
local function wait(s)for _=1,math.ceil(s*30) do step(1/30) end end
local function size(w,h)raw[cam].p.ViewportSize=Vector2.new(w,h);for _,g in ipairs({lg,tg,petGui}) do setSize(g,w,h) end;wait(.2) end
local function visible(o)
 local a=o
 while a and a~=pg do
  if a:IsA("GuiObject") and not a.Visible or a:IsA("ScreenGui") and a.Enabled==false then return false end
  a=a.Parent
 end
 return a==pg
end
local function named(g,n)for _,o in ipairs(g:GetDescendants()) do if o.Name==n then return o end end error("missing "..n) end
local function textButton(g,n)for _,o in ipairs(g:GetDescendants()) do if o:IsA("TextButton") and o.Text==n and visible(o) then return o end end error("missing "..n) end
local function seen(s)
 for _,o in ipairs(lg:GetDescendants()) do if o:IsA("TextLabel") and o.Text:find(s,1,true) and visible(o) then return true end end
 return false
end
local Lost="Flock scattered"
local function fire(kind,n)Rep.Dock.Feedback.OnClientEvent:Fire(kind,n);wait(.1)end
local function click(o)context=ctx;o.Activated:Fire();context=nil;wait(.2)end
local function openTravel()
 click(named(tg,"FastTravelButton"));assert(named(tg,"FastTravelModal").Visible and p:GetAttribute("LocalFastTravelOpen"),"actual travel not open")
end
local function closeTravel()click(named(tg,"FastTravelClose"));assert(not named(tg,"FastTravelModal").Visible and not p:GetAttribute("LocalFastTravelOpen"),"actual travel not closed")end
local function readable()
 assert(seen(Lost),"lost note not visible after actual cover")
 local label
 for _,o in ipairs(lg:GetDescendants()) do if o:IsA("TextLabel") and o.Text:find(Lost,1,true) and visible(o) then label=o;break end end
 local box=assert(label).Parent;local sc=box:FindFirstChildOfClass("UIScale")
 local scale=if sc then sc.Scale else 1
 local v=lg.AbsoluteSize;local w,h=box.Size.X.Offset*scale,box.Size.Y.Offset*scale
 local x=box.Position.X.Scale*v.X+box.Position.X.Offset-box.AnchorPoint.X*w
 local y=box.Position.Y.Scale*v.Y+box.Position.Y.Offset-box.AnchorPoint.Y*h
 assert(w>0 and h>0 and x>=0 and y>=0 and x+w<=v.X and y+h<=v.Y,"loss toast outside viewport")
 wait(3.55);assert(seen(Lost),"less than 4s reading window")
 wait(.65);assert(not seen(Lost),"lost note did not expire")
end
Rep.Dock.FastTravelState:FireClient(p,{revision=1,status="locked",owned=false,canPurchase=false,busy=false,destinations={{id="starter",name="Harbor",unlocked=true,current=true}}})
Rep.Dock.PetState:FireClient(p,{tokens=0,owned={},equipped="",phase="",cooldownUntil=0,marks={},preview=""})
size(844,330)
for _,dt in ipairs({.3,1.5,2}) do
 openTravel();fire("Wave",3);assert(not seen(Lost),"toast visible under actual travel")
 step(dt);assert(not seen(Lost),"toast visible after stalled hidden frame")
 closeTravel();readable()
end
-- Partial reading then actual menu; another cover must not consume visible duration.
fire("Wave",3);wait(.8);assert(seen(Lost))
openTravel();step(1.5);assert(not seen(Lost));closeTravel();readable()
fire("Soak",60);assert(not seen("health left"),"delayed Soak became stale dry news")
print("PASS actual fast travel menu open/close, .3/1.5/2s covered frame hitches, re-cover, 4s readable and no dry Soak")
-- Actual receipt-owned PortalLoading mount/failed teardown. No physical transit granted.
local loader=runScript("PortalLoading",ctx)
p:SetAttribute("PortalTransition","1|loading|outer");wait(.2)
assert(pg:FindFirstChild("PortalTravel"),"actual portal overlay absent")
fire("Wave",3);assert(not seen(Lost));step(2)
p:SetAttribute("PortalTransition","1|failed|outer");wait(.2)
assert(not pg:FindFirstChild("PortalTravel"),"portal teardown failed");readable()
print("PASS actual portal receipt loader mount and failure teardown")
-- Actual hatch scene and real skip/reveal/Later lifecycle; projected receipt,
-- no purchase or award. Both low and full FX.
local catalog=require("./PetCatalog");local egg=catalog.Eggs[1]
local function hatch(low)
 r.CFrame=CFrame.new(egg.position)
 Rep.Dock.PetEffect:FireClient(p,"Hatch",p,"sproutling",egg.position,{eggId=egg.id,eggOdds=egg.pool,
   award={key="sproutling|Normal|Normal",species="sproutling",variant="Normal",tier="Normal"}})
 wait(.1)
 if low then assert(not pg:FindFirstChild("HatchCinema") and lg.Enabled,"LowFX world-only hatch unexpectedly covered HUD")
 else assert(pg:FindFirstChild("HatchCinema") and not lg.Enabled,"real hatch not mounted") end
end
local function skipHatch()
 click(textButton(petGui,"SKIP REVEAL"));wait(.2)
 assert(not pg:FindFirstChild("HatchCinema") and lg.Enabled,"actual hatch not restored")
 local later=textButton(petGui,"Later");assert(p:GetAttribute("LocalPetPanelOpen"),"reveal modal not set")
 assert(not seen(Lost),"urgent note flashed through actual reveal")
 click(later);assert(not p:GetAttribute("LocalPetPanelOpen"),"actual reveal didn't close")
end
p:SetAttribute("LowFX",false);size(844,330)
hatch(false);fire("Wave",3);assert(not seen(Lost));step(1.5);skipHatch();readable()
print("PASS actual full-FX HatchCinema/skip/reveal/Later cover")
p:SetAttribute("LowFX",true);size(390,844)
hatch(true);fire("Wave",3);assert(seen(Lost),"world-only LowFX unnecessarily hid urgent news")
wait(1.5);assert(p:GetAttribute("LocalPetPanelOpen") and not seen(Lost),"real LowFX result modal did not cover")
click(textButton(petGui,"Later"));readable()
p:SetAttribute("LowFX",false);size(390,844)
hatch(false);fire("Wave",3);step(6.3);skipHatch();wait(.2);assert(not seen(Lost),"expired hidden hatch news returned")
print("PASS real LowFX world-only hatch and reveal/dismiss, portrait/landscape, stale covered news expires")
