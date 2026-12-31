-- Paints the anime hatch textures as raw RGBA pixels. Pure math, original, no image assets.
-- Every texture is white with alpha, so one painting can be tinted for each pet.
local Art={}
local floor,sqrt,exp,sin,cos,abs,atan2=math.floor,math.sqrt,math.exp,math.sin,math.cos,math.abs,math.atan2
local clamp,noise,pi=math.clamp,math.noise,math.pi
local function smooth(a,b,x)
    local t=clamp((x-a)/(b-a),0,1)
    return t*t*(3-2*t)
end
local function hash(n) local v=sin(n*127.1+311.7)*43758.5453 return v-floor(v) end
-- Each painter maps x,y in -1..1 to alpha 0..1 and brightness 0..1.
local function lines(seed,count,inner)
    return function(x,y)
        local r=sqrt(x*x+y*y)
        if r<inner*.6 then return 0,1 end
        local turn=(atan2(y,x)/pi+1)*.5*count
        local cell=floor(turn)
        local h,g=hash(cell+seed),hash(cell*1.7+seed+9)
        if h<.30 then return 0,1 end
        local half=(.10+.36*g)*smooth(inner*.6,1.2,r)      -- needles that widen outward
        local start=inner+.42*hash(cell*2.3+seed+4)
        return smooth(half,half*.55,abs(turn-cell-.5))*smooth(start,start+.10,r),1
    end
end
local painters={
    linesA=lines(3,150,.42), linesB=lines(41,170,.46),
    flare=function(x,y)
        local r=sqrt(x*x+y*y)
        local a=atan2(y,x)
        local spikes=0
        for i=0,5 do
            local d=abs(sin((a-i*pi/6-.13*i)))
            spikes=math.max(spikes,exp(-d*r*(60+i*9))*exp(-r*(2.0+.7*(i%3))))
        end
        return clamp((exp(-r*r*26)+.55*exp(-r*4.2)+spikes)*smooth(1,.72,r),0,1),1
    end,
    nebula=function(x,y)
        local r=sqrt(x*x+y*y)
        local a=atan2(y,x)
        local swirl=a*2+4.6*math.log(r+.05)
        local wx=noise(x*2.4+5,y*2.4,1.7)*.5
        local cloud=.55+.62*noise(x*3+wx,y*3+wx,3.1)+.3*noise(x*7,y*7,5.2)+.16*noise(x*16,y*16,8.4)
        local arms=.5+.5*sin(swirl+1.8*wx)
        arms=arms*arms
        local v=clamp(cloud,0,1.2)*(.22+.95*arms)*exp(-r*1.15)
        local star=hash(floor(x*150)+floor(y*150)*331)
        if star>.9965 then v+=.75 end
        return clamp((v+.9*exp(-r*r*22))*smooth(1,.8,r),0,1),clamp(.35+v,0,1)
    end,
    cracks=function(x,y)
        local best,second=9,9
        local px,py=x*5.2+noise(x*4,y*4,2)*.5,y*5.2+noise(y*4,x*4,7)*.5
        local cx,cy=floor(px),floor(py)
        for i=-1,1 do for j=-1,1 do
            local h=(cx+i)*57+(cy+j)*131
            local dx,dy=cx+i+hash(h)-px,cy+j+hash(h+17)-py
            local d=dx*dx+dy*dy
            if d<best then best,second=d,best elseif d<second then second=d end
        end end
        local edge=sqrt(second)-sqrt(best)
        local r=sqrt(x*x+y*y)
        local width=.16*exp(-r*1.4)+.012
        return clamp(smooth(width,width*.25,edge)+.35*exp(-edge*14)*exp(-r*2),0,1)*smooth(1.25,.5,r),1
    end,
    halftone=function(x,y)
        local n=30
        local u,v=(x+y)*.7071*n,(x-y)*.7071*n
        local dx,dy=u-floor(u)-.5,v-floor(v)-.5
        local size=.62*smooth(-.9,1,-y)
        return smooth(size,size-.10,sqrt(dx*dx+dy*dy)),1
    end,
    slash=function(x,y)
        local taper=smooth(-1,-.72,x)*smooth(1,.1,x)
        local edge=.52*taper+.10*noise(x*5,y*2,4)+.05*noise(x*21,3,1)*taper
        local streak=.5+.5*noise(x*2.2,y*26,6)
        local tail=smooth(-.1,1,x)
        local a=smooth(edge,edge-.09,abs(y))*(1-tail*smooth(.45,.62,streak))
        return clamp(a,0,1),1
    end,
    ring=function(x,y)
        local r=sqrt(x*x+y*y)
        local a=atan2(y,x)
        local rough=.035*noise(cos(a)*4,sin(a)*4,3)+.02*noise(cos(a)*13,sin(a)*13,1)
        local d=r-.80-rough
        return clamp((if d>0 then exp(-d*34) else exp(d*7)*.75)*smooth(1,.93,r),0,1),1
    end,
}
Art.Names={"linesA","linesB","flare","nebula","cracks","halftone","slash","ring"}
-- Paint one square texture. pause is called often, so callers can spread the work over frames.
function Art.paint(name,size,pause)
    local painter=assert(painters[name],name)
    local out=buffer.create(size*size*4)
    local o=0
    for j=0,size-1 do
        local y=(j+.5)/size*2-1
        for i=0,size-1 do
            local a,b=painter((i+.5)/size*2-1,y)
            local shade=floor(b*255+.5)
            buffer.writeu32(out,o,floor(a*255+.5)*16777216+shade*65793)
            o+=4
        end
        if pause then pause() end
    end
    return out
end
return Art
