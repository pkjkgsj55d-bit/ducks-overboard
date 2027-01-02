--!nolint SameLineStatement
-- Who may write a player's stored record, and whether a write landed. Pure: the store calls and the clock belong to the caller.
-- Stored value: {v, lease={epoch,session,at,last}, rev, seq, write, trail, from, body}. Of the body only body.ops={epoch,seq} is read here.
--   epoch  goes up with every new owner and never comes back
--   rev    goes up with every snapshot of one owner. Snapshots hold everything, so a later one includes the earlier ones
--   write  the ID of the exact write that made this value
--   seq    the body's own operation count. It never goes back, and the same count always means the same body
--   trail  "rev:digest" of this write and the few before it: proof of which snapshots this one grew out of
--   from   the last write of the owner before, so it can still learn that its final save landed
local L={Version=1,
    Expiry=300,     -- another server may take over this long after the owner's last write
    Skew=30,        -- clocks of two servers may differ this much
    Latency=30,     -- a write may take this long to land
    Renew=60,Warn=120}
-- Measured on the owner's own clock from the moment its last confirmed write was SENT.
L.Stop=L.Expiry-L.Skew-L.Latency
local function whole(n)
    return type(n)=="number" and n>=0 and n<1e13 and n%1==0
end
local Session=80 -- the longest session ID. Write IDs add a number to it
local function name(s,most)
    return type(s)=="string" and #s>0 and #s<=(most or 100)
end
local Trail=8
-- The body as one string, always the same for the same content. Anything a store can't keep exactly is an error.
local function canon(v:any,depth:number):string
    local kind=type(v)
    if kind=="string" then return "s"..#v..":"..v
    elseif kind=="boolean" then return if v then "t" else "f"
    elseif kind=="number" then
        assert(v==v and math.abs(v)~=math.huge,"Not a storable number")
        return string.format("n%.17g;",v)
    end
    assert(kind=="table" and depth<24,"Not storable")
    local n=#v
    local keys={}
    for k in pairs(v) do
        assert(type(k)=="string" or n>0 and whole(k) and k>=1 and k<=n,"Not a storable key")
        assert(type(k)=="number" or n==0,"Mixed keys")
        table.insert(keys,k)
    end
    table.sort(keys)
    local out={}
    for _,k in ipairs(keys) do table.insert(out,canon(k,depth+1)..canon(v[k],depth+1)) end
    return "{"..table.concat(out).."}"
