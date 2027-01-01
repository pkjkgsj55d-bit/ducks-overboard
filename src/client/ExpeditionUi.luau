-- Read-only expedition projection and coastal panel rows. Only PetClient dispatches requests.
local M={}
local scriptRef=getfenv().script
local Shop=if scriptRef then require(scriptRef.Parent:WaitForChild("ExpeditionShopUi")) else require("./ExpeditionShopUi")
local Route=if scriptRef then require(scriptRef.Parent:WaitForChild("ExpeditionRouteUi")) else require("./ExpeditionRouteUi")
local Rail=if scriptRef then require(scriptRef.Parent:WaitForChild("HarborRail")) else require("./HarborRail")
local names={first_light="First light",fresh_paint="Fresh paint",warm_windows="Warm windows",new_roof="New roof",great_light="Great light",long_voyage="Long voyage",deep_water="Deep water",storm_veteran="Storm veteran",harbor_legacy="Harbor legacy",full_flock="Full flock",first_golden="First golden",gold_album="Golden album"}
local function whole(n) return type(n)=="number" and n>=0 and n<1e13 and n%1==0 end
function M.available(s)
 local e=type(s)=="table" and s.expedition
 return type(e)=="table" and e.version==1 and s.practiceOnly==true and whole(s.creditedDucks) and whole(s.lifetimeCreditedDucks) and whole(e.gems) and whole(e.prestige) and type(e.voyage)=="table" and type(e.achievements)=="table" and type(e.wheelEntitlements)=="table" and type(e.wheelRewards)=="table" and type(e.accessories)=="table"
end
function M.goal(s,id)
 if not M.available(s) then return nil end
 for _,a in ipairs(s.expedition.achievements) do if a.id==id and a.available and a.claimable and not a.claimed then return a end end
end
function M.spin(s,id)
 if not M.available(s) then return nil end
 for _,a in ipairs(s.expedition.wheelEntitlements) do if a.id==id and a.eligible and not a.spun then return a end end
end
function M.rechart(s,expected)
 if not M.available(s) then return nil end
 local v=s.expedition.voyage
 if v.eligible and not v.capped and expected==s.expedition.prestige then return v end
end
function M.goals(s)
 local list={}
 for _,a in ipairs(s.expedition.achievements) do if a.available then table.insert(list,a) end end
 table.sort(list,function(a,b)
  local ar=if a.claimable then 0 elseif a.claimed then 2 else 1
  local br=if b.claimable then 0 elseif b.claimed then 2 else 1
  return if ar==br then a.need<b.need or (a.need==b.need and a.id<b.id) else ar<br
 end)
 return list
end
function M.reward(row)
 if row.kind=="gems" then return tostring(row.gems).." gem"..(if row.gems==1 then "" else "s") end
 if row.kind=="accessory" then return "Beacon Charm / +"..row.fallbackGems.." duplicate" end
 if row.kind=="pet" then return row.name.." / "..row.rarity end
 return "Unknown reward"
end
function M.receipt(last,catalog,shopAvailable)
 if type(last)~="table" or type(last.id)~="string" or type(last.receipt)~="table" then return nil end
 local r=last.receipt
 if r.kind=="buy" and Route.label(r.key) then return Route.receipt(r)
 elseif r.kind=="buy" and Shop.label(r.key) then return Shop.label(r.key).." purchased","Spent "..r.amount.." "..(if r.currency=="credits" then "Duck Credits" else "Gems")..". Owned; equip separately."
 elseif r.kind=="prestige" then return "Voyage recharted / +"..r.amount.." gems","New voyage started. All lifetime progress retained."
 elseif r.currency=="pet" and catalog[r.species] then return catalog[r.species].name.." collected",r.variant.." variant / "..r.tier.." tier",r.species
 elseif r.currency=="accessory" then return "Beacon Charm collected",if shopAvailable then "Owned in your wardrobe. Equip under Shop." else "Owned in your archive. Wearable effect not available yet."
 elseif r.currency=="gems" and r.fallback then return "+"..r.amount.." gems / duplicate Charm","Beacon Charm already owned."
 elseif r.currency=="gems" then return "+"..r.amount.." gem"..(if r.amount==1 then "" else "s"),if r.kind=="claim" then "Achievement claimed" else "Earned milestone reward"
 end
end
function M.layout(width)
 local narrow=width<350
 local nav=math.floor((width-30)/3)
 local claimW=if narrow then width-24 else 120
 return {narrow=narrow,nav=nav,claimW=claimW,claimLeft=if narrow then width-24 else width-claimW-35,confirm=math.floor((width-30)/2),oddsText=width-74}
