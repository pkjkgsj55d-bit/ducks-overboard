-- Two crews rescue ducks for real until the crew goal is met. Lanterns must rise for those who helped, and only them.
VERBOSE=false
local rng=Random and nil
math.randomseed(SEED)
do local h=make("Folder") h.Name="SkyLanterns" h.Parent=shared data[h].mod="SkyLanterns" end
runScript("Dock",{})
step(1/30)
local bots={}
local function gui(b) return b.p.PlayerGui.Lookout end
local function texts(b) local o={} for _,x in ipairs(gui(b):GetDescendants()) do if x:IsA("TextLabel") then table.insert(o,x) end end return o end
local function client(name,w,h,tall,style)
 local p,r,hu=addPlayer(name,w,h,tall) Players.PlayerAdded:Fire(p)
 local ctx={player=p} local b={p=p,r=r,ctx=ctx,style=style,x=0,z=0,stand=7+(tall or 2),path={},launch=-9,log={},w=w,h=h} b.rng=0
 for i=1,3 do step(1/30) end
 runScript("Lookout",ctx) setSize(gui(b),w,h) b.texts=texts(b) table.insert(bots,b) return b end
local C
local function plan(b)
 local lane=math.random(4) local count=if b.style=="skilled" then 6 else math.random(1,3)
 local g=C.golden(clock-0.0) if g and b.style=="skilled" then lane=C.Spots[g].lane end
 b.path={{0,0}} b.path={} for i=1,count do local s=C.Spots[(lane-1)*6+i] table.insert(b.path,{s.x,s.z}) end table.insert(b.path,{0,0})
 b.rest=clock+(if b.style=="skilled" then 1 else 3) end
local function move(b,dt)
 local pos=b.r.Position local ox,oz=b.x,b.z
 if math.abs(pos.X-b.x)+math.abs(pos.Z-b.z)>1 then b.x,b.z=pos.X,pos.Z b.path={} b.launch=-9 b.docked=(b.docked or 0)+1 b.rest=clock+1 end
 if #b.path==0 then if clock>(b.rest or 0) then plan(b) end
 elseif clock>b.rest then local g=b.path[1] local dx,dz=g[1]-b.x,g[2]-b.z local d=math.sqrt(dx*dx+dz*dz) local s=20*dt
  if d<=s then b.x,b.z=g[1],g[2] table.remove(b.path,1) else b.x+=dx/d*s b.z+=dz/d*s end end
 for _,t in ipairs(b.texts) do if t.Text=="JUMP NOW!" and clock-b.launch>.8 and not b.react then b.react=clock+(if b.style=="skilled" then .15 else math.random()*0.7) end end
 if b.react and clock>=b.react then b.launch=clock b.react=nil end
 local a=clock-b.launch local h=if a>0 and a<.591 then 58*a-98.1*a*a else 0
 b.r.CFrame=CFrame.new(b.x,b.stand+h,b.z) b.r.AssemblyLinearVelocity=Vector3.new((b.x-ox)/dt,0,(b.z-oz)/dt) end
local f=loadstring(SRC.Config,"cfg") C=f()
local function check(ok,why) if not ok then error("SIM FAILED: "..why.." at "..clock,0) end end
local S=loadstring(SRC.SkyLanterns)()
local function lanterns(b) runScript("SkyLanternsClient",b.ctx) for _,x in ipairs(workspace:GetChildren()) do if x.Name=="SkyLanterns" and not x:GetAttribute("Mine") then x:SetAttribute("Mine",true) b.sky=x end end end
local A,B=client("A",844,332,2,"skilled"),client("B",390,750,3.6,"casual")
raw[A.p].p.DisplayName,raw[B.p].p.DisplayName="Captain A","Captain B"
local I,ir=addPlayer("I",844,332,2) raw[I].p.DisplayName="Idle" Players.PlayerAdded:Fire(I) for _=1,3 do step(1/30) end
local idle={p=I,ctx={player=I}} lanterns(A) lanterns(B) lanterns(idle)
local function names(b) local o={} for _,x in ipairs(b.sky:GetDescendants()) do if x:IsA("TextLabel") then check(x.Font==Enum.Font.FredokaOne and math.abs(x.TextStrokeTransparency-(.25+.75*(x.TextTransparency or 0)))<.001 and x.TextTruncate==Enum.TextTruncate.AtEnd and x.BackgroundTransparency==1,"actual name style keeps truncation");o[x.Text]=(o[x.Text] or 0)+1 end end return o end
local function count(b) local n=0 for _,x in ipairs(b.sky:GetChildren()) do if x.ClassName=="Model" then n+=1 end end return n end
local function tick() for _,b in ipairs(bots) do move(b,1/30) end ir.CFrame=CFrame.new(4,9,-4) step(1/30) end
local function saved(b) return b.p:GetAttribute("Saved") or 0 end
local last={[A]=saved(A),[B]=saved(B)}
local function goal() local old,limit=Rep.Dock:GetAttribute("Bright") or 0,clock+400
 while (Rep.Dock:GetAttribute("Bright") or 0)<=old do tick() check(clock<limit,"the crew never met its goal") end
 local helped={} for _=1,21 do tick() end for _,b in ipairs({A,B}) do helped[b]=saved(b)>last[b] last[b]=saved(b) end return helped end
for round=1,3 do
 if round==3 then A.p:SetAttribute("LowFX",true) end
 local helped=goal() local a,b,i=names(A),names(B),names(idle)
 print("goal",round,"at",math.floor(clock),"A helped",helped[A],"B helped",helped[B],"lanterns",count(A))
 check(helped[A] or helped[B],"nobody helped") check((a.You==1)==helped[A] and (a["Captain B"]==1)==helped[B],"wrong names for A")
 check((b.You==1)==helped[B] and (b["Captain A"]==1)==helped[A],"wrong names for B")
 check(not i.You and not a.Idle and not b.Idle,"someone who did not help got a lantern") check((i["Captain A"]==1)==helped[A],"a watcher sees no names")
 local people=(if helped[A] then 1 else 0)+(if helped[B] then 1 else 0)
 check(count(A)==people+(if round==3 then 0 else S.Extra),"lanterns "..count(A))
 local model=idle.sky:FindFirstChildOfClass("Model") local y=model:GetChildren()[1].Position.Y for _=1,150 do tick() end
 check(not model.Parent or model:GetChildren()[1].Position.Y>y+5,"lanterns do not rise")
 if round==2 then B.p:SetAttribute("LowFX",true) tick() tick() tick() check(count(B)==people,"light effects left plain lanterns") check(count(A)==people+S.Extra,"one player's setting changed another's") end
 if round~=2 then local met=Rep.Dock:GetAttribute("Bright") for _=1,30*(S.Life+1) do tick() end if Rep.Dock:GetAttribute("Bright")==met then check(count(A)+count(B)+count(idle)==0,"lanterns stayed") else print("next goal came first") last[A],last[B]=saved(A),saved(B) end end
end
-- Someone who joins during the party does not get a replay.
goal() local L=addPlayer("L",844,332,2) Players.PlayerAdded:Fire(L) local late={p=L,ctx={player=L}} lanterns(late) for _=1,60 do tick() end check(count(late)==0,"a late joiner saw an old goal")
print("OK")