end
local function digest(text)
    local a,b=2166136261,5381
    for i=1,#text do
        local c=string.byte(text,i)
        a=bit32.bxor(a,c)
        a=(a*403+bit32.lshift(a,24))%4294967296 -- FNV-1a without leaving exact numbers
        b=(b*33+c)%4294967296
    end
    return string.format("%d-%08x%08x",#text,a,b)
end
-- A copy nobody else holds and nobody can change.
local function own(v:any):any
    if type(v)~="table" then return v end
    local d={}
    for k,x in pairs(v) do d[k]=own(x) end
    return table.freeze(d)
end
local function ops(body)
    return type(body)=="table" and type(body.ops)=="table" and whole(body.ops.epoch) and whole(body.ops.seq)
end
-- The last trail entry names everything else in the value: owner, times, release, number, body and the writes before it.
-- So two different writes never look like the same one, and a value that was changed by hand is broken.
local function seal(x,parents)
    local text=canon({v=x.v,lease=x.lease,rev=x.rev,seq=x.seq,write=x.write,from=x.from,body=x.body,parents=parents},0)
    return x.rev..":"..digest(text),text
end
local function trailed(t,rev)
    if type(t)~="table" or #t~=math.min(rev+1,Trail) then return false end
    for i,x in ipairs(t) do
        if not name(x) or string.match(x,"^(%d+):%d+%-%x+$")~=tostring(rev-#t+i) then return false end
    end
    return true
end
local function last(t) return t[#t] end
local Value={v=true,lease=true,rev=true,seq=true,write=true,trail=true,from=true,body=true}
local function only(t,fields)
    for k in pairs(t) do if not fields[k] then return false end end
    return true
end
-- "ok", "empty", "newer" or "broken". Only "empty" may ever be treated as a new player.
function L.check(stored)
    if stored==nil then return "empty" end
    if type(stored)~="table" or type(stored.v)~="number" then return "broken" end
    if stored.v>L.Version then return "newer" end
    local lease,from=stored.lease,stored.from
    if stored.v~=L.Version or not only(stored,Value) or type(lease)~="table" or not whole(lease.epoch) or lease.epoch<1 or not whole(lease.at)
        or (lease.session==nil)==(lease.last==nil) or not name(lease.session or lease.last,Session)
        or not whole(stored.rev) or not ops(stored.body) or not trailed(stored.trail,stored.rev)
        or stored.write~=(lease.session or lease.last)..":"..(if stored.rev==0 then "claim" else stored.rev) or stored.rev==0 and lease.session==nil
        or stored.body.ops.epoch~=lease.epoch or stored.body.ops.seq~=stored.seq or (from==nil)~=(lease.epoch==1)
        or (from~=nil and (type(from)~="table" or from.epoch~=lease.epoch-1 or not whole(from.rev) or not name(from.write) or not trailed(from.trail,from.rev))) then return "broken" end
    local parents=table.clone(stored.trail)
    table.remove(parents)
    local ok,mark,text=pcall(seal,stored,parents)
    if not ok or last(stored.trail)~=mark then return "broken" end
    return "ok",text
end
-- Finish a value: sealed, owned by nobody else, unchangeable, and checked like a stored one.
local function finish(x,parents)
    local mark,text=seal(x,parents)
    x.trail=table.clone(parents)
    table.insert(x.trail,mark)
    local value=own(x)
    assert(L.check(value)=="ok","Not a valid record")
    return value,text,mark
end
-- One wish to become the owner, made from a fresh uncached read. It is good for exactly the value it saw, so it can't work twice or late.
-- session: a new ID for every join, never used again. first: the body for a player with no record, or nil if unsure.
function L.request(read,session,now,first)
    local state=L.check(read)
    assert(name(session,Session) and whole(now),"Invalid claim")
    if state=="empty" then
        if first==nil then return nil end
        canon(first,0)
        return table.freeze({session=session,at=now,first=own(first)})
    end
    if state~="ok" then return nil end
    return table.freeze({session=session,at=now,mark=last(read.trail)})
end
-- Transform for taking ownership. begin(body,epoch) gives the body its new epoch (Profile.begin). nil means: write nothing.
function L.claim(stored,want,begin)
    if type(want)~="table" or not name(want.session,Session) or not whole(want.at) then return nil end
    local state=L.check(stored)
    local epoch,body,from=1,want.first,nil
    if state=="ok" then
        local lease=stored.lease
        if want.mark~=last(stored.trail) then return nil end
        if lease.session==want.session or lease.last==want.session or want.at<lease.at-L.Skew then return nil end
        if lease.session~=nil and want.at-lease.at<L.Expiry+L.Skew then return nil end
        epoch,body=lease.epoch+1,stored.body
        from={epoch=lease.epoch,rev=stored.rev,write=stored.write,trail=stored.trail}
    elseif state~="empty" or want.mark~=nil or type(body)~="table" then return nil end
    local ok,value=pcall(function()
        local made=begin(body,epoch)
        return (finish({v=L.Version,lease={epoch=epoch,session=want.session,at=want.at},rev=0,seq=made.ops.seq,write=want.session..":claim",from=from,body=made},{}))
    end)
    return if ok then value else nil
end
-- Judge a claim by what is stored, never by whether the call returned: "mine", "held", "free", "empty", "newer" or "broken".
function L.claimed(stored,session)
    assert(name(session,Session),"Invalid session")
    local state=L.check(stored)
    if state~="ok" then return state end
    if stored.lease.session==session then return "mine" end
    return if stored.lease.session==nil then "free" else "held"
end
-- Where the owner's chain of snapshots starts: its own claim, read back from the store. value is a copy of its own.
function L.start(stored,session)
    local state,text=L.check(stored)
    assert(state=="ok" and stored.lease.session==session and stored.rev==0,"Not a fresh claim of ours")
    return table.freeze({value=own(stored),text=text,mark=last(stored.trail)})
end
-- One unchanging write that grows out of the one before. Every retry sends this same value. The number and ID can't be chosen.
function L.snapshot(before,now,body,release)
    local was=before.value
    assert(L.check(was)=="ok" and was.lease.session~=nil,"Nothing to grow out of, or already released")
    assert(whole(now) and ops(body) and body.ops.epoch==was.lease.epoch and body.ops.seq>=was.seq,"Not a later state of this owner")
    assert(body.ops.seq>was.seq or canon(body,0)==canon(was.body,0),"The body changed without an operation")
    local session,rev=was.lease.session,was.rev+1
    local parents=table.clone(was.trail)
    if #parents>=Trail then table.remove(parents,1) end
    local value,text,mark=finish({v=L.Version,lease={epoch=was.lease.epoch,at=math.max(now,was.lease.at),
        session=if release then nil else session,last=if release then session else nil},
        rev=rev,seq=body.ops.seq,write=session..":"..rev,from=was.from,body=body},parents)
    return table.freeze({value=value,text=text,mark=mark,session=session})
end
-- Transform for saving. Only the present owner may write, only forward, and only over a write this one grew out of.
function L.save(stored,snap)
    local new=snap.value
    if L.check(stored)~="ok" or L.check(new)~="ok" or stored.lease.epoch~=new.lease.epoch or stored.lease.session~=(new.lease.session or new.lease.last)
        or stored.rev>=new.rev or stored.seq>new.seq or not table.find(new.trail,last(stored.trail)) then return nil end
    return new
end
-- What became of a write, judged by an uncached read:
--   "landed"   exactly this write, or a later one proven to grow out of it, is stored
--   "retry"    we still own the record and it isn't there yet
--   "passed"   it landed, and another server owns the record now
--   "lost"     another server took over without it
--   "unknown"  can't be proven either way. Stop, and promise nothing
function L.outcome(stored,snap)
    local state,text=L.check(stored)
    local new=snap.value
    if state~="ok" or L.check(new)~="ok" then return "unknown" end
    local lease,from=stored.lease,stored.from
    if lease.epoch==new.lease.epoch then
        if stored.rev==new.rev then return if text==snap.text and last(stored.trail)==snap.mark then "landed" else "unknown" end
        if stored.rev>new.rev then return if table.find(stored.trail,snap.mark) then "landed" else "unknown" end
        return if lease.session==(new.lease.session or new.lease.last) and table.find(new.trail,last(stored.trail)) then "retry" else "unknown"
    end
    if lease.epoch<new.lease.epoch or not from or from.epoch~=new.lease.epoch then return "unknown" end
    if table.find(from.trail,snap.mark) then return "passed" end
    return if from.rev<new.rev and table.find(new.trail,last(from.trail)) then "lost" else "unknown"
end
-- seconds since the last confirmed write was sent: "earn", "warn" (no hatching or buying) or "stop" (nothing counts).
function L.trust(seconds)
    return if seconds>=L.Stop then "stop" elseif seconds>=L.Warn then "warn" else "earn"
end
return table.freeze(L)
