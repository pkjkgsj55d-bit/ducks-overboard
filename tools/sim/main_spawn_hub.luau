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
local function crewLabel(bot)
    local tag=assert(bot.p.Character.Head:FindFirstChild("CrewRank"))
    local rank=C.Ranks[C.rank(bot.p:GetAttribute("Score"))]
    local word=tag.Word
    local tint=Color3.fromHex(rank.color)
    check(tag.PlayerToHideFrom==bot.p and tag.MaxDistance==60 and word.Text==rank.name and word.TextColor3.R==tint.R and word.TextColor3.G==tint.G and word.TextColor3.B==tint.B,"actual own-hidden crew rank and semantic color")
    check(word.Font==Enum.Font.FredokaOne and word.TextScaled and word.TextStrokeTransparency==.12 and word.BackgroundTransparency==1,"actual rank label style")
    return tag
end
local oldCrew=crewLabel(A);crewLabel(B)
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
runScript("Lookout",{player=a})
local function objective(title)
    for _,label in ipairs(a.PlayerGui.Lookout:GetDescendants()) do
        if label:IsA("TextLabel") and label.Text==title then return end
    end
    check(false,"missing HUD message "..title)
end
local trail=workspace:FindFirstChild("FirstTrail")
-- Check the actual visible authored painted deck (not just invisible collision support).
-- Flat Block tops and horizontal Cylinder discs are exact footprints here.
local paint={}
for _,part in ipairs(haul:GetDescendants()) do
    if part:IsA("Part") and part.Transparency<1 then
        local rr=part.CFrame.r
        local s=part.Size
        local top=part.Position.Y+(math.abs(rr[4])*s.X+math.abs(rr[5])*s.Y+math.abs(rr[6])*s.Z)/2
        local bottom=part.Position.Y*2-top
        local kind=if part.Shape==Enum.PartType.Block and math.abs(rr[5])>.999 then "block"
            elseif part.Shape==Enum.PartType.Cylinder and math.abs(rr[4])>.999 then "disc" else nil
        if kind and top>C.Floor+.1 and top<C.Floor+.55 and bottom<C.Floor+.37 then
            paint[#paint+1]={p=part,rr=rr,s=s,top=top,kind=kind}
        end
    end
end
local sampleCount,intersections,clearance,bestTop=0,0,math.huge,0
local worst=""
local function arrowClearance()
    local parts=trail:GetChildren()
    check(#parts==20,"original bounded nine arrows and two pointer bars")
    for i=1,18 do
        local a=parts[i]
        check(a.Anchored and not a.CanCollide and not a.CanQuery and not a.CanTouch,"local arrows never become physical")
        if a.Transparency<.85 then
            local cf=a.CFrame
            local bottom=cf.Position.Y-a.Size.Y/2
            for _,xz in ipairs({{0,0},{-.5,-.5},{-.5,.5},{.5,-.5},{.5,.5}}) do
                local pos=cf.Position+cf:VectorToWorldSpace(Vector3.new(xz[1]*a.Size.X,0,xz[2]*a.Size.Z))
                for _,m in ipairs(paint) do
                    local d=pos-m.p.Position
                    local rr=m.rr
                    local inside=if m.kind=="disc" then d.X*d.X+d.Z*d.Z<=(m.s.Y/2)^2
                        else math.abs(d.X*rr[1]+d.Z*rr[7])<=m.s.X/2 and math.abs(d.X*rr[3]+d.Z*rr[9])<=m.s.Z/2
                    if inside then
                        sampleCount+=1
                        local gap=bottom-m.top
                        if gap<clearance then clearance=gap;worst=m.p.Name end
                        if gap<0 then intersections+=1 end
                        bestTop=math.max(bestTop,m.top)
                    end
                end
            end
        end
    end
end
-- LowFX retains the same actual clearance and twenty bounded geometry objects.
a:SetAttribute("LowFX",true)
wait(.25)
arrowClearance()
local lowParts=trail:GetChildren()
local beforeLow=lowParts[1].CFrame.Position
wait(.23)
check((lowParts[1].CFrame.Position-beforeLow).Magnitude<.001 and lowParts[1].Transparency<1,"LowFX stationary visible near-spawn arrow")
a:SetAttribute("LowFX",false)
wait(.25)
arrowClearance()
check((lowParts[1].CFrame.Position-beforeLow).Magnitude>.01,"normal flowing arrows resume")
local nextSample=0
local function follow(limit,done)
    local from=clock
    while clock-from<limit do
        if done() then return clock-from end
        if clock>=nextSample then arrowClearance();nextSample=clock+.2 end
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
objective("1/3   Find a duckling")
local found=follow(40,function() return (a:GetAttribute("Flock") or "")~="" end)
check(E.read(a) and E.read(a).supportKind=="deck","actual physical rescue from new spawn")
local firstCell=M.starterCell(r.Position.X,r.Position.Z)
check(firstCell and firstCell.near and found<12,"fresh default guide reaches new near coast in first 12 seconds")
wait(.12) objective("2/3   Bring it home")
local home=follow(40,function() return a:GetAttribute("Saved")>0 end)
local n=a:GetAttribute("Saved")
check(crewLabel(A)==oldCrew,"actual bank preserves current rank label identity")
check(M.starterCell(r.Position.X,r.Position.Z)==firstCell and home<4,"actual first near coast local bank")
print("first bank",n,petState[a.Name].tokens,ev(A,"Found"));check(n>=1 and n<=C.Limit and ev(A,"Found")==n and petState[a.Name].tokens==init+8*n,"first bank exact physical and actual earned tokens")
check(ev(A,"Wave")==0 and ev(A,"Splash")==0,"guide first rescue safe from new spawn")
local hatch=follow(60,function() local p=r.Position;return (p.X-106)^2+(p.Z+182)^2<9 end)
check((a:GetAttribute("Flock") or "")=="" and ev(A,"Found")==n and a:GetAttribute("Saved")==n and hatch<9,"near bank to egg route never accidentally captures")
print("PAINT",sampleCount,"intersections",intersections,"minimum gap",clearance,"max top",bestTop,"worst",worst)
check(sampleCount>100 and bestTop>=6.32,"actual arrows cross painted raised surface")
check(intersections==0 and clearance>=.025,"all sampled arrow footprints clear actual floor paint")
wait(.12) objective("3/3   Hatch your first pet")
objective("Companions → Eggs → Harbor Egg")
local before=petState[a.Name].tokens
-- Actual saved hatch and actual client projection (optional renderer boundary
-- remains the existing petContext test adapter). No fake receipt/award.
local hatchCtx=petContext(a);local hatchClient=runScript("PetClient",hatchCtx)
local hatchGui=a.PlayerGui.PetLookout
for _,o in ipairs(hatchGui:GetDescendants()) do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end end
setSize(hatchGui,844,390);wait(.3)
local function visible(o)
 local v=o
 while v and v~=hatchGui do if v:IsA("GuiObject") and not v.Visible then return false end;v=v.Parent end
 return v==hatchGui
end
local function assertNoPremature()
 for _,o in ipairs(hatchGui:GetDescendants()) do if o:IsA("TextLabel") and visible(o) then check(not o.Text:match("^Hatched "),"real hatch state spoiled the cinematic") end end
end
context={player=a};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
assertNoPremature();wait(.1);assertNoPremature()
-- The strict mock records FireAllClients rather than delivering to listeners;
-- forward the exact real server-owned effect payload to this actual client.
local fx=effects[#effects]
check(fx and fx[1]=="Hatch" and fx[2]==a,"actual server did not issue hatch FX")
check(type(petState[a.Name].hatchPresentationId)=="number" and petState[a.Name].hatchPresentationId==fx[5].hatchPresentationId,
    "real earned state and effect presentation correlation differs")
check(petState[B.p.Name].hatchPresentationId==nil,"peer leaked hatch correlation")
Rep.Dock.PetEffect:FireClient(a,table.unpack(fx));wait(.1);assertNoPremature()
for _,o in ipairs(hatchGui:GetDescendants()) do if o:IsA("TextButton") and o.Text=="SKIP REVEAL" and visible(o) then context=hatchCtx;o.Activated:Fire();context=nil;break end end
wait(.8)
local won=petState[a.Name]
local result=won.message:match("^Hatched (.+)")
local found=false
for _,o in ipairs(hatchGui:GetDescendants()) do if o:IsA("TextLabel") and visible(o) and result and result:find(o.Text,1,true) and #o.Text>=3 then found=true end end
check(found,"actual saved result visible after skip")
for _,o in ipairs(hatchGui:GetDescendants()) do if o:IsA("TextButton") and o.Text=="Later" and visible(o) then context=hatchCtx;o.Activated:Fire();context=nil;break end end
hatchClient.Destroying:Fire()
check(a:GetAttribute("HasPet")==true and petState[a.Name].tokens==before-40,"actual relocated hatch debits exactly40")
check(not workspace:FindFirstChild("FirstTrail"),"guide cleans after real hatch")
walk(A,106,-192);walk(A,0,-192);walk(A,-110,-192)
check((a:GetAttribute("Flock") or "")=="" and E.read(a) and E.read(a).supported and ev(A,"Found")==n,"bank-to-hub-to-portal dry and empty")
trigger(A,gate)
check(Transit.zone(a)=="starter","unearned portal still denied after natural rescue/hatch")
check(B.p:GetAttribute("Saved")==0 and petState[B.p.Name].tokens==oldTokens,"independent peer no grants")
print("PASS actual fresh hub spawn, separate bridge gate denial, safe route, first rescue",found,"bank",home,"real new hatch",hatch,"exact cost, old art, peer")
