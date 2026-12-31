-- A brand-new player who only follows the arrows: finds a duckling, gets home, earns the first egg, and never sees the trail again.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why.." at "..clock,0) end end
do local h=make("Folder") h.Name="FirstTrail" h.Parent=shared data[h].mod="FirstTrail" end
runScript("Dock",{}) step(1/30)
local C=loadstring(SRC.Config)()
local p,r=addPlayer("A",844,390,2) Players.PlayerAdded:Fire(p) for _=1,10 do step(1/30) end
runScript("FirstTrailClient",{player=p})
local trail for _,x in ipairs(workspace:GetChildren()) do if x.Name=="FirstTrail" then trail=x end end
local function arrows() local out={} for i,x in ipairs(trail:GetChildren()) do if i<=18 and i%2==1 and x.Transparency<1 then table.insert(out,x.CFrame.Position) end end return out end
local function pointing() local k=trail:GetChildren() return k[19].Transparency<1 end
local function get(n) return p:GetAttribute(n) or 0 end
-- Walks toward the nearest arrow ahead, or the pointer when no arrow is left. Knows nothing else.
local function follow(limit,done)
    local from=clock
    while clock-from<limit do
        if done() then return clock-from end
        local a=arrows() local to=a[1]
        if not to and pointing() then to=trail:GetChildren()[19].CFrame.Position end
        if to then local q=r.Position local dx,dz=to.X-q.X,to.Z-q.Z local d=math.sqrt(dx*dx+dz*dz)
            if d>.3 then local go=math.min(d,18/30) r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) end end
        step(1/30)
    end
    error("SIM FAILED: the arrows led nowhere",0)
end
step(1/30) check(#arrows()>0 and pointing(),"no trail for a new player")
local found=follow(30,function() return #(p:GetAttribute("Flock") or "")>0 end)
local home=follow(30,function() return get("Saved")>0 end)
print("first duckling after",math.floor(found*10)/10,"home after",math.floor((found+home)*10)/10)
for _,e in ipairs(events) do check(e[1]~="Splash" and e[1]~="Wave","a wave hit the first trip") end
step(1/30) step(1/30)
if get("PetTokens")<40 then check(#arrows()==0,"trail stayed after the first rescue") p:SetAttribute("PetTokens",40) step(1/30) end
check(#arrows()>0 and pointing(),"no trail to the first egg")
follow(20,function() local q=r.Position return (q.X-8)^2+(q.Z-8)^2<16 end)
p:SetAttribute("HasPet",true) step(1/30) step(1/30) check(#trail:GetChildren()==0,"trail came back") for _=1,60 do step(1/30) end
print("OK")
