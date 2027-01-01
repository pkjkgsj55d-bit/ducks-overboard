-- Exact generated Harbor geometry; remove and re-arrive source instances.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
local Cfg=require("./Config")
local harbor=Instance.new("Model");harbor.Name="Harbor"
local groups={}
for _,h in ipairs(HARBOR) do
    if not table.find({"Poppy","Honey","Lilac","Bluebell"},h[1]) then continue end
    local g=groups[h[1]]
    if not g then g=Instance.new("Model");g.Name=h[1];groups[h[1]]=g end
    local p=Instance.new(h[3]);p.Name=h[2]
    p.Size=Vector3.new(unpack(h[4]))
    p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13]
    p.Parent=g
end
local p,r=addPlayer("Cozy",844,332,2)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function scene() return workspace:FindFirstChild("CozyHarbor") end
local function model(name) local g=scene();return g and g:FindFirstChild(name) end
local function children(g) local n=0; for _,x in ipairs(g:GetDescendants()) do if x:IsA("BasePart") then
    n+=1;check(x.Anchored and not x.CanCollide and not x.CanQuery and not x.CanTouch,"nonphysical art")
end end;return n end
local function refs(g) local r={} for _,a in ipairs(g:GetDescendants()) do r[a]=true end return r end
local function same(g,old) local n=0 for _,a in ipairs(g:GetDescendants()) do check(old[a],"new instance on same geometry");n+=1 end local k=0 for _ in pairs(old) do k+=1 end check(n==k,"cache lost") end
harbor.Parent=workspace
for _,g in pairs(groups) do g.Parent=harbor end
r.CFrame=CFrame.new(0,9,-50)
local startSplash,endSplash=0,0
local emit=methods.Emit
methods.Emit=function(self,n)
    if n==7 then startSplash+=1 elseif n==9 then endSplash+=1 end
    return emit(self,n)
end
local feature=runScript("Cozy",{player=p})
wait(.6)
local root=assert(scene())
local lane=groups.Poppy
local dock=assert(lane:FindFirstChild("Dock_001"))
local beach=assert(lane:FindFirstChild("Beach_085"))
local post=assert(lane:FindFirstChild("Bollard_038"))
local original=post.CFrame
local function finalPose()
    local fish
    local initialCount=startSplash
    for _=1,30*17 do fish=root:FindFirstChild("Fish");if fish then break end;step(1/30) end
    check(fish~=nil and startSplash==initialCount+1,"genuine new leap and opening splash")
    local body
    for _,x in ipairs(fish:GetChildren()) do if x:IsA("BasePart") and x.Size.Z==1.7 then body=x;break end end
    check(body~=nil,"fish body")
    local initial=body.Position
    for _=1,90 do
        check(fish.Parent~=nil,"fish ended before last pose")
        if math.abs(body.Position.Z-initial.Z)>=5.99 then return fish end
        step(1/30)
    end
    error("never reached actual final pose")
end
local function positive()
    local before=endSplash
    local fish=finalPose()
    step(1/30)
    check(not fish.Parent and endSplash==before+1,"complete leap emits exactly one final splash")
end
positive()
local mutations={
    {"lane",function() lane.Parent=nil end,function() lane.Parent=harbor end},
    {"harbor",function() harbor.Parent=nil end,function() harbor.Parent=workspace end},
    {"dock",function() dock.Parent=nil end,function() dock.Parent=lane end},
    {"beach",function() beach.Parent=nil end,function() beach.Parent=lane end},
    {"bollard",function() post.Parent=nil end,function() post.Parent=lane end},
    {"support disabled",function() dock.CanCollide=false end,function() dock.CanCollide=true end},
    {"geometry shifted",function() post.CFrame=original+Vector3.new(.2,0,0) end,function() post.CFrame=original end},
    {"LowFX",function() p:SetAttribute("LowFX",true) end,function() p:SetAttribute("LowFX",false) end},
}
for _,m in ipairs(mutations) do
    local fish=finalPose()
    local previous=endSplash
    m[2]()
    step(1/30)
    check(not fish.Parent and endSplash==previous,"STALE FINAL SPLASH AFTER "..m[1])
    print("ABORT",m[1],"cached lane",model("Poppy")~=nil)
    wait(.5);m[3]();wait(.5)
end
positive()
local fish=finalPose()
local previous=endSplash
feature.Destroying:Fire()
step(1/30);wait(15)
check(raw[fish].dead and endSplash==previous and not scene(),"script teardown before last splash")
print("PASS two genuine full splash completions, eight final-tick source/LowFX cancellations, teardown")
