-- Two players at Lantern Echo beside the real harbor: a long good run, a wrong step, walking off, waiting too long, and leaving the game.
if not (SRC.AcceptedMovementEvidence and SRC.MapExpansionSession) then print("SKIPPED: the harbor's accepted-movement source is not in this tree") return end
local board
do local real=methods.WaitForChild methods.WaitForChild=function(s,n) if n=="LanternEcho" and s==Rep then return board end return real(s,n) end end
VERBOSE=false
math.randomseed(SEED)
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","LanternEcho"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        return nil
    end
    local best=nil
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
            local x,z=from.X-p.Position.X,from.Z-p.Position.Z
            local top,inside
            if p.Name=="Walkable island" then
                top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
            else
                top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence","DeckWatch","Rewards"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
serve("LanternEchoServer")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2);Players.PlayerAdded:Fire(p)
    raw[p].p.DisplayName="Captain "..n raw[h].p.MaxHealth=100 return {p=p,r=r,h=h}
end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
local Transit=server.cache.MapExpansionSession
local Jump=server.cache.JumpProgressionService
local Pet=server.cache.PetService
local O=server.cache.OuterRescueRoute
check(Transit.ready() and Jump.ready(),"actual Dock bindings")
local geometry=workspace.MapExpansionPreview
check(geometry:GetAttribute("HazardsWired")==true,"actual live wave flag")
for _,x in ipairs(Rep:GetChildren()) do if x.Name=="LanternEcho" then board=x end end
local function body(b) local old=b.p.Character local m=make("Model") m.Name="New" local r=make("Part") r.Name="HumanoidRootPart" r.Size=Vector3.new(2,2,1) r.CFrame=CFrame.new(0,9,0) r.Parent=m local h=make("Humanoid") h.Name="Humanoid" raw[h].p.Health=100 raw[h].p.MaxHealth=100 raw[h].p.HipHeight=2 raw[h].p.RigType=Enum.HumanoidRigType.R15 raw[h].p.FloorMaterial=Enum.Material.Air h.Parent=m m.Parent=workspace raw[b.p].p.Character=m b.r,b.h=r,h b.p.CharacterAdded:Fire(m) old:Destroy() end
local E=loadstring(SRC.LanternEcho)()
local function join(n) local b=new(n) wait(.6) runScript("LanternEchoClient",{player=b.p}) return b end
local A,B=join("A"),join("B")
local function tick(n) for _=1,n or 1 do step(1/30) end end
local function walk(b,x,z) while true do local q=b.r.Position local dx,dz=x-q.X,z-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.05 then return end local go=math.min(d,17/30) b.r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) tick() end end
local function phase() return board:GetAttribute("Phase") end
local function untilPhase(want,sec) for _=1,sec*30 do if phase()==want then return true end tick() end return false end
local function middle(b) walk(b,E.Center.x,E.Center.z) end
-- The bot learns the pattern only from what a player can see.
local seen={} board:GetAttributeChangedSignal("Flash"):Connect(function() if phase()=="Watch" then table.insert(seen,board:GetAttribute("Lit")) end end)
local function lap(b) check(untilPhase("Watch",2) ,"no pattern shown") check(untilPhase("Walk",40),"pattern never ended") local go=seen seen={} for _,i in ipairs(go) do walk(b,E.Pads[i].x,E.Pads[i].z) tick(2) end return #go end
middle(A) for round=1,8 do check(lap(A)==round,"round "..round.." showed the wrong length") if round==3 then walk(B,E.Pads[1].x,E.Pads[1].z) end if round==4 then middle(B) end end
check(board:GetAttribute("Player")=="A","B's steps took over the game") walk(B,0,0)
-- Wrong step ends it and keeps the score.
-- The real game deliberately auto-counts the first pad when already
-- standing on it as Watch changes to Walk. Move to the center while the
-- ninth sequence is still flashing, so the deliberate wrong test is the
-- actual first step, not potentially a correct second step.
check(phase()=="Watch","ninth pattern should be flashing")
middle(A);tick(4)
check(E.inMiddle(A.r.Position.X,A.r.Position.Z),"wrong-step probe starts centered")
check(untilPhase("Walk",40),"no ninth pattern")
local wrong=seen[1]%4+1
walk(A,E.Pads[wrong].x,E.Pads[wrong].z)
check(untilPhase("Over",1),"wrong first step kept going")
check(A.p:GetAttribute("EchoBest")==8,"best is "..tostring(A.p:GetAttribute("EchoBest")))
seen={}
check(Pet.earned(A.p,"game:echo")==24 and Pet.earned(B.p,"game:echo")==0,"actual eight rounds pay 24 only to A")
local afterEight=A.p:GetAttribute("PetTokens")
check(untilPhase("Idle",5),"never ready again") check(board:GetAttribute("Player")=="","old player still shown")
-- Waiting too long, then standing still in the middle must not restart by itself.
middle(A) check(untilPhase("Walk",6),"second game did not start") seen={} middle(A) tick(30*9) check(phase()~="Walk","no time limit") tick(30*6) check(phase()=="Idle","restarted while standing still") check(A.p:GetAttribute("EchoBest")==8,"a bad game lowered the best")
-- Walking off, and B gets a turn. Then B leaves the server mid-game.
walk(A,0,0) middle(A) check(untilPhase("Watch",3),"third game did not start") walk(A,0,0) check(phase()=="Over","walking off kept the game") seen={} check(untilPhase("Idle",5),"stuck after walking off")
middle(B) check(untilPhase("Watch",3) and board:GetAttribute("Player")=="B","B got no turn") B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) tick(2) check(phase()=="Over","stuck after leaving") check(untilPhase("Idle",5),"stuck after leaving")
for _,e in ipairs(events) do check(e[1]~="Splash" and e[1]~="Wave","a wave reached the game") end
check(A.p:GetAttribute("PetTokens")==afterEight and Pet.earned(A.p,"game:echo")==24,"failed/replayed rounds paid")
check((A.p:GetAttribute("Saved") or 0)==0 and (A.p:GetAttribute("Score") or 0)==0,"the game changed harbor progress")
-- Thrown off the middle just before it begins: no game.
walk(A,0,0) check(untilPhase("Idle",20),"not ready") do local q=E.Center while true do local at=A.r.Position if E.inMiddle(at.X,at.Z) then break end local dx,dz=q.x-at.X,q.z-at.Z local d=math.sqrt(dx*dx+dz*dz) local go=math.min(d,.6) A.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go) step(1/30) end tick(12) check(phase()=="Idle","began too soon to test") A.r.CFrame=CFrame.new(100,60,100) for _=1,30 do step(1/30) check(phase()=="Idle","began for a player who was not there") end end
-- Warping onto the tiles never counts, and a new body ends the game.
walk(A,0,0) middle(A) check(untilPhase("Walk",8),"no game to cheat in") local go=seen seen={} local before=board:GetAttribute("Round") A.r.CFrame=CFrame.new(90,60,90) step(1/30) for _=1,10 do A.r.CFrame=CFrame.new(E.Pads[go[1]].x,9,E.Pads[go[1]].z) step(1/30) end check(phase()~="Watch","a warp pressed a tile") A.r.CFrame=CFrame.new(0,9,0) check(untilPhase("Idle",20),"stuck after a warp") walk(A,0,0)
middle(A) check(untilPhase("Watch",3),"no game before the new body") body(A) wait(.6) check(phase()=="Over" or phase()=="Idle","a new body kept the game")
local n=0 for _,x in ipairs(workspace.LanternEchoArt:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored,"art collides") end end print("art parts",n)
print("OK")