end
-- Presentation only. Reuse HarborRail primitives; the actual parent button,
-- its focus/press listeners, text, enabled state and dispatch remain intact.
local P=Rail.Palette
local function hex(value) return Color3.fromHex(value) end
local function tintGradient(o,top,bottom)
 local g=o:FindFirstChildOfClass("UIGradient")
 o.BackgroundColor3=Color3.new(1,1,1)
 if g then g.Color=ColorSequence.new(hex(top),hex(bottom));g.Rotation=90
 else Rail.gradient(o,top,bottom,90) end
end
local function darkRim(o,width)
 local r=o:FindFirstChildOfClass("UIStroke") or Rail.rim(o,P.ink,width)
 r.Color=hex(P.ink);r.Thickness=width;r.Transparency=0
 r.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
end
local function styledCard(r)
 tintGradient(r,"365E77","182D43")
 darkRim(r,2.5)
 -- Tiny native foam and lower depth edge. Stay behind the real row content.
 local foam=Rail.shape(r,0,0,0,0,P.foam,.5)
 foam.Name="ExpeditionFoam";foam.Position=UDim2.fromOffset(9,3);foam.Size=UDim2.new(1,-18,0,2);foam.BackgroundTransparency=.42
 local lip=Rail.shape(r,0,0,0,0,P.ink,.5)
 lip.Name="ExpeditionLip";lip.Position=UDim2.new(0,8,1,-4);lip.Size=UDim2.new(1,-16,0,2)
end
local function actionColors(id,selected)
 if id=="ExpeditionClaims" or id:match("^Claim_") then return P.gems,"1779BB"
 elseif id=="ExpeditionWheel" or id:match("^Spin_") or id=="WearWheel" then return "B984FF","6841BA"
 elseif id=="ExpeditionVoyage" or id:match("^Rechart") then return P.lime,"379944"
 elseif id=="ExpeditionShop" then return P.coral,P.ruby
 elseif id:match("^Route") or id:match("^FastTravel") then return "59DCE4","2273A5"
 elseif id:match("Unequip") or id:match("Cancel") then return "718CA3","3A506A"
 end
 return P.gold,"D48A25"
end
local function styledAction(b,id,enabled,selected)
 local light,dark=actionColors(id,selected)
 if id:match("Cancel$") then light,dark="718CA3","3A506A" end
 if not enabled then light,dark="718697","3C5265" end
 -- Keep direct action text independent of a UIGradient. The shared button
 -- already owns one noninteractive gloss; tint that highlight, not its parent.
 b.BackgroundColor3=hex(dark)
 local gloss=b:FindFirstChild("HarborGloss")
 if gloss then gloss.BackgroundColor3=hex(light) end
 -- Reuse the bevel; leave the original second stroke and its hover/gamepad
 -- focus callbacks untouched. Selected navigation has a distinct light rim.
 darkRim(b,2)
 local edge=b:FindFirstChildOfClass("UIStroke")
 if selected then edge.Color=hex(P.foam);edge.Thickness=3 end
 b.TextColor3=hex(if enabled then P.foam else "E3ECF1")
 b.TextStrokeColor3=hex(P.ink);b.TextStrokeTransparency=.12
end
local function styledProgress(track,fill,top,bottom)
 Rail.rim(track,P.ink,1.5)
 tintGradient(fill,top,bottom)
end
local function decorateIcon(parent,kind,x,y,side)
 local icon=Rail.icon(parent,kind)
 icon.Position=UDim2.fromOffset(x,y);icon.Size=UDim2.fromOffset(side,side)
 return icon
