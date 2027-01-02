-- Pure earned carry upgrades and exact credited-duck factors.
-- Upgrade level is a private profile field; equipment never changes capacity.
local M={}
M.Base=30
M.Max=120
M.MaxLevel=50
M.MaxSlots=4
M.Scale=10000
local species={sproutling=13000,lantern=15000,tidecrab=25000,comet=50000,gull=100000,ray=275000,nautilus=600000,
    frostbell=600000,leviathan=950000,jackal=1500000,moth=2250000,hydra=3000000,oracle=100000000}
local tierScale={Normal=2,Gold=3,Diamond=4,Prismatic=6}
function M.validLevel(n)
    return type(n)=="number" and n>=0 and n<=M.MaxLevel and n%1==0
end
function M.capacity(level)
    assert(M.validLevel(level),"Invalid carry upgrade level")
    return M.Base+math.floor(level*(M.Max-M.Base)/M.MaxLevel)
end
function M.cost(level)
    assert(M.validLevel(level),"Invalid carry upgrade level")
    if level==M.MaxLevel then return 0 end
    return 50+25*level*(level+1)
end
function M.limit(proof,base)
    if type(proof)=="table" and proof.ready==true and M.validLevel(proof.carryLevel) then
        return M.capacity(proof.carryLevel)
    end
    return M.Base
end
function M.speciesBps(id,tier)
    local b=species[id]
    local scale=tierScale[tier]
    if not b or not scale then return M.Scale end -- unknown legacy species cannot add a reward
    return M.Scale+(b-M.Scale)*scale/2
end
M.MaxSpeciesBps=M.Scale+M.MaxSlots*(M.speciesBps("oracle","Prismatic")-M.Scale)
function M.loadoutBps(inv)
    local b=M.Scale
    assert(#inv.slots<=M.MaxSlots)
    for _,key in ipairs(inv.slots) do
        local p=inv.stacks[key]
        b+=M.speciesBps(p.species,p.tier)-M.Scale
    end
    return b
end
return table.freeze(M)
