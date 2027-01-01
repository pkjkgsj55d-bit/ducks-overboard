-- Server-state route certificate presentation; never authorizes or starts travel.
local M={}
local scriptRef=getfenv().script
local Mission=if scriptRef then require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Mission")) else require("../shared/Mission")
local ids={"outer_permit","breakwater_permit","tempest_permit"}
local names={outer_permit="Outer Harbor Permit",breakwater_permit="Breakwater Permit",tempest_permit="Tempest Permit"}
local function whole(n) return type(n)=="number" and n>=0 and n<1e13 and n%1==0 end
function M.label(id) return names[id] end
function M.present(s)
 local e=type(s)=="table" and s.expedition
 if type(e)~="table" or s.practiceOnly~=true or e.version~=1 or type(e.routeCertificatesAvailable)~="boolean"
  or type(e.permits)~="table" or #e.permits~=3 or type(e.ownedItems)~="table"
  or not whole(e.permitChainCount) or e.permitChainCount>3 or not whole(s.creditedDucks)
  or not whole(s.lifetimeCreditedDucks) or not whole(e.physical) or not whole(e.xp) or not whole(e.prestige) then return false end
 local count=0
 for i,id in ipairs(ids) do
  local r=e.permits[i]
  if type(r)~="table" or r.id~=id or r.name~=names[id] or r.requires~=ids[i-1] or r.currency~="credits" or not whole(r.cost) or r.cost==0
   or not whole(r.physical) or not whole(r.prestige) or type(r.owned)~="boolean" or type(r.unlocked)~="boolean"
   or type(r.affordable)~="boolean" or type(r.canBuy)~="boolean" or r.owned~=(e.ownedItems[id]==true) then return false end
  if r.owned and count==i-1 then count+=1 end
 end
 return count==e.permitChainCount
end
function M.available(s) return M.present(s) and s.expedition.routeCertificatesAvailable==true end
function M.buy(s,id)
 if not M.available(s) then return nil end
 local e=s.expedition
 for i,r in ipairs(e.permits) do
  if r.id==id and i==e.permitChainCount+1 and not r.owned and r.canBuy and r.unlocked and r.affordable
   and s.creditedDucks>=r.cost and e.physical>=r.physical and e.prestige>=r.prestige
   and (not r.requires or e.ownedItems[r.requires]==true) then return r end
 end
end
function M.quote(s,id)
 local r=M.buy(s,id)
 if r then return {id=id,cost=r.cost,currency=r.currency,requires=r.requires,physical=r.physical,prestige=r.prestige,route=true} end
end
function M.confirm(s,q)
 if type(q)~="table" or q.route~=true then return nil end
 local r=M.buy(s,q.id)
 return r and r.cost==q.cost and r.currency==q.currency and r.requires==q.requires and r.physical==q.physical and r.prestige==q.prestige and r or nil
end
function M.receipt(r)
 if type(r)=="table" and r.kind=="buy" and M.label(r.key) and r.currency=="credits" and whole(r.amount) and r.amount>0 then
  return M.label(r.key).." recorded","Spent "..r.amount.." Duck Credits. Certificate retained; world gate is free."
 end
end
function M.layout(w)
 local narrow=w<420
 return {narrow=narrow,action=if narrow then w-24 else 136,info=if narrow then w-24 else w-172,confirm=math.floor((w-30)/2)}
