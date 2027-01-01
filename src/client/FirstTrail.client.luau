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
local Egg=require(Shared:WaitForChild("PetCatalog")).Eggs[1]
local Net=Rep:WaitForChild("Dock")
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local gold,mint=Color3.fromHex("FFC94A"),Color3.fromHex("8CE8DA")
-- The visible promenade paint rises above the invisible collision floor.
-- Keep the original thin, nonphysical neon bars clear of that art.
local floorY=C.Floor+.42
local Count,Gap=9,4
local folder=Instance.new("Folder")
folder.Name="FirstTrail"
folder.Parent=workspace
local far=CF(0,-60,0)
local function bar(size)
    local p=Instance.new("Part")
    p.Name="Arrow"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material,p.Color,p.Size,p.CFrame=Enum.Material.Neon,gold,size,far
    p.Transparency=1
    p.Parent=folder
    return p
end
local arrows={}
for i=1,Count do arrows[i]={bar(V(.44,.07,1.75)),bar(V(.44,.07,1.75))} end
local pointer={bar(V(.34,1.5,.34)),bar(V(.34,1.5,.34))}
local shown=false
local function hide()
    if not shown then return end
    shown=false
    for _,a in ipairs(arrows) do a[1].Transparency,a[2].Transparency=1,1 end
    pointer[1].Transparency,pointer[2].Transparency=1,1
end
local target
local nextLook=0
local function goal(x,z,t)
    local saved=player:GetAttribute("Saved")
    local taken=player:GetAttribute("Taken")
    if not saved or not taken or #taken<#C.Spots then return nil end
    if #(player:GetAttribute("Flock") or "")>0 then
        target=nil
        if saved>0 then return nil end
        local hx,hz=T.home(C,x,z,if hasHub then Map else nil)
        return hx,hz,mint,false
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
                return picked.x,picked.z,gold,true
            end
            local best,nearest=nil,math.huge
            for i,s in ipairs(C.Spots) do
                local d=(s.x-chosen.x)^2+(s.z-chosen.z)^2
                if s.cell==chosen.id and d<nearest and string.sub(taken,i,i)=="0" then
                    best,nearest=i,d
                end
            end
            if best then target=best;local s=C.Spots[best];return s.x,s.z,gold,true end
        end
        if hasHub and district=="rescue" and not Map.onVista(x,z) and x*x+z*z>22^2 then
            target=nil
            return 0,0,gold,false
        end
        if cell then
            local picked=target and C.Spots[target]
            if picked and picked.cell==cell.id and string.sub(taken,target,target)=="0" then
                return picked.x,picked.z,gold,true
            end
            local best,nearest=nil,math.huge
            for i,s in ipairs(C.Spots) do
                local d=(x-s.x)^2+(z-s.z)^2
                if d<nearest and s.cell==cell.id and string.sub(taken,i,i)=="0" then
                    best,nearest=i,d
                end
            end
            if best then target=best;local s=C.Spots[best];return s.x,s.z,gold,true end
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
        return spot.x,spot.z,gold,true
    end
    target=nil
    if player:GetAttribute("HasPet")==false and (player:GetAttribute("PetTokens") or 0)>=Egg.cost then
        return Egg.position.X,Egg.position.Z,gold,true
    end
    return nil
end
local function finished()
    return (player:GetAttribute("Saved") or 0)>0 and player:GetAttribute("HasPet")==true
end
local connection
local nextDraw=0
connection=Run.RenderStepped:Connect(function()
    if finished() then
        connection:Disconnect()
        folder:Destroy()
        return
    end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local epoch=Net:GetAttribute("Epoch")
    local away=(player:GetAttribute("MapZone") or "starter")~="starter" or player:GetAttribute("SecretObbyActive")==true
    if not root or not epoch or away or (player:GetAttribute("DashLeg") or 0)>0 then hide() return end
    local x,z=root.Position.X,root.Position.Z
    local clock=workspace:GetServerTimeNow()
    -- Light effects: still arrows, moved only a few times a second.
    local low=player:GetAttribute("LowFX")==true
    if low and shown and clock<nextDraw then return end
    nextDraw=clock+.2
    local tx,tz,color,point=goal(x,z,clock-epoch)
    if not tx then hide() return end
    local slide=if low then 0 else clock*3.2
    local marks=T.marks(T.path(C,x,z,tx,tz,if hasHub then Map else nil),3,Gap,slide,Count)
    shown=true
    for i,a in ipairs(arrows) do
        local m=marks[i]
        -- Fade in near the feet and out at the far end, so the arrows seem to flow.
        local clear=if m then math.clamp(.05+.06*i+math.max(0,1-(slide%Gap)/1.2)*(if i==1 then .7 else 0),.05,1) else 1
        for side,part in ipairs(a) do
            part.Transparency=clear
            if m then
                local turn=if side==1 then 1 else -1
                part.Color=color
                part.CFrame=CFrame.lookAt(V(m[1],floorY,m[2]),V(m[1]+m[3],floorY,m[2]+m[4]))*CF(turn*.5,0,0)*A(0,turn*.72,0)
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
