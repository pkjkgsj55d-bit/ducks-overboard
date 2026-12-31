-- Pier Dash beside the real harbor: racing alone, two friends together, a wave on the way, and leaving mid-race.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why.." at "..clock,0) end end
do local h=make("Folder") h.Name="PierDash" h.Parent=shared data[h].mod="PierDash" end
local board
do local real=methods.WaitForChild methods.WaitForChild=function(s,n) if n=="PierDash" and s==Rep then return board end return real(s,n) end end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.Parent=g end
local art=0 for _,x in ipairs(harbor:GetDescendants()) do art+=1 end
runScript("Dock",{}) runScript("PierDashServer",{}) for _,x in ipairs(Rep:GetChildren()) do if x.Name=="PierDash" then board=x end end step(1/30)
local E=loadstring(SRC.PierDash)()

local P=loadstring(SRC.PierDash)()
local C=loadstring(SRC.Config)()
local bots={}
local function join(n) local p,r=addPlayer(n,844,390,2) raw[p].p.DisplayName="Captain "..n Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end runScript("PierDashClient",{player=p}) local b={p=p,r=r} table.insert(bots,b) return b end
local A,B=join("A"),join("B")
-- Every bot follows its own path in the same frames. Waves are real, so a bot may be sent home on the way.
local function tick() for _,b in ipairs(bots) do local to=b.path and b.path[1] if to then local q=b.r.Position local dx,dz=to[1]-q.X,to[2]-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.1 then table.remove(b.path,1) else local go=math.min(d,18/30) b.r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) end end end step(1/30) end
local function wait(s) for _=1,math.ceil(s*30) do tick() end end
local function to(b,x,z) b.path={{x,z}} for _=1,900 do if #b.path==0 then return end tick() end error("never arrived") end
local function get(b,n) return b.p:GetAttribute(n) or 0 end
-- Runs for whatever flag the game asks for, by the middle, so being washed home does not confuse it.
local function chase(b) local q=b.r.Position local leg=get(b,"DashLeg") if leg==0 then b.path=nil return end local g=P.target(leg) if b.leg~=leg or not b.path or #b.path==0 then b.leg=leg b.path={{0,0},{g.x,g.z}} end end
local function race(list,limit) local n=0 while n<limit*30 do local busy=false for _,b in ipairs(list) do chase(b) if get(b,"DashLeg")>0 then busy=true end end if not busy then return n/30 end tick() n+=1 end error("SIM FAILED: race never ended",0) end
to(A,P.Pad.x,P.Pad.z) check(board:GetAttribute("Go")>0,"no countdown") wait(2) to(A,0,0) wait(.3) check(board:GetAttribute("Go")==0 and get(A,"DashLeg")==0,"stepping off kept the countdown")
to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(A,"DashLeg")==1,"solo race did not start")
local gui=A.p.PlayerGui.PierDash wait(.3) check(gui.Enabled,"no race timer") race({A},149)
check(get(A,"DashPlace")==1 and get(A,"DashTime")>20,"solo result "..get(A,"DashPlace").." "..get(A,"DashTime")) check(board:GetAttribute("Record")==get(A,"DashTime") and board:GetAttribute("RecordName")~="","no record")
print("solo time",P.clock(get(A,"DashTime"))) wait(P.Gather+2) check(get(A,"DashLeg")==0,"standing on the pad restarted by itself") check(not gui.Enabled,"timer never went away")
-- Together. B stops for a rest, so A wins.
to(A,0,0) to(A,P.Pad.x-1,P.Pad.z) to(B,P.Pad.x+1,P.Pad.z) check(board:GetAttribute("Waiting")==2,"two not counted") wait(P.Gather) check(get(A,"DashLeg")==1 and get(B,"DashLeg")==1 and get(A,"DashStart")==get(B,"DashStart"),"not started together")
B.path=nil race({A},149) if get(B,"DashLeg")>0 then race({B},149) check(get(B,"DashPlace")==2 and get(A,"DashPlace")==1 and get(A,"DashSize")==2,"wrong places") end
-- Going somewhere else ends the race, and leaving the game cleans up.
to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(A,"DashLeg")==1,"third race did not start") A.p:SetAttribute("SecretObbyActive",true) wait(.3) check(get(A,"DashLeg")==0,"race went on in the obby") A.p:SetAttribute("SecretObbyActive",false)
to(B,0,0) to(B,P.Pad.x,P.Pad.z) wait(P.Gather+.3) check(get(B,"DashLeg")==1,"B did not start") B.path=nil B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) wait(1)
-- Cheating against the real harbor: warp, then sit high up at every flag while the harbor is still putting the body back.
to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) local record=board:GetAttribute("Record") A.path=nil
for round=1,3 do A.r.CFrame=CFrame.new(100,60,100) step(1/30) for leg=1,5 do local g=P.target(leg) for _=1,2 do A.r.CFrame=CFrame.new(g.x,if round==3 then 9 else 100,g.z) step(1/30) end end end
check(get(A,"DashLeg")<=1 and board:GetAttribute("Record")==record,"a warp passed flags") wait(1)
-- The same trick in the very first moment of a race.
if get(A,"DashLeg")>0 then wait(P.Limit) end to(A,0,0) to(A,P.Pad.x,P.Pad.z) for _=1,(P.Gather+2)*30 do if get(A,"DashLeg")==1 then break end step(1/30) end
check(get(A,"DashLeg")==1,"no race before the early warp") A.path=nil for _=1,14 do A.r.CFrame=CFrame.new(P.Gates[1].x,9,P.Gates[1].z) step(1/30) end check(get(A,"DashLeg")==1,"an early warp passed a flag") A.r.CFrame=CFrame.new(0,9,0) wait(1)
-- A new body ends the race.
if get(A,"DashLeg")==0 then to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) end check(get(A,"DashLeg")==1,"no race before the reset")
do local old=A.p.Character local m=make("Model") m.Name="A2" local r=make("Part") r.Name="HumanoidRootPart" r.Size=Vector3.new(2,2,1) r.CFrame=CFrame.new(0,9,0) r.Parent=m local h=make("Humanoid") h.Name="Humanoid" raw[h].p.Health=100 raw[h].p.MaxHealth=100 raw[h].p.HipHeight=2 raw[h].p.RigType=Enum.HumanoidRigType.R15 raw[h].p.FloorMaterial=Enum.Material.Air h.Parent=m m.Parent=workspace raw[A.p].p.Character=m A.r=r A.p.CharacterAdded:Fire(m) old:Destroy() end
wait(.6) check(get(A,"DashLeg")==0,"a new body kept the race")
-- Giving up: the race ends by itself.
to(A,0,0) to(A,P.Pad.x,P.Pad.z) wait(P.Gather+.3) to(A,0,0) wait(P.Limit) check(get(A,"DashLeg")==0,"race never timed out")
local n=0 for _,x in ipairs(workspace.PierDashArt:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored,"art collides") end end print("art parts",n) print("OK")
