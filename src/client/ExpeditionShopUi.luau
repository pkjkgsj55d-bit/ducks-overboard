-- Earned-only Practice shop/wardrobe presentation. Every grant/equip is server-authoritative.
local M={}
local supported={
 signal_pin={slot="signal",label="Signal Pin",desc="Gold chest pin and starter-harbor compass pulse. Standard cues remain free.",color="EBC27A"},
 copper_trail={slot="trail",label="Copper Trail",desc="Warm copper-colored movement ribbon.",color="DE9872"},
 cobalt_badge={slot="badge",label="Cobalt Badge",desc="Cobalt chest badge.",color="85B5EA"},
 solar_trail={slot="trail",label="Solar Trail",desc="Sunlit gold movement ribbon.",color="FFD27D"},
 prism_crest={slot="crest",label="Prism Crest",desc="Prismatic head crest.",color="BFC7FF"},
 beacon_charm={slot="charm",label="Beacon Charm",desc="Lighthouse charm earned from the free milestone wheel.",color="9DE8DA"},
}
local function whole(n) return type(n)=="number" and n>=0 and n<1e13 and n%1==0 end
function M.available(s)
 local e=type(s)=="table" and s.expedition
 return type(e)=="table" and s.practiceOnly==true and e.version==1 and e.purchasesEnabled==true and e.accessoryEffectsAvailable==true and type(e.catalog)=="table" and type(e.wearables)=="table" and type(e.ownedItems)=="table" and type(e.accessories)=="table" and whole(s.creditedDucks) and whole(e.gems) and whole(e.physical) and whole(e.prestige)
end
function M.catalogItem(s,id)
 if not M.available(s) or not supported[id] or id=="beacon_charm" then return nil end
 for _,row in ipairs(s.expedition.catalog) do
  if row.id==id and row.slot==supported[id].slot and (row.currency=="gems" or row.currency=="credits") and whole(row.cost) and whole(row.physical) and whole(row.prestige) then return row end
 end
end
function M.label(id) return supported[id] and supported[id].label end
function M.owned(s,id)
 if not M.available(s) or not supported[id] then return false end
 if id=="beacon_charm" then return s.expedition.accessories[id]==true end
 local item=M.catalogItem(s,id)
 return item~=nil and item.owned==true and s.expedition.ownedItems[id]==true
end
function M.equipped(s,id)
 return M.owned(s,id) and s.expedition.wearables[supported[id].slot]==id
end
function M.buy(s,id)
 local row=M.catalogItem(s,id)
 if not row or row.owned or M.owned(s,id) or not row.canBuy or not row.unlocked or not row.affordable then return nil end
 local wallet=if row.currency=="gems" then s.expedition.gems else s.creditedDucks
 if wallet<row.cost or s.expedition.physical<row.physical or s.expedition.prestige<row.prestige then return nil end
 return row
end
function M.quote(s,id)
 local row=M.buy(s,id)
 if row then return {id=id,cost=row.cost,currency=row.currency} end
end
function M.confirm(s,quote)
 if type(quote)~="table" then return nil end
 local row=M.buy(s,quote.id)
 return row and row.cost==quote.cost and row.currency==quote.currency and row or nil
end
function M.equip(s,id) return M.owned(s,id) and not M.equipped(s,id) end
function M.unequip(s,slot)
 if not M.available(s) then return false end
 local id=s.expedition.wearables[slot]
 return id~=nil and supported[id]~=nil and supported[id].slot==slot and M.equipped(s,id)
end
function M.items(s)
 local list={}
 if not M.available(s) then return list end
 for _,row in ipairs(s.expedition.catalog) do
  local good=M.catalogItem(s,row.id)
  if good then table.insert(list,good) end
 end
 table.insert(list,{id="beacon_charm",slot="charm",name="Beacon Charm",owned=M.owned(s,"beacon_charm")})
 local function priority(a)
  return if M.equipped(s,a.id) then 0 elseif M.owned(s,a.id) then 1 elseif M.buy(s,a.id) then 2 else 3
 end
 table.sort(list,function(a,b)
  local pa,pb=priority(a),priority(b)
  if pa~=pb then return pa<pb end
  if a.id=="beacon_charm" then return false elseif b.id=="beacon_charm" then return true end
  if a.physical~=b.physical then return a.physical<b.physical end
  return a.id<b.id
 end)
 return list
