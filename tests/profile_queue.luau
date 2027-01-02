--!nolint SameLineStatement
-- The save queue against a store that fails, answers late, and lies about errors. Time is simulated.
local Catalog={StarterTokens=40,RescueTokens=8,Guarantee={rare=5,chase=25},Pets={sproutling={rarity="Common"}},Eggs={{id="harbor",cost=40,pool={{id="sproutling",weight=10000}}}}}
local P=require("../src/shared/Profile").with(Catalog)
local L=require("../src/shared/ProfileLease")
local Q=require("../src/shared/ProfileQueue")
local function copy(t) if type(t)~="table" then return t end local o={} for k,v in pairs(t) do o[k]=copy(v) end return o end
local now,threads,stored,broken=0,{},nil,nil
-- broken: nil, or a function(kind) that answers "fail" (nothing happens), "lie" (it lands, but reports an error), "late" (lands 8 s later, reports an error), a number of seconds it takes, or nil
local function start(f) local co=coroutine.create(f) table.insert(threads,{co=co,at=now}) return co end
local function sleep(s) coroutine.yield(s) end
local function advance(seconds)
    local stopAt=now+seconds
    while true do
        local best for i,t in ipairs(threads) do if not best or t.at<threads[best].at then best=i end end
        if not best or threads[best].at>stopAt then break end
        local t=threads[best] now=math.max(now,t.at)
        local ok,s=coroutine.resume(t.co) assert(ok,tostring(s).." "..debug.traceback(t.co))
        if coroutine.status(t.co)=="dead" then table.remove(threads,best) else t.at=now+math.max(s or 0,.01) end
    end
    now=stopAt
end
local calls,asked=0,0
local function server(skew)
    local slow,env=.2,nil
    env={time=function() return 1000000+math.floor(now+skew) end,clock=function() return now+7000*(1+skew) end,wait=sleep,random=math.random,spawn=function(f) start(f) end,
        read=function() calls+=1 asked=now local how=if env.cut and now<env.cut then "fail" else broken and broken("read") sleep(if type(how)=="number" then how else slow) if how=="fail" then return false end return true,copy(stored) end,
        update=function(f)
            calls+=1 asked=now local how=if env.cut and now<env.cut then "fail" else broken and broken("update") sleep(if type(how)=="number" then how else slow)
            local function write() local new=f(copy(stored)) if new~=nil then stored=copy(new) end end
            if how=="fail" then return false end
            if how=="late" then start(function() sleep(8) write() end) return false end
            write() return how~="lie"
        end}
    return env
end
local ids=0
local function visit(skew) ids+=1 local env=server(skew or 0) local q=Q.new(env,"s"..ids,P) start(q.run) return q,env end
local function bank(q,n) return q.apply({kind="home",physical=n or 1,daring=0,double=false,seen={1},gold={}}) end
-- A first visit: earn, save, leave, come back.
local a=visit() assert(bank(a)=="NOT_NOW","earned while loading") advance(2) assert(a.state=="owned" and a.trust()=="earn")
local _,_,seq=bank(a,3) assert(seq==1 and a.saved==0) advance(70) assert(a.saved==1,"no autosave") bank(a,2) a.close() assert(bank(a)=="NOT_NOW","earned while leaving") advance(5)
assert(a.state=="closed" and a.why=="landed" and stored.body.rescue.total==5 and L.claimed(stored,"s1")=="free")
-- Hatching is saved soon, not at the next minute.
local b=visit() advance(2) assert(b.record.rescue.total==5) advance(12) local why,award,n=b.apply({kind="hatch",egg="harbor",roll=1,variantRoll=5000,eventTime=1000}) assert(why=="OK" and award.species=="sproutling") advance(3) assert(b.saved==n,"a hatch waits too long")
-- A second server waits until the first lets go. Nobody earns in both.
local c=visit() advance(10) assert(c.state=="loading" and b.trust()=="earn") b.close() advance(6) assert(b.state=="closed" and c.state=="owned" and c.record.pets.owned.sproutling==1)
-- The store is gone: spending stops first, then everything. It comes back: all of it is saved.
bank(c) broken=function() return "fail" end advance(125) assert(c.trust()=="warn" and c.apply({kind="hatch",egg="harbor",roll=1,variantRoll=5000,eventTime=1000})=="NOT_NOW" and bank(c)=="OK")
advance(120) assert(c.trust()=="stop" and bank(c)=="NOT_NOW") broken=nil advance(90) assert(c.trust()=="earn" and c.saved==c.record.ops.seq and stored.body.rescue.total==7,"not caught up")
-- It crashes: the next server gets in after the lease runs out, not before, and the old one can never write again.
local old=c local before=copy(stored) broken=nil
local env=server(0) local dead=false local inner=env.update env.update=function(f) if dead then sleep(1) return false end return inner(f) end
c.close() advance(5) ids+=1 local d=Q.new(env,"crash",P) start(d.run) advance(2) bank(d) advance(65) dead=true bank(d) local total=stored.body.rescue.total
local e=visit() advance(60) assert(e.state=="fenced" and e.why=="busy" and bank(e)=="NOT_NOW","a join that takes over too early") advance(300) assert(d.trust()=="stop")
local f=visit() advance(3) assert(f.state=="owned" and f.record.rescue.total==total) dead=false advance(70) assert(d.state=="fenced" and stored.lease.session=="s"..ids,"the old server wrote")
f.close() advance(5)
-- No answer on join is never a new player, and a record from a newer game is left alone.
broken=function() return "fail" end local g=visit() advance(70) assert(g.state=="fenced" and g.why=="unreachable") broken=nil
local keep=stored stored=copy(stored) stored.v=2 local h=visit() advance(3) assert(h.state=="fenced" and h.why=="newer" and stored.v==2) stored=copy(keep) stored.body.rescue.total+=1 local i=visit() advance(3) assert(i.state=="fenced" and i.why=="broken") stored=keep
-- A whole envelope around a body the game can't read is broken at once, not busy, and stays as it is.
do
    local bad=copy(keep.body) bad.ops={epoch=1,seq=0,home=0} bad.rescue.total="many"
    stored=copy(L.claim(nil,L.request(nil,"other",1000000,bad),function(body) return body end)) local was=copy(stored) assert(L.check(stored)=="ok")
    local x=visit() advance(1) assert(x.state=="fenced" and x.why=="broken" and stored.trail[1]==was.trail[1],"waits for a broken body") stored=keep
