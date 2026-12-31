-- Receipt-only local presentation. No travel, reward or readiness authority.
local P={}
P.SkipAfter=8
P.Timeout=18
function P.parse(raw,known)
    if type(raw)~="string" or #raw>80 then return nil end
    local n,phase,zone=raw:match("^([1-9]%d*)|([a-z]+)|([a-z][a-z0-9_]*)$")
    local seq=tonumber(n)
    if not seq or seq>2^31-1 or not known(zone) then return nil end
    if phase~="loading" and phase~="arrived" and phase~="failed" and phase~="idle" then return nil end
    return seq,phase,zone
end
function P.new()
    return {seq=0,phase="idle",zone=nil,started=0,active=false,reason=nil}
end
-- Same-transaction progress may not reverse. Closing is terminal, even when the
-- original arrival packet is delivered after a local timeout or explicit hide.
function P.consume(s,raw,known,now)
    local seq,phase,zone=P.parse(raw,known)
    if not seq or seq<s.seq then return false end
    if seq==s.seq then
        if not s.active or zone~=s.zone or phase==s.phase then return false end
        if s.phase=="arrived" and phase=="loading" then return false end
    else
        s.seq,s.zone,s.started=seq,zone,now
    end
    s.phase=phase
    s.active=phase=="loading" or phase=="arrived"
    s.reason=if phase=="failed" then "failed" elseif phase=="idle" then "idle" else nil
    return true
end
function P.tick(s,now,worldReady,hide)
    if not s.active then return s.reason end
    local age=math.max(0,now-s.started)
    local reason=if s.phase=="arrived" and worldReady==true then "ready"
        elseif age>=P.Timeout then "timeout" elseif hide and age>=P.SkipAfter then "hidden" else nil
    if reason then s.active=false; s.reason=reason end
    return reason
end
function P.canHide(s,now)
    return s.active and now-s.started>=P.SkipAfter
end
return table.freeze(P)
