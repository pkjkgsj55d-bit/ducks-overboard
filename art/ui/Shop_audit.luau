local S=require("../../src/client/ExpeditionShopUi")
local P=require("../../src/client/PetUiPolicy")
local s={practiceOnly=true,creditedDucks=15,expedition={version=1,purchasesEnabled=true,accessoryEffectsAvailable=true,gems=58,physical=400,prestige=2,catalog={
{id="signal_pin",name="Signal Pin",slot="signal",currency="credits",cost=15,physical=3,prestige=0,owned=false,unlocked=true,affordable=true,canBuy=true},
{id="copper_trail",name="Copper Trail",slot="trail",currency="gems",cost=5,physical=12,prestige=0,owned=true,unlocked=true,affordable=true,canBuy=false},
{id="cobalt_badge",name="Cobalt Badge",slot="badge",currency="gems",cost=8,physical=30,prestige=0,owned=false,unlocked=true,affordable=true,canBuy=true},
{id="solar_trail",name="Solar Trail",slot="trail",currency="gems",cost=15,physical=100,prestige=0,owned=true,unlocked=true,affordable=true,canBuy=false},
{id="prism_crest",name="Prism Crest",slot="crest",currency="gems",cost=25,physical=400,prestige=2,owned=false,unlocked=true,affordable=true,canBuy=true},
{id="outer_permit",slot="route",currency="credits",cost=120,physical=100,prestige=0,owned=false,unlocked=true,affordable=true,canBuy=true}},
ownedItems={copper_trail=true,solar_trail=true},accessories={beacon_charm=true},wearables={trail="copper_trail"}}}
assert(S.available(s) and #S.items(s)==6 and S.items(s)[1].id=="copper_trail")
assert(S.buy(s,"signal_pin") and not S.buy(s,"outer_permit") and not S.buy(s,"beacon_charm") and not S.buy(s,"copper_trail"))
local q=assert(S.quote(s,"signal_pin")); assert(q.cost==15 and q.currency=="credits" and S.confirm(s,q))
s.creditedDucks=14; assert(not S.confirm(s,q)); s.creditedDucks=15
s.expedition.catalog[1].cost=16; assert(not S.confirm(s,q)); s.expedition.catalog[1].cost=15
s.expedition.prestige=1; assert(not S.buy(s,"prism_crest")); s.expedition.prestige=2
s.expedition.physical=399; assert(not S.buy(s,"prism_crest")); s.expedition.physical=400
assert(S.equipped(s,"copper_trail") and not S.equip(s,"copper_trail") and S.equip(s,"solar_trail") and S.unequip(s,"trail"))
assert(S.equip(s,"beacon_charm") and not S.equip(s,"prism_crest") and not S.unequip(s,"charm"))
s.expedition.wearables.trail="beacon_charm"; assert(not S.unequip(s,"trail"))
s.expedition.purchasesEnabled=false; assert(not S.available(s) and #S.items(s)==0 and not S.equip(s,"beacon_charm"))
for _,v in ipairs({{750,330},{844,390},{390,844},{360,640},{320,568},{1024,768},{1366,768},{1920,1080}}) do
 local _,_,w,_,scale=P.measure(v[1],v[2]); local width=w-51; local g=S.layout(width)
 local nav=S.navWidth(width)
 assert(nav*scale>=44 and 44*scale>=44 and g.action*scale>=44 and g.confirm*scale>=44)
 assert(8+3*(nav+6)+nav<=width-6 and 18+2*g.confirm<=width-12 and g.info>=170)
 print("PASS shop layout",v[1],v[2],nav,g.action,g.confirm)
end
print("PASS actual shop whitelist, stale quote, eligibility, one-slot ownership, legacy and 8 geometry cases")
