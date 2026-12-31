local P=require("../src/client/PetUiPolicy")
local I=require("../src/client/PetUiInventory")
for _,size in ipairs({{750,330},{844,390},{390,844},{1024,768},{1366,768},{1920,1080}}) do
 local landscape,portrait,panelW=P.measure(size[1],size[2])
 local side=not portrait and panelW>=620
 local card=P.eggRows(10,landscape,side)
 assert(card.start+10*card.rowH<=card.rosterY)
 assert(card.rosterY+34<=card.distanceY)
 assert(card.distanceY+17<=card.hatchY)
 assert(card.hatchY+44<=card.height)
 print(size[1],size[2],card.height,"10 two-line rows + independent status and hatch")
end
local egg={id="harbor",pool={{id="a",weight=5000},{id="b",weight=5000}}}
local state={inventoryVersion=2,eggOdds={harbor={{id="a",weight=0},{id="b",weight=10000}}}}
local odds,actual=I.odds(state,egg); assert(actual and odds[1].weight==0 and odds[2].weight==10000)
state.eggOdds.harbor[1].weight=-1; local _,ok=I.odds(state,egg); assert(not ok)
print("0% pity odds accepted; malformed negative odds rejected")

assert(I.creditLabel(407500,false)=="40.75x credit")
assert(I.creditLabel(299980000,true)=="29,998x")
assert(I.creditLabel(10001,true)=="1.0001x")
assert(I.creditLabel(10000,true)=="1x" and I.creditLabel(0,false)=="Credit pending")
print("Exact species credit labels preserve four decimal BPS and grouped large values")
