-- Actual Ocean and Claude parade renderer; server authority separately tested.
VERBOSE=false
local function check(ok,why) assert(ok,"PARADE: "..why) end
local C=require("./Config")
local M=require("./MapExpansionPolicy")
local p,r=addPlayer("Parade",844,390,2)
local peer,pr=addPlayer("Peer",844,390,2)
p:SetAttribute("MapZone","stormglass");peer:SetAttribute("MapZone","stormglass")
p:SetAttribute("Taken",string.rep("0",#C.Spots));p:SetAttribute("Saved",3)
p:SetAttribute("PetTokens",40);p:SetAttribute("Flock","")
local arrival=M.arrival("stormglass")
r.CFrame=CFrame.new(arrival.x,9,arrival.z);pr.CFrame=CFrame.new(arrival.x+8,9,arrival.z)
local ctx={player=p}
local parent={}
function parent:WaitForChild(n) assert(n=="FlockParade" and SRC[n]);return {__mod=n,Parent=self} end
local scriptObject={Parent=parent,Destroying=signal()}
local f=assert(loadstring(SRC.Ocean));setfenv(f,envFor(ctx,"Ocean",scriptObject))
local O=f()
local epoch=workspace:GetServerTimeNow()
local renderBefore=#Run.RenderStepped.list
context=ctx;O.start(C,p,epoch);context=nil
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function line(n)
    local rows={}
    for i=1,n do rows[i]=tostring((i-1)%#C.Birds+1) end
    return table.concat(rows,",")
end
local function model()
    local group
    for _,o in ipairs(workspace:GetChildren()) do
        if o.Name=="Flock parade" then check(not group,"more than one owner parade");group=o end
    end
    return group
end
local function count(group)
    local n,neo=0,0
    for _,q in ipairs(group:GetChildren()) do
        check(q:IsA("BasePart") and q.Anchored and not q.CanCollide and not q.CanTouch and not q.CanQuery and not q.CastShadow,"all parade props are nonphysical")
        check((q.Position-r.Position).Magnitude<38 or q.Transparency==1,"visible prop at origin or left behind")
        n+=1
        if q.Material==Enum.Material.Neon then neo+=1 end
    end
    return n,neo
end
local function grow(n,parts,stars)
    p:SetAttribute("Flock",line(n));wait(.3)
    local g=model()
    if parts==0 then check(not g,"parade below threshold") else
        local n2,n3=count(assert(g,"missing parade"))
        check(n2==parts and n3==stars,"exact threshold visual budget "..n)
    end
    return g
end
peer:SetAttribute("Flock",line(20))
grow(0,0,0);grow(4,0,0)
local first=grow(5,6,0)
grow(9,6,0);check(model()==first,"unneeded rebuild at same tier")
local pole
for _,q in ipairs(first:GetChildren()) do if q.Size.X>3.8 then pole=q end end
local pos=assert(pole).Position
for i=1,30 do r.CFrame=CFrame.new(arrival.x+i*.2,9,arrival.z);step(1/30) end
check((pole.Position-pos).Magnitude>3 and (pole.Position-r.Position).Magnitude<14,"flag follows actual moving flock")
grow(10,18,0);grow(19,18,0)
local gold=grow(20,23,5)
check(first.Parent==nil,"old flag leaked after tier switch")
local before=created
wait(1.2);check(model()==gold and created==before,"continuous display allocates instances")
grow(120,23,5)
check(r:FindFirstChild("Flock overflow"),"actual overflow remains intact")
check(model()==gold,"overflow must not duplicate parade")
p:SetAttribute("LowFX",true);wait(.3)
local low=model();check(low and low~=gold,"Light FX replaces heavy model")
local n,stars=count(low);check(n==7 and stars==0,"Light FX cap")
check(gold.Parent==nil,"old heavy model leaked")
wait(.5);check(model()==low,"Light FX rebuild")
p:SetAttribute("LowFX",false);wait(.3);check(count(model())==23,"normal restored")
grow(4,0,0);grow(20,23,5)
local char=r.Parent;r.Parent=nil;wait(.15);check(not model(),"detached root left parade")
r.Parent=char;wait(.3);check(count(model())==23,"reattached root restored")
local old=model()
context=ctx;O.start(C,p,epoch);context=nil
check(old.Parent==nil,"restart leaked old parade");wait(.3);check(model() and #Run.RenderStepped.list==renderBefore+1,"restart restored single renderer")
p:SetAttribute("Flock","");wait(.3);check(not model(),"bank/reset leaves parade")
p:SetAttribute("Flock",line(20));wait(.3);check(model(),"second trip")
scriptObject.Destroying:Fire();wait(.15);check(not model() and #Run.RenderStepped.list==renderBefore,"teardown")
check(p:GetAttribute("Saved")==3 and p:GetAttribute("PetTokens")==40 and peer:GetAttribute("Flock")==line(20),"no gameplay or peer mutation")
print("PASS actual local flock thresholds 5/10/20, 120 overflow, 23/7 part budget, moving attachment, peer none, LowFX, bank/root/restart/teardown")
