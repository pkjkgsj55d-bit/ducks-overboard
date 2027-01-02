-- Continuous collision with the solid painted starter breaker, not its foam.
-- All coordinates are server accepted, clock relative to Config.wave epoch.
-- Body is a conservative upright axis-aligned box; wave shape is the exact
-- fixed core of Ocean.makeWave. No client Touched, no reward authority.
local G={}
local abs,sin,cos,sqrt=math.abs,math.sin,math.cos,math.sqrt
local function vec(x:number,y:number,z:number):{number} return {x,y,z} end
local function dot(a:{number},b:{number}):number return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local basis={vec(1,0,0),vec(0,1,0),vec(0,0,1)}
local function cross(a,b) return vec(a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]) end
local function lerp(a:number,b:number,k:number):number return a+(b-a)*k end
local shapes={}
local extent={0,0,0}
local top=-math.huge
local function shape(x,y,z,hx,hy,hz,yaw,pitch)
    local ca,sa,cb,sb=cos(yaw),sin(yaw),cos(pitch),sin(pitch)
    local axes={vec(ca,0,-sa),vec(sa*sb,cb,ca*sb),vec(sa*cb,-sb,ca*cb)}
    local half={hx,hy,hz}
    local center=vec(x,y,z)
    local tests={}
    local function addAxis(v)
        local n=sqrt(dot(v,v))
        if n<1e-8 then return end
        v=vec(v[1]/n,v[2]/n,v[3]/n)
        local r=0
        for i=1,3 do r+=half[i]*abs(dot(axes[i],v)) end
        table.insert(tests,{axis=v,radius=r,offset=dot(center,v)})
    end
    for i=1,3 do
        addAxis(basis[i]);addAxis(axes[i])
        local r=0
        for j=1,3 do r+=half[j]*abs(axes[j][i]);addAxis(cross(basis[i],axes[j])) end
        extent[i]=math.max(extent[i],abs(center[i])+r)
        if i==2 then top=math.max(top,y+r) end
    end
    table.insert(shapes,tests)
end
shape(0,-1.66,0,19,1.65,3.1,0,0)
local curve={{-2.86,0},{-2.44,.62},{-2.20,1.42},{-2.18,2.20},{-2.44,2.80},{-1.55,2.98},{-.40,2.46},{1.05,1.40},{2.78,.05}}
for s=-2,2 do
    local yaw=-s*.010
    local tall=1-.045*s*s
    local function bent(y,z,hx,hy,hz,pitch)
        shape(s*7.6+sin(yaw)*z,y,.035*s*s+cos(yaw)*z,hx,hy,hz,yaw,pitch)
    end
    bent(.72*tall,.15,7.9/2,1.5*tall/2,4.4/2,0)
    bent(1.95*tall,-.95,7.9/2,1.1*tall/2,2.3/2,0)
    for i=1,#curve-1 do
        local a,b=curve[i],curve[i+1]
        local dz,dy=b[1]-a[1],(b[2]-a[2])*tall
        bent((a[2]+b[2])/2*tall,(a[1]+b[1])/2,7.95/2,.26/2,(sqrt(dz*dz+dy*dy)+.16)/2,-math.atan2(dy,dz))
    end
end
G.Top=top
G.HalfSpan=extent[1]
G.HalfDepth=extent[3]
G.ShapeCount=#shapes -- 51 solid boxes, constant cost only near an active crest
local function finite(n) return type(n)=="number" and n==n and abs(n)<1e12 end
local function sample(s)
    return type(s)=="table" and finite(s.x) and finite(s.z) and finite(s.feetY) and finite(s.time)
        and (s.bodyRadius==nil or (finite(s.bodyRadius) and s.bodyRadius>=.1 and s.bodyRadius<=4))
        and (s.bodyHeight==nil or (finite(s.bodyHeight) and s.bodyHeight>=.5 and s.bodyHeight<=12))
end
local function slab(a:number,b:number,r:number,lo:number,hi:number):(number,number)
    local d=b-a
    if abs(d)<1e-9 then
        if abs(a)>r then return 1,0 end
        return lo,hi
    end
    local p,q=(-r-a)/d,(r-a)/d
    if p>q then p,q=q,p end
    return math.max(lo,p),math.min(hi,q)
