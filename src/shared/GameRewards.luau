-- Bounded minigame/discovery rewards, based on trusted server observations.
-- V1 membership is historical, not derived from today's bottle list.
-- Future sets append a new immutable version; do not edit this membership.
local scriptRef=getfenv().script
local S=if scriptRef then require(scriptRef.Parent.Secrets) else require("./Secrets")
local P=if scriptRef then require(scriptRef.Parent.GameRewardPolicy) else require("./GameRewardPolicy")
local function members(first,last)
    local ids={}
    for i=first,last do table.insert(ids,"secret:"..i) end
    return table.freeze(ids)
end
local catalog={}
for i in ipairs(S.List) do catalog[S.source(i)]=S.Each end
local versions=table.freeze({
    [1]=table.freeze({
        ["secrets:starter"]=table.freeze({amount=15,needs=members(1,7)}),
        ["secrets:outer"]=table.freeze({amount=15,needs=members(8,12)}),
        ["secrets:all"]=table.freeze({amount=40,needs=members(1,15)}),
    }),
})
return P.build(table.freeze(catalog),versions,1)
