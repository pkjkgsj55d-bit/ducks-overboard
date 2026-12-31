-- The three existing earned-credit certificates toward the actual Stormglass gate.
-- No new currency, equip slots, free grant, or paid access.
local scriptRef=getfenv().script
local X=if scriptRef then require(scriptRef.Parent.ExpeditionEconomy) else require("./ExpeditionEconomy")
local P={}
P.Ids=table.freeze({"outer_permit","breakwater_permit","tempest_permit"})
local byId={}
for _,item in ipairs(X.Catalog) do
 if table.find(P.Ids,item.id) then byId[item.id]=item end
end
for _,id in ipairs(P.Ids) do assert(byId[id] and byId[id].kind=="route" and byId[id].currency=="credits") end
table.freeze(byId)
function P.canBuy(id)
 return type(id)=="string" and byId[id]~=nil
end
function P.chainCount(exp)
 local n=0
 for _,id in ipairs(P.Ids) do
  if exp.owned[id]~=true then break end
  n+=1
 end
 return n
end
function P.rows(exp,physical,credits,available)
 local rows={}
 for _,id in ipairs(P.Ids) do
  local item=byId[id]
  local owned=exp.owned[id]==true
  local unlocked=physical>=item.physical and exp.prestige>=item.prestige and (not item.requires or exp.owned[item.requires]==true)
  local affordable=credits>=item.cost
  table.insert(rows,{id=id,name=item.name,description=item.intended,currency=item.currency,cost=item.cost,
   physical=item.physical,prestige=item.prestige,requires=item.requires,owned=owned,unlocked=unlocked,
   affordable=affordable,canBuy=available==true and not owned and unlocked and affordable})
 end
 return rows
end
-- Validate the entire finite ledger before sharing server-only gate evidence;
-- freeze every nested copy so callers cannot alter the profile or cached proof.
function P.snapshot(exp)
 local d=X.read(exp)
 for _,receipt in pairs(d.receipts) do table.freeze(receipt) end
 for _,key in ipairs({"claimed","owned","accessories","spun","receipts"}) do table.freeze(d[key]) end
 return table.freeze(d)
end
return table.freeze(P)