end
-- The same session ID twice proves nothing: the second one earns nothing and does not fall over.
do
    local x=visit() advance(2) assert(x.state=="owned") local y=Q.new(server(0),"s"..ids,P) start(y.run) advance(2)
    assert(y.state=="fenced" and y.why=="reused" and y.trust()=="stop" and bank(y)=="NOT_NOW" and x.trust()=="earn") x.close() advance(5) assert(x.why=="landed")
end
-- Requests that hang. Leaving ends in time, says it is unresolved, promises nothing more and asks nothing more.
local function hangs(kind,name,prepare)
    stored,broken=nil,nil local x=visit() prepare(x) local promised=x.saved
    local hung=0 broken=function(k) if k==kind then hung+=1 return 60 end return nil end
    advance(1.5) local left=now x.close() assert(bank(x)=="NOT_NOW" and x.trust()=="stop")
    while x.state~="closed" and now<left+40 do advance(.5) end
    assert(now-left<=Q.Leave+.6 and asked-left<Q.Leave and hung>=1,name.." takes "..now-left) assert(x.why=="unresolved" and x.saved==promised,name.." "..tostring(x.why))
    calls=0 local seq=if stored then stored.seq else 0 advance(300) assert(calls==0,name.." keeps asking") broken=nil
    assert(x.saved==promised and (stored==nil or L.check(stored)=="ok" and stored.seq>=seq),name)
end
hangs("update","a 60 s claim",function() end)
hangs("update","a 60 s save",function(x) advance(2) assert(x.state=="owned") bank(x) end)
hangs("read","a 60 s look",function(x) advance(2) bank(x) end)
-- A save that hangs while playing: earning stops on time by itself, and goes on when it is answered late.
do
    stored=nil local x=visit() advance(2) bank(x) broken=function(k) return if k=="update" then 400 else nil end
    advance(200) assert(x.trust()=="warn") advance(100) assert(x.trust()=="stop" and bank(x)=="NOT_NOW" and x.state=="owned") broken=nil advance(300) assert(x.trust()=="earn" and x.saved==1) x.close() advance(5) assert(x.why=="landed")
end
-- Failing until the end: the last wait is cut off too.
do
    local x=visit() advance(2) bank(x) broken=function() return "fail" end local left=now x.close() while x.state~="closed" and now<left+40 do advance(.5) end
    assert(now-left<=Q.Leave+.6 and asked-left<Q.Leave and x.why=="unresolved") calls=0 advance(60) assert(calls==0) broken=nil
end
-- One bank asked about twice counts once.
do
    stored=nil local x=visit() advance(2) local key,op={},{kind="home",physical=2,daring=0,double=false,seen={1},gold={}}
    local why,_,n1=x.apply(op,key) local again,_,n2=x.apply(op,key) assert(why=="OK" and again=="OK" and n1==n2 and x.record.rescue.total==2)
    assert(x.apply(op,{})=="OK" and x.record.rescue.total==4) x.close() advance(5)
