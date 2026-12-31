-- Read-only projection of server-owned PetState v2. Never computes or grants authoritative rewards.
local M={}
local rank={Normal=1,Gold=2,Diamond=3,Prismatic=4}
local nextTier={Normal="Gold",Gold="Diamond",Diamond="Prismatic"}
-- Basis points are exact integer server-policy units. Never round large
-- credit factors or emit scientific notation in visible pet statistics.
function M.creditLabel(bps,compact)
    if type(bps)~="number" or bps~=bps or bps%1~=0 or bps<10000 or bps>1e13 then
        return if compact then "-" else "Credit pending"
    end
    local whole=string.format("%d",math.floor(bps/10000))
    whole=whole:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    local frac=string.format("%04d",bps%10000):gsub("0+$","")
    return whole..(if frac~="" then "."..frac else "")..(if compact then "x" else "x credit")
end
function M.v2(s) return type(s)=="table" and s.inventoryVersion==2 end
function M.inventory(s) return if M.v2(s) and type(s.inventory)=="table" then s.inventory else {} end
function M.slots(s) return if M.v2(s) and type(s.equippedSlots)=="table" then s.equippedSlots else {} end
function M.count(s,key)
    local n=0
    for _,k in ipairs(M.slots(s)) do if k==key then n+=1 end end
    return n
end
function M.free(s,key)
    local stack=M.inventory(s)[key]
    return if stack and type(stack.count)=="number" then math.max(0,stack.count-M.count(s,key)) else 0
end
function M.forSpecies(s,species)
    local keys={}
    for key,stack in pairs(M.inventory(s)) do
        if type(key)=="string" and type(stack)=="table" and stack.species==species and rank[stack.tier] and type(stack.variant)=="string" then
            table.insert(keys,key)
        end
    end
    table.sort(keys,function(a,b)
        local x,y=M.inventory(s)[a],M.inventory(s)[b]
        local ea,eb=M.count(s,a),M.count(s,b)
        if (ea>0)~=(eb>0) then return ea>0 end
        if (x.variant~="Normal")~=(y.variant~="Normal") then return x.variant~="Normal" end
        if rank[x.tier]~=rank[y.tier] then return rank[x.tier]>rank[y.tier] end
        if x.variant~=y.variant then return x.variant<y.variant end
        return a<b
    end)
    return keys
end
function M.select(s,species,current)
    local keys=M.forSpecies(s,species)
    return if current and table.find(keys,current) then current else keys[1]
end
function M.add(s,key)
    if not M.v2(s) or not M.inventory(s)[key] then return nil,"Not owned" end
    local slots=M.slots(s)
    if #slots>=4 then return nil,"Team full" end
    if M.free(s,key)<1 then return nil,"No free copy" end
    local result=table.clone(slots)
    table.insert(result,key)
    return result,nil
end
function M.remove(s,index)
    local slots=M.slots(s)
    if not M.v2(s) or not slots[index] then return nil end
    local result=table.clone(slots)
    table.remove(result,index)
    return result
end
function M.fusion(s,key)
    local stack=M.inventory(s)[key]
    if not stack then return nil,"Not owned" end
    local target=nextTier[stack.tier]
    if not target then return nil,"Max tier" end
    if M.free(s,key)<3 then return nil,"Need 3 unequipped copies" end
    return {species=stack.species,variant=stack.variant,fromTier=stack.tier,toTier=target,key=key},nil
end
function M.findStack(s,species,variant,tier)
    for key,stack in pairs(M.inventory(s)) do
        if stack.species==species and stack.variant==variant and stack.tier==tier then return key end
    end
    return nil
end
function M.label(variant)
    if type(variant)~="string" or variant=="" then return "Normal" end
    return string.upper(string.sub(variant,1,1))..string.sub(variant,2)
end
function M.odds(s,egg)
    local current=if M.v2(s) and type(s.eggOdds)=="table" then s.eggOdds[egg.id] else nil
    if type(current)~="table" or #current~=#egg.pool then return egg.pool,false end
    local expected,seen,total={},{},0
    for _,e in ipairs(egg.pool) do expected[e.id]=true end
    for _,e in ipairs(current) do
        if type(e)~="table" or not expected[e.id] or seen[e.id] or type(e.weight)~="number" or e.weight%1~=0 or e.weight<0 then return egg.pool,false end
        seen[e.id]=true; total+=e.weight
    end
    if total~=10000 then return egg.pool,false end
    return current,true
end
function M.changed(a,b)
    if M.v2(a)~=M.v2(b) then return true end
    local x,y=M.inventory(a),M.inventory(b)
    for k,v in pairs(x) do if not y[k] or y[k].count~=v.count then return true end end
    for k in pairs(y) do if not x[k] then return true end end
    local as,bs=M.slots(a),M.slots(b)
    if #as~=#bs then return true end
    for i,k in ipairs(as) do if bs[i]~=k then return true end end
    return a.creditedDucks~=b.creditedDucks or a.duckMultiplier~=b.duckMultiplier or a.luckMultiplier~=b.luckMultiplier
end
function M.sameOdds(a,b,eggs)
    for _,egg in ipairs(eggs) do
        local ap,aa=M.odds(a,egg)
        local bp,ba=M.odds(b,egg)
        if aa~=ba then return false end
        for i,e in ipairs(ap) do if not bp[i] or e.id~=bp[i].id or e.weight~=bp[i].weight then return false end end
    end
    return true
end
function M.teamLayout(w,h,portrait)
    local columns=if portrait then 2 else 4
    local rows=4/columns
    local banner=if portrait then 45 else 35
    local gap=6
    return {columns=columns,rows=rows,banner=banner,gap=gap,cellW=math.floor((w-gap*(columns-1))/columns),cellH=math.floor((h-banner-gap*(rows-1))/rows)}
end
return M
