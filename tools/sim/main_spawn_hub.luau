local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do
    local g=workspace:FindFirstChild("MapExpansionPreview")
    if g and g:GetAttribute("PortalsWired")==true then break end
    step(1/30)
end
wait(.2)
local Transit=server.cache.MapExpansionSession
local E=server.cache.AcceptedMovementEvidence
local P=server.cache.PetCatalog
local geom=workspace.MapExpansionPreview
check(Transit.ready() and E.read(A.p) and E.read(A.p).supportKind=="deck","real new spawn accepted support")
print("spawn actual",A.r.Position.X,A.r.Position.Z,spawnPos.Z,A.p:GetAttribute("Saved"),A.p:GetAttribute("Flock"));check(A.r.Position.Z==spawnPos.Z and A.p:GetAttribute("Saved")==0 and (A.p:GetAttribute("Flock") or "")=="","new spawn empty")
local function walk(b,x,z)
    for _=1,2000 do
        local p=b.r.Position;local dx,dz=x-p.X,z-p.Z;local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then wait(.15);return end
        local go=math.min(d,18/30)
        b.r.CFrame=CFrame.new(p.X+dx/d*go,9,p.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
        step(1/30)
    end
    error("walk never finished "..x..","..z)
end
local function ev(b,n)
    local c=0;for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then c+=1 end end;return c
end
local function prompt(id)
    local group=geom:FindFirstChild(id)
    for _,d in ipairs(group:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end
end
local gate=prompt("main2_gate")
check(gate and gate.Enabled and gate.Parent.Position.Z==-192,"real gate at western portal court")
local function trigger(b,pr) context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.18) end
trigger(B,gate)
check(Transit.zone(B.p)=="starter" and B.r.Position.Z==-192,"distance forged gate cannot travel")
local oldTokens=petState[B.p.Name].tokens
walk(B,-110,-192)
check(E.read(B.p) and E.read(B.p).supported and B.p:GetAttribute("Saved")==0,"west bridge actual accepted motion")
trigger(B,gate)
check(Transit.zone(B.p)=="starter" and petState[B.p.Name].tokens==oldTokens,"unearned new portal denies")
walk(B,0,-192);walk(B,106,-192)
check(E.read(B.p) and E.read(B.p).supported and B.p:GetAttribute("Saved")==0,"east bridge actual accepted motion")
check(ev(B,"Wave")==0 and ev(B,"Found")==0 and ev(B,"Home")==0 and ev(B,"Splash")==0,"safe districts never grant or trigger rescue hazard")
local eggs=workspace:FindFirstChild("PetEggs")
check(eggs and eggs["Harbor Egg"].Position.X==106 and eggs["Harbor Egg"].Position.Z==-182
    and eggs["Rift Egg"].Position.Z==-202,"real relocated egg shells")
check(#eggs["Harbor Egg Reliquary"].EggMapArt:GetChildren()==26 and #eggs["Rift Egg Reliquary"].EggMapArt:GetChildren()==42,"real prior ornate egg geometry")
walk(B,0,-192)
-- New player A follows real local first trail from actual spawn; wait to force a fresh forecast.
local a,r=A.p,A.r
local init=petState[a.Name].tokens
runScript("FirstTrailClient",{player=a})
local trail=workspace:FindFirstChild("FirstTrail")
local function follow(limit,done)
    local from=clock
    while clock-from<limit do
        if done() then return clock-from end
        local parts=trail:GetChildren();local to=nil
        for i=1,18,2 do if parts[i].Transparency<1 then to=parts[i].CFrame.Position;break end end
        if not to and parts[19].Transparency<1 then to=parts[19].CFrame.Position end
        if to then
            local at=r.Position;local dx,dz=to.X-at.X,to.Z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
            if d>.3 then
                local go=math.min(d,18/30)
                r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
                r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
            end
        end
        step(1/30)
    end
    error("actual trail led nowhere end="..r.Position.X..","..r.Position.Z,0)
end
wait(15)
local found=follow(40,function() return (a:GetAttribute("Flock") or "")~="" end)
check(E.read(a) and E.read(a).supportKind=="deck","actual physical rescue from new spawn")
local firstCell=M.starterCell(r.Position.X,r.Position.Z)
check(firstCell and firstCell.near and found<12,"fresh default guide reaches new near coast in first 12 seconds")
local home=follow(40,function() return a:GetAttribute("Saved")>0 end)
local n=a:GetAttribute("Saved")
check(M.starterCell(r.Position.X,r.Position.Z)==firstCell and home<4,"actual first near coast local bank")
print("first bank",n,petState[a.Name].tokens,ev(A,"Found"));check(n>=1 and n<=C.Limit and ev(A,"Found")==n and petState[a.Name].tokens==init+8*n,"first bank exact physical and actual earned tokens")
check(ev(A,"Wave")==0 and ev(A,"Splash")==0,"guide first rescue safe from new spawn")
local hatch=follow(60,function() local p=r.Position;return (p.X-106)^2+(p.Z+182)^2<9 end)
check((a:GetAttribute("Flock") or "")=="" and ev(A,"Found")==n and a:GetAttribute("Saved")==n and hatch<9,"near bank to egg route never accidentally captures")
local before=petState[a.Name].tokens
context={player=a};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
wait(.8)
check(a:GetAttribute("HasPet")==true and petState[a.Name].tokens==before-40,"actual relocated hatch debits exactly40")
check(not workspace:FindFirstChild("FirstTrail"),"guide cleans after real hatch")
walk(A,106,-192);walk(A,0,-192);walk(A,-110,-192)
check((a:GetAttribute("Flock") or "")=="" and E.read(a) and E.read(a).supported and ev(A,"Found")==n,"bank-to-hub-to-portal dry and empty")
trigger(A,gate)
check(Transit.zone(a)=="starter","unearned portal still denied after natural rescue/hatch")
check(B.p:GetAttribute("Saved")==0 and petState[B.p.Name].tokens==oldTokens,"independent peer no grants")
print("PASS actual fresh hub spawn, separate bridge gate denial, safe route, first rescue",found,"bank",home,"real new hatch",hatch,"exact cost, old art, peer")
