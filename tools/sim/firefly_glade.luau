-- Firefly Glade beside the real harbor: alone, with a friend, leaving mid-game, and cheating.
if not (SRC.AcceptedMovementEvidence and SRC.MapExpansionSession) then print("SKIPPED: the harbor's accepted-movement source is not in this tree") return end
local board
do local real=methods.WaitForChild methods.WaitForChild=function(s,n) if n=="FireflyGlade" and s==Rep then return board end return real(s,n) end end
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","FireflyGlade"}) do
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
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence","DeckWatch"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
serve("FireflyGladeServer")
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
for _,x in ipairs(Rep:GetChildren()) do if x.Name=="FireflyGlade" then board=x end end
local function body(b) local old=b.p.Character local m=make("Model") m.Name="New" local r=make("Part") r.Name="HumanoidRootPart" r.Size=Vector3.new(2,2,1) r.CFrame=CFrame.new(0,9,0) r.Parent=m local h=make("Humanoid") h.Name="Humanoid" raw[h].p.Health=100 raw[h].p.MaxHealth=100 raw[h].p.HipHeight=2 raw[h].p.RigType=Enum.HumanoidRigType.R15 raw[h].p.FloorMaterial=Enum.Material.Air h.Parent=m m.Parent=workspace raw[b.p].p.Character=m b.r,b.h=r,h b.p.CharacterAdded:Fire(m) old:Destroy() end
local F=loadstring(SRC.FireflyGlade)()
local zone=M.Zones.outer
check(zone.spawn.x==F.Center.x and zone.spawn.z==F.Center.z,"the glade is not in the middle of Harbor Exchange")
for _,s in ipairs(F.Spots) do check(M.onWalkable("outer",s.x,s.z) and (s.x^2+(s.z-420)^2)>(O.Bank+F.Reach)^2,"a firefly over the bank or the sea") for _,g in ipairs(M.Gates) do if g.from=="outer" then check((s.x-g.x)^2+(s.z-g.z)^2>9^2,"a firefly in the ferry gate") end end end
for lane=1,4 do for t=0,400 do local w=M.waveAt("outer",lane,t) check(not w or w.front>F.Leave,"a wave reaches the glade") end end
local function near(a,x,z) return (a.X-x)^2+(a.Z-z)^2 end
local bots={}
local function tick() for _,b in ipairs(bots) do local to=b.path and b.path[1] if to then local q=b.r.Position local dx,dz=to[1]-q.X,to[2]-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.1 then table.remove(b.path,1) else local go=math.min(d,(b.speed or 17)/30) b.r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17) end else b.r.AssemblyLinearVelocity=Vector3.zero end end step(1/30) end
local function wait(s) for _=1,math.ceil(s*30) do tick() end end
local function to(b,x,z) b.path={{x,z}} for _=1,1800 do if #b.path==0 then return end tick() end error("SIM FAILED: never arrived",0) end
local function get(b,n) return b.p:GetAttribute(n) or 0 end
local function isIn(b) return b.p:GetAttribute("GladeIn")==true end
-- By the real ferry, down the side of the pier where no duck waits. A wave on the pier may send a walker home; then try again.
local function ferry() for _,d in ipairs(geometry.main1_ferry:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end end
local function travel(b) for _=1,12 do b.path={{0,0},{-5,0},{-5,101}} local far=0 for _=1,14*30 do tick() if #b.path==0 or b.r.Position.Z<far-9 then break end far=b.r.Position.Z end b.path=nil
 if near(b.r.Position,-5,101)<4 then context={player=b.p} ferry().Triggered:Fire(b.p) context=nil wait(.5) end if b.p:GetAttribute("MapZone")=="outer" then to(b,0,440) return end wait(3) end error("SIM FAILED: never reached Harbor Exchange",0) end
local function join(n) local b=new(n) table.insert(bots,b) wait(.6) runScript("FireflyGladeClient",{player=b.p}) return b end
local A,B=join("A"),join("B") travel(A) travel(B)
local function nearest(b,skip) local best,far for i in pairs(F.unpack(board:GetAttribute("Flies"))) do local s=F.Spots[i] local d=near(b.r.Position,s.x,s.z) if i~=skip and (not far or d<far) then best,far=i,d end end return best end
-- Runs to the closest firefly until the game ends.
local function hunt(list,limit) for n=1,limit*30 do if board:GetAttribute("Level")==0 then return n/30 end local taken for _,b in ipairs(list) do local i=nearest(b,taken) taken=i if i then b.path={{F.Spots[i].x,F.Spots[i].z}} end end tick() end error("SIM FAILED: the game never ended",0) end
local function start(list) for _,b in ipairs(list) do to(b,0,440) end wait(3.2) for i,b in ipairs(list) do to(b,F.Pad.x+i-1.5,F.Pad.z) end check(board:GetAttribute("Go")>0,"no countdown") check(board:GetAttribute("Waiting")==#list,"wrong number ready") wait(F.Gather+.3) for _,b in ipairs(list) do check(isIn(b),"not on the team") end check(board:GetAttribute("Level")==1,"no first level") end
to(A,F.Pad.x,F.Pad.z) wait(2) check(board:GetAttribute("Go")>0,"no countdown") to(A,0,440) wait(.3) check(board:GetAttribute("Go")==0,"stepping off kept the countdown")
-- Alone, at a plain walking pace.
start({A}) check(#string.split(board:GetAttribute("Flies"),",")==3,"wrong number of fireflies") wait(.3) check(A.p.PlayerGui.FireflyGlade.Enabled and not B.p.PlayerGui.FireflyGlade.Enabled,"wrong team card")
local took=hunt({A},400) local solo=get(A,"GladeLevel") print("solo at walking pace: levels finished",solo,"fireflies",get(A,"GladeCount"),"seconds",math.floor(took))
check(solo>=2 and solo<=9 and get(A,"GladeBest")==solo and board:GetAttribute("Best")==solo and board:GetAttribute("BestName")=="Captain A","solo result") wait(1) check(A.p.PlayerGui.FireflyGlade.Enabled,"no result shown") wait(6) check(not A.p.PlayerGui.FireflyGlade.Enabled,"the result never went away")
-- Standing on the pad afterwards does not start again by itself.
to(A,0,440) start({A}) A.path=nil wait(F.Time+1) check(board:GetAttribute("Level")==0 and get(A,"GladeLevel")==0,"an idle game went on") wait(F.Gather+4) check(board:GetAttribute("Level")==0,"restarted by itself")
-- Two friends share the goal.
start({A,B}) check(board:GetAttribute("Need")==F.need(1,2),"wrong goal for two") took=hunt({A,B},400) print("two friends: levels finished",get(A,"GladeLevel"),"fireflies",get(A,"GladeCount"),get(B,"GladeCount")) check(get(A,"GladeLevel")==get(B,"GladeLevel") and get(A,"GladeCount")>0 and get(B,"GladeCount")>0,"not a team")
check(board:GetAttribute("Best")==math.max(solo,get(A,"GladeLevel")),"best level")
-- One walks away: the other plays on. Then nobody is left.
start({A,B}) B.path={{0,500}} A.path=nil wait(8) check(not isIn(B) and isIn(A) and board:GetAttribute("Level")>0,"walking away") A.p:SetAttribute("SecretObbyActive",true) wait(.3) check(not isIn(A) and board:GetAttribute("Level")==0,"an empty game went on") A.p:SetAttribute("SecretObbyActive",false)
to(B,0,440)
-- Leaving the server, dying and getting a new body.
start({A,B}) B.path=nil B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) table.remove(bots,2) wait(.5) check(isIn(A) and board:GetAttribute("Level")>0,"a friend leaving stopped the game")
-- Cheating: warping between fireflies never counts, because the harbor does not accept it.
A.path=nil local had=get(A,"GladeCount") for _=1,40 do local i=nearest(A) if not i then break end for _=1,2 do A.r.CFrame=CFrame.new(F.Spots[i].x,9,F.Spots[i].z) step(1/30) end end check(get(A,"GladeCount")<=had+1,"warping caught "..get(A,"GladeCount")-had)
A.r.CFrame=CFrame.new(0,9,420) wait(F.Time*2) if A.p:GetAttribute("MapZone")~="outer" then travel(A) end
start({A}) for _=1,60 do local i=nearest(A) if not i then break end local s=F.Spots[i] A.r.CFrame=CFrame.new(s.x,60,s.z) step(1/30) end check(get(A,"GladeCount")==0,"flying caught a firefly")
A.r.CFrame=CFrame.new(0,9,420) wait(F.Time*2) if A.p:GetAttribute("MapZone")~="outer" then travel(A) end
start({A}) body(A) wait(.6) check(not isIn(A) and board:GetAttribute("Level")==0,"a new body kept the game")
local n=0 for _,x in ipairs(workspace.FireflyGladeArt:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored and not x.CanQuery and not x.CanTouch,"art in the way") end end print("art parts",n) print("OK")
