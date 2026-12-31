-- Pure perspective fit: model corners in a camera-oriented coordinate system.
-- z is toward the camera; fit keeps each point inside a requested normalized
-- frame border (not simply a radius or bounding-box diagonal).
local M={}
function M.aspect(w,h,fallback)
 if type(w)=="number" and type(h)=="number" and w>1 and h>1 then return math.clamp(w/h,.12,8) end
 return math.clamp(fallback or 1,.12,8)
end
function M.fit(points,aspect,fov,fill)
 assert(#points>0 and aspect>0 and fov>0 and fov<120 and fill>0 and fill<1)
 local ax,ay,az,bx,by,bz=math.huge,math.huge,math.huge,-math.huge,-math.huge,-math.huge
 for _,p in ipairs(points) do
  ax=math.min(ax,p.X); ay=math.min(ay,p.Y); az=math.min(az,p.Z)
  bx=math.max(bx,p.X); by=math.max(by,p.Y); bz=math.max(bz,p.Z)
 end
 local cx,cy,cz=(ax+bx)/2,(ay+by)/2,(az+bz)/2
 local vertical=math.tan(math.rad(fov)/2)
 local horizontal=vertical*aspect
 local lo,hi=(bz-cz)+.25,.25
 for _,p in ipairs(points) do
  local z=p.Z-cz
  hi=math.max(hi,z+.25,z+math.abs(p.X-cx)/(horizontal*fill),z+math.abs(p.Y-cy)/(vertical*fill))
 end
 -- Fit the actual perspective intervals, not a centering approximation.
 -- A nearer protruding face has a different scale than a farther tail.
 local function interval(d)
  local left,bottom,right,top=-math.huge,-math.huge,math.huge,math.huge
  for _,p in ipairs(points) do
   local depth=d-(p.Z-cz)
   local hx=depth*horizontal*fill
   local hy=depth*vertical*fill
   left=math.max(left,p.X-hx); right=math.min(right,p.X+hx)
   bottom=math.max(bottom,p.Y-hy); top=math.min(top,p.Y+hy)
  end
  return left<=right and bottom<=top,(left+right)/2,(bottom+top)/2
 end
 hi+=.0001
 for _=1,15 do
  local mid=(lo+hi)/2
  if interval(mid) then hi=mid else lo=mid end
 end
 local _,x,y=interval(hi)
 return {x=x,y=y,z=cz,distance=hi,fov=fov,aspect=aspect,fill=fill}
end
function M.project(points,fit)
 local tan=math.tan(math.rad(fit.fov)/2)
 local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
 for _,p in ipairs(points) do
  local depth=fit.distance-(p.Z-fit.z)
  if depth<=0 then return nil end
  local x=(p.X-fit.x)/(depth*tan*fit.aspect)
  local y=(p.Y-fit.y)/(depth*tan)
  minX=math.min(minX,x); maxX=math.max(maxX,x)
  minY=math.min(minY,y); maxY=math.max(maxY,y)
 end
 return {minX=minX,minY=minY,maxX=maxX,maxY=maxY,width=(maxX-minX)/2,height=(maxY-minY)/2}
end
return M
