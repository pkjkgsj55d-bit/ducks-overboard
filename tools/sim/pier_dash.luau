-- Pier Dash beside the real harbor: racing alone, two friends together, a wave on the way, and leaving mid-race.
if not (SRC.AcceptedMovementEvidence and SRC.MapExpansionSession) then print("SKIPPED: the harbor's accepted-movement source is not in this tree") return end
local board
do local real=methods.WaitForChild methods.WaitForChild=function(s,n) if n=="PierDash" and s==Rep then return board end return real(s,n) end end
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","PierDash"}) do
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
serve("PierDashServer")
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
for _,x in ipairs(Rep:GetChildren()) do if x.Name=="PierDash" then board=x end end
local function body(b) local old=b.p.Character local m=make("Model") m.Name="New" local r=make("Part") r.Name="HumanoidRootPart" r.Size=Vector3.new(2,2,1) r.CFrame=CFrame.new(0,9,0) r.Parent=m local h=make("Humanoid") h.Name="Humanoid" raw[h].p.Health=100 raw[h].p.MaxHealth=100 raw[h].p.HipHeight=2 raw[h].p.RigType=Enum.HumanoidRigType.R15 raw[h].p.FloorMaterial=Enum.Material.Air h.Parent=m m.Parent=workspace raw[b.p].p.Character=m b.r,b.h=r,h b.p.CharacterAdded:Fire(m) old:Destroy() end
local P=loadstring(SRC.PierDash)()
local bots={}
-- Every bot follows its own path in the same frames. Waves are real, so a bot may be sent home on the way.
local function tick() for _,b in ipairs(bots) do local to=b.path and b.path[1] if to then local q=b.r.Position local dx,dz=to[1]-q.X,to[2]-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.1 then table.remove(b.path,1) else local go=math.min(d,18/30) b.r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) end end end step(1/30) end
local function wait(s) for _=1,math.ceil(s*30) do tick() end end
local function join(n) local b=new(n) table.insert(bots,b) wait(.6) runScript("PierDashClient",{player=b.p}) return b end
local A,B=join("A"),join("B")
local function to(b,x,z) b.path={{x,z}} for _=1,900 do if #b.path==0 then return end tick() end error("never arrived") end
local function get(b,n) return b.p:GetAttribute(n) or 0 end
-- Runs for whatever flag the game asks for, by the middle, so being washed home does not confuse it.
local function chase(b) local q=b.r.Position local leg=get(b,"DashLeg") if leg==0 then b.path=nil return end local g=P.target(leg) if b.leg~=leg or not b.path or #b.path==0 then b.leg=leg b.path={{0,0},{g.x,g.z}} end end
local function race(list,limit) local n=0 while n<limit*30 do local busy=false for _,b in ipairs(list) do chase(b) if get(b,"DashLeg")>0 then busy=true end end if not busy then return n/30 end tick() n+=1 end error("SIM FAILED: race never ended",0) end
to(A,P.Pad.x,P.Pad.z) check(board:GetAttribute("Go")>0,"no countdown") wait(2) to(A,0,0) wait(.3) check(board:GetAttribute("Go")==0 and get(A,"DashLeg")==0,"stepping off kept the countdown")
to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(A,"DashLeg")==1,"solo race did not start")
local gui=A.p.PlayerGui.PierDash wait(.3) check(gui.Enabled,"no race timer") race({A},149)
check(get(A,"DashPlace")==1 and get(A,"DashTime")>15,"solo result "..get(A,"DashPlace").." "..get(A,"DashTime")) check(board:GetAttribute("Record")==get(A,"DashTime") and board:GetAttribute("RecordName")~="","no record")
check(Pet.earned(A.p,"game:dash")==10 and Pet.earned(B.p,"game:dash")==0,"actual first race reward")
print("solo time",P.clock(get(A,"DashTime"))) wait(P.Gather+2) check(get(A,"DashLeg")==0,"standing on the pad restarted by itself") check(not gui.Enabled,"timer never went away")
-- Together. B stops for a rest, so A wins.
to(A,0,0) to(A,P.Pad.x-1,P.Pad.z) to(B,P.Pad.x+1,P.Pad.z) check(board:GetAttribute("Waiting")==2,"two not counted") wait(P.Gather) check(get(A,"DashLeg")==1 and get(B,"DashLeg")==1 and get(A,"DashStart")==get(B,"DashStart"),"not started together")
B.path=nil race({A},149) if get(B,"DashLeg")>0 then race({B},149) check(get(B,"DashPlace")==2 and get(A,"DashPlace")==1 and get(A,"DashSize")==2,"wrong places") end
-- Going somewhere else ends the race, and leaving the game cleans up.
to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(A,"DashLeg")==1,"third race did not start") A.p:SetAttribute("SecretObbyActive",true) wait(.3) check(get(A,"DashLeg")==0,"race went on in the obby") A.p:SetAttribute("SecretObbyActive",false)
to(B,0,0) to(B,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(B,"DashLeg")==1,"B did not start") B.path=nil B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) wait(1)
-- Cheating against the real harbor. Whatever the raw body does, only accepted movement may count.
local function racing(b) if get(b,"DashLeg")>0 then b.path={{0,0}} wait(P.Limit) end to(b,0,0) wait(.5) to(b,P.Pad.x,P.Pad.z) b.path=nil for _=1,(P.Gather+2)*30 do if get(b,"DashLeg")==1 then return end tick() end error("SIM FAILED: no race to cheat in",0) end
local record=board:GetAttribute("Record")
for _,y in ipairs({9,100}) do
 racing(A) for _=1,14 do A.r.CFrame=CFrame.new(P.Gates[1].x,y,P.Gates[1].z) step(1/30) end check(get(A,"DashLeg")<=1,"an early warp passed a flag") A.r.CFrame=CFrame.new(0,9,0) wait(1)
 racing(A) for _=1,3 do A.r.CFrame=CFrame.new(100,60,100) step(1/30) for leg=1,5 do local g=P.target(leg) for _=1,2 do A.r.CFrame=CFrame.new(g.x,y,g.z) step(1/30) end end end check(get(A,"DashLeg")<=1,"a settling warp passed a flag") A.r.CFrame=CFrame.new(0,9,0) wait(1)
