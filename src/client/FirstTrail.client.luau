-- A trail of soft arrows for a player's very first trip: to a duckling, home again, then to the first egg.
-- Local looks only. It disappears for good once the player knows the way.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local C=require(Shared:WaitForChild("Config"))
local T=require(Shared:WaitForChild("FirstTrail"))
local hasHub,Map=pcall(function() return require(Shared:WaitForChild("MapExpansionPolicy")) end)
local hasOuter,Outer=pcall(function() return require(Shared.OuterRescueRoute) end)
local Egg=require(Shared:WaitForChild("PetCatalog")).Eggs[1]
local Net=Rep:WaitForChild("Dock")
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local violet,teal=Color3.fromHex("5823BA"),Color3.fromHex("006760")
-- The visible promenade paint rises above the invisible collision floor.
-- Keep the original nonphysical bars clear of that art.
local floorY=C.Floor+.49
local Count,Gap=9,4
local folder=Instance.new("Folder")
folder.Name="FirstTrail"
folder.Parent=workspace
local far=CF(0,-60,0)
local function bar(size)
    local p=Instance.new("Part")
    p.Name="Arrow"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material,p.Color,p.Size,p.CFrame=Enum.Material.SmoothPlastic,violet,size,far
    p.Transparency=1
    p.Parent=folder
    return p
end
local arrows={}
for i=1,Count do arrows[i]={bar(V(.59,.07,1.95)),bar(V(.59,.07,1.95))} end
local pointer={bar(V(.34,1.5,.34)),bar(V(.34,1.5,.34))}
local shown=false
local target
local function hide()
    folder:SetAttribute("Objective",nil)
    target=nil
    if not shown then return end
    shown=false
    for _,a in ipairs(arrows) do a[1].Transparency,a[2].Transparency=1,1 end
    pointer[1].Transparency,pointer[2].Transparency=1,1
end
local nextLook=0
local function goal(x,z,t)
    local saved=player:GetAttribute("Saved")
    local taken=player:GetAttribute("Taken")
    if not saved or not taken or #taken<#C.Spots then return nil end
    if #(player:GetAttribute("Flock") or "")>0 then
        target=nil
        if saved>0 then return nil end
        local hx,hz=T.home(C,x,z,if hasHub then Map else nil)
        return hx,hz,teal,false
    end
    if saved==0 then
        local cell=hasHub and Map.starterCell(x,z)
        local district=hasHub and Map.hubDistrict(x,z)
        if hasHub and not cell and district and (district~="rescue" or Map.onVista(x,z)) then
            -- Start at the new near bank, not the distant original small pier.
            -- The existing lighthouse remains a separate signed challenge.
            local choices={Map.RescueCells.StarterCells[3],Map.RescueCells.StarterCells[5]}
            local chosen=choices[if x<0 then 1 else 2]
            local picked=target and C.Spots[target]
            if picked and (picked.cell==choices[1].id or picked.cell==choices[2].id) and string.sub(taken,target,target)=="0" then
                return picked.x,picked.z,violet,true
            end
            local best,nearest=nil,math.huge
            for i,s in ipairs(C.Spots) do
                local d=(s.x-chosen.x)^2+(s.z-chosen.z)^2
                if s.cell==chosen.id and d<nearest and string.sub(taken,i,i)=="0" then
                    best,nearest=i,d
                end
            end
            if best then target=best;local s=C.Spots[best];return s.x,s.z,violet,true end
        end
        if hasHub and district=="rescue" and not Map.onVista(x,z) and x*x+z*z>22^2 then
            target=nil
            return 0,0,violet,false
        end
        if cell then
            local picked=target and C.Spots[target]
            if picked and picked.cell==cell.id and string.sub(taken,target,target)=="0" then
                return picked.x,picked.z,violet,true
            end
            local best,nearest=nil,math.huge
            for i,s in ipairs(C.Spots) do
                local d=(x-s.x)^2+(z-s.z)^2
                if d<nearest and s.cell==cell.id and string.sub(taken,i,i)=="0" then
                    best,nearest=i,d
                end
            end
            if best then target=best;local s=C.Spots[best];return s.x,s.z,violet,true end
        end
        local lane,along=C.locate(x,z)
        if target then
            local spot=C.Spots[target]
            if string.sub(taken,target,target)~="0" or (along>T.Mouth and lane~=C.locate(spot.x,spot.z)) then target=nil end
        end
        -- Waves move on while a player stands around. Look again twice a second until they commit to a pier.
        if target and along<=T.Mouth and t>=nextLook then
            nextLook=t+.5
            if T.spare(C,target,t,x,z)<=1 then target=nil end
        end
        target=target or T.pick(C,taken,t,x,z)
        local spot=target and C.Spots[target]
        if not spot then return nil end
        -- No calm pier right now: show nothing for a moment rather than point at a wave.
        if along<=T.Mouth and T.spare(C,target,t,x,z)<=1 then target=nil return nil end
        return spot.x,spot.z,violet,true
    end
    target=nil
    if player:GetAttribute("HasPet")==false and (player:GetAttribute("PetTokens") or 0)>=Egg.cost then
        return Egg.position.X,Egg.position.Z,violet,true
    end
    return nil
