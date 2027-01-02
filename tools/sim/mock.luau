-- Mini Roblox. Unknown properties, wrong types, bad enums and unknown methods are errors.
local realtypeof=typeof
local tags=setmetatable({}, {__mode="k"})
local function tyof(v) return tags[v] or realtypeof(v) end
local function mk(tag,mt,t) tags[t]=tag return setmetatable(t,mt) end
local Vm={} Vector3={}
function Vector3.new(x,y,z) return mk("Vector3",Vm,{X=x or 0,Y=y or 0,Z=z or 0}) end
Vm.__index=function(s,k)
 if k=="Magnitude" then return math.sqrt(s.X^2+s.Y^2+s.Z^2) elseif k=="Unit" then local m=s.Magnitude return Vector3.new(s.X/m,s.Y/m,s.Z/m)
 elseif k=="Lerp" then return function(a,b,t) return a+(b-a)*t end elseif k=="Dot" then return function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end elseif k=="Cross" then return function(a,b) return Vector3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end end error("Vector3."..tostring(k)) end
Vm.__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
Vm.__sub=function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
Vm.__unm=function(a) return Vector3.new(-a.X,-a.Y,-a.Z) end
Vm.__mul=function(a,b) if type(a)=="number" then a,b=b,a end return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
local oldmul=Vm.__mul Vm.__mul=function(a,b) if type(a)=="table" and type(b)=="table" then return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end return oldmul(a,b) end
Vm.__div=function(a,b) return Vector3.new(a.X/b,a.Y/b,a.Z/b) end
Vm.__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
Vector3.zero=Vector3.new()
local Cm={} CFrame={}
local function cf(x,y,z,r) return mk("CFrame",Cm,{X=x,Y=y,Z=z,r=r}) end
local I={1,0,0,0,1,0,0,0,1}
function toq(m) local t=m[1]+m[5]+m[9] if t>0 then local s=math.sqrt(t+1)*2 return {(m[8]-m[6])/s,(m[3]-m[7])/s,(m[4]-m[2])/s,s/4} elseif m[1]>m[5] and m[1]>m[9] then local s=math.sqrt(1+m[1]-m[5]-m[9])*2 return {s/4,(m[2]+m[4])/s,(m[3]+m[7])/s,(m[8]-m[6])/s} elseif m[5]>m[9] then local s=math.sqrt(1+m[5]-m[1]-m[9])*2 return {(m[2]+m[4])/s,s/4,(m[6]+m[8])/s,(m[3]-m[7])/s} else local s=math.sqrt(1+m[9]-m[1]-m[5])*2 return {(m[3]+m[7])/s,(m[6]+m[8])/s,s/4,(m[4]-m[2])/s} end end
Cm.__add=function(a,b) return cf(a.X+b.X,a.Y+b.Y,a.Z+b.Z,a.r) end
function CFrame.new(x,y,z,qx,qy,qz,qw) if qw then local n=math.sqrt(qx^2+qy^2+qz^2+qw^2) qx/=n qy/=n qz/=n qw/=n return cf(x,y,z,{1-2*(qy^2+qz^2),2*(qx*qy-qz*qw),2*(qx*qz+qy*qw),2*(qx*qy+qz*qw),1-2*(qx^2+qz^2),2*(qy*qz-qx*qw),2*(qx*qz-qy*qw),2*(qy*qz+qx*qw),1-2*(qx^2+qy^2)}) end if tyof(x)=="Vector3" then return cf(x.X,x.Y,x.Z,I) end return cf(x or 0,y or 0,z or 0,I) end
CFrame.identity=CFrame.new()
Cm.__index=function(s,k) if k=="Position" then return Vector3.new(s.X,s.Y,s.Z) elseif k=="Rotation" then return cf(0,0,0,s.r) elseif k=="Lerp" then return function(a,b,t) local qa,qb=toq(a.r),toq(b.r) local d=0 for i=1,4 do d+=qa[i]*qb[i] end local q={} local n=0 for i=1,4 do q[i]=qa[i]*(1-t)+(d<0 and -qb[i] or qb[i])*t n+=q[i]^2 end n=math.sqrt(n) local c=CFrame.new(a.X+(b.X-a.X)*t,a.Y+(b.Y-a.Y)*t,a.Z+(b.Z-a.Z)*t,q[1]/n,q[2]/n,q[3]/n,q[4]/n) return c end elseif k=="VectorToWorldSpace" then return function(a,v) local r=a.r return Vector3.new(r[1]*v.X+r[2]*v.Y+r[3]*v.Z,r[4]*v.X+r[5]*v.Y+r[6]*v.Z,r[7]*v.X+r[8]*v.Y+r[9]*v.Z) end elseif k=="Inverse" then return function(a) local r=a.r local t={r[1],r[4],r[7],r[2],r[5],r[8],r[3],r[6],r[9]} return cf(-(t[1]*a.X+t[2]*a.Y+t[3]*a.Z),-(t[4]*a.X+t[5]*a.Y+t[6]*a.Z),-(t[7]*a.X+t[8]*a.Y+t[9]*a.Z),t) end elseif k=="RightVector" then return Vector3.new(s.r[1],s.r[4],s.r[7]) elseif k=="LookVector" then return Vector3.new(-s.r[3],-s.r[6],-s.r[9]) end error("CFrame."..tostring(k)) end
local function rm(a,b) local o={} for i=0,2 do for j=0,2 do o[i*3+j+1]=a[i*3+1]*b[j+1]+a[i*3+2]*b[j+4]+a[i*3+3]*b[j+7] end end return o end
Cm.__mul=function(a,b) local r=a.r
 return cf(a.X+r[1]*b.X+r[2]*b.Y+r[3]*b.Z,a.Y+r[4]*b.X+r[5]*b.Y+r[6]*b.Z,a.Z+r[7]*b.X+r[8]*b.Y+r[9]*b.Z,rm(r,b.r)) end