end
function M.render(c)
 local s=c.state; if not M.available(s) then return end
 c.harborTheme=Rail
 local e=s.expedition; local width=c.width
 local row,text,button,frame,stripe=c.row,c.text,c.button,c.frame,c.stripe
 local cream,gold,mint,muted,ink,mid=c.cream,c.gold,c.mint,c.muted,c.ink,c.mid
 local layout=M.layout(width)
 local shop=Shop.available(s)
 local narrow=layout.narrow
 local order=0
 local focus=nil
 local function card(h,color)
  order+=1; local r=row(h,order,color);styledCard(r);return r
 end
 local function label(p,x,y,w,h,str,size,col,bold)
  local a=text(p,x,y,w,h,str,size,col,true,if bold then Enum.Font.FredokaOne else Enum.Font.GothamMedium)
  if bold then a.TextStrokeColor3=hex(P.ink);a.TextStrokeTransparency=.20 end
  return a
 end
 local function action(p,x,y,w,h,caption,id,enabled,callback)
  local b=button(p,x,y,w,h,caption,if enabled then gold else mid)
  b.Name=id; b.Active=enabled; b.Selectable=enabled
  styledAction(b,id,enabled,false)
  b.Activated:Connect(function() if enabled then callback() end end)
  return b
 end
 local nav=card(54,gold); nav.Name="ExpeditionNav"
 local modes={{"Claims","GEMS"},{"Wheel","WHEEL"},{"Voyage","REBIRTH"}}
 if shop then table.insert(modes,{"Shop","SHOP"}) end
 local bw=if shop then Shop.navWidth(width) else layout.nav
 for i,v in ipairs(modes) do
  local b=action(nav,8+(i-1)*(bw+6),5,bw,44,v[2],"Expedition"..v[1],true,function() c.select(v[1]) end)
  if bw<80 then b.TextSize=11 end
  if c.mode==v[1] or c.mode=="Routes" and v[1]=="Shop" then styledAction(b,"Expedition"..v[1],true,true);focus=b end
 end
 local title,detail,pet=M.receipt(e.lastReceipt,c.catalog,shop)
 local receipt=type(e.lastReceipt)=="table" and type(e.lastReceipt.receipt)=="table" and e.lastReceipt.receipt or nil
 local isRouteReceipt=receipt and receipt.kind=="buy" and Route.label(receipt.key)~=nil
 if title and receipt.kind==(if c.mode=="Claims" then "claim" elseif c.mode=="Wheel" then "spin" elseif c.mode=="Shop" or c.mode=="Routes" then "buy" else "prestige")
  and (c.mode~="Shop" or not isRouteReceipt) and (c.mode~="Routes" or isRouteReceipt) then
  local r=card(80,mint); r.Name="ExpeditionReceipt"
  local tx=12
  if pet then
   local view=c.make(r,"ViewportFrame",{Position=c.U(7,5),Size=c.U(72,70),BackgroundTransparency=1})
   c.mount(view,pet,false); tx=84
  elseif width>=350 then
   decorateIcon(r,if receipt.kind=="prestige" then "rebirth" elseif receipt.kind=="buy" and receipt.currency=="credits" then "credits" elseif receipt.currency=="accessory" then "shop" else "gems",11,12,52);tx=74
  end
  label(r,tx,5,width-tx-12,26,title,17,mint,true)
  label(r,tx,32,width-tx-12,42,detail,12,cream,false)
 end
 if c.mode=="Claims" then
  local goals=M.goals(s)
  if not goals[1] or not goals[1].claimable then
   local header=card(72,gold)
   local tx=12
   if width>=420 then decorateIcon(header,"gems",10,9,54);tx=72 end
   label(header,tx,7,width-tx-12,25,"Earned gems / achievements",19,hex(P.gems),true)
   label(header,tx,34,width-tx-12,31,"Rescue ducks, complete a full flock and find golden ducks. Claim once per milestone.",12,cream,false)
  end
  for _,a in ipairs(goals) do
   local card=card(if narrow then 105 else 76,if a.claimable then gold else muted)
   local right=layout.claimW
   local left=layout.claimLeft
   label(card,12,5,left,24,names[a.id] or a.id,16,cream,true)
   label(card,12,29,left,21,tostring(a.progress).." / "..a.need.."  |  +"..a.gems.." gems",12,muted,false)
   local line=frame(card,12,51,left,4,ink,2)
   local fill=frame(line,0,0,math.floor(left*math.clamp(a.progress/math.max(1,a.need),0,1)),4,mint,2)
   styledProgress(line,fill,P.gems,"187ABC")
   action(card,if narrow then 12 else width-right-12,if narrow then 58 else 16,right,44,if a.claimed then "CLAIMED" elseif a.claimable then "CLAIM +"..a.gems else "IN PROGRESS","Claim_"..a.id,a.claimable and not a.claimed,function() c.send("ClaimAchievement",a.id) end)
  end
 elseif c.mode=="Wheel" then
  local header=card(92,gold); local owned=e.accessories.beacon_charm==true
  label(header,12,5,width-24,27,"Earned milestone wheel",19,gold,true)
  label(header,12,32,width-24,54,"Free, once per physical milestone. No purchase, expiry or rerolls. Beacon Charm: "..(if owned then "OWNED; duplicate grants 3 gems." elseif shop then "not owned; wearable when earned." else "not owned; wearable effect unavailable."),12,cream,false)
  if owned and shop then
   local charm=card(64,mint)
   action(charm,12,10,width-24,44,if Shop.equipped(s,"beacon_charm") then "CHARM EQUIPPED / WARDROBE" else "EQUIP BEACON CHARM","WheelCharm",true,function()
    if Shop.equip(s,"beacon_charm") then c.send("EquipExpeditionItem","beacon_charm") else c.select("Shop") end
   end)
  end
  -- Proportional nautical enamel bands, exact server weights and text alternatives.
  local odds=card(166,mint); odds.Name="WheelOdds"
  label(odds,12,4,width-24,23,"All possible rewards / disclosed odds",14,cream,true)
  local colors={hex(P.gems),hex(P.gold),hex("CA9AFF"),hex("7CCBFF"),hex(P.coral)}
  local x=12
  for i,r in ipairs(e.wheelRewards) do
   local w=math.floor((width-24)*r.weight/10000)
   if w>0 then
    local band=stripe(odds,x,30,w,8,colors[i] or mint);Rail.rim(band,P.ink,1)
   end; x+=w
   label(odds,12,40+(i-1)*24,layout.oddsText,24,M.reward(r),if narrow then 11 else 12,cream,false)
   text(odds,width-68,40+(i-1)*24,56,24,string.format("%.0f%%",r.weight/100),13,colors[i] or mint,false)
  end
  -- Earned unspent entitlement appears first; never imply urgency.
  local list=table.clone(e.wheelEntitlements)
  table.sort(list,function(a,b) if a.eligible~=b.eligible then return a.eligible end; return a.physical<b.physical end)
  for _,a in ipairs(list) do
   local p=card(76,if a.eligible then gold else muted)
   label(p,12,5,width-142,26,a.physical.." physical rescues",16,cream,true)
   label(p,12,31,width-142,29,if a.spun then "Reward received" else if a.eligible then "Available / no cost" else tostring(math.min(e.physical,a.physical)).." / "..a.physical,12,muted,false)
   action(p,width-124,16,112,44,if a.spun then "USED" elseif a.eligible then "FREE SPIN" else "LOCKED","Spin_"..a.id,a.eligible and not a.spun,function() c.send("SpinMilestone",a.id) end)
  end
 elseif c.mode=="Routes" and Route.present(s) then
  focus=Route.render(c,card,label,action) or focus
 elseif c.mode=="Shop" and shop then
  if Route.present(s) then
   local route=card(76,mint); route.Name="RouteEntry"
   label(route,12,4,width-24,22,"Stormglass / "..e.permitChainCount.." of 3 certificates",15,mint,true)
   action(route,12,28,width-24,44,"MAP PASS / EARNED CERTIFICATES","RouteOpen",true,function() c.select("Routes") end)
  end
  focus=Shop.render(c,card,label,action) or focus
 else
  local v=e.voyage
  local p=card(94,gold)
  local tx=12
  if width>=420 then decorateIcon(p,"rebirth",10,6,54);tx=72 end
  label(p,tx,5,width-tx-12,28,"Voyage "..(e.prestige+1).." / Prestige "..e.prestige,21,hex(P.lime),true)
  label(p,tx,34,width-tx-12,25,if v.capped then "Maximum prestige" else v.banked.." / "..v.required.." physical rescues this voyage",13,cream,false)
  local track=frame(p,12,65,width-24,9,ink,4)
  local fill=frame(track,0,0,math.floor((width-24)*math.clamp(if v.capped then 1 else v.banked/math.max(1,v.required),0,1)),9,mint,4)
  styledProgress(track,fill,P.lime,"379944")
  local info=card(110,mint)
  label(info,12,5,width-24,26,"Ordinary credits: "..string.format("%.1fx",v.multiplierBps/10000),17,mint,true)
  label(info,12,34,width-24,70,if v.capped then "Maximum reached. Your progress, wallets, XP and pets are retained." else "Next prestige: +"..v.nextGems.." gems and "..string.format("%.1fx",math.min(20000,v.multiplierBps+1000)/10000).." ordinary credits. Event 250x remains exact, not stacked. Only voyage rescue counter resets; keep lifetime rescues, XP, lighthouse, wallets and pets.",12,cream,false)
  if c.expected~=nil then
   local confirm=card(130,gold); confirm.Name="RechartConfirm"
   label(confirm,12,5,width-24,28,"Confirm rebirth?",20,gold,true)
   label(confirm,12,31,width-24,48,"Reset this voyage counter only. Keep all balances, pets and lifetime progress. Receive +"..v.nextGems.." gems.",12,cream,false)
   local half=layout.confirm
   focus=action(confirm,12,82,half,44,"CANCEL","RechartCancel",true,c.cancel)
   action(confirm,18+half,82,half,44,"CONFIRM","RechartYes",M.rechart(s,c.expected)~=nil,function() c.send("RechartVoyage",c.expected,true) end)
  else
   local r=card(64,gold)
   action(r,12,10,width-24,44,if v.capped then "PRESTIGE MAX" elseif v.eligible then "REVIEW REBIRTH" else v.remaining.." RESCUES TO REBIRTH","RechartReview",v.eligible and not v.capped,c.review)
  end
 end
 return focus
end
return M
