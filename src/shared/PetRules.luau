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
function M.read(old,starter)
    assert(whole(starter,0))
    if old==nil then return {v=1,tokens=starter,owned={},equipped="",receipts={}} end
    assert(type(old)=="table" and old.v==1 and whole(old.tokens,0)
      and type(old.owned)=="table" and type(old.equipped)=="string" and type(old.receipts)=="table")
    for id,n in pairs(old.owned) do assert(identifier(id) and whole(n,1)) end
    for id,t in pairs(old.receipts) do assert(identifier(id) and whole(t,0)) end
    assert(old.equipped=="" or old.owned[old.equipped])
    return old
end
function M.apply(old,starter,op)
    assert(type(op)=="table" and identifier(op.id) and whole(op.time,0))
    if op.kind=="earn" then assert(whole(op.amount,1))
    elseif op.kind=="hatch" then assert(whole(op.cost,1) and identifier(op.pet))
    elseif op.kind=="equip" then assert(type(op.pet)=="string" and #op.pet<=128)
    else error("Unknown operation") end
    local d=M.read(old,starter)
    if d.receipts[op.id] then return d end
    if op.kind=="earn" then
        assert(whole(d.tokens+op.amount,0))
        d.tokens+=op.amount
    elseif op.kind=="hatch" then
        if d.tokens<op.cost then return d end
        local count=(d.owned[op.pet] or 0)+1
        assert(whole(count,1))
        d.tokens-=op.cost
        d.owned[op.pet]=count
    elseif op.kind=="equip" then
        if op.pet~="" and not d.owned[op.pet] then return d end
        d.equipped=op.pet
    end
    d.receipts[op.id]=op.time
    for id,t in pairs(d.receipts) do if t<op.time-86400*3 then d.receipts[id]=nil end end
    return d
end
return M
