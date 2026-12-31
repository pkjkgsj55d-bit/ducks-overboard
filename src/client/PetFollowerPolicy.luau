-- Client-only presentation policy. It does not grant, equip, earn or validate ownership.
local M={}
M.MaxSlots=4
M.RemoteVisibleBudget=12
M.RemoteMeshBudget=4
M.RemoteCacheBudget=4
local variants={
    Normal=true,crimson=true,slime=true,meteor=true,celestial=true,solar=true,eclipse=true,
}
local tiers={Normal=true,Gold=true,Diamond=true,Prismatic=true}
local offsets={{3.8,-1.5,3.4},{-3.8,-1.5,3.4},{6.1,-1.5,6.9},{-6.1,-1.5,6.9}}
local function fallback(legacy,pets)
    if type(legacy)=="string" and pets[legacy] then
        return {{key="legacy:"..legacy,species=legacy,variant="Normal",tier="Normal"}}
    end
    return {}
end
function M.normalize(value,legacy,pets)
    if type(value)~="table" then return fallback(legacy,pets),false end
    local count=0
    for i in pairs(value) do
        if type(i)~="number" or i%1~=0 or i<1 or i>M.MaxSlots then return fallback(legacy,pets),false end
        count+=1
    end
    local slots={}
    for i=1,count do
        local v=value[i]
        if type(v)~="table" or type(v.key)~="string" or #v.key==0 or #v.key>300
            or type(v.species)~="string" or not pets[v.species]
            or not variants[v.variant] or not tiers[v.tier] then
            return fallback(legacy,pets),false
        end
        -- Duplicates intentionally allowed; separately owned copies share a stack key.
        slots[i]={key=v.key,species=v.species,variant=v.variant,tier=v.tier}
    end
    return slots,true
end
function M.decode(raw,legacy,pets,decoder)
    if type(raw)=="string" and #raw<=2000 and #raw>0 then
        local ok,value=pcall(decoder,raw)
        if ok then return M.normalize(value,legacy,pets) end
    end
    return fallback(legacy,pets),false
end
function M.same(a,b)
    return a~=nil and b~=nil and a.key==b.key and a.species==b.species and a.variant==b.variant and a.tier==b.tier
end
function M.offset(index)
    local at=offsets[index]
    assert(at,"invalid slot index")
    return at[1],at[2],at[3]
end
function M.remoteCount(count,distance,remaining)
    if distance>=120 then return 0 end
    local max=if distance<65 then 4 elseif distance<95 then 2 else 1
    return math.min(count,max,math.max(0,remaining))
end
function M.remoteMeshes(count,distance,remaining)
    if distance>=65 then return 0 end
    return math.max(0,math.min(count,remaining))
end
return M
