-- Pure economy and roll logic, runnable outside Roblox.
local M={}
local function whole(n,min)
    return type(n)=="number" and n>=min and n<1e13 and n%1==0
end
local function identifier(s)
    return type(s)=="string" and #s>0 and #s<=128
end
function M.roll(pool, roll)
    assert(whole(roll,1) and roll<=10000)
    local cumulative=0
    for _,entry in ipairs(pool) do
        assert(identifier(entry.id) and whole(entry.weight,1))
        cumulative+=entry.weight
    end
    assert(cumulative==10000)
    cumulative=0
    for _,entry in ipairs(pool) do
        cumulative+=entry.weight
        if roll<=cumulative then return entry.id end
    end
    error("Invalid egg pool")
end
-- Pick a pet, honoring the guarantees. pets maps id to {rarity=...}. A guaranteed chase pet is a new one if possible.
function M.pick(pool,pets,d,guarantee,roll)
    local id=M.roll(pool,roll)
    local chase=(d.dryChase or 0)+1>=guarantee.chase
    local rare=(d.dryRare or 0)+1>=guarantee.rare
    local rarity=pets[id].rarity
    if not chase and not (rare and rarity=="Common") then return id end
    if chase and rarity=="Mythic" and not d.owned[id] then return id end
    local choices,fresh={},{}
    for _,entry in ipairs(pool) do
        local r=pets[entry.id].rarity
        if r=="Mythic" or (r=="Rare" and not chase) then
            table.insert(choices,entry)
            if not d.owned[entry.id] then table.insert(fresh,entry) end
        end
    end
    if chase and #fresh>0 then choices=fresh end
    if #choices==0 then return id end
    local sum=0
    for _,entry in ipairs(choices) do sum+=entry.weight end
    local target=math.ceil(roll*sum/10000)
    for _,entry in ipairs(choices) do
        target-=entry.weight
        if target<=0 then return entry.id end
    end
    return choices[#choices].id
end
function M.read(old,starter)
    assert(whole(starter,0))
    if old==nil then return {v=1,tokens=starter,owned={},equipped="",receipts={},awards={}} end
    assert(type(old)=="table" and old.v==1 and whole(old.tokens,0)
      and type(old.owned)=="table" and type(old.equipped)=="string" and type(old.receipts)=="table")
    for id,n in pairs(old.owned) do assert(identifier(id) and whole(n,1)) end
    for id,t in pairs(old.receipts) do assert(identifier(id) and whole(t,0)) end
    assert(old.equipped=="" or old.owned[old.equipped])
    -- Added later, so older profiles may not have them.
    assert(old.dryRare==nil or whole(old.dryRare,0))
    assert(old.dryChase==nil or whole(old.dryChase,0))
    -- Counters past any guarantee mean the same as reaching it.
    if old.dryRare then old.dryRare=math.min(old.dryRare,1000) end
    if old.dryChase then old.dryChase=math.min(old.dryChase,1000) end
    if old.awards==nil then old.awards={} end
    assert(type(old.awards)=="table")
    for id,pet in pairs(old.awards) do assert(identifier(id) and identifier(pet)) end
    return old
end
function M.apply(old,starter,op)
    assert(type(op)=="table" and identifier(op.id) and whole(op.time,0))
    if op.kind=="earn" then assert(whole(op.amount,1))
    elseif op.kind=="hatch" then
        assert(whole(op.cost,1) and (identifier(op.pet) or whole(op.roll,1)))
    elseif op.kind=="equip" then assert(type(op.pet)=="string" and #op.pet<=128)
    else error("Unknown operation") end
    local d=M.read(old,starter)
    if d.receipts[op.id] then return d end
    if op.kind=="earn" then
        assert(whole(d.tokens+op.amount,0))
        d.tokens+=op.amount
    elseif op.kind=="hatch" then
        if d.tokens<op.cost then return d end
        -- With a roll, choose here from the profile being written, never from a stale copy.
        local pet,rarity=op.pet,op.rarity
        if op.roll then
            pet=M.pick(op.pool,op.pets,d,op.guarantee,op.roll)
            rarity=op.pets[pet].rarity
        end
        local count=(d.owned[pet] or 0)+1
        assert(whole(count,1))
        d.tokens-=op.cost
        d.owned[pet]=count
        d.awards[op.id]=pet
        d.dryRare=if rarity=="Rare" or rarity=="Mythic" then 0 else (d.dryRare or 0)+1
        d.dryChase=if rarity=="Mythic" then 0 else (d.dryChase or 0)+1
    elseif op.kind=="equip" then
        if op.pet~="" and not d.owned[op.pet] then return d end
        d.equipped=op.pet
    end
    d.receipts[op.id]=op.time
    for id,t in pairs(d.receipts) do if t<op.time-86400*3 then d.receipts[id]=nil; d.awards[id]=nil end end
    return d
end
return M
