-- Actual generated starter and all later island support, real accepted movement,
-- no simulated profile credit or injected movement evidence.
parent.Rewards={__mod="Rewards",Parent=parent}
serve("SecretsServer")
local A,B=once("BottleA"),once("BottleB")
raw[A.h].p.MaxHealth=100 raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(1.2)
local S=require("./Secrets")
local Pet=server.cache.PetService
local E=server.cache.AcceptedMovementEvidence
local map=assert(workspace:FindFirstChild("MapExpansionPreview"))
local function check(ok,why) assert(ok,"REWARD SIM FAILED: "..why.." @"..clock) end
for i,b in ipairs(S.List) do
    local root=if b.zone=="starter" then haul else map
    for _,o in ipairs({{0,0},{1,0},{-1,0},{0,1},{0,-1}}) do
        local hit=methods.Raycast(workspace,Vector3.new(b.x+o[1],10,b.z+o[2]),Vector3.new(0,-5,0),{FilterDescendantsInstances={root}})
        check(hit and math.abs(hit.Position.Y-6)<.65,"actual deck support at bottle "..i)
    end
    -- Reject an authored collidable object covering bottle's actual location
    -- over the deck; ray down from 20 would otherwise return its roof.
    local hit=methods.Raycast(workspace,Vector3.new(b.x,40,b.z),Vector3.new(0,-35,0),{FilterDescendantsInstances={root}})
    check(hit and math.abs(hit.Position.Y-6)<.65,"bottle center obstructed "..i)
end
local function mask(b) return b.p:GetAttribute("Secrets") end
local function tokens(b) return petState[b.p.Name].tokens end
local base=tokens(A)
check(mask(A)==string.rep("0",#S.List) and mask(B)==mask(A),"loaded empty private discoveries")
runScript("SecretsClient",{player=A.p})
wait(1.2)
local function walk(b,x,z)
    for _=1,1800 do
        local p=b.r.Position local dx,dz=x-p.X,z-p.Z local d=math.sqrt(dx*dx+dz*dz)
        if d<.05 then wait(.3);return end
        local go=math.min(d,17/30)
        b.r.CFrame=CFrame.new(p.X+go*dx/d,9,p.Z+go*dz/d)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
        step(1/30)
    end
    error("walk never finished "..x..","..z)
end
-- Raw client body at bottle is not evidence. A forged mirror does not bypass zone.
local a=S.List[1]
A.p:SetAttribute("MapZone","outer")
A.r.CFrame=CFrame.new(a.x,80,a.z)
wait(.2)
check(mask(A):sub(1,1)=="0" and tokens(A)==base,"air warp paid")
A.p:SetAttribute("MapZone","starter")
wait(.8)
-- Simulate a real transient grant failure, not a new proof or receipt.
local original=Pet.reward
Pet.reward=function() return false end
if A.r.Position.Z>-130 then walk(A,0,-20); walk(A,-32,-20); walk(A,-32,-162); walk(A,0,-192) end
walk(A,a.x-2,a.z+2)
local m=E.read(A.p); print("bottle pose",A.r.Position.X,A.r.Position.Y,A.r.Position.Z,m and m.zone,m and m.supportKind, A.h.Health); check(m and m.supported,"actual dry deck at bottle")
check(mask(A):sub(1,1)=="0" and tokens(A)==base,"failed payment marked found")
Pet.reward=original
wait(.6)
check(mask(A):sub(1,1)=="1" and tokens(A)==base+5 and Pet.earned(A.p,"secret:1")==5,"receipt and discovery did not commit")
check(mask(B):sub(1,1)=="0" and Pet.earned(B.p,"secret:1")==0,"peer discovery leaked")
local gui=assert(A.p.PlayerGui:FindFirstChild("SecretNote"))
check(gui.Enabled,"local note not shown")
local note=gui:FindFirstChildOfClass("TextButton")
check(note and note.Text:find("+5 pet tokens",1,true) and note.Text:find("Secret 1 of 15",1,true),"actual earned note semantics")
check(not note:FindFirstChildOfClass("UIGradient"),"direct text color must remain legible")
local edge=note:FindFirstChildOfClass("UIStroke")
check(edge and edge.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and note.TextStrokeTransparency<1,"earned note distinct card/text outline")
local UIS=svcget("UserInputService");raw[UIS].p.TouchEnabled=true;raw[UIS].p.KeyboardEnabled=false;raw[UIS].p.MouseBehavior=Enum.MouseBehavior.Default;raw[svcget("GuiService")].p.MenuIsOpen=false
raw[A.h].p.MoveDirection=Vector3.zero;raw[A.h].p.WalkSpeed=20;raw[A.h].p.CameraOffset=Vector3.zero
local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,14,12),Vector3.new(10,9,0));cam.CameraType=Enum.CameraType.Custom;cam.FieldOfView=70;raw[workspace].p.CurrentCamera=cam
runScript("Sprint",{player=A.p})
local sprint=A.p.PlayerGui.Sprint
local function rr(b,w,h) local x=b.Position.X.Scale*w+b.Position.X.Offset-b.AnchorPoint.X*b.Size.X.Offset;local y=b.Position.Y.Scale*h+b.Position.Y.Offset-b.AnchorPoint.Y*b.Size.Y.Offset;return {x=x,y=y,w=b.Size.X.Offset,h=b.Size.Y.Offset} end
local function intersects(a,b) return math.min(a.x+a.w,b.x+b.w)>math.max(a.x,b.x) and math.min(a.y+a.h,b.y+b.h)>math.max(a.y,b.y) end
for _,d in ipairs({{940,410},{1024,445},{1100,545},{1100,550},{844,390},{750,330},{390,844},{320,568},{1024,768},{1920,1080}}) do
 local w,h=d[1],d[2];setSize(gui,w,h);setSize(sprint,w,h);wait(.2);local q=rr(note,w,h);check(note.Visible and q.w>=44 and q.h>=76,"earned note unavailable in wide touch")
 for _,b in ipairs(sprint:GetChildren()) do if b:IsA("TextButton") then local t=rr(b,w,h);if b.Visible then check(not intersects(q,t),("earned note overlaps %s at %dx%d"):format(b.Text,w,h)) end end end
