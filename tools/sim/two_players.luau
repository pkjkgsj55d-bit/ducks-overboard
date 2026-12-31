VERBOSE=false
local rng=Random and nil
math.randomseed(SEED)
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
local A=client("A",844,332,2,"skilled") local B=client("B",390,750,3.6,"casual")
local J=require and nil
local function color(c) return string.format("[%.3f,%.3f,%.3f]",c.R,c.G,c.B) end
function dump(tag,b)
 if not SHOTS then return end
 local o={} for _,x in ipairs(workspace:GetDescendants()) do if x:IsA("BasePart") then local c=x.CFrame
  local mesh=x:FindFirstChildOfClass("SpecialMesh") local sh=if mesh then "Ellipsoid" else (x.Shape and x.Shape.Name or "Block")
  if x.Size and (x.Color or true) then table.insert(o,string.format('{"p":[%f,%f,%f],"r":[%s],"s":[%f,%f,%f],"c":%s,"a":%f,"m":"%s","sh":"%s"}',c.X,c.Y,c.Z,table.concat(c.r,","),x.Size.X,x.Size.Y,x.Size.Z,x.Color and color(x.Color) or "[0.9,0.7,0.6]",x.Transparency,x.Material and x.Material.Name or "",sh)) end end end
 local function ui(x) local parts={} for _,ch in ipairs(x:GetChildren()) do if ch:IsA("GuiObject") and ch.Visible then
   local corner,sc,st,g,stc for _,m in ipairs(ch:GetChildren()) do if m.ClassName=="UICorner" then corner=m.CornerRadius.Offset elseif m.ClassName=="UIScale" then sc=m.Scale elseif m.ClassName=="UIStroke" and m.Enabled then st=m.Thickness stc=m.Color elseif m.ClassName=="UIGradient" then g=string.format("[%s,%s,%d]",color(m.Color.a),color(m.Color.b),m.Rotation) end end
   local P,Z,An=raw[ch].p.Position or UDim2.new(0,0,0,0),ch.Size,raw[ch].p.AnchorPoint
   local text=if ch:IsA("TextLabel") or ch:IsA("TextButton") then ch.Text:gsub('"',"'") else ""
   table.insert(parts,string.format('{"n":"%s","pos":[%f,%f,%f,%f],"size":[%f,%f,%f,%f],"an":[%f,%f],"bg":%s,"bt":%f,"r":%d,"sc":%f,"st":%d,"t":"%s","ts":%d,"tc":%s,"left":%s,"z":%d,"canvas":%d,"g":%s,"stc":%s,"k":%s}',
    ch.ClassName,P.X.Scale,P.X.Offset,P.Y.Scale,P.Y.Offset,Z.X.Scale,Z.X.Offset,Z.Y.Scale,Z.Y.Offset,An and An.X or 0,An and An.Y or 0,ch.BackgroundColor3 and color(ch.BackgroundColor3) or "[1,1,1]",ch.BackgroundTransparency,corner or 0,sc or 1,st or 0,text,ch:IsA("TextLabel") and ch.TextSize or (ch:IsA("TextButton") and ch.TextSize or 0),(ch:IsA("TextLabel") or ch:IsA("TextButton")) and ch.TextColor3 and color(ch.TextColor3) or "[0,0,0]",tostring(ch:IsA("TextLabel") and raw[ch].p.TextXAlignment and ch.TextXAlignment.Name=="Left" or false),ch.ZIndex,ch:IsA("ScrollingFrame") and ch.CanvasSize.Y.Offset or 0,g or "null",stc and color(stc) or "null",ui(ch))) end end return "["..table.concat(parts,",").."]" end
 local e=b.r.Position print("DUMP\t"..tag.."\t"..string.format('{"w":%d,"h":%d,"eye":[%f,%f,%f],"parts":[%s],"ui":%s}',b.w,b.h,e.X,e.Y,e.Z,table.concat(o,","),ui(gui(b)))) end
local shots={}
local function shot(tag,b) if not shots[tag] then shots[tag]=true dump(tag,b) end end
local nextMin=60 local peak=0
while clock<LIMIT do for _,b in ipairs(bots) do move(b,1/30) end step(1/30)
 local w=A.p:GetAttribute("Worth") or 0 local far=math.max(math.abs(A.x),math.abs(A.z))
 if clock>4 and clock<5 then shot("start",A) end
 if #(A.p:GetAttribute("Flock") or "")>=9 and far>50 and far<70 then shot("trail",A) end
 if (Rep.Dock:GetAttribute("Tally") or 0)>=14 and far<3 and math.abs(B.x)+math.abs(B.z)<16 then shot("lagoon",A) end
 if C.golden(clock-1/30) and clock>70 and far<8 then shot("golden",A) end
 if clock>=nextMin then local r={} for _,b in ipairs(bots) do table.insert(r,string.format("%s saved %d stars %d rank %s order %d docked %d",b.p.Name,b.p:GetAttribute("Saved"),b.p:GetAttribute("Score"),C.Ranks[C.rank(b.p:GetAttribute("Score"))].name,b.p:GetAttribute("Order"),b.docked or 0)) end print(math.floor(clock/60).."m",table.concat(r," | ")) nextMin+=(if nextMin<300 then 60 else 300) end
