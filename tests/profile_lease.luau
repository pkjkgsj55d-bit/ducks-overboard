--!nolint SameLineStatement
-- Ownership and write rules against a pretend store that fails in every way: before the write, after it landed, late, and with servers crashing.
local L=require("../src/shared/ProfileLease")
local function body(t,epoch) return {ops={epoch=epoch or 1,seq=#t},ids=table.clone(t)} end
local function begin(b,epoch) return {ops={epoch=epoch,seq=0},ids=table.clone(b.ids)} end
local function has(t,x) return table.find(t,x)~=nil end
local function take(stored,id,now,first) local w=L.request(stored,id,now,first) return w and L.claim(stored,w,begin) end
-- Claims
assert(L.request(nil,"a",10,nil)==nil,"an unsure read never makes a new player")
local wantA=L.request(nil,"a",10,body({})) local r=L.claim(nil,wantA,begin) assert(L.claimed(r,"a")=="mine" and r.lease.epoch==1)
assert(L.claim(r,wantA,begin)==nil and take(r,"a",500)==nil,"a claim whose answer was lost is not made twice")
assert(take(r,"b",10+L.Expiry)==nil and L.claimed(r,"b")=="held")
local b=take(r,"b",10+L.Expiry+L.Skew) assert(b.lease.epoch==2 and b.from.epoch==1 and b.body.ops.epoch==2)
for _,bad in ipairs({5,"x",{},{v=1},{v=1,lease={epoch=0,at=1},rev=0,write="x",body={}}}) do
    assert(L.check(bad)=="broken" and L.request(bad,"a",1e6,body({}))==nil and L.claim(bad,wantA,begin)==nil,"a broken record is never replaced")
end
assert(L.check({v=2})=="newer" and L.claim({v=2},wantA,begin)==nil)
for _,id in ipairs({5,"",string.rep("x",81),{}}) do assert(not pcall(L.request,nil,id,10,body({})),"a strange session") end
assert(L.claim(nil,wantA,function() error("damaged") end)==nil and L.claim(nil,wantA,function(x) return x end)~=nil)
assert(L.claim(nil,wantA,function(x) return begin(x,7) end)==nil,"the body must belong to the new owner")
-- Saves
local live={ops={epoch=1,seq=1},ids={"x"},deep={n=1}}
local s0=L.start(r,"a") local s1=L.snapshot(s0,20,live)
live.deep.n=2 table.insert(live.ids,"later") assert(s1.value.body.deep.n==1 and #s1.value.body.ids==1 and not pcall(function() s1.value.body.deep.n=3 end),"a snapshot belongs to nobody else")
live={ops={epoch=1,seq=1},ids={"x"},deep={n=1}}
live.deep.n=9 assert(not pcall(L.snapshot,s1,30,live),"a change without an operation") live.deep.n=1
assert(not pcall(L.snapshot,s1,30,body({})) and not pcall(L.snapshot,s1,30,body({"x","y"},2)) and not pcall(L.snapshot,s1,30,{ops={epoch=1,seq=2},n=0/0}))
local function grown(...) return {ops={epoch=1,seq=select("#",...)},ids={...},deep={n=1}} end
local s2=L.snapshot(s1,30,grown("x","y")) local out=L.snapshot(s2,40,grown("x","y"),true)
assert(not pcall(L.snapshot,out,50,grown("x","y","z")),"written after the release")
assert(L.outcome(r,s1)=="retry") local v1=L.save(r,s1) assert(L.outcome(v1,s1)=="landed" and L.save(v1,s1)==nil)
-- Same session, same number, another body: neither proof nor permission.
local fork=L.snapshot(s0,20,grown("other")) local forked=L.snapshot(fork,25,grown("other","z"))
assert(fork.value.write==s1.value.write and L.outcome(v1,fork)=="unknown" and L.save(v1,forked)==nil and L.outcome(v1,forked)=="unknown")
local v2=L.save(v1,s2) assert(L.outcome(v2,s1)=="landed" and L.outcome(v2,fork)=="unknown" and L.save(v2,s1)==nil,"a late older save never goes back")
assert(L.outcome(L.save(r,s2),s1)=="landed","a skipped save is inside the next one")
local v3=L.save(v2,out) assert(L.outcome(v3,out)=="landed" and L.claimed(v3,"b")=="free" and L.save(v3,s2)==nil)
-- The one who let go can't come back, neither late nor with an older clock.
assert(L.claim(v3,wantA,begin)==nil and take(v3,"a",41)==nil and take(v3,"b",40-L.Skew-1)==nil,"a late claim took the record back")
local seenFree=L.request(v3,"late",41) local v4=take(v3,"b",41) assert(L.claim(v4,seenFree,begin)==nil,"a claim made for an older record")
assert(L.outcome(v4,out)=="passed" and L.outcome(v4,fork)=="unknown" and L.save(v4,out)==nil,"old owner learns its last save landed")
assert(L.outcome(b,s1)=="lost" and L.outcome(nil,s1)=="unknown")
local b3=take(L.save(b,L.snapshot(L.start(b,"b"),400,body({},2),true)),"c",401) assert(L.outcome(b3,s1)=="unknown","two owners later nothing is proven")
-- A stored record whose parts don't belong together is broken.
local function copy(a) if type(a)~="table" then return a end local d={} for k,v in pairs(a) do d[k]=copy(v) end return d end
for what,harm in pairs({epoch=function(x) x.body.ops.epoch=9 end,seq=function(x) x.seq=99 end,body=function(x) x.body.ids[1]="fake" end,trail=function(x) x.trail={} end,owner=function(x) x.lease.session=5 end,stolen=function(x) x.lease.session="b" end,time=function(x) x.lease.at+=1 end,freed=function(x) x.lease.last,x.lease.session=x.lease.session,nil end,number=function(x) x.rev+=1 end,extra=function(x) x.note=1 end,tag=function(x) x.lease.tag=1 end,parent=function(x) x.trail[1]="0:1-0000000000000000" end}) do
    local x=copy(v2) assert(L.check(x)=="ok") harm(x) assert(L.check(x)=="broken","accepted damage: "..what)
end
-- Same parent, number and body, but released or written at another time: a different write.
do
    local save,free,slow=L.snapshot(s0,20,grown("x")),L.snapshot(s0,20,grown("x"),true),L.snapshot(s0,21,grown("x"))
    local v=L.save(r,save) assert(L.outcome(v,save)=="landed" and L.outcome(v,free)=="unknown" and L.outcome(v,slow)=="unknown")
    local after=L.snapshot(save,30,grown("x","y"),true) local w=L.save(v,after) assert(L.outcome(w,save)=="landed" and L.outcome(w,free)=="unknown")
    local taken=take(w,"n",31) assert(L.outcome(taken,save)=="passed" and L.outcome(taken,after)=="passed" and L.outcome(taken,free)=="unknown" and L.outcome(taken,slow)=="unknown")
    -- What we hold is ours: changing the value that was read changes nothing.
    local read=copy(r) local base=L.start(read,"a") read.body.ids[1]="later" assert(#base.value.body.ids==0)
    -- A request somebody made up, and one for a record whose owner details were changed since.
    for _,bad in ipairs({5,{},{session="",at=1,first=body({})},{session="z",at=0/0,first=body({})},{session="z",at=1,first=5},{session="z",at=1},{session=string.rep("z",90),at=1,first=body({})}}) do assert(L.claim(nil,bad,begin)==nil,"made up request") end
    assert(L.claim(w,{session="z",at=99,mark="2:1-0000000000000000"},begin)==nil and L.claim(w,{session="z",at=99,first=body({})},begin)==nil)
    local seen=L.request(w,"z",99) local changed=copy(w) changed.lease.at-=5 assert(L.claim(changed,seen,begin)==nil and L.claim(w,seen,begin)~=nil)
    local long=string.rep("s",80) local q=L.claim(nil,L.request(nil,long,1,body({})),begin) local one=L.snapshot(L.start(q,long),2,body({"k"})) assert(L.outcome(L.save(q,one),one)=="landed","the longest session")
    assert(not pcall(L.claimed,w,nil) and not pcall(L.claimed,w,""),"nobody owns a free record")
    -- Many saves in a row keep the trail short, and only the last few can be proven.
    local at,chain,ids,firstOne=q,L.start(q,long),{},nil
    for i=1,20 do table.insert(ids,"n"..i) chain=L.snapshot(chain,i+2,body(ids)) firstOne=firstOne or chain at=L.save(at,chain) assert(#at.trail<=8 and L.outcome(at,chain)=="landed") end
    assert(L.outcome(at,firstOne)=="unknown")
end
assert(L.trust(0)=="earn" and L.trust(L.Warn)=="warn" and L.trust(L.Stop)=="stop" and L.Stop+L.Latency+L.Skew<=L.Expiry)
-- Random histories
local runs,landed,taken,lost,late=0,0,0,0,0
for seed=1,1500 do
    local rng=seed
    local function roll(n) rng=(rng*1103515245+12345)%2147483648 return math.floor(rng/65536)%n+1 end
    local stored,now,serial=nil,1000,0
    local waiting={}          -- writes that arrive later than their answer
    local safe={}             -- what some server was told is stored
    local history={}
    local function put(v) if v~=nil then
        if stored~=nil and v.lease.epoch==stored.lease.epoch then assert(v.rev>stored.rev and v.lease.epoch>=1) end
        for _,x in ipairs(safe) do assert(has(v.body.ids,x),"a confirmed reward disappeared, seed "..seed) end
        local seen={} for _,x in ipairs(v.body.ids) do assert(not seen[x],"a reward counted twice, seed "..seed) seen[x]=true end
        stored=v table.insert(history,v)
    end end
    local function call(change)
        local how=roll(10)
        if how<=6 then put(change(stored)) return true
        elseif how<=8 then return false
        elseif how==9 then put(change(stored)) return false
        else table.insert(waiting,change) return false end
    end
    local servers={}
    local function step(s)
        if s.state=="claim" then
            local want=L.request(stored,s.id,now+s.skew,body({}))
            if want then call(function(v) return L.claim(v,want,begin) end) end
            if roll(4)>1 and L.claimed(stored,s.id)=="mine" then
                s.state,s.epoch,s.ids,s.base,s.count,s.sent="own",stored.lease.epoch,table.clone(stored.body.ids),L.start(stored,s.id),0,now
                if s.epoch>1 then taken+=1 end
            end
        elseif s.state=="own" then
            if L.trust(now-s.sent)=="stop" then s.state="gone" return end
            if roll(2)==1 and L.trust(now-s.sent)=="earn" then serial+=1 table.insert(s.ids,"r"..serial) s.count+=1 end
            if not s.snap and roll(2)==1 then s.snap=L.snapshot(s.base,now+s.skew,{ops={epoch=s.epoch,seq=s.count},ids=s.ids},roll(6)==1) s.base=s.snap s.snapSent=now end
            if s.snap then
                local snap=s.snap
                call(function(v) return L.save(v,snap) end)
                if roll(4)>1 then
                    local result=L.outcome(stored,snap)
                    if result=="landed" or result=="passed" then
                        for _,x in ipairs(snap.value.body.ids) do if not has(safe,x) then table.insert(safe,x) end end
                        s.sent,s.snap=s.snapSent,nil landed+=1
                        if snap.value.lease.session==nil or result=="passed" then s.state="gone" end
                    elseif result~="retry" then s.state="gone" lost+=1 end
                end
            end
            if roll(40)==1 then s.state="gone" end -- crash
        end
    end
    for i=1,120 do
        now+=roll(25)
        if #waiting>0 and roll(3)==1 then late+=1 put(table.remove(waiting,roll(#waiting))(stored)) end
        if #servers<5 and roll(8)==1 or #servers==0 then table.insert(servers,{id="s"..seed.."_"..#servers,state="claim",skew=roll(31)-16}) end
        step(servers[roll(#servers)])
    end
    runs+=1
end
assert(landed>5000 and taken>500 and late>1000,"the pretend store must really exercise takeovers and late writes")
print("PASS profile lease: "..runs.." histories, "..landed.." confirmed saves, "..taken.." takeovers, "..lost.." refused, "..late.." late writes")