function CFrame.Angles(x,y,z) local c,s=math.cos,math.sin
 return cf(0,0,0,rm(rm({1,0,0,0,c(x),-s(x),0,s(x),c(x)},{c(y),0,s(y),0,1,0,-s(y),0,c(y)}),{c(z),-s(z),0,s(z),c(z),0,0,0,1})) end
function CFrame.fromMatrix(p,x,y,z) z=z or x:Cross(y) return cf(p.X,p.Y,p.Z,{x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z}) end
function CFrame.lookAt(p,q) local d=q-p assert(d.Magnitude>1e-6,"lookAt zero") local b=-(d.Unit) local x=Vector3.new(0,1,0):Cross(b).Unit local y=b:Cross(x)
 return cf(p.X,p.Y,p.Z,{x.X,y.X,b.X,x.Y,y.Y,b.Y,x.Z,y.Z,b.Z}) end
local Colm={} Color3={}
function Color3.new(r,g,b) return mk("Color3",Colm,{R=r,G=g,B=b}) end
function Color3.fromHex(h) assert(#h==6) local n=function(i) return assert(tonumber(h:sub(i,i+1),16))/255 end return Color3.new(n(1),n(3),n(5)) end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
ColorSequence={new=function(a,b) return mk("ColorSequence",{},{a=a,b=b}) end}
local function tagged(n) return {new=function(...) return mk(n,{},{...}) end} end NumberSequence=tagged("NumberSequence") NumberRange=tagged("NumberRange") NumberSequenceKeypoint=tagged("NumberSequenceKeypoint")
Random={new=function() return {NextInteger=function(_,a,b) return math.random(a,b) end,NextNumber=function() return math.random() end} end}
Colm.__index={Lerp=function(a,b,t) return Color3.new(a.R+(b.R-a.R)*t,a.G+(b.G-a.G)*t,a.B+(b.B-a.B)*t) end}
UDim={new=function(s,o) return mk("UDim",{},{Scale=s,Offset=o}) end}
local Um={__sub=function(a,b) return UDim2.new(a.X.Scale-b.X.Scale,a.X.Offset-b.X.Offset,a.Y.Scale-b.Y.Scale,a.Y.Offset-b.Y.Offset) end}
UDim2={new=function(a,b,c,d) assert(a and b and c and d) return mk("UDim2",Um,{X=UDim.new(a,b),Y=UDim.new(c,d)}) end}
UDim2.fromOffset=function(x,y) return UDim2.new(0,x,0,y) end UDim2.fromScale=function(x,y) return UDim2.new(x,0,y,0) end
Vector2={new=function(x,y) return mk("Vector2",{},{X=x,Y=y}) end}
TweenInfo={new=function(...) return mk("TweenInfo",{},{...}) end}
Enum=setmetatable({}, {__index=function(t,e) local d=assert(ENUMS[e],"no enum "..e)
 local o=setmetatable({}, {__index=function(s,i) assert(d[i],"no Enum."..e.."."..i) local v=mk("EnumItem",{__tostring=function() return i end},{Name=i,enum=e}) if e=='RenderPriority' then v.Value=200 end rawset(s,i,v) return v end}) rawset(t,e,o) return o end})
-- scheduler
clock=0 local queue={} context=nil
local function resume(co,ctx,...) local old=context context=ctx local ok,e=coroutine.resume(co,...) context=old if not ok then error("SCRIPT ERROR "..tostring(e).."\n"..debug.traceback(co)) end end
task={wait=function(n) table.insert(queue,{at=clock+(n or 0),co=coroutine.running(),ctx=context}) coroutine.yield() return n end,
 delay=function(n,f) local c=context resume(coroutine.create(function() task.wait(n) f() end),c) end,
 spawn=function(f,...) resume(coroutine.create(f),context,...) end}
-- signals
local function signal() local s={list={}}
 s.Connect=function(_,f) local c={f=f,ctx=context} table.insert(s.list,c) c.Disconnect=function() local i=table.find(s.list,c) if i then table.remove(s.list,i) end end return c end
 s.Fire=function(_,...) for _,c in ipairs(table.clone(s.list)) do resume(coroutine.create(c.f),c.ctx,...) end end return s end
-- instances
local data=setmetatable({}, {__mode="k"}) created=0
local kinds={bool="boolean",string="string",int="number",float="number",double="number",int64="number",ContentId="string",Content="Content"}
local methods={}
local function check(cls,k,v)
 local p=API[cls].props[k] or error(cls.." has no property "..tostring(k))
 if p[3] and k~="AbsoluteSize" then error(cls.."."..k.." is read-only") end
 assert(p[4]=="None",cls.."."..k.." not writable by scripts")
 if p[2]=="Class" then return p end
 if p[2]=="Enum" then assert(tyof(v)=="EnumItem" and v.enum==p[1],cls.."."..k.." wants Enum."..p[1]) return p end
 local want=kinds[p[1]] or p[1]
 if tyof(v)~=want then error(cls.."."..k.." wants "..want.." got "..tyof(v)) end
 if want=="number" and v~=v then error(k.." NaN") end return p end
local Im={}
local default={Name=function(c) return c end,Visible=true,AbsoluteSize=function() return Vector2.new(0,0) end,Text="",Anchored=false,
 CFrame=CFrame.identity,Size=nil,Transparency=0,Reflectance=0,BackgroundTransparency=0,ZIndex=1,TextSize=8,Scale=1,Enabled=true}
Im.__index=function(s,k) local d=data[s] local c=d.cls
 if k=="ClassName" then return c end
 if methods[k] then return methods[k] end
 if k=="LocalPlayer" then return assert(context,"no client context").player end
 if d.p[k]~=nil then return d.p[k] end
 if k=="Parent" then return d.parent end
 if k=="Position" and API[c].is.BasePart then return s.CFrame.Position end
 if API[c].events[k] then d.sig[k]=d.sig[k] or signal() return d.sig[k] end
 if API[c].props[k] then local v=default[k] if type(v)=="function" then return v(c) end return v end
 for _,ch in ipairs(d.ch) do if ch.Name==k then return ch end end
 error(c.." '"..s.Name.."' has no member "..tostring(k)) end
local function fireAdded(par,s) local a=par while a do local ad=data[a] if ad.sig.DescendantAdded then ad.sig.DescendantAdded:Fire(s) end a=ad.parent end end
Im.__newindex=function(s,k,v) local d=data[s]
 if k=="Parent" then
  assert(not d.dead,"Parent of destroyed "..d.cls)
  if d.parent then local l=data[d.parent].ch table.remove(l,table.find(l,s)) end
  d.parent=v if v then table.insert(data[v].ch,s) fireAdded(v,s) end return end
 check(d.cls,k,v) 
 if d.cls=="IntValue" and k=="Value" then assert(v%1==0) end
 if k=="Position" and API[d.cls].is.BasePart then d.p.CFrame=CFrame.new(v) return end
 d.p[k]=v if d.sig["prop"..k] then d.sig["prop"..k]:Fire() end end
Im.__tostring=function(s) return s.Name end
local function make(cls) assert(API[cls],"unknown class "..tostring(cls)) local s=mk("Instance",Im,{}) data[s]={cls=cls,p={},ch={},sig={},attr={}} created+=1 return s end
Instance={new=make}
function methods.IsA(s,c) return API[data[s].cls].is[c]==true end
function methods.FindFirstChild(s,n) for _,c in ipairs(data[s].ch) do if c.Name==n then return c end end return nil end
function methods.WaitForChild(s,n) return methods.FindFirstChild(s,n) or error("infinite yield "..n) end
function methods.FindFirstChildOfClass(s,n) for _,c in ipairs(data[s].ch) do if c.ClassName==n then return c end end return nil end
function methods.GetChildren(s) return table.clone(data[s].ch) end
function methods.GetDescendants(s) local o={} local function r(x) for _,c in ipairs(data[x].ch) do table.insert(o,c) r(c) end end r(s) return o end
function methods.Destroy(s) if data[s].cls=="EditableMesh" and not data[s].dead then live-=1 end if data[s].cls=="MeshPart" then dead=(dead or 0)+1 end for _,c in ipairs(table.clone(data[s].ch)) do methods.Destroy(c) end if data[s].parent then s.Parent=nil end data[s].dead=true end
function methods.SetAttribute(s,k,v) assert(v==nil or type(v)=="number" or type(v)=="string" or type(v)=="boolean","attr "..k) local was=data[s].attr[k] data[s].attr[k]=v if was~=v and data[s].sig["attr"..k] then data[s].sig["attr"..k]:Fire() end end
function methods.GetAttributeChangedSignal(s,k) local d=data[s] d.sig["attr"..k]=d.sig["attr"..k] or signal() return d.sig["attr"..k] end
function methods.IsDescendantOf(s,a) local x=s while x do if x==a then return true end x=data[x].parent end return false end
keys={} binds={} function methods.IsKeyDown(_,k) return keys[k.Name]==true end function methods.GetLastInputType() return LASTINPUT or Enum.UserInputType.Keyboard end function methods.BindToRenderStep(_,n,p,f) assert(type(p)=="number") binds[n]={f=f,ctx=context} end
function methods.UnbindFromRenderStep(_,n) binds[n]=nil end
function methods.IsMouseButtonPressed(_,k) return keys[k.Name]==true end
function methods.GetFocusedTextBox() return nil end guid=0 function methods.GenerateGUID() guid+=1 return "g"..guid end
-- Strict deterministic JSON for replicated metadata. Reject unsupported values.
local function jsonString(s)
 local clean=s:gsub('[%z\1-\31\\"]',function(c)
  if c=='"' then return '\\"' elseif c=='\\' then return '\\\\' end
  return string.format("\\u%04x",string.byte(c))
 end)
 return '"'..clean..'"'
end
local function json(value)
 local kind=type(value)
 if kind=="string" then return jsonString(value) end
 if kind=="boolean" then return tostring(value) end
 if kind=="number" then assert(value==value and math.abs(value)<math.huge,"nonfinite JSON"); return tostring(value) end
 if value==nil then return "null" end
 assert(kind=="table","unsupported JSON value")
 local count,array=0,true
 for k in pairs(value) do count+=1; if type(k)~="number" or k<1 or k%1~=0 then array=false end end
 local out={}
 if array then
  for i=1,count do assert(value[i]~=nil,"sparse JSON array"); table.insert(out,json(value[i])) end
  return "["..table.concat(out,",").."]"
 end
 local keys={}
 for k in pairs(value) do assert(type(k)=="string","mixed JSON keys"); table.insert(keys,k) end
 table.sort(keys)
 for _,k in ipairs(keys) do table.insert(out,jsonString(k)..":"..json(value[k])) end
 return "{"..table.concat(out,",").."}"
end
function methods.JSONEncode(_,value) return json(value) end
function methods.FireAllClients(s,...) table.insert(effects,{...}) end effects={}
function methods.GetAttribute(s,k) return data[s].attr[k] end
function methods.GetPropertyChangedSignal(s,k) local d=data[s] d.sig["prop"..k]=d.sig["prop"..k] or signal() return d.sig["prop"..k] end
-- PivotTo keeps relative placement using WorldPivot
function methods.PivotTo(s,to) local d=data[s] assert(tyof(to)=="CFrame") assert(to.X==to.X and to.Y==to.Y,"NaN pivot") 
 d.rel=d.rel or {} local n=0 for _,p in ipairs(s:GetDescendants()) do if API[p.ClassName].is.BasePart then n+=1 if not d.rel[p] then d.rel[p]=p.CFrame end p.CFrame=to*d.rel[p] end end pivots=(pivots or 0)+n end
function methods.ScaleTo(s,k) for _,p in ipairs(s:GetDescendants()) do if API[p.ClassName].is.BasePart then local c=p.CFrame p.CFrame=cf(c.X*k,c.Y*k,c.Z*k,c.r) p.Size=p.Size*k end end end
function methods.BulkMoveTo(_,p,c,m) assert(#p==#c and m) for i,x in ipairs(p) do x.CFrame=c[i] end bulk=(bulk or 0)+1 end function methods.Play() end function methods.Emit(_,n) assert(n%1==0) end function methods.Stop() end
function methods.Create(_,obj,info,goal) for k,v in pairs(goal) do check(data[obj].cls,k,v) end return {Play=function() for k,v in pairs(goal) do obj[k]=v end end} end
function methods.AddItem(_,o,t) local ctx=context resume(coroutine.create(function() task.wait(t) if not data[o].dead then o:Destroy() end end),ctx) end
function methods.GetServerTimeNow() return 1000+clock end
function methods.IsStudio() return true end
function methods.IsCollisionGroupRegistered() return false end function methods.RegisterCollisionGroup() end function methods.CollisionGroupSetCollidable() end
local svc={} for _,n in {"Players","RunService","TweenService","UserInputService","GuiService","Debris","AnalyticsService","PhysicsService","DataStoreService","HttpService","ReplicatedStorage","Workspace","AssetService","Lighting"} do svc[n]=make(n) end
workspace=svc.Workspace svcget=function(n) return svc[n] end
local tr=make("Terrain") tr.Name="Terrain" tr.Parent=workspace data[workspace].p.Terrain=tr
Region3={new=function(a,b) for _,v in {a.X,a.Y,a.Z,b.X,b.Y,b.Z} do assert(v%4==0,"region not aligned") end return {a=a,b=b} end}
function methods.SetMaterialColor(_,m,c) assert(tyof(m)=="EnumItem" and tyof(c)=="Color3") end
voxels=0 solid=0
function methods.WriteVoxels(_,r,res,m,o) assert(res==4) local d=(r.b-r.a)*.25 assert(#m==d.X and #o==d.X,"x dim") assert(d.X*d.Y*d.Z<4194304)
 for i=1,d.X do assert(#m[i]==d.Y and #o[i]==d.Y,"y dim") for j=1,d.Y do assert(#m[i][j]==d.Z and #o[i][j]==d.Z,"z dim") for k=1,d.Z do local q=o[i][j][k] assert(q>=0 and q<=1) assert((q==0)==(m[i][j][k]==Enum.Material.Air)) if q>0 then solid+=1 end end end end voxels+=d.X*d.Y*d.Z end
function methods.GetPlayers(s) local o={} for _,c in ipairs(data[s].ch) do if c.ClassName=="Player" then table.insert(o,c) end end return o end
closers={} game={GameId=0,GetService=function(_,n) return svc[n] or error("service "..n) end,BindToClose=function(_,f) table.insert(closers,f) end}
Players,Rep,Run=svc.Players,svc.ReplicatedStorage,svc.RunService
local net=make("Folder") net.Name="Dock" net.Parent=Rep local shared=make("Folder") shared.Name="Shared" shared.Parent=Rep
events={}
for _,n in {"Feedback","Trim","Swap","Sprint","PetAction","PetState","PetEffect"} do local r=make("RemoteEvent") r.Name=n r.Parent=net end
function methods.FireClient(s,pl,...) assert(tyof(pl)=="Instance") table.insert(events,{t=clock,to=pl.Name,...}) if s.Name=="PetState" then petState=petState or {} petState[pl.Name]=(...) end for _,c in ipairs(data[s.OnClientEvent and s].sig.OnClientEvent.list) do if c.ctx.player==pl then resume(coroutine.create(c.f),c.ctx,...) end end end
function methods.FireServer(s,...) s.OnServerEvent:Fire(context.player,...) end
-- modules
Content={fromObject=function(o) return mk("Content",{},{object=o}) end}
geo={} meshes=0
Vector2.zero=Vector2.new(0,0) function methods.CreateEditableImage(_,o) local i=make("EditableImage") data[i].size=o.Size return i end function methods.WritePixelsBuffer(i,p,s,b) assert(buffer.len(b)==s.X*s.Y*4 and s.X==data[i].size.X) end
function methods.CreateEditableMesh() if FAIL then error("Editable APIs disabled") end local m=make("EditableMesh") geo[m]={v={},n={},f={},c={}} meshes+=1 live=(live or 0)+1 peak=math.max(peak or 0,live) if FAILAT and meshes==FAILAT then error("budget") end return m end
function methods.AddVertex(m,v) assert(tyof(v)=="Vector3") table.insert(geo[m].v,v) return #geo[m].v end
function methods.AddNormal(m,v) assert(math.abs(v.Magnitude-1)<.01) table.insert(geo[m].n,v) return #geo[m].n end
function methods.AddTriangle(m,a,b,c) assert(a~=b and b~=c and a~=c,"degenerate") assert(geo[m].v[a] and geo[m].v[b] and geo[m].v[c]) table.insert(geo[m].f,{a,b,c}) return #geo[m].f end
function methods.AddColor(m,c,a) assert(tyof(c)=="Color3" and a==1) table.insert(geo[m].c,c) return #geo[m].c end function methods.SetFaceColors(m,f,n) for i=1,3 do assert(geo[m].c[n[i]]) end geo[m].f[f].c=n end
function methods.SetFaceNormals(m,f,n) geo[m].f[f].n=n end function methods.RemoveUnused() return {} end
function methods.CreateDataModelContentAsync(_,c) if ASYNC then task.wait(.01) end if NOCOMPACT then return Enum.CreateContentResult.StorageLimitExceeded,{} end return Enum.CreateContentResult.Success,mk("Content",{},{object=c.object}) end
function methods.CreateMeshPartAsync(_,c,o) assert(o.CollisionFidelity) local p=make("MeshPart") p.Name="MeshPart" data[p].geo=geo[c.object] return p end
function methods.Clone(s) local c=make(data[s].cls) for k,v in pairs(data[s].p) do data[c].p[k]=v end data[c].geo=data[s].geo return c end
local function handle(name) return {__mod=name,WaitForChild=function(_,n) return handle(n) end} end
for _,n in {"Config","Rescue","StarterWaveGeometry","Ledger","PetCatalog","EggDesign","DayNight","SkyClock","PlaceMood","Weather","PetRules","Landscape","Stamina","PetInventoryPolicy","WorldEvents","Mission","ExpeditionEconomy","ExpeditionWearables","RoutePermitPolicy","CarryCapacity","RescueCellLayout","GameRewards","Secrets","Locals","FireflyGlade"} do if SRC[n] then local h=make("Folder") h.Name=n h.Parent=shared data[h].mod=n end end
local function envFor(ctx,name,scriptObj) local env env=setmetatable({typeof=tyof,script=scriptObj,print=function(...) if VERBOSE then print(...) end end,
 warn=function(...) print("WARN",...) end,
 require=function(h)
  assert(h~=nil,"missing ModuleScript handle")
  local n=if data[h] then data[h].mod else rawget(h,"__mod")
  assert(type(n)=="string" and SRC[n],"unknown ModuleScript "..tostring(n))
  ctx.cache=ctx.cache or {}
  if ctx.cache[n]==nil then
   -- Roblox gives every ModuleScript its own script, never that of its caller.
   local moduleScript=if data[h] then h else {Parent=assert(h.Parent,"missing module parent")}
   local f=assert(loadstring(SRC[n],n))
   setfenv(f,envFor(ctx,n,moduleScript)); ctx.cache[n]=f()
  end
  return ctx.cache[n]
 end,
 debug={profilebegin=function() end,profileend=function() end}},{__index=getfenv(0)}) return env end
-- Some historical pure fixtures execute module source directly via
-- loadstring, with no Roblox script object. Resolve their pure relative
-- module dependencies to the same real module source, not filesystem fakes.
local nativeRequire=require
local rawModuleContext={}
require=function(path)
 local name=type(path)=="string" and path:match("^%./([%w_]+)$")
 if name and SRC[name] then
  local env=envFor(rawModuleContext,"raw module",nil)
  local h=shared:FindFirstChild(name)
  if not h then h=make("Folder");h.Name=name;h.Parent=shared;data[h].mod=name end
  return env.require(h)
 end
 return nativeRequire(path)
end
function runScript(name,ctx)
 local parent={}
 local function get(_,n)
  assert(SRC[n],"missing ModuleScript "..tostring(n))
  return {__mod=n,Parent=parent}
 end
 parent.WaitForChild=get
 if SRC.Profiles then parent.Profiles=get(parent,"Profiles") end
 if SRC.PetService then parent.PetService=get(parent,"PetService") end
 local f=assert(loadstring(SRC[name],name)) local obj={Parent=parent,Destroying=signal()} setfenv(f,envFor(ctx,name,obj)) resume(coroutine.create(f),ctx) return obj end
function step(dt) clock+=dt
 local due={} for i=#queue,1,-1 do if queue[i].at<=clock then table.insert(due,1,table.remove(queue,i)) end end
 for _,q in ipairs(due) do resume(q.co,q.ctx) end
 Run.Heartbeat:Fire(dt) Run.RenderStepped:Fire(dt) Run.Stepped:Fire(clock,dt) for _,b in binds do resume(coroutine.create(b.f),b.ctx) end end
function addPlayer(name,w,h,tall) local p=make("Player") p.Name=name local g=make("PlayerGui") g.Name="PlayerGui" g.Parent=p p.Parent=Players
 local m=make("Model") m.Name=name local r=make("Part") r.Name="HumanoidRootPart" r.Size=Vector3.new(2,2,1) local hd=make("Part") hd.Name="Head" hd.Size=Vector3.new(1.2,1.2,1.2) hd.Parent=m
 local hu=make("Humanoid") hu.Name="Humanoid" data[hu].p.Health=100 data[hu].p.HipHeight=tall or 2 data[hu].p.RigType=Enum.HumanoidRigType.R15 data[hu].p.FloorMaterial=Enum.Material.Air hu.Parent=m r.Parent=m
 r.CFrame=CFrame.new(0,7+(tall or 2),0) r.AssemblyLinearVelocity=Vector3.zero m.Parent=workspace data[p].p.Character=m
 return p,r,hu end
raw=data
getApi=function() return API end
function setSize(gui,w,h) data[gui].p.AbsoluteSize=Vector2.new(w,h) if data[gui].sig.propAbsoluteSize then data[gui].sig.propAbsoluteSize:Fire() end end