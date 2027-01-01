-- The real harbor, pet service and secret obby course on one server, with two players and repeated runs.
-- Needs the course (PR 27) and pet practice (PR 30) sources. Scripted movement: rules only, not looks or feel.
assert(SRC.SecretObbySession and SRC.SecretObbyCourse and SRC.SecretObby,"actual course sources must exist")
VERBOSE=false
math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why.." at "..math.floor(clock*10)/10 .."s",0) end end
-- Loader additions, kept here so the shared mock stays untouched.
if not shared:FindFirstChild("SecretObby") then local h=make("Folder") h.Name="SecretObby" h.Parent=shared data[h].mod="SecretObby" end
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
 local best
 for _,root in params.FilterDescendantsInstances do for _,p in root:GetDescendants() do
  if p:IsA("BasePart") and p.CanQuery then
   local top=p.Position.Y+p.Size.Y/2
   if math.abs(from.X-p.Position.X)<=p.Size.X/2 and math.abs(from.Z-p.Position.Z)<=p.Size.Z/2 and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.top) then best={Instance=p,top=top} end
  end
 end end
 return best
end
local server,parent={},{}
for _,n in {"Profiles","PetService","EggMapArt","SecretObbySession"} do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(name)
 local f=assert(loadstring(SRC[name],name)) setfenv(f,envFor(server,name,{Parent=parent})) resume(coroutine.create(f),server)
end
serve("Dock") serve("SecretObbyCourse") step(1/30)
local Gate,O=server.cache.SecretObbySession,server.cache.SecretObby
local course=workspace:FindFirstChild("SecretTideSteps")
local prompt
for _,x in course:GetDescendants() do if x:IsA("ProximityPrompt") and x.ActionText=="Investigate" then prompt=x end end
check(prompt,"no entrance prompt")
local signs=0
for _,d in ipairs(course:GetDescendants()) do
    if d:IsA("BillboardGui") then
        signs+=1
        local stepId=d.Parent:GetAttribute("ObbyStep")
        check(type(stepId)=="number" and d.MaxDistance==42 and not d.AlwaysOnTop,"actual obby step sign visibility")
        local box=d:FindFirstChildOfClass("Frame")
        check(box:FindFirstChildOfClass("UIStroke").Thickness==2,"actual obby sign rim")
        local words={}
        for _,w in ipairs(box:GetChildren()) do
            if w:IsA("TextLabel") then
                check(w.Font==Enum.Font.FredokaOne and w.TextStrokeTransparency==.12,"actual obby plaque typography")
                words[w.Text]=w
            end
        end
        local heading=if stepId==1 then "HIDDEN TIDE STEPS" elseif stepId==#O.Pads then "FINISH" else ("CHECKPOINT %d/%d"):format(stepId-1,#O.Pads-2)
        local detail=if stepId==1 then "Jump across the relic bridge" elseif stepId==#O.Pads then "Land here to return" else "Fall? Retry from here"
        check(words[heading] and words[heading].TextSize==16 and words[detail] and words[detail].TextSize==13,"actual exact step text and sizes")
    end