end
-- Server selects the rescue zone. Never consult the inert Starter site mask
-- in Outer-first sessions. A ferry is a real interaction, not a pickup.
local function outerGoal(x,z,zone)
    local saved=player:GetAttribute("Saved")
    local taken=player:GetAttribute("OuterTaken")
    if saved==nil then return nil end
    local carry=#(player:GetAttribute("Flock") or "")>0
    local affordable=saved>0 and player:GetAttribute("HasPet")==false and (player:GetAttribute("PetTokens") or 0)>=Egg.cost
    if zone=="starter" then
        target=nil
        if carry then return nil end
        if affordable then return Egg.position.X,Egg.position.Z,violet,true,"egg" end
        if player:GetAttribute("HasPet")==true then return nil end
        if Map.onLink("starter",x,z) then return 0,Map.Link.seamZ-.1,violet,false,"cross" end
        local ferry=Map.Ferry
        -- Primary tutorial is a short straight walk on the broad spawn plaza.
        -- Players who deliberately reached the optional south pier may use it.
        if (x-ferry.SouthX)^2+(z-ferry.SouthZ)^2<=12^2 then
            return ferry.SouthX,ferry.SouthZ,violet,true,"ferry"
        end
        return ferry.PlazaX,ferry.PlazaZ,violet,true,"ferry"
    end
    if zone~="outer" or type(taken)~="string" or #taken<#Outer.Spots then return nil end
    if carry then
        target=nil
        -- Return to the actual central ring or the local district bank.
        local cell=Map.outerCell(x,z)
        local hx,hz=if cell then cell.x else 0,if cell then cell.z else Map.Zones.outer.z
        return hx,hz,teal,false,"bank"
    end
    if affordable then target=nil;return Map.Ferry.ReturnX,Map.Ferry.ReturnZ,violet,true,"return" end
    if player:GetAttribute("HasPet")==true then return nil end
    local spot=target and Outer.Spots[target]
    if spot and spot.lane~=3 and taken:sub(target,target)=="0" then return spot.x,spot.z,violet,true,"duck" end
    -- The three original north sites genuinely wait on a calm route. Use
    -- other available north sites if they are already taken; never aim at
    -- the high-wave south challenge for the first rescue.
    target=nil
    for _,lane in ipairs({1,2,4}) do
        for i,s in ipairs(Outer.Spots) do
            if s.lane==lane and taken:sub(i,i)=="0" then target=i;return s.x,s.z,violet,true,"duck" end
        end
    end
    return nil
end
local function finished()
    return (player:GetAttribute("Saved") or 0)>0 and player:GetAttribute("HasPet")==true
end
local connection,destruction
local stopped=false
local function stop()
    if stopped then return end
    stopped=true
    hide()
    if connection then connection:Disconnect() end
    if destruction then destruction:Disconnect() end
    folder:Destroy()
