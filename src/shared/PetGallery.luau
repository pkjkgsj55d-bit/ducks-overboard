-- Local companion display only; no gameplay, inventory or reward authority.
local G={Scale=1.9,Floor=6.18,Height=1.3,PlinthRadius=3.7,PetRadius=3.15,PetHeight=6,Near=95,AnimateNear=54,AnimateMost=3}
G.Spots={}
for i,degrees in ipairs({-22,22,-34,34,-60,60}) do
    local a=math.rad(degrees)
    G.Spots[i]=table.freeze({x=42*math.sin(a),z=-192-42*math.cos(a)})
end
table.freeze(G.Spots)
function G.order(me,ids)
    local list,seen={},{}
    for _,id in ipairs(ids) do
        if type(id)=="number" and id~=me and not seen[id] then
            seen[id]=true;table.insert(list,id)
        end
    end
    table.sort(list);table.insert(list,1,me)
    return list
end
function G.label(owner,pet,tier,variant,own)
    local name=if tier and tier~="" and tier~="Normal" then tier.." "..pet else pet
    if variant and variant~="" and variant~="Normal" then name=variant:sub(1,1):upper()..variant:sub(2).." "..name end
    return (if own then "Your companion" else owner.."'s companion").."\n"..name
end
return table.freeze(G)
