-- Early-loading policy: no external modules, allocations or fake progression.
local M={}
M.SkipAfter=8
M.Timeout=18
function M.evaluate(elapsed,engine,harbor,crew,skip)
 assert(type(elapsed)=="number" and elapsed>=0 and elapsed<1e9)
 local ready=engine==true and harbor==true and crew==true
 local phase=if not engine then "ENGINE" elseif not harbor then "HARBOR" elseif not crew then "CREW" else "READY"
 local reason=if ready then "ready" elseif elapsed>=M.Timeout then "timeout" elseif skip and elapsed>=M.SkipAfter then "skip" else nil
 return {phase=phase,ready=ready,reason=reason,canSkip=not ready and elapsed>=M.SkipAfter,
   engine=engine==true,harbor=engine==true and harbor==true,crew=ready}
end
function M.layout(w,h)
 assert(type(w)=="number" and type(h)=="number" and w>0 and h>0 and w<1e6 and h<1e6)
 local margin=math.clamp(math.floor(math.min(w,h)*.04),8,28)
 local wide=w>=720 and w>=h*1.12
 local x,y,pw,ph,ax,ay,aw,ah
 if wide then
  pw=math.min(600,math.floor((w-margin*3)*.48)); ph=math.min(h-2*margin,480)
  x,y=margin,math.floor((h-ph)/2)
  ax,ay=x+pw+margin,margin; aw,ah=w-ax-margin,h-2*margin
 elseif h>=560 then
  aw=math.min(w-2*margin,560); ah=math.floor(h*.33)
  ax,ay=math.floor((w-aw)/2),margin
  pw=math.min(w-2*margin,520); x=math.floor((w-pw)/2)
  y=ay+ah+margin; ph=math.min(h-y-margin,480)
 else
  pw=math.min(w-2*margin,500); ph=math.min(h-2*margin,460)
  x,y=math.floor((w-pw)/2),math.floor((h-ph)/2)
  ax,ay,aw,ah=0,0,0,0
 end
 local compact=ph<200
 local statusY=math.max(6,ph-110)
 local titleY=if compact then 3 else 22
 local titleH=math.max(12,math.min(138,math.floor(ph*.30),statusY-titleY-5))
 local titleSize=math.max(12,math.min(58,math.floor(pw/7),math.floor(titleH/2.15)))
 local titleEnd=titleY+titleH
 local subtitle=ph>=255 and statusY-titleEnd>=36
 local tip=ph>=340 and statusY-titleEnd>=74
 return {x=x,y=y,w=pw,h=ph,artX=ax,artY=ay,artW=aw,artH=ah,eyebrow=not compact,titleVisible=ph>=145,titleY=titleY,titleH=titleH,titleSize=titleSize,
  subtitle=subtitle,subtitleY=titleEnd+5,tip=tip,tipY=titleEnd+40,statusY=statusY,skipY=ph-44}
end
return table.freeze(M)
