-- Two players at Lantern Echo beside the real harbor: a long good run, a wrong step, walking off, waiting too long, and leaving the game.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why.." at "..clock,0) end end
do local h=make("Folder") h.Name="LanternEcho" h.Parent=shared data[h].mod="LanternEcho" end
local board
do local real=methods.WaitForChild methods.WaitForChild=function(s,n) if n=="LanternEcho" and s==Rep then return board end return real(s,n) end end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.Parent=g end
local art=0 for _,x in ipairs(harbor:GetDescendants()) do art+=1 end
runScript("Dock",{}) runScript("LanternEchoServer",{}) for _,x in ipairs(Rep:GetChildren()) do if x.Name=="LanternEcho" then board=x end end step(1/30)
local E=loadstring(SRC.LanternEcho)()
local function join(n) local p,r=addPlayer(n,844,390,2) Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end runScript("LanternEchoClient",{player=p}) return {p=p,r=r} end
local A,B=join("A"),join("B")
local function tick(n) for _=1,n or 1 do step(1/30) end end
local function walk(b,x,z) while true do local q=b.r.Position local dx,dz=x-q.X,z-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.05 then return end local go=math.min(d,17/30) b.r.CFrame=CFrame.new(q.X+dx/d*go,9,q.Z+dz/d*go) tick() end end
local function phase() return board:GetAttribute("Phase") end
local function wait(want,sec) for _=1,sec*30 do if phase()==want then return true end tick() end return false end
local function middle(b) walk(b,E.Center.x,E.Center.z) end
-- The bot learns the pattern only from what a player can see.
local seen={} board:GetAttributeChangedSignal("Flash"):Connect(function() if phase()=="Watch" then table.insert(seen,board:GetAttribute("Lit")) end end)
local function lap(b) check(wait("Watch",2) ,"no pattern shown") check(wait("Walk",40),"pattern never ended") local go=seen seen={} for _,i in ipairs(go) do walk(b,E.Pads[i].x,E.Pads[i].z) tick(2) end return #go end
middle(A) for round=1,8 do check(lap(A)==round,"round "..round.." showed the wrong length") if round==3 then walk(B,E.Pads[1].x,E.Pads[1].z) end if round==4 then middle(B) end end
check(board:GetAttribute("Player")=="A","B's steps took over the game") walk(B,0,0)
-- Wrong step ends it and keeps the score.
check(wait("Walk",40),"no ninth pattern") local wrong=seen[1]%4+1 local q=A.r.Position if E.padAt(q.X,q.Z)==wrong then middle(A) end walk(A,E.Pads[wrong].x,E.Pads[wrong].z) tick(2) check(phase()=="Over","wrong step kept going") check(A.p:GetAttribute("EchoBest")==8,"best is "..tostring(A.p:GetAttribute("EchoBest"))) seen={}
check(wait("Idle",5),"never ready again") check(board:GetAttribute("Player")=="","old player still shown")
-- Waiting too long, then standing still in the middle must not restart by itself.
middle(A) check(wait("Walk",6),"second game did not start") seen={} middle(A) tick(30*9) check(phase()~="Walk","no time limit") tick(30*6) check(phase()=="Idle","restarted while standing still") check(A.p:GetAttribute("EchoBest")==8,"a bad game lowered the best")
-- Walking off, and B gets a turn. Then B leaves the server mid-game.
walk(A,0,0) middle(A) check(wait("Watch",3),"third game did not start") walk(A,0,0) check(phase()=="Over","walking off kept the game") seen={} check(wait("Idle",5),"stuck after walking off")
middle(B) check(wait("Watch",3) and board:GetAttribute("Player")=="B","B got no turn") B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) tick(2) check(phase()=="Over","stuck after leaving") check(wait("Idle",5),"stuck after leaving")
for _,e in ipairs(events) do check(e[1]~="Splash" and e[1]~="Wave","a wave reached the game") end
check((A.p:GetAttribute("Saved") or 0)==0 and (A.p:GetAttribute("Score") or 0)==0,"the game changed harbor progress")
local n=0 for _,x in ipairs(workspace.LanternEchoArt:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored,"art collides") end end print("art parts",n)
print("OK")
