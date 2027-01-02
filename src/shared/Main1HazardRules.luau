-- Single live challenge lane; all other outer routes remain calm.
-- Pure exact swept collision using the same authored moving crest as the renderer.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local M=if scriptRef then require(scriptRef.Parent.MapExpansionPolicy) else require("./MapExpansionPolicy")
local J=if scriptRef then require(scriptRef.Parent.JumpProgressionPolicy) else require("./JumpProgressionPolicy")
local H={}
H.Lane=3
H.Zone="outer"
local zone=M.Zones[H.Zone]
local route=zone.routes[H.Lane]
local offset=(H.Lane-1)*9
local function finite(n:any):boolean return type(n)=="number" and n==n and math.abs(n)<1e13 end
local function sample(s:any):boolean
    return type(s)=="table" and finite(s.x) and finite(s.z) and finite(s.feetY) and finite(s.t)
end
local function pos(s:any):(number,number)
    local x,z=s.x-zone.x,s.z-zone.z
    return x*route.dx+z*route.dz,-x*route.dz+z*route.dx
end
function H.inRoute(x:number,z:number):boolean
    if not(finite(x) and finite(z)) then return false end
    local along,side=pos({x=x,z=z})
    return along>=route.finish-M.WaveBand/2 and along<=route.start+M.WaveBand/2 and math.abs(side)<=route.span/2
end
local function lerp(a:number,b:number,u:number):number return a+(b-a)*u end
local function slab(a:number,b:number,h:number,lo:number,hi:number):(number,number)
    local d=b-a
    if math.abs(d)<1e-9 then return if math.abs(a)<=h then lo else 1, if math.abs(a)<=h then hi else 0 end
    local l,r=(-h-a)/d,(h-a)/d
    if l>r then l,r=r,l end
    return math.max(lo,l),math.min(hi,r)
end
-- Handles stationary ground contact, full skipped crest, lateral dodge,
-- and clipped wave spawn/expiry. A phase-edge hit cannot yield a receipt.
function H.sweep(previous:any,current:any)
    if not(sample(previous) and sample(current)) or current.t<=previous.t or current.t-previous.t>.25 then return nil,false end
    local a0,s0=pos(previous)
    local a1,s1=pos(current)
    local dt=current.t-previous.t
    -- Server avatar core footprint. Legacy pure fixtures omit dimensions;
    -- live Dock supplies the actual core radius/height from its character.
    local radius=if finite(current.bodyRadius) then math.clamp(current.bodyRadius,0,3) else 0
    local height=if finite(current.bodyHeight) then math.clamp(current.bodyHeight,2,10) else 5
    local first=math.max(0,math.floor((previous.t-offset)/M.WavePeriod))
    local last=math.floor((current.t-offset)/M.WavePeriod)
    local hits={}
    for cycle=first,last do
        local start=offset+cycle*M.WavePeriod
        local w=M.waveAt(H.Zone,H.Lane,start)
        if not w then continue end
        local finish:number=start+(route.start-route.finish)/w.speed
        local begin:number=math.max(previous.t,start)
        local ending:number=math.min(current.t,finish)
        if ending<begin then continue end
        local p,q=(begin-previous.t)/dt,(ending-previous.t)/dt
        local u0=lerp(a0,a1,p)-(route.start-(begin-start)*w.speed)
        local u1=lerp(a0,a1,q)-(route.start-(ending-start)*w.speed)
        local v0,v1=lerp(s0,s1,p),lerp(s0,s1,q)
        local lo,hi=slab(u0,u1,M.WaveBand/2+radius,0,1)
        if lo>hi then continue end
        lo,hi=slab(v0,v1,route.span/2+radius,lo,hi)
        if lo<=hi then
            -- Evaluate actual soles ONLY over the simultaneous horizontal
            -- overlap, not whole-sample endpoints or entitlement. The live
            -- rendered core extends sea Y=3 through deck+class height.
            local f0=lerp(previous.feetY,current.feetY,lerp(p,q,lo))
            local f1=lerp(previous.feetY,current.feetY,lerp(p,q,hi))
            local contact=math.min(f0,f1)<M.Floor+w.height and math.max(f0,f1)+height>3
            table.insert(hits,{cycle=cycle,wave=w.id,phaseEdge=begin>previous.t or ending<current.t,
                feet0=previous.feetY,feet1=current.feetY,overlapFeet0=f0,overlapFeet1=f1,contact=contact})
        end
    end
    return hits,true
end
-- Match only trusted observed flight contact; phase ambiguity never rewarded.
-- A high lateral edge contact is safe if actual service confirms height, but
-- cannot earn a complete crossing receipt unless its tracker accepts the sides.
function H.clear(hit:any,contacts:any):boolean
    if hit.phaseEdge then return false end
    for _,c in ipairs(contacts) do
        if c.zone==H.Zone and c.lane==H.Lane and c.cycle==hit.cycle and c.wave==hit.wave and c.heightClear==true then
            return true
        end
    end
    return false
end
function H.forecast(t:number,x:number,z:number,power:number,outwardSpeed:number?)
    if not H.inRoute(x,z) or not finite(t) or not finite(power) then return nil end
    local along=pos({x=x,z=z})
    local w=M.waveAt(H.Zone,H.Lane,t)
    if not w or w.front<along-M.WaveBand/2 then return {active=false} end
    local speed=w.speed+(if finite(outwardSpeed) then math.clamp(outwardSpeed or 0,-36,36) else 0)
    if speed<=0 then return {active=false} end
    local window=if power>=58 and power<=J.MaxPower then J.crossingWindow(power,w.id,speed) else nil
    local seconds=math.max(0,(w.front-along-M.WaveBand/2)/speed)
    local jumpNow=window~=nil and seconds>=window.entryAfterLaunch and seconds+M.WaveBand/speed<=window.exitAfterLaunch
    return {active=true,wave=w.id,seconds=seconds,canClear=window~=nil,jumpNow=jumpNow,cycle=w.cycle}
end
return table.freeze(H)
