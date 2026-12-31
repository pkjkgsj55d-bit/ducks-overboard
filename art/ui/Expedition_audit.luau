local U=require("../../src/client/ExpeditionUi")
local X=require("../../src/shared/ExpeditionEconomy")
local P=require("../../src/client/PetUiPolicy")
local state={practiceOnly=true,creditedDucks=100,lifetimeCreditedDucks=200,expedition={version=1,gems=7,prestige=0,physical=100,voyage={eligible=true,capped=false},achievements={
{id="fresh_paint",need=12,available=true,claimed=true,claimable=false},
{id="warm_windows",need=30,available=true,claimed=false,claimable=true},
{id="first_light",need=3,available=true,claimed=false,claimable=true},
{id="crew_pair",need=1,available=false,claimed=false,claimable=false},
{id="long_voyage",need=200,available=true,claimed=false,claimable=false}},
wheelEntitlements={{id="voyage_30",eligible=true,spun=false},{id="voyage_100",eligible=false,spun=true}},wheelRewards=X.WheelRewards,accessories={}}}
assert(U.available(state) and U.goal(state,"first_light") and not U.goal(state,"crew_pair") and not U.goal(state,"fresh_paint"))
local goals=U.goals(state); assert(#goals==4 and goals[1].id=="first_light" and goals[2].id=="warm_windows" and goals[4].id=="fresh_paint")
assert(U.spin(state,"voyage_30") and not U.spin(state,"voyage_100") and not U.spin(state,"fake"))
assert(U.rechart(state,0) and not U.rechart(state,1)); state.expedition.voyage.eligible=false; assert(not U.rechart(state,0))
assert(not U.available({}) and not U.available({practiceOnly=false,expedition=state.expedition}))
local sum=0
for i,row in ipairs(X.WheelRewards) do assert(row.weight==({4000,3000,2000,800,200})[i]); sum+=row.weight end
assert(sum==10000 and U.reward(X.WheelRewards[3]):find("+3",1,true))
local title,detail=U.receipt({id="a",receipt={kind="spin",currency="gems",fallback=true,amount=3}},{}); assert(title=="+3 gems / duplicate Charm" and detail)
assert(not U.receipt(nil,{}))
for _,v in ipairs({{750,330},{844,390},{390,844},{360,640},{320,568},{1024,768},{1366,768},{1920,1080}}) do
 local l,p,w,h,scale=P.measure(v[1],v[2]); local size=w-51; local g=U.layout(size)
 local tabs=math.floor(((if p or l then w-36 else w-44)-(if p then 6 else 8)*4)/5)
 assert(tabs*scale>=44 and 44*scale>=44)
 assert(g.nav*scale>=44 and g.confirm*scale>=44 and g.claimW*scale>=44)
 assert(8+2*(g.nav+6)+g.nav<=size-6)
 assert(18+2*g.confirm<=size-12)
 assert(g.oddsText>=160)
 print("PASS voyage geometry",v[1],v[2],tabs,g.nav,g.confirm)
end
print("PASS expedition projection, exact five wheel outcomes, no unavailable controls, receipt text and 8 layouts")
