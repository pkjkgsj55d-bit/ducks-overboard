-- Bounded minigame rewards and Captain's Secrets. Amounts derive from
-- server-observed achievement values and the loaded profile.
local scriptRef=getfenv().script
local S=if scriptRef then require(scriptRef.Parent.Secrets) else require("./Secrets")
local G={PerLevel=3,FirstRace=10,FasterRace=3,RaceStep=1000,Most=36,MaxRaceMillis=150000}
local levels=table.freeze({["game:echo"]=true,["game:glade"]=true})
local race="game:dash"
local sources={}
for i in ipairs(S.List) do sources["secret:"..i]={amount=S.Each} end
for zone in pairs(S.Zones) do
    local needs={}
    for i,b in ipairs(S.List) do if b.zone==zone then table.insert(needs,"secret:"..i) end end
    if #needs>1 then sources["secrets:"..zone]={amount=S.WorldBonus,needs=needs} end
end
local all={}
for i in ipairs(S.List) do table.insert(all,"secret:"..i) end
sources["secrets:all"]={amount=S.AllBonus,needs=all}
local function whole(n,min,max)
    return type(n)=="number" and n>=min and n<=max and n%1==0
end
function G.valid(source,value)
    if type(source)~="string" then return false end
    if levels[source] then return whole(value,1,1000000) end
    if source==race then return whole(value,1,G.MaxRaceMillis) end
    return sources[source]~=nil and value==1
end
function G.read(paid,best)
    assert(paid==nil or type(paid)=="table","Invalid reward ledger")
    assert(best==nil or type(best)=="table","Invalid race ledger")
    paid,best=table.clone(paid or {}),table.clone(best or {})
    for source,n in pairs(paid) do
        if levels[source] then assert(whole(n,G.PerLevel,G.Most) and n%G.PerLevel==0,"Invalid level reward")
        elseif source==race then
            assert((whole(n,G.FirstRace,G.Most) and (n==G.Most or (n-G.FirstRace)%G.FasterRace==0)) and whole(best[source],1,G.MaxRaceMillis),"Invalid race reward")
        else assert(sources[source] and n==sources[source].amount,"Unknown or invalid discovery reward") end
    end
    for source,n in pairs(best) do assert(source==race and paid[source] and whole(n,1,G.MaxRaceMillis),"Invalid best time") end
    for source in pairs(paid) do
        local spec=sources[source]
        if spec and spec.needs then for _,id in ipairs(spec.needs) do assert(paid[id],"Missing discovery set proof") end end
    end
    return paid,best
end
function G.award(paid,best,source,value)
    assert(G.valid(source,value),"Invalid earned reward")
    local prior=paid[source] or 0
    if levels[source] then
        local total=math.min(value*G.PerLevel,G.Most)
        return math.max(0,total-prior),nil
    elseif source==race then
        local previous=best[source]
        if prior>=G.Most or previous and value>previous-G.RaceStep then return 0,nil end
        return math.min(G.Most-prior,if previous then G.FasterRace else G.FirstRace),value
    else
        local spec=sources[source]
        if prior>0 then return 0,nil end
        if spec.needs then for _,id in ipairs(spec.needs) do if not paid[id] then return 0,nil end end end
        return spec.amount,nil
    end
end
return table.freeze(G)