end
function M.render(c,card,label,action)
 local s=c.state; if not M.present(s) then return nil end
 local e=s.expedition;local w=c.width;local g=M.layout(w)
 local top=card(if g.narrow then 114 else 82,c.gold);top.Name="RoutePassHeader"
 local introWidth=if g.narrow then w-24 else w-180
 label(top,12,5,introWidth,25,"STORMGLASS / "..e.permitChainCount.." OF 3",18,c.gold,true)
 label(top,12,31,introWidth,if g.narrow then 27 else 38,"Outer Harbor stays free. Gate requirements below.",12,c.cream,false)
 local focus=action(top,if g.narrow then 12 else w-156,if g.narrow then 59 else 15,if g.narrow then w-24 else 144,44,"WARDROBE BACK","RouteBack",true,function() c.select("Shop") end)
 -- Original nautical three-segment enamel band; count also stated in text.
 local segment=math.floor((w-34)/3)
 for i=1,3 do
  local band=c.stripe(top,12+(i-1)*(segment+5),if g.narrow then 105 else 73,segment,5,if i<=e.permitChainCount then c.mint else c.mid)
  if c.harborTheme then
   local T=c.harborTheme
   band.BackgroundColor3=Color3.fromHex("FFFFFF")
   T.gradient(band,if i<=e.permitChainCount then T.Palette.gems else "718697",if i<=e.permitChainCount then "2273A5" else "3C5265",90)
   T.rim(band,T.Palette.ink,1)
  end
 end
 if not e.routeCertificatesAvailable then
  local offline=card(68,c.muted)
  label(offline,12,5,w-24,56,"Certificates currently unavailable. No purchase possible. Reopen to refresh server state.",13,c.cream,false)
 end
 for i,r in ipairs(e.permits) do
  local buy=M.buy(s,r.id);local row=card(if g.narrow then 168 else 124,if r.owned then c.mint elseif buy then c.gold else c.muted)
  row.Name="RouteCertificate_"..r.id
  label(row,12,5,g.info,26,string.format("%02d / %s",i,names[r.id]),16,c.cream,true)
  label(row,12,32,g.info,26,if r.owned then "CERTIFICATE RECORDED" else r.cost.." Duck Credits",13,if r.owned then c.mint elseif buy then c.gold else c.cream,false)
  local progress=math.min(e.physical,r.physical).."/"..r.physical.." rescues"
  if r.prestige>0 then progress..=" / P"..math.min(e.prestige,r.prestige).."/"..r.prestige end
  if r.requires and e.ownedItems[r.requires]~=true then progress..=" / Needs #"..(i-1) end
  label(row,12,58,g.info,38,progress,12,c.muted,false)
  label(row,12,97,if g.narrow then w-24 else g.info,if g.narrow then 22 else 22,if r.owned then "Permanent; no equip slot" elseif not e.routeCertificatesAvailable then "Purchase unavailable" elseif not r.affordable then "Wallet: "..s.creditedDucks.." / "..r.cost else "Earned progression certificate",11,c.cream,false)
  action(row,if g.narrow then 12 else w-g.action-12,if g.narrow then 120 else 41,g.action,44,
   if r.owned then "OWNED" elseif not e.routeCertificatesAvailable then "UNAVAILABLE" elseif not r.unlocked then "LOCKED" elseif not r.affordable then "NEED CREDITS" elseif not buy then "LOCKED" else "REVIEW BUY",
   "RouteBuy_"..r.id,buy~=nil,function() c.shopReview(r.id) end)
  if c.shopQuote and c.shopQuote.id==r.id and c.shopQuote.route==true then
   local q=c.shopQuote;local confirm=card(139,c.gold);confirm.Name="RouteConfirm"
   label(confirm,12,5,w-24,27,"Buy "..names[r.id].."?",17,c.gold,true)
   label(confirm,12,33,w-24,57,"Spend exactly "..q.cost.." Duck Credits. Keep lifetime earnings. This records one certificate, not an immediate map unlock.",12,c.cream,false)
   focus=action(confirm,12,91,g.confirm,44,"CANCEL","RouteCancel",true,c.shopCancel)
   action(confirm,18+g.confirm,91,g.confirm,44,"CONFIRM BUY","RouteYes",M.confirm(s,q)~=nil,function() c.send("BuyExpeditionItem",r.id) end)
  end
 end
 local req=card(if g.narrow then 284 else 204,c.mint);req.Name="RouteGateRequirements"
 label(req,12,5,w-24,25,"Stormglass gate requirements",17,c.mint,true)
 local lines={
  "Physical rescues: "..math.min(e.physical,400).."/400  |  Repairs: "..Mission.stage(e.physical).."/5",
  "Level: "..math.min(Mission.level(e.xp),10).."/10  |  XP: "..math.min(e.xp,495).."/495",
  "Lifetime Credits: "..math.min(s.lifetimeCreditedDucks,500).."/500",
  "Prestige: "..math.min(e.prestige,1).."/1  |  Certificates: "..e.permitChainCount.."/3",
  "Jump stage: "..(if whole(c.jumpUnlocked) and c.jumpUnlocked>=1 and c.jumpUnlocked<=5 then tostring(c.jumpUnlocked) else "-").." unlocked / "..(if whole(c.jumpApplied) and c.jumpApplied>=1 and c.jumpApplied<=5 then tostring(c.jumpApplied) else "-").." applied (need 4+)",
 }
 local lineHeight=if g.narrow then 34 else 22
 for i,v in ipairs(lines) do label(req,12,30+(i-1)*lineHeight,w-24,lineHeight,v,12,c.cream,false) end
 label(req,12,32+#lines*lineHeight,w-24,if g.narrow then 78 else 56,"Free travel at the world gate. Server checks current activity, location and fresh solid-ground support. Jump stages shown are last server updates, not clearance.",12,c.muted,false)
 return focus
end
return M
