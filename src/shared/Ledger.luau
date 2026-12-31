-- Apply cumulative per-session deltas exactly once across retries. Never replace an unread profile.
local Ledger={}
local function count(n)
    assert(type(n)=='number' and n>=0 and n<1e13 and n%1==0)
end
function Ledger.read(d)
    if d==nil then return {v=1,total=0,points=0,best=0,seen={},gold={},receipts={}} end
    assert(type(d)=='table' and d.v==1 and type(d.seen)=='table' and type(d.receipts)=='table')
    for _,key in ipairs({'total','points','best'}) do
        count(d[key])
    end
    for key,value in pairs(d.seen) do
        assert(type(key)=='string' and string.match(key,'^[1-9]%d*$') and type(value)=='boolean')
    end
    -- Added after the first schema. Older profiles simply have none.
    if d.gold==nil then d.gold={} end
    assert(type(d.gold)=='table')
    for key,value in pairs(d.gold) do
        assert(type(key)=='string' and string.match(key,'^[1-9]%d*$') and type(value)=='boolean')
    end
    for id,triple in pairs(d.receipts) do
        assert(type(id)=='string' and type(triple)=='table')
        for i=1,3 do count(triple[i]) end
    end
    return d
end
function Ledger.apply(old,s)
    assert(type(s.id)=='string' and #s.id>0)
    for _,k in ipairs({'total','points','best','time'}) do count(s[k]) end
    local d=Ledger.read(old)
    local prev=d.receipts[s.id] or {0,0,0}
    if s.total<prev[1] or s.points<prev[2] then return d end
    d.total+=s.total-prev[1]
    d.points+=s.points-prev[2]
    d.best=math.max(s.best,d.best)
    for i,v in pairs(s.seen) do if v then d.seen[tostring(i)]=true end end
    for i,v in pairs(s.gold or {}) do if v then d.gold[tostring(i)]=true end end
    d.receipts[s.id]={s.total,s.points,s.time}
    for id,r in pairs(d.receipts) do if r[3]<s.time-86400*3 then d.receipts[id]=nil end end
    return d
end
return Ledger
