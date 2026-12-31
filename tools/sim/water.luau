VERBOSE=false runScript("Dock",{}) step(1/30)
local C=loadstring(SRC.Config)()
local p,r,hu=addPlayer("P",844,332,HIP) raw[hu].p.MaxHealth=100 Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end
local ctx={player=p} local stand=1+HIP local function put(x,z,feet) r.CFrame=CFrame.new(x,feet+stand,z) end
local function walk(x,z,feet) local a=r.Position local n=math.ceil(math.sqrt((x-a.X)^2+(z-a.Z)^2)/.6) for i=1,n do put(a.X+(x-a.X)*i/n,a.Z+(z-a.Z)*i/n,feet) step(1/30) end end
local function calm() while true do local d,eta=C.wave(clock,1) if not d and eta>12 then return end put(0,0,6) step(1/30) end end
local function said() local o={} for _,e in ipairs(events) do if type(e[1])=="string" then table.insert(o,e[1]..(e[2] and type(e[2])=="number" and " "..e[2] or "")) end end return table.concat(o,", ") end
for i=1,20 do put(0,0,6) step(1/30) end calm() walk(0,-34,6) walk(9,-36,6) events={}
-- step off, fall, wade one second, jump back up
for f=6,1.6,-.6 do put(11.5,-36,f) step(1/30) end for i=1,25 do put(12,-36,1.6) step(1/30) end
print("fell in:",said(),"| health",hu.Health,"speed",hu.WalkSpeed,"ducks",p:GetAttribute("Flock"))
for _,f in {3,5,7,8,8.5,8,7,6.2,6} do put(11-f*.3,-36,f) step(1/30) end walk(0,-34,6) events={} walk(0,0,6)
print("climbed out:",said(),"| saved",p:GetAttribute("Saved"),"speed",hu.WalkSpeed)
hu.Health=100 calm() walk(0,-34,6) walk(9,-36,6) events={} local t0=clock while clock-t0<12 do put(13,-36,1.6) step(1/30) if r.Position.X==0 and r.Position.Z==0 then break end end
print("stayed in:",said(),string.format("after %.1fs",clock-t0),"| health",hu.Health,"ducks '"..p:GetAttribute("Flock").."'")
for i=1,30 do put(0,0,6) step(1/30) end hu.Health=100 while true do local d=C.wave(clock,1) if d and d<112 and d>100 then break end put(0,0,6) step(1/30) end walk(0,-34,6) events={} while C.wave(clock,1) do put(0,-36,6) step(1/30) if r.Position.Z==0 then break end end
print("wave on the pier:",said(),"| health",hu.Health)
