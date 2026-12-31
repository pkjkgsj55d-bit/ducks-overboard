-- Real local Ocean script under the strict Roblox mock. No real movement/input or live place.
VERBOSE=false math.randomseed(SEED)
runScript("Dock",{}) step(1/30)
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace
local tower=Instance.new("Model") tower.Name="Lighthouse" tower.Parent=harbor
local parts={}
for _,n in {"Lantern","Wall","Stilt"} do
 local q=Instance.new("Part") q.Name=n.."_001" q.Transparency=0 q.LocalTransparencyModifier=0 q.CanCollide=false q.Parent=tower
 table.insert(parts,q)
end
local sign=Instance.new("SurfaceGui") sign.Enabled=true sign.Parent=parts[3]
local p,r=addPlayer("P",844,332,2)
Players.PlayerAdded:Fire(p)
for i=1,5 do step(1/30) end
runScript("Lookout",{player=p})
setSize(p.PlayerGui.Lookout,844,332)
local function check(ok,why) if not ok then error("SIM FAILED: "..why) end end
for i=1,10 do step(1/30) end
for _,q in parts do
 print(q.Name,q.LocalTransparencyModifier)
 check(q.LocalTransparencyModifier==0,"center tower disappears")
 check(q.CanCollide==false and q.Transparency==0,"geometry or authored transparency changed")
end
check(sign.Enabled,"bank sign hidden")
local function go(z1,z2)
 local n=math.ceil(math.abs(z2-z1)/.6)
 for i=1,n do r.CFrame=CFrame.new(0,9,z1+(z2-z1)*i/n) step(1/30) end
end
go(0,-30)
check(math.abs(r.CFrame.Z+30)<.1,"sim player failed to reach outside radius")
for _,q in parts do check(q.LocalTransparencyModifier==0,"far tower not restored") end
go(-30,0)
check(math.abs(r.CFrame.Z)<.1,"sim player failed to return through center")
for _,q in parts do check(q.LocalTransparencyModifier==0,"return tower invisible") end
check(sign.Enabled,"return sign hidden")
p:SetAttribute("LowFX",true)
for i=1,12 do step(1/30) end
for _,q in parts do check(q.LocalTransparencyModifier==0,"low FX changed lighthouse visibility") end
check(sign.Enabled,"low FX hid sign")
print("Center tower proximity regression OK")