end
for _,d in ipairs({{750,330},{844,390},{390,844},{320,568},{1024,768},{1920,1080}}) do
 setSize(gui,d[1],d[2]);wait(.1)
 check(note.Visible and note.Size.X.Offset>=44 and note.Size.Y.Offset>=44,"earned note accessible")
end
walk(A,0,-192); walk(A,a.x-2,a.z+2)
check(tokens(A)==base+5,"claimed bottle repeated")
local before=petState[A.p.Name]
check(before.creditedDucks==0 and before.lifetimeCreditedDucks==0,"bottle inflated credits")
-- Actual trusted adapter: no client remote; failed grant leaves no cached best.
local R=server.cache.Rewards
check(not R.race(A.p,"echo",1,"invalid") and not R.discover(A.p,"game:dash","invalid"),"bad source")
check(R.race(A.p,"dash",60.25,"race"),"first race")
local r=tokens(A)
check(not R.race(A.p,"dash",59.251,"race") and tokens(A)==r,"999ms paid")
Pet.reward=function() return false end
check(not R.race(A.p,"dash",59.25,"race") and tokens(A)==r,"failed payout changed balance")
Pet.reward=original
check(R.race(A.p,"dash",59.25,"race") and tokens(A)==r+3,"exact 1000ms retry denied")
local earned=Pet.earned
Pet.earned=function() return nil end
check(not R.level(A.p,"echo",4,"early"),"unready profile paid")
Pet.earned=earned
check(R.level(A.p,"echo",4,"earned") and Pet.earned(A.p,"game:echo")==12,"ready retry denied")
wait(13)
check(not gui.Enabled,"note did not close")
print("PASS all 15 generated support checks, real bottle rejected warp, transient failure/retry, peer, note, no credits, exact race/readiness")