end
-- Other things counted in between don't make it count again.
do
    stored=nil local x=visit() advance(2) local key,op={},{kind="home",physical=2,daring=0,double=false,seen={1},gold={}}
    local _,_,n1=x.apply(op,key) assert(bank(x,3)=="OK" and x.apply(op,{})=="OK") local _,_,n2=x.apply(op,key) assert(n1==n2 and x.record.rescue.total==7,"counted twice")
    assert(not pcall(x.apply,op,"text")) x.close() advance(5) assert(x.why=="landed")
end
-- A join whose first request hangs gives up when its patience runs out, and never asks again.
for _,kind in ipairs({"read","update"}) do
    stored=nil broken=function(k) return if k==kind then 400 else nil end
    local from=now local x=visit() while x.state=="loading" and now<from+500 do advance(.5) end
    assert(now-from<=Q.Patience+1 and x.state=="fenced" and x.why==(if kind=="read" then "unreachable" else "unresolved"),kind.." "..tostring(x.why).." after "..now-from)
    calls=0 advance(500) assert(calls==0 and bank(x)=="NOT_NOW") broken=nil
    -- The claim landed after all: the next visit waits for it to run out, then plays.
    if kind=="update" then assert(stored,"never landed") advance(300) local y=visit() advance(5) assert(y.state=="owned") y.close() advance(5) end
end
-- Repeated failed reads with maximum random backoff still end within join patience.
do
    stored=nil broken=function() return "fail" end
    local env=server(0) env.random=function() return 1 end
    ids+=1 local from=now local x=Q.new(env,"s"..ids,P) start(x.run)
    advance(Q.Patience+.1)
    assert(x.state=="fenced" and x.why=="unreachable" and x.record==nil and x.trust()=="stop","backoff exceeded join patience")
    assert(asked<from+Q.Patience)
    calls=0 advance(100) assert(calls==0 and stored==nil) broken=nil
end
-- A request thread that only gets its turn after the deadline asks nothing.
do
    stored=nil local env=server(0) ids+=1 local q=Q.new(env,"s"..ids,P) start(q.run) advance(2) bank(q)
    local quick=env.spawn env.spawn=function(f) start(function() sleep(40) f() end) end
    calls=0 q.close() advance(100) assert(q.state=="closed" and q.why=="unresolved" and calls==0,"asked after the end "..calls) env.spawn=quick
end
stored=keep
-- Leaving while joining leaves nothing locked.
local j=visit() advance(.3) j.close() advance(10) assert(j.state=="closed" and L.claimed(stored,"x")=="free","locked by someone who left")
-- A quiet minute costs two requests.
local k=visit() advance(60) calls=0 advance(600) assert(calls<=24,"requests "..calls) k.close() advance(5)
-- 300 random evenings: servers overlap, lose the store for minutes and leave, and a third of all requests go wrong.
math.randomseed(11)
local saves,lost=0,0
for life=1,300 do
    stored,broken=nil,function() local x=math.random() return if x<.12 then "fail" elseif x<.22 then "lie" elseif x<.3 then "late" elseif x<.32 then math.random(5,90) else nil end
    local all,counted,envs={},{},{}
    for _=1,math.random(10,40) do
        if #all<5 and math.random()<.35 then local q,env=visit(math.random(-14,14)) envs[q]=env table.insert(all,q) counted[q]=0 end
        for _,q in ipairs(all) do if math.random()<.5 and bank(q)=="OK" then counted[q]+=1 end if math.random()<.07 then q.close() elseif math.random()<.1 then envs[q].cut=now+math.random(60,700) end end
        for _=1,10 do
            advance(math.random()*6) local earning=0
            for _,q in ipairs(all) do if q.trust()~="stop" then earning+=1 end end
            assert(earning<=1,"two servers earn at once in life "..life)
        end
    end
    for _,q in ipairs(all) do q.close() end
    advance(60)
    local sure,most=0,0
    for _,q in ipairs(all) do sure+=q.saved most+=counted[q] saves+=q.saved if q.why=="lost" or q.why=="unknown" or q.why=="unresolved" then lost+=1 end assert(q.state=="closed" or q.state=="fenced",q.state) end
    local total=if stored then stored.body.rescue.total else 0
    assert((stored==nil or L.check(stored)=="ok") and total>=sure and total<=most,"life "..life..": "..sure.." promised, "..total.." stored, "..most.." counted")
end
assert(saves>300 and lost>20,"too little went wrong "..saves.." "..lost)
print("PASS save queue: joins, leaves, crashes, outages, 300 evenings, "..saves.." things promised and kept, "..lost.." takeovers")