end
check(signs==#O.Pads,"one actual sign per authored step")

local bots={}
local function join(name)
 local p,r,h=addPlayer(name,844,390,2) Players.PlayerAdded:Fire(p)
 local b={p=p,r=r,h=h,steps={}} table.insert(bots,b) return b
end
local function splashes(b) local n=0 for _,e in events do if e.to==b.p.Name and e[1]=="Splash" then n+=1 end end return n end
local function credits(b) return petState[b.p.Name].creditedDucks end
local function lifetime(b) return petState[b.p.Name].lifetimeCreditedDucks end
local function tokens(b) return petState[b.p.Name].tokens end
local function harborScore(b) return table.concat({b.p:GetAttribute("Saved") or 0,b.p:GetAttribute("Score") or 0,Rep.Dock:GetAttribute("Tally") or 0},"/") end
-- Every bot follows its own list of {x,feet,z} points at walking speed, in the same frames.
local function tick()
 for _,b in bots do
  local pos=b.r.Position
  -- The server moved this player (entry, finish or a fall), so an old walk no longer applies.
  if b.at and (pos-b.at).Magnitude>50 then b.steps={} end
  local s=b.steps[1]
  if s then
   local dx,dz=s[1]-pos.X,s[3]-pos.Z local d=math.sqrt(dx*dx+dz*dz) local go=math.min(d,17/30)
   local x,z=if d>0 then pos.X+dx/d*go else pos.X,if d>0 then pos.Z+dz/d*go else pos.Z
   b.r.CFrame=CFrame.new(x,(if s.height then s.height(x,z) else s[2])+3,z)
   b.r.AssemblyLinearVelocity=Vector3.new((x-pos.X)*30,0,(z-pos.Z)*30)
   if d<=17/30 then table.remove(b.steps,1) end
  else b.r.AssemblyLinearVelocity=Vector3.zero end
  b.at=b.r.Position
 end
 step(1/30)
end
local function wait(sec) for _=1,math.ceil(sec*30) do tick() end end
local function settle() local n=0 while #bots[1].steps>0 or (bots[2] and #bots[2].steps>0) do tick() n+=1 check(n<9000,"a walk never finished") end end
local function to(b,x,z) table.insert(b.steps,{x,6,z}) end
local function enter(b) context={player=b.p} prompt.Triggered:Fire(b.p) context=nil end
local function overPad(x,z) for _,p in O.Pads do if math.abs(x-p.x)<=p.w/2 and math.abs(z-p.z)<=p.d/2 then return p.y end end return 83.5 end
local function run(b) for i=2,#O.Pads do table.insert(b.steps,{O.Pads[i].x,0,O.Pads[i].z,height=overPad}) end end
local function inside(b) return b.r.Position.X>700 end

local A,B=join("A"),join("B") wait(.5)
check(B.r.Position.X<700 and Gate.canEnter(A.p),"harbor did not mark an empty player ready")
local walk,jump=A.h.WalkSpeed,A.h.JumpPower

-- 1. Someone carrying ducks is turned away and keeps them.
for try=1,20 do to(B,29,0) settle() if #(B.p:GetAttribute("Flock") or "")>0 then break end to(B,0,0) settle() wait(3) end
local flock=B.p:GetAttribute("Flock") check(#flock>0,"B never caught a duck")
check(not Gate.canEnter(B.p),"a carrying player may enter")
-- 2. A runs the course while B stays in the harbor.
to(A,12,12) settle() wait(.3)
local total=0
for lap=1,3 do
 to(A,12,12) settle() wait(.3)
 local before,score,wet=credits(A),A.p:GetAttribute("Saved"),splashes(A)
 local earnedBefore,xpBefore,tokensBefore= lifetime(A),A.p:GetAttribute("Score"),tokens(A)
 enter(A) check(inside(A) and A.p:GetAttribute("SecretObbyActive")==true,"A did not enter on lap "..lap)
 enter(A) check(Gate.get(A.p)~=nil,"second prompt ended the run")
 wait(6) check(inside(A),"harbor pulled A out of the course") check(splashes(A)==wet,"harbor soaked A in the course")
 run(A) settle() wait(.2)
 check(not inside(A),"A was not returned after finishing lap "..lap) wait(2)
 check(math.abs(A.r.Position.X)<3 and math.abs(A.r.Position.Z)<3,"A moved after the return")
 check(Gate.get(A.p)==nil and A.p:GetAttribute("SecretObbyActive")==false,"A still marked as in the course")
 check(credits(A)==before+O.Reward,"lap "..lap.." paid "..(credits(A)-before))
 check(A.p:GetAttribute("Saved")==score,"course credit counted as rescued ducks")
 check(lifetime(A)==earnedBefore+350 and A.p:GetAttribute("Score")==xpBefore and tokens(A)==tokensBefore,"course changed lifetime, XP or egg-token ledger")
 check(splashes(A)==wet,"return was treated as a teleport")
 check(A.h.WalkSpeed==walk and A.h.JumpPower==jump,"harbor speed not restored: "..A.h.WalkSpeed.."/"..A.h.JumpPower)
 total+=1
end
-- 3. Both in at once: separate runs, separate pay, and one leaving early gets nothing.
if #(B.p:GetAttribute("Flock") or "")>0 then to(B,0,0) settle() wait(1) end
check(#(B.p:GetAttribute("Flock") or "")==0,"B did not bank")
to(A,12,12) to(B,14,11) settle() wait(.3)
local a,b,tally=credits(A),credits(B),harborScore(B)
local al,bl,at,bt=lifetime(A),lifetime(B),tokens(A),tokens(B)
enter(A) enter(B) check(inside(A) and inside(B),"both could not enter together") wait(1)
run(A) settle() wait(1)
check(lifetime(A)==al+350 and lifetime(B)==bl and tokens(A)==at and tokens(B)==bt,"concurrent reward altered unrelated ledgers")
check(credits(A)==a+O.Reward and credits(B)==b,"one player's finish paid the other")
check(inside(B),"A finishing removed B")
B.r.CFrame=CFrame.new(740,60,0) wait(.3) check(inside(B) and B.r.Position.Y>75,"a fall did not go back to the checkpoint")
run(B) settle() wait(2.5) check(credits(B)==b+O.Reward,"B was not paid once") check(lifetime(B)==bl+350 and tokens(B)==bt,"second player ledger changed incorrectly") check(harborScore(B)==tally,"course changed harbor totals")
-- 4. The harbor still works afterwards.
local saved=A.p:GetAttribute("Saved")
for try=1,20 do to(A,29,0) to(A,0,0) settle() wait(1) if A.p:GetAttribute("Saved")>saved then break end wait(3) end
check(A.p:GetAttribute("Saved")>saved,"A could not rescue ducks after the course")
-- 5. Leaving mid-run cleans up.
to(B,12,12) settle() wait(.3) enter(B) check(inside(B),"B could not re-enter")
table.remove(bots,2) Players.PlayerRemoving:Fire(B.p) B.p.Parent=nil for _=1,30 do tick() end
check(Gate.get(B.p)==nil,"a departed player still holds a run")
print("Secret obby gate OK:",total,"repeat laps, two players together,",math.floor(clock),"simulated seconds")
