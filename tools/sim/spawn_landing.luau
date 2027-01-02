-- Roblox drops a new character in from above the spawn point. It must land on the plaza, not be sent to the drop-off ring.
-- Hanging in the air, or starting anywhere else, must still be sent back.
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do
    local g=workspace:FindFirstChild("MapExpansionPreview")
    if g and g:GetAttribute("PortalsWired")==true then break end
    step(1/30)
end
wait(.2)
local function join(n,x,y,z)
    local p,r=addPlayer(n,844,390,2) r.CFrame=CFrame.new(x,y,z) Players.PlayerAdded:Fire(p)
    return p,r
end
local function at(r,x,z) return math.abs(r.Position.X-x)<1 and math.abs(r.Position.Z-z)<1 end
local function fall(r,y,x,z) for _=1,60 do if not at(r,x,z) then return end y=math.max(9,y-.35) r.CFrame=CFrame.new(x,y,z) step(1/30) end end
local E=server.cache.AcceptedMovementEvidence
for _,up in ipairs({0,1,3,8}) do
    local p,r=join("Up"..up,spawnPos.X,9+up,spawnPos.Z)
    fall(r,9+up,spawnPos.X,spawnPos.Z)
    check(at(r,spawnPos.X,spawnPos.Z),"dropped from "..up.." studs up and sent to "..r.Position.X..","..r.Position.Z)
    check(E.read(p) and E.read(p).supported,"landed from "..up.." but not accepted on the plaza")
    check((p:GetAttribute("Flock") or "")=="" and p:GetAttribute("Saved")==0,"landing gave something away")
end
local _,hang=join("Hang",spawnPos.X,15,spawnPos.Z)
for _=1,30*11 do hang.CFrame=CFrame.new(spawnPos.X,15,spawnPos.Z) step(1/30) end
for _=1,30*3 do if not at(hang,spawnPos.X,spawnPos.Z) then break end hang.CFrame=CFrame.new(spawnPos.X,15,spawnPos.Z) step(1/30) end
check(at(hang,0,0),"a player can hang in the air over the plaza forever")
local _,far=join("Far",106,15,-192) wait(.8)
check(at(far,0,0),"a first position far from the spawn point was accepted")
print("PASS spawn landing: drops of 0, 1, 3 and 8 studs stay on the plaza, hanging and far starts are sent back")

-- Native diagnostic R15 body size/hip; use a gravity-shaped fall with actual
-- generated plaza support and verify no authority before real deck contact.
local J=server.cache.JumpProgressionService
local function scaled(n,x,feet,z)
    local p,r,h=addPlayer(n,844,390,2)
    r.Size=Vector3.new(1.4,1.8,.85); h.HipHeight=2.289
    r.CFrame=CFrame.new(x,feet+3.189,z);Players.PlayerAdded:Fire(p)
    return p,r,h
end
local function noGrant(p)
    check(E.read(p)==nil,"pending spawn published evidence")
    check(not J.snapshot(p).flightActive,"pending spawn granted flight")
    check(not server.cache.SecretObbySession.canEnter(p),"pending spawn granted obby entry")
    check((p:GetAttribute("Flock") or "")=="" and p:GetAttribute("Saved")==0 and petState[p.Name].tokens==40,"pending spawn gave rewards")
end
for _,height in ipairs({8,14,30}) do
    local p,r=scaled("Native"..height,3,6+height,spawnPos.Z-3)
    local elapsed=0
    for i=1,45 do
        local fy=math.max(6,6+height-98.1*elapsed*elapsed)
        local x=3+math.min(1.5,elapsed*3)
        r.CFrame=CFrame.new(x,fy+3.189,spawnPos.Z-3)
        r.AssemblyLinearVelocity=Vector3.new(if fy>6 then 3 else 0,if fy>6 then -196.2*elapsed else 0,0)
        step(1/30)
        check(at(r,x,spawnPos.Z-3),"scaled native fall reset")
        if fy>6.65 then noGrant(p) end
        elapsed+=1/30
    end
    check(E.read(p) and E.read(p).supported,"scaled actual landing not accepted")