end
function M.navWidth(w) return math.floor((w-36)/4) end
function M.layout(w)
 local narrow=w<420
 return {narrow=narrow,action=if narrow then w-24 else 126,info=if narrow then w-80 else w-220,confirm=math.floor((w-30)/2)}
end
local function icon(c,p,x,y,id)
 local item=supported[id]; local color=c.hex(item.color)
 local box=c.frame(p,x,y,49,48,c.ink,8)
 -- The owned PetClient render path supplies the shared theme. Legacy direct
 -- route fixtures may use the original lightweight graphic below.
 local T=c.harborTheme
 if T then
  box.BackgroundColor3=Color3.fromHex("FFFFFF")
  T.gradient(box,"405E76","1C3046",90);T.rim(box,T.Palette.ink,2)
  local function shape(x,y,w,h,col,rad,rot) return T.outlined(box,x,y,w,h,col,rad,rot,T.Palette.ink) end
  local function paint(x,y,w,h,col,rad,rot) return T.shape(box,x,y,w,h,col,rad,rot) end
  local tint=item.color
  if item.slot=="trail" then
   shape(.19,.32,.66,.15,tint,.36,-24);shape(.27,.60,.58,.13,tint,.36,-24)
   paint(.29,.34,.35,.035,"FFFDF1",.5,-24)
  elseif item.slot=="charm" then
   shape(.37,.25,.27,.57,tint,.12);shape(.29,.13,.43,.22,"FFF3B0",.12)
   paint(.39,.38,.23,.08,"FFFFFF",.4);shape(.27,.76,.47,.12,tint,.3)
  elseif item.slot=="crest" then
   shape(.14,.40,.32,.32,tint,.08,45);shape(.43,.20,.36,.50,"B3A0FF",.08,45)
   paint(.48,.25,.14,.10,"FFFDF1",.3,45)
  elseif item.slot=="badge" then
   shape(.20,.18,.60,.60,tint,.19);shape(.32,.30,.36,.36,"265A9D",.15)
   paint(.26,.24,.34,.06,"E7F5FF",.4)
  else
   shape(.23,.17,.54,.50,tint,.30);shape(.43,.58,.14,.20,tint,.10)
   paint(.32,.24,.26,.06,"FFFDF1",.4)
  end
  paint(.15,.89,.70,.035,T.Palette.foam,.5)
  return
 end
 c.stripe(box,5,42,39,2,color)
 -- Graphic category glyph, not a claim this is the actual 3D item.
 if item.slot=="trail" then
  c.stripe(box,9,12,32,5,color).Rotation=-22
  c.stripe(box,13,24,25,4,color).Rotation=-22
 elseif item.slot=="charm" then
  c.frame(box,19,11,11,25,color,2); c.frame(box,15,8,19,10,color,3); c.stripe(box,12,35,25,3,color)
 elseif item.slot=="crest" then
  c.frame(box,10,20,12,12,color,2).Rotation=45; c.frame(box,25,12,12,20,color,2).Rotation=45
 elseif item.slot=="badge" then
  c.frame(box,12,9,26,25,color,5); c.frame(box,18,14,14,14,c.mid,3)
 else
  c.frame(box,14,9,21,22,color,10); c.stripe(box,22,28,5,10,color)
 end