end
-- log screen, hats, swap, then a departure
for _,b in ipairs({A,B}) do local btn for _,x in ipairs(gui(b):GetDescendants()) do if x:IsA("TextButton") and x.Text=="" and raw[x].p.Size.X.Offset==48 then btn=x end end btn.Activated:Fire() end
for i=1,6 do step(1/30) end dump("log-landscape",A) dump("log-portrait",B)
for _,n in {4,5,6} do if SHOTS then A.r.CFrame=CFrame.new(0,9,-60) A.r.AssemblyLinearVelocity=Vector3.zero local ps=A.p A.x,A.z=0,-60
 for i=1,40 do Run.RenderStepped:Fire(1/30) A.r.CFrame=CFrame.new(0,9,-60-i*.35) ps:SetAttribute("Flock","1,2g,8g,6") ps:SetAttribute("Trim",n) end dump("hat"..n,A) end end
local before=A.p:GetAttribute("Order")
for _,x in ipairs(gui(A):GetDescendants()) do if x:IsA("TextButton") and (x.Text=="SWAP" or x.Text=="Halo") then x.Activated:Fire() x.Activated:Fire() end end
for i=1,3 do step(1/30) end print("swap once",before,A.p:GetAttribute("Order"),"trim",A.p:GetAttribute("Trim"))
-- Pet skill on a golden duckling: hatch, equip, aim, collect, bank.
local function put(x,z) A.x,A.z=x,z for i=1,3 do A.r.CFrame=CFrame.new(x,9,z) step(1/30) end end
local function pet(...) context={player=A.p} Rep.Dock.PetAction:FireServer(...) context=nil if select(1,...)=="Skill" then print("skill now",A.p:GetAttribute("Flock"),"root",A.r.Position.X,A.r.Position.Z,"golden spot",C.golden(clock-1/30)) end for i=1,8 do A.r.CFrame=CFrame.new(A.x,9,A.z) step(1/30) end end
A.path={} for i=1,60 do A.r.CFrame=CFrame.new(0,9,0) A.x,A.z=0,0 step(1/30) end
pet("Hatch","harbor") local owned for id in pairs(petState.A.owned) do owned=id end print("hatched",owned,"tokens",petState.A.tokens) for i=1,45 do A.r.CFrame=CFrame.new(0,9,0) step(1/30) end pet("Equip",owned) print("equipped",A.p:GetAttribute("EquippedPet"))
local n0 repeat A.r.CFrame=CFrame.new(0,9,0) step(1/30) local g,left=C.golden(clock-1/30) n0=g and left>25 and g until n0
local s=C.Spots[n0] local d=math.sqrt(s.x^2+s.z^2) for r=2,d-7,2 do A.r.CFrame=CFrame.new(s.x/d*r,9,s.z/d*r) A.x,A.z=s.x/d*r,s.z/d*r step(.1) end
pet("Skill",Vector3.new(s.x,9,s.z)) print("skill flock",A.p:GetAttribute("Flock"),"worth",A.p:GetAttribute("Worth"),petState.A.message)
B.p.Parent=nil Players.PlayerRemoving:Fire(B.p) table.remove(bots,2) local s0=A.p:GetAttribute("Saved")
for i=1,1800 do move(A,1/30) step(1/30) end print("after B left, A rescued",A.p:GetAttribute("Saved")-s0)
local n={} for _,e in ipairs(events) do if type(e[1])=="table" then continue end n[e.to.." "..e[1]]=(n[e.to.." "..e[1]] or 0)+1 end for k,v in pairs(n) do print("event",k,v) end
local first={} for _,e in ipairs(events) do if type(e[1])=="table" then continue end local k=e.to.." "..e[1]..(e[1]=="Rank" and " "..C.Ranks[e[2]].name or "") if not first[k] then first[k]=true if e[1]=="Rank" then print("first",k,math.floor(e.t).."s") end end end
print("instances created",created,"part moves/sec",math.floor(pivots/clock))