end
-- Return an active subinterval of a short accepted segment and front at
-- each clipped endpoint. At most one spawn/expiry lies in .25 seconds.
-- No extrapolation beyond the actual 115..19 rendered front.
local function phase(c,lane,t0,t1)
    local a,_,na=c.wave(t0,lane)
    local b,_,nb=c.wave(t1,lane)
    local speed=c.WaveSpeed
    if a and b and na==nb then return t0,t1,a,b,na,false end
    if a and not b then
        local finish=math.clamp(t0+(a-19)/speed,t0,t1)
        return t0,finish,a,19,na,true
    elseif b and not a then
        local start=math.clamp(t1-(115-b)/speed,t0,t1)
        return start,t1,115,b,nb,true
    end
    return nil
end
local function localPoint(dir:any,x:number,y:number,z:number,front:number):{number}
    return vec(x*dir.z-z*dir.x,y,x*dir.x+z*dir.z-front)
end
local function hitShape(tests,a,b,r,h,lo,hi)
    -- Separating-axis theorem over moving translation of an upright body
    -- box and stationary core OBB in the wave-relative coordinate system.
    -- Each projection overlap is linear in normalized time.
    for _,t in ipairs(tests) do
        local v=t.axis
        local radius=t.radius+r*(abs(v[1])+abs(v[3]))+h*abs(v[2])
        lo,hi=slab(dot(a,v)-t.offset,dot(b,v)-t.offset,radius,lo,hi)
        if lo>hi then return false end
    end
    return true
end
function G.sweep(c:any,previous:any,current:any)
    if not(sample(previous) and sample(current)) or not finite(c.WaveSpeed) or c.WaveSpeed<=0
        or current.time<=previous.time or current.time-previous.time>.25 then return {},false end
    local dt=current.time-previous.time
    local radius=math.max(previous.bodyRadius or 1,current.bodyRadius or 1)
    local halfHeight=math.max(previous.bodyHeight or 5,current.bodyHeight or 5)/2
    local floor=c.Floor
    local findings={}
    for lane,dir in ipairs(c.Lanes) do
        local start,finish,front0,front1,cycle,edge=phase(c,lane,previous.time,current.time)
        if start==nil then continue end
        local k0,k1=(start-previous.time)/dt,(finish-previous.time)/dt
        local y0=lerp(previous.feetY,current.feetY,k0)-floor
        local y1=lerp(previous.feetY,current.feetY,k1)-floor
        local a=localPoint(dir,lerp(previous.x,current.x,k0),y0+halfHeight,lerp(previous.z,current.z,k0),front0)
        local b=localPoint(dir,lerp(previous.x,current.x,k1),y1+halfHeight,lerp(previous.z,current.z,k1),front1)
        local lo,hi=slab(a[3],b[3],G.HalfDepth+radius,0,1)
        if lo>hi then continue end
        lo,hi=slab(a[1],b[1],G.HalfSpan+radius,lo,hi)
        if lo>hi then continue end
        local contact=false
        -- Above the tallest core is always safe, regardless of jump proof.
        -- A lower lateral lip can still safely miss every solid box.
        if math.min(lerp(y0,y1,lo),lerp(y0,y1,hi))<=top then
            for _,tests in ipairs(shapes) do
                if hitShape(tests,a,b,radius,halfHeight,lo,hi) then contact=true;break end
            end
        end
        local clear=not contact and math.min(lerp(y0,y1,lo),lerp(y0,y1,hi))>top
        local sideClear=abs(a[1])<=19 and abs(b[1])<=19
        local fullCrossing=(a[3]<-G.HalfDepth-radius and b[3]>G.HalfDepth+radius) or (a[3]>G.HalfDepth+radius and b[3]<-G.HalfDepth-radius)
        table.insert(findings,{lane=lane,cycle=cycle,contact=contact,clear=clear,phaseEdge=edge,
            u0=a[3],u1=b[3],entry=lerp(k0,k1,lo),exit=lerp(k0,k1,hi),sideClear=sideClear,fullCrossing=fullCrossing})
    end
    return findings,true
end
return table.freeze(G)