end
-- Measured in Studio on a87b83d: the first sample hangs at feet 6.83, and the next one comes 1.55 to 1.96 seconds later.
for i,gap in ipairs({1.55,1.96,4}) do
    local p,r=scaled("Freeze"..i,1.21,6.83,-191.97)
    step(1/30)
    step(gap)
    check(at(r,1.21,-191.97),"a server freeze of "..gap.." seconds sent a new player to the ring")
    noGrant(p)
    r.CFrame=CFrame.new(1.21,9.189,-191.97) wait(.3)
    check(at(r,1.21,-191.97) and E.read(p) and E.read(p).supported,"not accepted after a freeze of "..gap)
end
local function reject(n,x,y,z,change)
    local p,r=scaled(n,x,y,z)
    wait(.18)
    if change then
        noGrant(p)
        change(r)
        wait(.18)
    end
    check(at(r,0,0),"invalid landing not denied: "..n)
    check(E.read(p)==nil,"invalid landing evidence: "..n)
end
reject("BankAir",0,12,0)
reject("Outside",106,12,-192)
reject("DifferentGround",0,12,-192,function(r)r.CFrame=CFrame.new(0,9.189,0)end)
reject("Rise",0,12,-192,function(r)r.CFrame=CFrame.new(0,18.189,-192)end)
reject("SideShift",0,12,-192,function(r)r.CFrame=CFrame.new(8,14.189,-192)end)
local p,r=scaled("ShortHover",0,12,-192)
for i=1,60 do
    if at(r,0,0) then break end
    step(1/30)
    if not at(r,0,0) then noGrant(p) end
end
check(at(r,0,0),"hover exceeded short spawn deadline")
print("PASS native scaled falls; no pending evidence or rewards; anchored descent and bounded expiry")
-- Recovering old bodies cannot restart first-spawn grace. New genuine body
-- identity may fall onto its own spawn once and only regain real support.
wait(.5)
r.CFrame=CFrame.new(0,15.189,-192)
wait(.18)
check(at(r,0,0),"recovery restarted first-spawn grace")
local function replaceBody(player)
    local old=player.Character
    local m=make("Model");m.Name="Respawn";m.Parent=workspace
    local rr=make("Part");rr.Name="HumanoidRootPart";rr.Size=Vector3.new(1.4,1.8,.85)
    rr.CFrame=CFrame.new(0,15.189,-192);rr.Parent=m
    local hh=make("Humanoid");hh.Name="Humanoid"
    raw[hh].p.Health=100;raw[hh].p.MaxHealth=100;raw[hh].p.HipHeight=2.289
    raw[hh].p.RigType=Enum.HumanoidRigType.R15;raw[hh].p.FloorMaterial=Enum.Material.Air
    hh.Parent=m
    raw[player].p.Character=m;player.CharacterAdded:Fire(m);old:Destroy()
    return rr
end
r=replaceBody(p);wait(.6)
check(at(r,0,-192),"real new body did not receive bounded fall")
noGrant(p)
local order,trim=p:GetAttribute("Order"),p:GetAttribute("Trim")
context={player=p};Rep.Dock.Swap:FireServer();Rep.Dock.Trim:FireServer(2);context=nil
wait(.1);check(order==p:GetAttribute("Order") and trim==p:GetAttribute("Trim"),"pending spawn changed order/trim")
r.CFrame=CFrame.new(0,9.189,-192);wait(.18)
check(E.read(p) and E.read(p).supported,"new body landing did not independently revalidate")
print("PASS recovery grace cannot restart; real respawn identity gets fresh landing")
-- Independent repeated frozen frames do not create an indefinite grant or
-- reset the sampled age. Ordinary frame-aged hover expiry already tested.
local hp,hr=scaled("RepeatedFreeze",1.21,6.83,-191.97)
wait(.18)
for i=1,20 do
    if at(hr,0,0) then break end
    step(1.96)
    if not at(hr,0,0) then
        check(at(hr,1.21,-191.97),"frozen pending body left trusted spawn")
        noGrant(hp)
    end
    if i==5 then check(at(hr,1.21,-191.97),"wall elapsed alone expired pending spawn") end
end
check(at(hr,0,0),"repeated frozen frames never expired sampled hover")
print("PASS repeated frozen frames age monotonically, pending remains non-authoritative, sampled hover expires")