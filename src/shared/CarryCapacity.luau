-- Bounded, deterministic carry benefit from the private verified equip proof.
-- Currency/luck and equipped event variants remain independent of carry capacity.
local M={}
M.Max=24
M.MaxSlots=4
local rarityBonus={Common=1,Uncommon=1,Rare=1,Epic=2,Legendary=2,Mythic=3,Secret=3}
local tierBonus={Normal=0,Gold=1,Diamond=2,Prismatic=3}
local function integer(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n%1==0
end
function M.bonus(rarity,tier)
    local r,f=rarityBonus[rarity],tierBonus[tier]
    if r and f~=nil then return r+f end
    return 0
end
function M.limit(proof,base)
    base=if integer(base,1,M.Max) then base else 6
    if type(proof)~="table" or proof.ready~=true or type(proof.inventory)~="table" or type(proof.rarities)~="table" then return base end
    local inv=proof.inventory
    if inv.version~=2 or type(inv.slots)~="table" or type(inv.stacks)~="table" then return base end
    local n=0
    for i in pairs(inv.slots) do
        if not integer(i,1,M.MaxSlots) then return base end
        n+=1
    end
    if n>M.MaxSlots then return base end
    local seen,total={},0
    for i=1,n do
        local key=inv.slots[i]
        local stack=if type(key)=="string" then inv.stacks[key] else nil
        if type(stack)~="table" or not integer(stack.count,1,1e13-1) or type(stack.species)~="string" or type(stack.variant)~="string"
            or #stack.species==0 or #stack.species>128 or #stack.variant==0 or #stack.variant>128
            or tierBonus[stack.tier]==nil or rarityBonus[proof.rarities[stack.species]]==nil then return base end
        local expected=tostring(#stack.species)..":"..stack.species..tostring(#stack.variant)..":"..stack.variant..stack.tier
        if expected~=key then return base end
        seen[key]=(seen[key] or 0)+1
        if seen[key]>stack.count then return base end
        total+=M.bonus(proof.rarities[stack.species],stack.tier)
    end
    return math.min(M.Max,base+total)
end
return table.freeze(M)
