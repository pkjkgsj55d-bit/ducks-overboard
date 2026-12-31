local R=require("../src/shared/PetRules")
local X=require("../src/shared/ExpeditionEconomy")
local I=require("../src/shared/PetInventoryPolicy")
local count=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function test(name,fn) fn(); count+=1; print("PASS "..name) end
local function physical(n,best,gold) return {physical=n,xp=n*3,best=best or 0,gold=gold or 0,crewPairs=0} end
local pets={a={rarity="Common"},comet={rarity="Rare"},jackal={rarity="Mythic"}}
local function op(id,kind,fields)
 local x={id=id,kind=kind,time=1}; for k,v in pairs(fields) do x[k]=v end; return x
end
local function expedition(id,action,evidence,fields)
 local x=op(id,"expedition",fields or {}); x.action=action; x.evidence=evidence; return x
end
local function spin(id,milestone,roll,n)
 return expedition(id,"spin",physical(n),{key=milestone,roll=roll,pets=pets})
end
local function prestige(id,expected,n)
 return expedition(id,"prestige",physical(n),{expectedPrestige=expected,confirm=true})
end
local function bank(s,id,n)
 return R.apply(s,40,op(id,"earn",R.bankAward(s,n,8)))
end
test("legacy wallet migrates monotonic lifetime and nested expedition ledger",function()
 local old={v=1,tokens=99,owned={a=2},equipped="a",receipts={},creditedDucks=420}
 local s=R.read(old,40)
 eq(s.creditedDucks,420); eq(s.lifetimeCreditedDucks,420); eq(s.expedition.gems,0)
 eq(s.expedition.prestige,0); eq(s.owned.a,2); eq(s.equipped,"a")
 local bad=R.read(s,40); bad.lifetimeCreditedDucks=419; eq(pcall(R.read,bad,40),false)
 bad=R.read(s,40); bad.expedition.gems=1; eq(pcall(R.read,bad,40),false)
end)
test("physical claim earns exact gems, never wallet/XP/token debit; old receipt replay safe",function()
 local s=R.read(nil,40)
 local tooSoon,why=R.apply(s,40,expedition("claim","claim",physical(2),{key="first_light"}))
 eq(tooSoon.expedition.gems,0); eq(why,"NOT_EARNED"); eq(tooSoon.receipts.claim,nil)
 local claim=expedition("claim","claim",physical(3),{key="first_light"})
 s=R.apply(s,40,claim); eq(s.expedition.gems,1); eq(s.tokens,40); eq(s.creditedDucks,0)
 s=R.apply(s,40,claim); eq(s.expedition.gems,1)
 local duplicate,reason=R.apply(s,40,expedition("claim2","claim",physical(100),{key="first_light"}))
 eq(reason,"ALREADY_CLAIMED"); eq(duplicate.expedition.gems,1)
 eq(pcall(R.apply,s,40,expedition("claim","claim",physical(12),{key="fresh_paint"})),false)
 -- An old outer receipt might have been pruned; the finite expedition ledger still deduplicates.
 s.receipts.claim=nil; s.signatures.claim=nil
 s=R.apply(s,40,claim); eq(s.expedition.gems,1)
end)
test("wheel awards actual counted Rare/Mythic atomically; no hatch pity or token spend",function()
 local s=R.read(nil,40); s.dryRare=3; s.dryChase=5
 local no,why=R.apply(s,40,spin("tooSoon","voyage_30",9001,29))
 eq(why,"NOT_EARNED"); eq(no.receipts.tooSoon,nil)
 local roll=spin("rare","voyage_30",9001,30)
 s=R.apply(s,40,roll); eq(s.owned.comet,1); eq(s.expedition.receipts.rare.species,"comet")
 eq(s.inventory.stacks[I.key("comet","Normal","Normal")].count,1)
 s=R.apply(s,40,roll); eq(s.owned.comet,1)
 s.receipts.rare=nil; s.signatures.rare=nil
 s=R.apply(s,40,roll); eq(s.owned.comet,1)
 local r=spin("myth","voyage_100",10000,100)
 s=R.apply(s,40,r); eq(s.owned.jackal,1)
 eq(s.dryRare,3); eq(s.dryChase,5); eq(s.tokens,40); eq(s.creditedDucks,0)
end)
test("failed pet grant rolls back entire expedition entitlement; retry can award once",function()
 local s=R.read(nil,40); local roll=spin("wheel","voyage_30",9001,30); roll.pets={}
 eq(pcall(R.apply,s,40,roll),false)
 eq(s.expedition.spun.voyage_30,nil); eq(s.expedition.receipts.wheel,nil); eq(s.owned.comet,nil)
 roll.pets=pets; s=R.apply(s,40,roll); eq(s.owned.comet,1)
 eq(s.expedition.spun.voyage_30,9001)
end)
test("accessory unique with disclosed three-gem repeat; owned-only equip",function()
 local s=R.read(nil,40)
 s=R.apply(s,40,spin("charm","voyage_30",7001,30))
 eq(s.expedition.accessories.beacon_charm,true); eq(s.expedition.gems,0)
 local x=spin("repeat","voyage_100",9000,100)
 s=R.apply(s,40,x); eq(s.expedition.gems,3); eq(s.expedition.receipts["repeat"].fallback,true)
 s=R.apply(s,40,x); eq(s.expedition.gems,3)
 local insufficient,why=R.apply(s,40,expedition("shop","buy",physical(1000),{key="signal_pin"}))
 eq(why,"INSUFFICIENT"); eq(insufficient.receipts.shop,nil)
 local equipped,ok=R.setWearable(s,40,"charm","beacon_charm")
 eq(ok,true); eq(equipped.wearables.charm,"beacon_charm"); eq(s.wearables.charm,nil)
 local denied,no=R.setWearable(s,40,"trail","beacon_charm"); eq(no,false); eq(denied.wearables.trail,nil)
 local removed,yes=R.setWearable(equipped,40,"charm",""); eq(yes,true); eq(removed.wearables.charm,nil)
end)
test("prestige explicit and no hidden loss; ordinary fractional carry equals actual earned",function()
 local s=R.read({v=1,tokens=99,owned={a=1},equipped="a",receipts={},creditedDucks=50},40)
 local no,why=R.apply(s,40,prestige("p",0,99)); eq(no.expedition.prestige,0); eq(why,"NOT_EARNED")
 local rechart=prestige("p",0,100)
 s=R.apply(s,40,rechart); eq(s.expedition.prestige,1); eq(s.expedition.gems,7); eq(s.expedition.baselinePhysical,100)
 eq(s.tokens,99); eq(s.creditedDucks,50); eq(s.owned.a,1); eq(s.equipped,"a")
 s=R.apply(s,40,rechart); eq(s.expedition.gems,7)
 local before=s
 local snap=R.bankAward(s,1,8); eq(snap.credited,1); eq(snap.carryAfter,1000)
 s=R.apply(s,40,op("b1","earn",snap))
 eq(s.expedition.creditCarryBps,1000); eq(before.expedition.creditCarryBps,0)
 eq(pcall(R.apply,s,40,op("stale","earn",snap)),false)
 for i=2,10 do s=bank(s,"b"..i,1) end
 eq(s.creditedDucks,61); eq(s.lifetimeCreditedDucks,61); eq(s.expedition.creditCarryBps,0); eq(s.tokens,179)
 local bad=R.bankAward(s,1,8); bad.credited=2
 eq(pcall(R.apply,s,40,op("forged","earn",bad)),false)
end)
test("250x event overrides ordinary prestige; carry remains and obby exactly 350 once",function()
 local s=R.apply(nil,500,prestige("p",0,100))
 s=bank(s,"one",1); eq(s.expedition.creditCarryBps,1000)
 local pool={{id="a",weight=6000},{id="comet",weight=3500},{id="jackal",weight=500}}
 s=R.apply(s,40,op("h","hatch",{cost=40,eggId="harbor",roll=1,variantRoll=1,eventTime=0,pool=pool,pets=pets,guarantee={rare=5,chase=25}}))
 s=R.apply(s,40,op("equip","equip",{pet="a"}))
 local event=R.bankAward(s,6,8); eq(event.credited,1500); eq(event.carryAfter,1000)
 s=R.apply(s,40,op("bank","earn",event)); eq(s.creditedDucks,1501); eq(s.lifetimeCreditedDucks,1501)
 s=R.apply(s,40,op("bank","earn",event)); eq(s.creditedDucks,1501)
 local obby=op("obby","obbyCredit",{credited=350}); local tokens=s.tokens
 s=R.apply(s,40,obby); s=R.apply(s,40,obby)
 eq(s.creditedDucks,1851); eq(s.lifetimeCreditedDucks,1851); eq(s.tokens,tokens); eq(s.expedition.creditCarryBps,1000)
end)
test("implemented wardrobe purchase ledger, fixed debit, migration, ownership and replay",function()
 local s=R.read({v=1,tokens=99,owned={},equipped="",receipts={},creditedDucks=15},40)
 eq(next(s.wearables),nil)
 local function buy(id,item,n) return expedition(id,"buy",physical(n),{key=item}) end
 local locked,why=R.apply(s,40,buy("locked","signal_pin",2)); eq(why,"LOCKED"); eq(locked.creditedDucks,15)
 local pin=buy("buy_pin","signal_pin",3)
 s=R.apply(s,40,pin); eq(s.creditedDucks,0); eq(s.lifetimeCreditedDucks,15); eq(s.expedition.owned.signal_pin,true)
 s=R.apply(s,40,pin); eq(s.creditedDucks,0)
 s.receipts.buy_pin=nil; s.signatures.buy_pin=nil
 s=R.apply(s,40,pin); eq(s.creditedDucks,0); eq(s.lifetimeCreditedDucks,15)
 local nope,reason=R.apply(s,40,buy("again","signal_pin",100)); eq(reason,"ALREADY_OWNED"); eq(nope.creditedDucks,0)
 local fake,blocked=R.apply(s,40,buy("unbuilt","outer_permit",1000)); eq(blocked,"UNAVAILABLE_ITEM"); eq(fake.expedition.owned.outer_permit,nil)
 fake,blocked=R.apply(s,40,buy("unbuilttwo","wave_lantern",1000)); eq(blocked,"UNAVAILABLE_ITEM"); eq(fake.expedition.owned.wave_lantern,nil)
 s=R.apply(s,40,prestige("p1",0,100))
 s=R.apply(s,40,prestige("p2",1,250))
 for _,name in ipairs({"first_light","fresh_paint","warm_windows","new_roof","great_light","long_voyage","deep_water"}) do
  s=R.apply(s,40,expedition("claim_"..name,"claim",physical(400),{key=name}))
 end
 local before=s.expedition.gems
 for _,x in ipairs({{"copper_trail",5,"trail"},{"cobalt_badge",8,"badge"},{"solar_trail",15,"trail"},{"prism_crest",25,"crest"}}) do
  local old=s.expedition.gems
  s=R.apply(s,40,buy("buy_"..x[1],x[1],400)); eq(s.expedition.gems,old-x[2])
  local ok; s,ok=R.setWearable(s,40,x[3],x[1]); eq(ok,true); eq(s.wearables[x[3]],x[1])
 end
 eq(s.expedition.gems,before-53); eq(s.wearables.trail,"solar_trail")
 eq(s.expedition.owned.copper_trail,true); eq(s.tokens,99); eq(s.lifetimeCreditedDucks,15)
 local bad=R.read(s,40); bad.wearables.charm="beacon_charm"; eq(pcall(R.read,bad,40),false)
 bad=R.read(s,40); bad.wearables.badge="signal_pin"; eq(pcall(R.read,bad,40),false)
 bad=R.read(s,40); bad.expedition.gems+=1; eq(pcall(R.read,bad,40),false)
 local retained=R.read(s,40); eq(retained.wearables.crest,"prism_crest")
end)
print(count.." practice expedition adapter groups passed")