end
function M.render(c,card,label,action)
 local s=c.state; if not M.available(s) then return nil end
 local e=s.expedition; local w=c.width; local g=M.layout(w)
 local items=M.items(s)
 local hasAction=items[1] and (M.owned(s,items[1].id) or M.buy(s,items[1].id))
 if not hasAction then
  local intro=card(78,c.gold)
  local tx=12
  if c.harborTheme and w>=420 then local i=c.harborTheme.icon(intro,"shop");i.Position=UDim2.fromOffset(10,9);i.Size=UDim2.fromOffset(54,54);tx=72 end
  label(intro,tx,5,w-tx-12,26,"Harbor shop / wardrobe",19,c.gold,true)
  label(intro,tx,31,w-tx-12,43,"Spend earned Credits or Gems. Buy once, then choose what to wear. One per slot; visible on your avatar.",12,c.cream,false)
 end
 -- Fast Travel is a separate optional platform pass, never an earned-item grant.
 local travel=card(154,c.mint); travel.Name="FastTravelStoreCard"
 local tx=12
 if c.harborTheme and w>=420 then local i=c.harborTheme.icon(travel,"travel");i.Position=UDim2.fromOffset(10,10);i.Size=UDim2.fromOffset(54,54);tx=72 end
 label(travel,tx,5,w-tx-12,26,"Fast Travel Pass",18,c.gold,true)
 label(travel,tx,32,w-tx-12,64,"Optional game pass. Travel only to areas already earned through their portals. Review availability and actual price separately.",12,c.cream,false)
 action(travel,12,103,w-24,44,"OPEN FAST TRAVEL PASS","FastTravelStoreOpen",true,function()
  local players=game:GetService("Players")
  local pg=players.LocalPlayer and players.LocalPlayer:FindFirstChild("PlayerGui")
  local travelGui=pg and pg:FindFirstChild("FastTravelGui")
  if travelGui then travelGui:SetAttribute("OpenStoreRequest",(travelGui:GetAttribute("OpenStoreRequest") or 0)+1) end
 end)

 local focus=nil
 for _,r in ipairs(items) do
  local id=r.id; local item=supported[id]; local owned=M.owned(s,id); local equipped=M.equipped(s,id)
  local buy=M.buy(s,id); local isCharm=id=="beacon_charm"
  local h=if g.narrow then 160 else 103
  local p=card(h,if equipped then c.mint elseif buy then c.gold else c.muted)
  icon(c,p,10,9,id)
  label(p,68,5,g.info,25,item.label,16,c.cream,true)
  local existing=e.wearables[item.slot]
  local status
  if equipped then status="EQUIPPED / "..string.upper(item.slot)
  elseif owned then status="OWNED / "..(if existing and M.label(existing) then "replace "..M.label(existing) else string.upper(item.slot))
  elseif isCharm then status="Earn from free milestone wheel"
  else
   local currency=if r.currency=="credits" then "Credits" else "Gems"
   status=r.cost.." "..currency
   if not r.unlocked then status..=" / "..math.min(e.physical,r.physical).."/"..r.physical.." rescues"; if r.prestige>0 then status..=" / P"..math.min(e.prestige,r.prestige).."/"..r.prestige end
   elseif not r.affordable then status..=" / Not enough "..currency end
  end
  label(p,68,30,g.info,if g.narrow then 44 else 34,status,12,if equipped then c.mint elseif buy then c.gold else c.muted,false)
  label(p,12,if g.narrow then 76 else 65,if g.narrow then w-24 else w-g.action-36,if g.narrow then 34 else 34,item.desc,11,c.cream,false)
  local text,bid,enabled,callback
  if equipped then text,bid,enabled,callback="UNEQUIP","WearUnequip_"..item.slot,true,function() c.send("UnequipExpeditionItem",item.slot) end
  elseif owned then text,bid,enabled,callback=if existing then "REPLACE" else "EQUIP","WearEquip_"..id,true,function() c.send("EquipExpeditionItem",id) end
  elseif isCharm then text,bid,enabled,callback="WHEEL","WearWheel",true,function() c.select("Wheel") end
  else text,bid,enabled,callback=if buy then "REVIEW BUY" elseif not r.unlocked then "LOCKED" else "NEED FUNDS","WearBuy_"..id,buy~=nil,function() c.shopReview(id) end end
  action(p,if g.narrow then 12 else w-g.action-12,if g.narrow then 112 else 29,g.action,44,text,bid,enabled,callback)
  if c.shopQuote and c.shopQuote.id==id then
   local q=c.shopQuote
   local confirm=card(123,c.gold); confirm.Name="ShopConfirm"
   label(confirm,12,5,w-24,27,"Buy "..item.label.."?",19,c.gold,true)
   label(confirm,12,33,w-24,38,"Spend exactly "..q.cost.." "..(if q.currency=="credits" then "Duck Credits" else "Gems")..". Keep lifetime earnings; equip separately.",12,c.cream,false)
   focus=action(confirm,12,75,g.confirm,44,"CANCEL","ShopCancel",true,c.shopCancel)
   action(confirm,18+g.confirm,75,g.confirm,44,"CONFIRM BUY","ShopYes",M.confirm(s,q)~=nil,function() c.send("BuyExpeditionItem",id) end)
  end
 end
 return focus
end
return M
