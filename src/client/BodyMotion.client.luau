-- Weight for every character: leaning into speed and turns, landing impact, foot dust and splashes.
-- Local and cosmetic. Never changes position, speed or anything the server checks.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local C=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local V=Vector3.new
local bodies={}
local function dust(root)
    local spot=Instance.new("Attachment")
    spot.Name="StepDust"
    spot.Position=V(0,-2.7,0)
    spot.Parent=root
    local e=Instance.new("ParticleEmitter")
    e.Texture="rbxasset://textures/particles/smoke_main.dds"
    e.Enabled=false
    e.Lifetime=NumberRange.new(.25,.55)
    e.Speed=NumberRange.new(1.5,4)
    e.SpreadAngle=Vector2.new(70,70)
    e.Acceleration=V(0,-5,0)
    e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,1.5)})
    e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.62),NumberSequenceKeypoint.new(1,1)})
    e.LightInfluence=1
    e.Parent=spot
    return e
end
local function body(character)
    local root=character:FindFirstChild("HumanoidRootPart")
    local human=character:FindFirstChildOfClass("Humanoid")
    if not root or not human then return nil end
    -- R15 keeps the joint on LowerTorso, R6 on the root. Other rigs simply do not lean.
    local lower=character:FindFirstChild("LowerTorso")
    local joint=(lower and lower:FindFirstChild("Root")) or root:FindFirstChild("RootJoint")
    if joint and not joint:IsA("Motor6D") then joint=nil end
    return {character=character,root=root,human=human,joint=joint,rest=joint and joint.C0,r6=lower==nil,
        dust=dust(root),lean=0,roll=0,yaw=nil,turn=0,air=0,fall=0,dip=0,dipSpeed=0,step=0,stride=0,offset=Vector3.zero}
end
Run.Stepped:Connect(function(_,dt)
    if dt<=0 then return end
    dt=math.min(dt,.05)
    local low=player:GetAttribute("LowFX")==true
    local camera=workspace.CurrentCamera
    local eye=if camera then camera.CFrame.Position else Vector3.zero
    for _,who in ipairs(Players:GetPlayers()) do
        local character=who.Character
        local b=bodies[who]
        if b and (b.character~=character or not b.root.Parent) then
            bodies[who]=nil
            b=nil
        end
        if not b and character then
            b=body(character)
            bodies[who]=b
        end
        local active=b~=nil and b.human.Health>0 and (b.root.Position-eye).Magnitude<110
        if b and not active and b.active then -- out of range or down: hand the pose back untouched
            if b.joint then b.joint.C0=b.rest end
            b.lean,b.roll,b.turn,b.yaw,b.air,b.fall=0,0,0,nil,0,0
        end
        if b then b.active=active end
        if active then
            local velocity=b.root.AssemblyLinearVelocity
            local flat=velocity*V(1,0,1)
            local pace=flat.Magnitude
            local look=b.root.CFrame.LookVector
            local yaw=math.atan2(-look.X,-look.Z)
            local spin=((yaw-(b.yaw or yaw)+math.pi)%(2*math.pi)-math.pi)/dt
            b.yaw=yaw
            b.turn+=(math.clamp(spin,-9,9)-b.turn)*(1-math.exp(-dt*9))
            local ahead=flat:Dot(look)
            local side=flat:Dot(b.root.CFrame.RightVector)
            b.lean+=(math.clamp(ahead*.0052,-.10,.17)-b.lean)*(1-math.exp(-dt*8))
            b.roll+=(math.clamp(b.turn*.026*math.min(pace/20,1)-side*.004,-.19,.19)-b.roll)*(1-math.exp(-dt*8))
            if b.joint then
                -- Lean about the body's own axes. R6 stores this joint rotated a quarter turn.
                b.joint.C0=if low then b.rest elseif b.r6 then CFrame.Angles(-b.lean,0,b.roll)*b.rest else b.rest*CFrame.Angles(-b.lean,0,b.roll)
            end
            local feet=C.feet(b.root,b.human)
            local wet=feet<C.WaterLine
            local floor=if wet then 1.6 else C.Floor
            if feet>floor+.7 then
                b.air+=dt
                b.fall=math.min(b.fall,velocity.Y)
            else
                if b.air>.18 then
                    local hit=math.clamp(-b.fall/60,.25,1)
                    b.dipSpeed-=hit*15
                    if not low then b.dust:Emit(math.floor(5+9*hit)) end
                end
                b.air,b.fall=0,0
                b.stride+=pace*dt
                if b.stride>(if wet then 3.2 elseif pace>23 then 4.6 else 1e9) then
                    b.stride=0
                    b.dust.Color=ColorSequence.new(Color3.fromHex(if wet then "DDF3F5" else "D9C7A4"))
                    if not low then b.dust:Emit(if wet then 4 else 2) end
                end
            end
            if who==player then
                -- A springy camera drop on landing and a light sway while running.
                b.dipSpeed+=(-b.dip*190-b.dipSpeed*19)*dt
                b.dip=math.clamp(b.dip+b.dipSpeed*dt,-.6,.2)
                b.step+=pace*dt*.95
                local sway=if low or b.air>0 then 0 else math.clamp((pace-10)/18,0,1)*.055
                local aside=if player:GetAttribute("ShiftLock")==true then V(1.75,.35,0) else Vector3.zero
                b.offset=b.offset:Lerp(aside,1-math.exp(-dt*12))
                b.human.CameraOffset=b.offset+V(math.cos(b.step*.5)*sway,(if low then 0 else b.dip)+math.sin(b.step)*sway,0)
            end
        end
    end
end)
Players.PlayerRemoving:Connect(function(who) bodies[who]=nil end)
print("[Ducks] Body motion ready")
