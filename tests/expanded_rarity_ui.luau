local P=require("../src/client/PetUiPolicy")
local I=require("../src/client/PetUiInventory")
for _,size in ipairs({{280,500},{320,568},{620,304},{644,304},{750,330},{844,390},{390,844},{1024,768},{1366,768},{1920,1080}}) do
 local landscape,portrait,panelW,panelH=P.measure(size[1],size[2])
 local side=not portrait and panelW>=620
 local card=P.eggRows(10)
 local width=if side then P.gridWidth(panelW,2) else panelW-51
 local bodyH=panelH-(if landscape then 162 elseif portrait then 267 else 293)
 assert(width>=239 and card.hatchY+44+4<=bodyH)
 assert(card.distanceY+21<=card.hatchY and card.hatchY+44<=card.oddsY)
 assert(card.oddsY+18<=card.start)
 assert(card.start+10*card.rowH<=card.rosterY)
 assert(card.rosterY+34<=card.height)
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

for _,cost in ipairs({40,90}) do
 for _,d in ipairs({0,17.99,18,18.01,18.25,18.5,19,200.1}) do
  for _,balance in ipairs({0,cost-1,cost,cost+10}) do
   local ok,label,reason=P.hatchStatus(d,18,balance,cost,false)
   assert(ok==(d<=18 and balance>=cost))
   assert(ok==(label=="Ready to hatch") and ok==(reason==nil))
   if d>18 then assert(label==math.ceil(d).." studs away") end
   assert(not P.hatchStatus(d,18,balance,cost,true))
  end
 end
 assert(not P.hatchStatus(nil,18,cost,cost,false))
 assert(not P.hatchStatus(0,18,nil,cost,false))
end
print("Hatch readiness matches exact distance and token thresholds for both prices")