end
local nextDraw=0
local cachedPath,cachedGoal,cachedX,cachedZ
connection=Run.RenderStepped:Connect(function()
    if finished() then
        stop()
        return
    end
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local human=character and character:FindFirstChildOfClass("Humanoid")
    local epoch=Net:GetAttribute("Epoch")
    local zone=player:GetAttribute("MapZone") or "starter"
    local outerFirst=hasHub and hasOuter and player:GetAttribute("FirstRescueZone")=="outer"
    local away=(zone~="starter" and (not outerFirst or zone~="outer")) or player:GetAttribute("SecretObbyActive")==true
    -- The wrapper can detach before Character/HRP are cleared on respawn.
    if not character or not character:IsDescendantOf(workspace) or not root or not root:IsA("BasePart")
        or root.Parent~=character or not human or human.Parent~=character or human.Health<=0
        or not epoch or away or (player:GetAttribute("DashLeg") or 0)>0 or C.feet(root,human)<C.WaterLine then hide() return end
    local x,z=root.Position.X,root.Position.Z
    local clock=workspace:GetServerTimeNow()
    -- Light effects: still arrows, moved only a few times a second.
    local low=player:GetAttribute("LowFX")==true
    local objective=if #(player:GetAttribute("Flock") or "")>0 then "bank" elseif (player:GetAttribute("Saved") or 0)>0 then "egg" else "duck"
    local saved,taken=player:GetAttribute("Saved"),player:GetAttribute("Taken")
    local tx,tz,color,point,path
    if outerFirst then
        tx,tz,color,point,objective=outerGoal(x,z,zone)
        if not tx then hide() return end
        -- Stationary players reuse the verified dry polyline; moving players
        -- recompute from their actual position so arrows never lag off deck.
        local key=zone.."/"..objective.."/"..tx.."/"..tz
        if key~=cachedGoal or cachedX~=x or cachedZ~=z then
            cachedGoal,cachedX,cachedZ=key,x,z
            if zone=="outer" then cachedPath=T.outerPath(Map,x,z,tx,tz)
            elseif objective=="cross" then cachedPath={{x,z},{tx,tz}}
            else cachedPath=T.path(C,x,z,tx,tz,Map) end
        end
        path=cachedPath
        folder:SetAttribute("RouteZone",zone)
    else
        if not saved or not taken or #taken<#C.Spots or (objective=="egg" and (player:GetAttribute("HasPet")~=false or (player:GetAttribute("PetTokens") or 0)<Egg.cost))
            or (objective=="bank" and saved>0) then hide() return end
        if low and shown and clock<nextDraw and folder:GetAttribute("Objective")==objective and (not target or taken:sub(target,target)=="0") then return end
        tx,tz,color,point=goal(x,z,clock-epoch)
        if not tx then hide() return end
        path=T.path(C,x,z,tx,tz,if hasHub then Map else nil)
    end
    nextDraw=clock+.2
    if not path then hide() return end
    local slide=if low then 0 else clock*3.2
    local marks=T.marks(path,3,Gap,slide,Count)
    -- Advertise only a visible route or a nearby target pointer. A short bank
    -- path can have no marks; keep the ordinary HUD rather than a false cue.
    if #marks==0 and (not point or (tx-x)^2+(tz-z)^2>7^2) then hide() return end
    if folder:GetAttribute("Objective")~=objective then folder:SetAttribute("Objective",objective) end
    shown=true
    for i,a in ipairs(arrows) do
        local m=marks[i]
        -- Fade in near the feet and out at the far end, so the arrows seem to flow.
        local clear=if m then math.clamp(.02+.04*i+math.max(0,1-(slide%Gap)/1.2)*(if i==1 and not low then .7 else 0),.05,1) else 1
        for side,part in ipairs(a) do
            part.Transparency=clear
            if m then
                local turn=if side==1 then 1 else -1
                part.Color=color
                part.CFrame=CFrame.lookAt(V(m[1],floorY,m[2]),V(m[1]+m[3],floorY,m[2]+m[4]))*CF(turn*.56,0,0)*A(0,turn*.72,0)
            end
        end
    end
    -- A bouncing pointer over the duckling or egg itself.
    local bob=if low then 0 else .35*math.sin(clock*4)
    for side,part in ipairs(pointer) do
        part.Transparency=if point then .1 else 1
        if point then
            local turn=if side==1 then 1 else -1
            part.Color=color
            part.CFrame=CF(tx,C.Floor+(if target then 5 else 7.4)+bob,tz)*A(0,if low then 0 else clock*1.4,0)*CF(turn*.45,0,0)*A(0,0,-turn*.62)
        end
    end
end)
destruction=script.Destroying:Connect(stop)
