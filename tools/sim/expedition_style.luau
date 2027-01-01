-- Actual authored world, real server projection, real client menu/controls.
-- One actual physical route first. Large milestone state uses the same explicit
-- server-owned roster/receipt fixture technique as expedition.luau, never
-- forged client attributes or a fabricated PetState. No live economy.
VERBOSE=false
local Pet=server.cache.PetService
local records={}
local join=Pet.join
Pet.join=function(player,record) records[player]=record;return join(player,record) end
local A=once("ExpeditionStyle")
local p,r=A.p,A.r
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.7)
local record=assert(records[p])
local function state() return assert(petState[p.Name]) end
local function exp() return state().expedition end
local function walk(x,z)
 for _=1,1500 do
  local at=r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then r.AssemblyLinearVelocity=Vector3.zero;wait(.15);return end
  local go=math.min(d,18/30);r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
  r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18);step(1/30)
 end
 error("actual walk did not finish")
end
walk(0,-164);walk(100,-164);walk(100,-100)
local cell=M.starterCell(100,-100)
local spots={}
for _,site in ipairs(C.Spots) do if site.cell==cell.id then table.insert(spots,site) end end
table.sort(spots,function(a,b) return (a.x-100)^2+(a.z+100)^2<(b.x-100)^2+(b.z+100)^2 end)
for i=1,3 do walk(spots[i].x,spots[i].z) end
walk(100,-100)
check(record.total>=3 and state().creditedDucks==record.total and exp().physical==record.total,"actual physical first banks")
local initialPhysical=record.total
local ctx=petContext(p)
os=setmetatable({clock=function() return clock end},{__index=os})
local client=runScript("PetClient",ctx)
local gui=assert(p.PlayerGui:FindFirstChild("PetLookout"))
for _,o in ipairs(gui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
setSize(gui,844,390);wait(1.4)
local function named(id)
 for _,o in ipairs(gui:GetDescendants()) do if o.Name==id then return o end end
end
local function button(id)
 local o=assert(named(id),"missing actual "..id);check(o:IsA("TextButton"),id.." is not actual button");return o
end
local function click(id)
 local b=button(id)
 check(b.Active and b.Selectable and b.Size.Y.Offset>=44,id.." not enabled/44px")
 b.Activated:Fire();wait(.45)
end
local function visibleText(s)
 for _,o in ipairs(gui:GetDescendants()) do if o:IsA("TextLabel") and o.Text:find(s,1,true) then return true end end
 return false
end
local function styleAndBounds(w,h)
 local _,_,panelW=ctx.cache.PetUiPolicy.measure(w,h)
 local width=panelW-51
 local cards,actions=0,0
 for _,o in ipairs(gui:GetDescendants()) do
  if o:IsA("Frame") and o:FindFirstChild("ExpeditionFoam") then
   cards+=1
   local rim=o:FindFirstChildOfClass("UIStroke")
   check(rim and rim.Thickness==2.5 and o.ExpeditionFoam.Active==false and o.ExpeditionLip.Active==false,"actual styled card")
   for _,b in ipairs(o:GetChildren()) do if b:IsA("TextButton") then
    actions+=1
    local q=b.Position;local z=b.Size
    local edge=b:FindFirstChildOfClass("UIStroke")
    check(z.Y.Offset>=44 and q.X.Offset>=0 and q.Y.Offset>=0 and q.X.Offset+z.X.Offset<=width and q.Y.Offset+z.Y.Offset<=o.Size.Y.Offset,"actual action bounds "..b.Name)
    local gloss=b:FindFirstChild("HarborGloss")
    local gradients,rims,glosses=0,0,0
    for _,child in ipairs(b:GetChildren()) do
     if child:IsA("UIGradient") then gradients+=1
     elseif child.Name=="HarborButtonRim" then rims+=1
     elseif child.Name=="HarborGloss" then glosses+=1 end
    end
    check(gradients==0 and rims==1 and glosses==1 and gloss and gloss.Active==false and gloss.Selectable==false and gloss:FindFirstChildOfClass("UIGradient"),"action text untinted; one noninteractive gloss/rim "..b.Name)
    check(edge and edge.Thickness>=2 and b.TextStrokeTransparency<=.12 and b.Text~="","actual bold usable action "..b.Name)
    local id=b.Name
    local body=if not b.Active then "3C5265"
      elseif id:match("Cancel$") then "3A506A"
      elseif id=="ExpeditionClaims" or id:match("^Claim_") then "1779BB"
      elseif id=="ExpeditionWheel" or id:match("^Spin_") or id=="WearWheel" then "6841BA"
      elseif id=="ExpeditionVoyage" or id:match("^Rechart") then "379944"
      elseif id=="ExpeditionShop" then "D7334C"
      elseif id:match("^Route") or id:match("^FastTravel") then "2273A5"
      elseif id:match("Unequip") or id:match("Cancel") then "3A506A"
      else "D48A25"
    local want=Color3.fromHex(body)
    local title=Color3.fromHex(if b.Active then "FFFDF1" else "E3ECF1")
    check(b.BackgroundColor3.R==want.R and b.BackgroundColor3.G==want.G and b.BackgroundColor3.B==want.B and b.TextColor3.R==title.R and b.TextColor3.G==title.G and b.TextColor3.B==title.B,"solid semantic body and untouched readable title "..id)
    check(b.Active==b.Selectable,"focus and disabled state differ "..b.Name)
   end end
  end
 end
 check(cards>0 and actions>0,"no actual styled controls")
 local nav=assert(named("ExpeditionNav"));local high=0
 for _,b in ipairs(nav:GetChildren()) do if b:IsA("TextButton") and b:FindFirstChildOfClass("UIStroke").Thickness==3 then high+=1 end end
 check(high==1,"exact one selected nav rim")
end
local function allSizes()
 for _,v in ipairs({{280,500},{320,568},{390,844},{620,304},{750,330},{844,390},{1366,768},{3840,2160}}) do
  setSize(gui,v[1],v[2]);wait(.25);styleAndBounds(v[1],v[2])
 end
end
click("HarborShopButton");check(p:GetAttribute("LocalPetPanelOpen") and named("FastTravelStoreCard"),"real Shop opens")
allSizes()
click("ExpeditionClaims");allSizes()
local gems=exp().gems
check(button("Claim_first_light").Active,"first claim earned")
click("Claim_first_light")
check(exp().gems==gems+1 and exp().lastReceipt.receipt.kind=="claim" and named("ExpeditionReceipt"),"actual claim receipt")
check(not button("Claim_first_light").Active,"duplicate claim disabled")
button("Claim_first_light").Activated:Fire();wait(.4);check(exp().gems==gems+1,"disabled cannot duplicate")
click("ExpeditionWheel");allSizes()
check(named("WheelOdds") and not button("Spin_voyage_30").Active,"free wheel locked without physical proof")
click("ExpeditionVoyage");allSizes()
check(not button("RechartReview").Active,"real rebirth locked")
-- Explicit server-owned long-roster fixture, like comprehensive expedition
-- test; no client-written balance. Bank receipt APIs are production code.
record.total=100
Pet.bank(p,120);wait(.5)
check(exp().physical==100 and state().creditedDucks==initialPhysical+120,"real server projection refreshed")
click("ExpeditionWheel")
check(button("Spin_voyage_30").Active,"earned free wheel available")
click("Spin_voyage_30");wait(1.5)
check(exp().lastReceipt.receipt.kind=="spin" and named("ExpeditionReceipt") and not button("Spin_voyage_30").Active,"actual free wheel receipt and no repeat")
click("ExpeditionVoyage")
check(button("RechartReview").Active,"earned rebirth available");click("RechartReview")
check(named("RechartConfirm") and visibleText("Keep all balances"),"exact confirmation disclosure");allSizes()
local credits=state().creditedDucks;local prestige=exp().prestige
click("RechartCancel");check(not named("RechartConfirm") and exp().prestige==prestige,"cancel no grant")
click("RechartReview");click("RechartYes")
check(exp().prestige==prestige+1 and state().creditedDucks==credits and exp().lastReceipt.receipt.kind=="prestige","actual rebirth preserves wallet")
click("ExpeditionShop");allSizes()
check(button("WearBuy_signal_pin").Active,"verified earned store price")
click("WearBuy_signal_pin");check(named("ShopConfirm") and visibleText("Spend exactly 15 Duck Credits"),"exact purchase quote");allSizes()
click("ShopCancel");check(not named("ShopConfirm") and state().creditedDucks==credits,"shop cancel no spend")
click("WearBuy_signal_pin");click("ShopYes")
check(state().creditedDucks==credits-15 and exp().ownedItems.signal_pin==true and named("ExpeditionReceipt"),"real exact spend15")
click("WearEquip_signal_pin");check(exp().wearables.signal=="signal_pin","actual equip")
click("WearUnequip_signal");check(exp().wearables.signal==nil,"actual unequip")
click("RouteOpen");allSizes()
check(named("RoutePassHeader") and named("RouteGateRequirements") and visibleText("Free travel at the world gate"),"actual gate requirements")
check(not button("RouteBuy_breakwater_permit").Active,"sequential certificate denied")
-- Another explicit legitimate server bank fixture for permit price.
Pet.bank(p,30);wait(.5)
check(button("RouteBuy_outer_permit").Active,"first permit now available")
local before=state().creditedDucks
click("RouteBuy_outer_permit");check(named("RouteConfirm") and visibleText("Spend exactly 120 Duck Credits"),"exact route quote");allSizes()
click("RouteCancel");check(not named("RouteConfirm") and state().creditedDucks==before,"route cancel no spend")
click("RouteBuy_outer_permit");click("RouteYes")
check(exp().permitChainCount==1 and state().creditedDucks==before-120 and not button("RouteBuy_outer_permit").Active,"actual permit purchase exactly120")
check(server.cache.MapExpansionSession.zone(p)=="starter" and p:GetAttribute("MapZone")=="starter","certificate did not travel")
-- Actual keyboard/gamepad navigation survives dynamic re-render and no
-- decorative Frame captures input or replaces a real action.
LASTINPUT=Enum.UserInputType.Gamepad1
click("ExpeditionShop");click("RouteOpen")
local selected=svcget("GuiService").SelectedObject
check(selected and selected:IsDescendantOf(gui) and selected:IsA("TextButton") and selected.Selectable,"actual selectable gamepad focus not stale")
client.Destroying:Fire();wait(.3)
check(not gui.Parent and not p:GetAttribute("LocalPetPanelOpen"),"actual PetClient teardown")
print("PASS actual themed Expedition cards and controls at 8 sizes, earned claim/wheel/rebirth/wardrobe/permit receipts, exact cancel/spend and focus")
