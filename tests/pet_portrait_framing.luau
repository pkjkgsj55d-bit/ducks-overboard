local F=require("../src/client/PetPreviewFraming")
local function p(x,y,z) return {X=x,Y=y,Z=z} end
local wide={p(-3,-1,-2),p(3,-1,-2),p(-3,1,-2),p(3,1,-2),p(-1,-.9,2),p(1,-.9,2),p(-.8,1.3,2),p(1.2,1.6,2)}
for _,a in ipairs({.5,.64,1,2.05,3}) do
 local fit=F.fit(wide,a,34,.94)
 local b=assert(F.project(wide,fit))
 assert(math.max(math.abs(b.minX),math.abs(b.maxX),math.abs(b.minY),math.abs(b.maxY))<=.9401)
 assert(math.abs(math.max(b.width,b.height)-.94)<.001,"perspective fitting wastes usable area")
 local closer=table.clone(fit); closer.distance-=.01
 local c=F.project(wide,closer)
 assert(c and math.max(math.abs(c.minX),math.abs(c.maxX),math.abs(c.minY),math.abs(c.maxY))>.94)
end
assert(F.aspect(88,43,1)==88/43 and F.aspect(0,0,.64)==.64 and F.aspect(1,100)==1)
assert(not pcall(F.fit,{},1,34,.9))
print("PASS perspective framing, asymmetric protrusions, narrow/wide fit and resize fallback")