end
check(board:GetAttribute("Record")==record,"a cheat made a record")
-- Thrown off the pad by the harbor just before the start: no accepted spot, so no race.
for _,early in ipairs({.1,.15,.3}) do
 if get(A,"DashLeg")>0 then wait(P.Limit) end to(A,0,0) wait(.5) to(A,P.Pad.x,P.Pad.z) A.path=nil local go=board:GetAttribute("Go") check(go>0,"no countdown to spoil")
 while workspace:GetServerTimeNow()<go-early do step(1/30) end A.r.CFrame=CFrame.new(100,60,100) for _=1,30 do step(1/30) check(get(A,"DashLeg")==0,"started a player who was not on the pad") end
end
-- A real wave in the middle of a race costs time and keeps the flag count.
racing(A) to(A,0,0) to(A,0,-40) A.path=nil do local n,from,old=0,get(A,"DashStart"),#events for _=1,60*30 do step(1/30) for i=old+1,#events do local e=events[i] if e.to=="A" and e[1]=="Wave" then n+=1 end end old=#events if n>0 then break end end check(n>0,"no wave came") wait(1) check(get(A,"DashLeg")==1 and math.abs(from-get(A,"DashStart")-P.Washed)<1e-6,"wave penalty "..from-get(A,"DashStart")) print("wave hit costs",from-get(A,"DashStart")) end
-- A new body, or dying, ends the race.
racing(A) body(A) wait(.6) check(get(A,"DashLeg")==0,"a new body kept the race")
racing(A) A.h.Health=0 wait(2) check(get(A,"DashLeg")==0,"a dead racer kept the race") body(A) wait(.8)
-- Giving up: the race ends by itself.
to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) to(A,0,0) wait(P.Limit) check(get(A,"DashLeg")==0,"race never timed out")
local n=0 for _,x in ipairs(workspace.PierDashArt:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored,"art collides") end end print("art parts",n) print("OK")
