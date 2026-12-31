local I=require("../../src/client/PetUiInventory")
local Layout=require("../../src/client/PetUiPolicy")
local Policy=require("../../src/shared/PetInventoryPolicy")
local Weather=require("../../src/shared/WorldEvents")
local normal=Policy.key("sproutling","Normal","Normal")
local crimson=Policy.key("sproutling","crimson","Normal")
local gold=Policy.key("sproutling","crimson","Gold")
local legacy={owned={sproutling=1},equipped="sproutling"}
local s={inventoryVersion=2,practiceOnly=true,inventory={
 [normal]={species="sproutling",variant="Normal",tier="Normal",count=1},
 [crimson]={species="sproutling",variant="crimson",tier="Normal",count=4},
 [gold]={species="sproutling",variant="crimson",tier="Gold",count=1},
},equippedSlots={crimson},creditedDucks=250,duckMultiplier=250,luckMultiplier=10}
assert(not I.v2(legacy) and I.v2(s))
assert(I.select(s,"sproutling",nil)==crimson)
assert(I.select(s,"sproutling",gold)==gold)
assert(I.select(s,"unknown",nil)==nil)
assert(I.count(s,crimson)==1 and I.free(s,crimson)==3)
local add=assert(I.add(s,crimson)); assert(#add==2 and add[1]==crimson and add[2]==crimson and #s.equippedSlots==1)
local f=assert(I.fusion(s,crimson)); assert(f.species=="sproutling" and f.variant=="crimson" and f.fromTier=="Normal" and f.toTier=="Gold")
s.equippedSlots={crimson,crimson,crimson,crimson}
assert(not I.add(s,gold) and not I.fusion(s,crimson))
local remove=assert(I.remove(s,2)); assert(#remove==3 and remove[2]==crimson)
assert(#s.equippedSlots==4 and not I.remove(s,5))
s.equippedSlots={crimson}
assert(I.findStack(s,"sproutling","crimson","Gold")==gold)
assert(I.label("crimson")=="Crimson")
local egg={id="harbor",pool={{id="sproutling",weight=6000},{id="comet",weight=4000}}}
s.eggOdds={harbor={{id="sproutling",weight=1304},{id="comet",weight=8696}}}
local pool,adjusted=I.odds(s,egg)
assert(adjusted and pool[2].weight==8696)
local legacyPool,legacyAdjusted=I.odds(legacy,egg)
assert(not legacyAdjusted and legacyPool[2].weight==4000)
local bad=table.clone(s); bad.eggOdds={harbor={{id="sproutling",weight=1},{id="sproutling",weight=9999}}}
assert(not select(2,I.odds(bad,egg)))
assert(I.sameOdds(s,s,{egg}) and not I.sameOdds(s,bad,{egg}))
assert(not I.changed(s,s) and I.changed(s,legacy))
-- Real server rules retain independent 20% only on eligible active earned variant rolls.
local expiry=Weather.at(0).endTime
assert(expiry==480 and Weather.CycleSeconds==1800)
assert(Weather.at(expiry-1).event and Weather.at(expiry-1).event.variantBps==2000)
assert(not Weather.at(expiry).event)
assert(Weather.rollVariant(false,expiry-1,1)==nil and Weather.rollVariant(true,expiry-1,2000)~=nil and Weather.rollVariant(true,expiry-1,2001)==nil)
for _,d in ipairs({{750,330},{844,390},{390,844},{360,640},{320,568},{1024,768},{1366,768},{1920,1080}}) do
 local w,h=d[1],d[2]
 local landscape,portrait,pw,ph,scale=Layout.measure(w,h)
 local bw=if landscape or portrait then pw-24 else pw-32
 local bh=ph-(if landscape then 162 elseif portrait then 267 elseif h<500 then 218 else 293)
 local team=I.teamLayout(bw,bh,portrait)
 assert(team.columns*team.rows==4)
 assert(team.columns*team.cellW+(team.columns-1)*team.gap<=bw)
 assert(team.banner+team.rows*team.cellH+(team.rows-1)*team.gap<=bh)
 assert((team.cellW-14)*scale>=44 and team.cellH>=100 and 44*scale>=44,"team slot controls too small")
 local hero=Layout.collectionLayout(bw,bh,portrait)
 local horizontal=hero.heroH<220 or portrait
 local previewW=if horizontal then math.clamp(math.floor(hero.heroW*.40),80,125) else hero.heroW-18
 local actionW=hero.heroW-(if horizontal then previewW+17 else 11)-9
 assert(math.floor((actionW-5)/2)*scale>=44,"add/stack actions too small")
 print("PASS v2 layout",w,h,"slots",team.columns,team.rows,"cell",team.cellW,team.cellH)
end
print("PASS v2 real server contract, exact slot/fusion guards, adjusted odds and legacy fallback")
