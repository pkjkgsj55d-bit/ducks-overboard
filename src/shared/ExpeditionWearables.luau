-- Implemented wearable allowlist. Gear/route metadata is not a runnable purchase.
local W={}
W.Slots=table.freeze({"trail","badge","crest","charm","signal"})
local items={
 copper_trail={slot="trail",buy=true}, solar_trail={slot="trail",buy=true},
 cobalt_badge={slot="badge",buy=true}, prism_crest={slot="crest",buy=true},
 beacon_charm={slot="charm",buy=false}, signal_pin={slot="signal",buy=true},
}
for _,entry in pairs(items) do table.freeze(entry) end
W.Items=table.freeze(items)
function W.canBuy(id)
 return type(id)=="string" and items[id]~=nil and items[id].buy==true
end
function W.owned(exp,id)
 local item=items[id]
 return item~=nil and (if item.buy then exp.owned[id]==true else exp.accessories[id]==true)
end
function W.read(old,exp)
 if old==nil then return {} end
 assert(type(old)=="table","Invalid wearable slots")
 local out={}
 for slot,id in pairs(old) do
  assert(type(id)=="string" and items[id] and items[id].slot==slot and W.owned(exp,id),"Invalid equipped wearable")
  out[slot]=id
 end
 return out
end
function W.validSlot(slot)
 return type(slot)=="string" and table.find(W.Slots,slot)~=nil
end
-- Explicit desired state, idempotent; never adds ownership, charges or grants.
function W.set(current,exp,slot,id)
 local out=W.read(current,exp)
 if not W.validSlot(slot) then return out,false end
 if id=="" then out[slot]=nil; return out,true end
 if type(id)~="string" or not items[id] or items[id].slot~=slot or not W.owned(exp,id) then return out,false end
 out[slot]=id
 return out,true
end
return table.freeze(W)
