VERBOSE=false
local server={}
runScript("Dock",server); step(1/30)
local P=assert(server.cache.PetCatalog)
local R=assert(server.cache.PetRules)
local E=assert(server.cache.WorldEvents)
local expected={Common=3000,Uncommon=3000,Rare=2000,Epic=1000,Legendary=500,Mythic=400,Secret=100}
for _,egg in ipairs(P.Eggs) do
 local weights={}
 for _,entry in ipairs(egg.pool) do local r=P.Pets[entry.id].rarity; weights[r]=(weights[r] or 0)+entry.weight end
 for rarity,w in pairs(expected) do assert(weights[rarity]==w,egg.id..":"..rarity) end
 for _,variant in ipairs({false,"crimson"}) do
  for _,dry in ipairs({0,4,24}) do
   for _,owned in ipairs({{}, {leviathan=1,jackal=1,moth=1,hydra=1}}) do
    local d={dryRare=dry,dryChase=dry,owned=owned}
    local rarity={}; for id,pet in pairs(P.Pets) do rarity[id]=pet.rarity end
    local pool=E.hatchPool(egg.pool,rarity,true,if variant then {variant} else {})
    local exact=R.actualOdds(pool,P.Pets,d,P.Guarantee)
    local counts={}; for roll=1,10000 do local id=R.pick(pool,P.Pets,d,P.Guarantee,roll); counts[id]=(counts[id] or 0)+1 end
    local sum=0
    for _,entry in ipairs(exact) do assert(entry.weight==(counts[entry.id] or 0),egg.id..":"..entry.id..":"..dry); sum+=entry.weight end
    assert(sum==10000)
   end
  end
 end
end
print("Expanded exact actual catalog: two 7-tier 10000-weight eggs; 24 exhaustive actual pity/luck/ownership distributions")
