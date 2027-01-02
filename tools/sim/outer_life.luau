-- Nature on the bigger map: on land, off the routes and out of every built thing, moving, and only near the player.
if not SRC.MapExpansionPolicy then print("SKIPPED: the bigger map is not in this tree") return end
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","Main1HazardRules","JumpProgressionPolicy","OuterRescueRoute","StormglassRescueRoute"}) do if not shared:FindFirstChild(n) then local m=make("Folder") m.Name=n m.Parent=shared data[m].mod=n end end
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
runScript("MapExpansion",{}) for _=1,80 do step(1/30) end
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local Glade=SRC.FireflyGlade and require("./FireflyGlade")
local p,r=addPlayer("P",844,332,2) runScript("OuterLife",{player=p}) local root=workspace.OuterLife
local function stay(x,z,sec,each) for _=1,sec*30 do r.CFrame=CFrame.new(x,9,z) step(1/30) if each then each() end end end
local function solid(m) local o={} for _,x in ipairs(m:GetDescendants()) do if x:IsA("BasePart") then table.insert(o,x) end end return o end
local function small() local out={} for _,m in ipairs(root:GetChildren()) do if m.Name=="Small" then table.insert(out,m) end end return out end
stay(0,0,3) print("parts seen from the starter harbor",#solid(root)) check(#small()==0,"small things drawn at the starter harbor")
-- Built things people see: anything standing above the ground.
local built={} for _,x in ipairs(solid(workspace.MapExpansionPreview)) do if x.Position.Y+math.max(x.Size.X,x.Size.Y,x.Size.Z)/2>6.5 and math.max(x.Size.X,x.Size.Y,x.Size.Z)<40 and x.Transparency<1 then table.insert(built,x) end end
local most=0
-- Everything ever made and not destroyed, hidden or not.
local made={} do local real=Instance.new Instance.new=function(c,...) local o=real(c,...) if c=="Model" then table.insert(made,o) end return o end end
local gone={} do local real=methods.Destroy methods.Destroy=function(o,...) gone[o]=true return real(o,...) end end
local function kept() local n=0 for _,m in ipairs(made) do if not gone[m] then n+=#solid(m) end end return n end
local held=0 local first={}
for _,zone in pairs(M.Zones) do for _,q in ipairs(zone.islands) do
 stay(q.x,q.z,4) local s=small() check(#s==1,q.title.." has "..#s.." small groups") local all=solid(s[1]) most=math.max(most,#solid(root))
 local coral=0
 for _,x in ipairs(all) do if x.Name=="ReefCoral" then coral+=1 end end
 check(if q.id:match("^outer_rescue_") then coral>0 and coral<=80 and coral%8==0 else coral==0,"unexpected reef decorations: "..q.id.." "..coral)
 local trees for _,m in ipairs(root:GetChildren()) do if m.Name=="Trees" then local a=solid(m)[1].Position if (a.X-q.x)^2+(a.Z-q.z)^2<q.r^2 then trees=m end end end check(trees,"no trees on "..q.title)
 local was={} local function each(x) return x end for _,x in ipairs(all) do was[x]=x.CFrame.Position end for _,x in ipairs(solid(trees)) do was[x]=x.CFrame.Position table.insert(all,x) end
 local eyes,shut={},0 for _,x in ipairs(solid(s[1])) do if math.abs(x.Color.R-34/255)<.001 and math.abs(x.Color.B-58/255)<.001 then table.insert(eyes,{x,x.Size.Y}) end end check(#eyes==(if Glade and q.x==Glade.Center.x and q.z==Glade.Center.z then 4 else 6),q.title.." eyes "..#eyes)
 local function sane() for _,x in ipairs(all) do local a=x.Position
   -- The original Firefly patch intentionally retains two instead of three
   -- rabbits only on the game island; full ring clearance beats crowding.
   if Glade and q.x==Glade.Center.x and q.z==Glade.Center.z and a.Y<13 then
       local c,size=x.CFrame,x.Size
       local hx=(math.abs(c.r[1])*size.X+math.abs(c.r[2])*size.Y+math.abs(c.r[3])*size.Z)/2
       local hz=(math.abs(c.r[7])*size.X+math.abs(c.r[8])*size.Y+math.abs(c.r[9])*size.Z)/2
       for i,f in ipairs(Glade.Spots) do
           local dx=math.max(0,math.abs(a.X-f.x)-hx);local dz=math.max(0,math.abs(a.Z-f.z)-hz)
           check(dx*dx+dz*dz>Glade.Reach^2,"nature in firefly ring "..i)
       end
   end
   check(x.Anchored and not x.CanCollide and not x.CanQuery and not x.CanTouch,"in the way") check((a.X-q.x)^2+(a.Z-q.z)^2<(q.r-2)^2,"off "..q.title) check(a.Y>5.9 and a.Y<24,"height "..a.Y)
   if a.Y<13 then local lateral=if q.route==0 then math.min(math.abs(a.X-q.x),math.abs(a.Z-q.z)) else math.abs(-(a.X-q.x)*zone.routes[q.route].dz+(a.Z-q.z)*zone.routes[q.route].dx) check(lateral>9.2,"on the route of "..q.title.." "..lateral) end end end
 sane() for _,x in ipairs(all) do local a,b=x.Position,math.max(x.Size.X,x.Size.Y,x.Size.Z)/2 for _,y in ipairs(built) do local h=y.Position local flat=(if y.Shape==Enum.PartType.Cylinder then y.Size.Y else math.min(y.Size.X,y.Size.Z))/2
   if math.abs(a.Y-h.Y)<b+math.max(y.Size.X,y.Size.Y)/2 then check(math.sqrt((a.X-h.X)^2+(a.Z-h.Z)^2)>math.min(b,1)+flat,"inside "..y.Name.." on "..q.title) end end end
 if Glade and q.x==Glade.Center.x and q.z==Glade.Center.z then stay(q.x,q.z,30,sane) end
 for i=1,8 do stay(q.x,q.z,1,function() for _,e in ipairs(eyes) do if e[1].Size.Y<e[2]*.5 then shut+=1 end end end) sane() end
 local moved=0 for x,a in pairs(was) do if (x.CFrame.Position-a).Magnitude>.003 then moved+=1 end end check(moved>#all*.8,"only "..moved.." of "..#all.." move") check(shut>0 and shut<8*30*6*.1,"blinks "..shut)
 held=math.max(held,kept()) first[q.title]=#all print(q.title,"trees",#solid(trees),"small",#solid(s[1]),"moving",moved)
end end
-- Straight after a teleport the island underfoot is complete within two looks, before trees farther off.
for _,zone in pairs(M.Zones) do for _,q in ipairs(zone.islands) do stay(-9000,-9000,2) stay(q.x,q.z,1) check(#small()==1,q.title.." was still bare a second after a teleport") end end
p:SetAttribute("LowFX",true) stay(0,420,2) check(#small()==0 and #solid(root)>0,"light effects") p:SetAttribute("LowFX",false) stay(0,420,3) check(#small()==1,"small things did not return")
-- Go round again: rebuilt islands match, and nothing piles up.
for _=1,2 do for _,zone in pairs(M.Zones) do for _,q in ipairs(zone.islands) do stay(q.x,q.z,4) local s=small() check(#s==1,q.title.." came back wrong") held=math.max(held,kept())
 local n=#solid(s[1]) for _,m in ipairs(root:GetChildren()) do if m.Name=="Trees" then local a=solid(m)[1].Position if (a.X-q.x)^2+(a.Z-q.z)^2<q.r^2 then n+=#solid(m) end end end check(n==first[q.title],q.title.." rebuilt with "..n.." parts, was "..first[q.title]) end end end
print("most parts in memory",held) check(held<1100,"islands pile up in memory")
stay(0,-60,3) print("back at the starter harbor, in memory",kept())
print("most parts at once",most) check(most<900,"too many parts")
print("OK")
