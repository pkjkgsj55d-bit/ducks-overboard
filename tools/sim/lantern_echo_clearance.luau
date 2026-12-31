-- Actual authored Harbor, MapExpansion, Dock, FirstTrail and both minigames.
-- The test runner prepends main_spawn_hub_setup.luau with generated geometry.
for _,n in ipairs({"LanternEcho","PierDash"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
parent.DeckWatch={__mod="DeckWatch",Parent=parent}
serve("LanternEchoServer");serve("PierDashServer")
local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
for _=1,120 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
wait(.25)
local E=assert(loadstring(SRC.LanternEcho))()
local board=Rep:FindFirstChild("LanternEcho")
check(board and board:GetAttribute("Phase")=="Idle","actual board ready")
local echo=runScript("LanternEchoClient",{player=A.p})
local dash=runScript("PierDashClient",{player=A.p})
wait(.2)
local art=workspace:FindFirstChild("LanternEchoArt")
local dashArt=workspace:FindFirstChild("PierDashArt")
check(art and dashArt,"actual minigame art")
local function box(p)
    local f,s=p.CFrame,p.Size
    local r=f.r
    local half={s.X/2,s.Y/2,s.Z/2}
    local ext={}
    for i=1,3 do ext[i]=math.abs(r[3*(i-1)+1])*half[1]+math.abs(r[3*(i-1)+2])*half[2]+math.abs(r[3*(i-1)+3])*half[3] end
    return {{f.Position.X-ext[1],f.Position.X+ext[1]},{f.Position.Y-ext[2],f.Position.Y+ext[2]},{f.Position.Z-ext[3],f.Position.Z+ext[3]}}
end
local function intersects(a,b)
    for i=1,3 do
        if math.min(a[i][2],b[i][2])-math.max(a[i][1],b[i][1])<=1e-4 then return false end
    end
    return true
end
local visually={}
for _,root in ipairs({haul,workspace.MapExpansionPreview,workspace.PetEggs,dashArt}) do
    check(root~=nil,"actual world gate/egg/dash roots")
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.Transparency<1 then table.insert(visually,{part=p,box=box(p)}) end
    end
end
local parts,radial=0,0
for _,p in ipairs(art:GetDescendants()) do
    if p:IsA("BasePart") then
        parts+=1
        check(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,"Echo art physical safety")
        local b=box(p)
        -- A conservative x/z AABB corner must remain on the original apron.
        for _,x in ipairs(b[1]) do for _,z in ipairs(b[3]) do
            radial=math.max(radial,math.sqrt((x-E.Center.x)^2+(z-E.Center.z)^2))
            check(M.onLegacyStarter(x,z) and M.hubDistrict(x,z)==nil,"complete Echo art off old board")
        end end
        for _,q in ipairs(visually) do
            if intersects(b,q.box) then
                -- Pole feet intentionally contact the old bank inlay below
                -- the tile bottom Y6.12. No higher overlay or other prop is
                -- allowed (the old GameElbow Boards Y6.155+ still fail).
                local name=q.part.Name
                local floorOnly=q.part:IsDescendantOf(haul) and q.box[2][2]<=6.120001
                    and (name:match("^Apron_") or name:match("^BankLine_") or name:match("^Bank_")
                    or name:match("^Lagoon_") or name:match("^Inlay_") or name:match("^Band_"))
                check(floorOnly,"Echo intersects actual "..name)
            end
        end
    end
end
check(parts==40 and radial<=5.5,"exact bounded complete Echo art")
local function walk(b,x,z)
    for _=1,2400 do
        local p=b.r.Position
        local dx,dz=x-p.X,z-p.Z
        local d=math.sqrt(dx*dx+dz*dz)
        if d<.05 then wait(.08);return end
        local go=math.min(d,17/30)
        b.r.CFrame=CFrame.new(p.X+dx/d*go,9,p.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
        step(1/30)
        check(board:GetAttribute("Phase")=="Idle","ordinary transit accidentally triggered Lantern Echo")
    end
    error("walk failed "..x..","..z)
end
-- Walk actual supported bank-side elbow, west-bank return to egg pavilion,
-- and return to the original bank twice. There is no virtual teleport or
-- broad position bypass. Hold briefly at the old center to expose regression.
walk(A,-32,-162);walk(A,-32,-20);walk(A,-8,-20);walk(A,0,0)
walk(A,-14,0);walk(A,-8,-20);walk(A,-32,-20);walk(A,-32,-162);walk(A,0,-192);walk(A,106,-192);walk(A,106,-182)
walk(A,106,-192);walk(A,0,-192);walk(A,-32,-162);walk(A,-32,-20);walk(A,-8,-20);walk(A,-12.5,-12.5)
wait(1.2);check(board:GetAttribute("Phase")=="Idle","old center still starts Echo")
walk(A,0,0)
-- A deliberate approach to the new center is the only intended start.
walk(A,E.Center.x,E.Center.z)
wait(1.2)
check(board:GetAttribute("Phase")=="Watch" and board:GetAttribute("Player")=="A","new intentional start missing")
check((A.p:GetAttribute("Saved") or 0)==0 and (A.p:GetAttribute("Score") or 0)==0,"travel/minigame granted rescues")
check((B.p:GetAttribute("EchoBest") or 0)==0,"peer affected")
print("PASS actual bank/egg safe travel no accidental trigger, old center idle, new intentional start; all",parts,"actual Echo art clear, radius",radial)
