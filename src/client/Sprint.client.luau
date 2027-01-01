-- Sprint, fatigue bar and shift lock. Shift runs, Ctrl locks the camera, phones get two buttons.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Menu=game:GetService("GuiService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local R=require(script.Parent:WaitForChild("HarborRail"))
local S=require(Rep:WaitForChild("Shared"):WaitForChild("Stamina"))
local C=require(Rep.Shared:WaitForChild("Config"))
local mapPolicy=Rep.Shared:FindFirstChild("MapExpansionPolicy")
local M=if mapPolicy then require(mapPolicy) else nil
local event=Rep:WaitForChild("Dock"):WaitForChild("Sprint")
local hex=Color3.fromHex
local mint,gold,red,ink,cream=hex("6DE9D9"),hex("F3CC79"),hex("FF777C"),hex("0A182A"),hex("F5F6F5")
local function make(parent,class,props)
    local i=Instance.new(class)
    for k,v in pairs(props) do i[k]=v end
    i.Parent=parent
    return i
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{Name="Sprint",ResetOnSpawn=false,DisplayOrder=2,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
-- The bar floats beside the character and hides when full, so it never crowds the HUD.
local board=make(player.PlayerGui,"BillboardGui",{Name="Stamina",ResetOnSpawn=false,Size=UDim2.fromOffset(9,58),StudsOffset=Vector3.new(2.5,.3,0),AlwaysOnTop=true,Enabled=false})
local back=make(board,"Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=ink,BackgroundTransparency=.25,BorderSizePixel=0})
make(back,"UICorner",{CornerRadius=UDim.new(0,5)})
R.rim(back,R.Palette.ink,2)
local fill=make(back,"Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,1),BackgroundColor3=mint,BorderSizePixel=0})
make(fill,"UICorner",{CornerRadius=UDim.new(0,5)})
local dot=make(gui,"Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(7,7),BackgroundColor3=cream,BorderSizePixel=0,Visible=false})
make(dot,"UICorner",{CornerRadius=UDim.new(1,0)})
make(dot,"UIStroke",{Color=ink,Thickness=1.5})
local tip=make(gui,"TextLabel",{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-150),Size=UDim2.fromOffset(330,34),BackgroundColor3=ink,BackgroundTransparency=.15,
    Text="",TextSize=14,TextColor3=cream,Font=Enum.Font.GothamBold,Visible=false})
UI.card(tip,"86DFF1")
UI.label(tip,true)
local function touchButton(label,size,right,bottom)
    local b=make(gui,"TextButton",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-right,1,-bottom),Size=UDim2.fromOffset(size,size),BackgroundColor3=ink,BackgroundTransparency=.35,
        Text=label,TextSize=13,TextColor3=cream,Font=Enum.Font.GothamBold,AutoButtonColor=false,Visible=false})
    make(b,"UICorner",{CornerRadius=UDim.new(1,0)})
    b.BackgroundTransparency=0;b.BackgroundColor3=hex("FFFFFF")
    R.gradient(b,"30566C","152B43")
    UI.label(b,true)
    return b,make(b,"UIStroke",{Color=mint,Thickness=2,Transparency=.4,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local runButton,runRing=touchButton("RUN",66,26,102)
local lockButton,lockRing=touchButton("LOCK",50,102,106)
-- Sit beside Roblox's jump button, clear of the Companions button and the pet skill panel.
local function layout()
    local v=gui.AbsoluteSize
    local x,y=106,22                                    -- short landscape phone
    if math.min(v.X,v.Y)>500 then x,y=190,100           -- tablet, larger jump button
    elseif v.X<v.Y then x,y=26,142 end                  -- portrait, above the skill panel
    runButton.Position=UDim2.new(1,-x,1,-y)
    lockButton.Position=if v.X<v.Y and v.X<=500 then UDim2.new(1,-x-78,1,-y-8) else UDim2.new(1,-x-16,1,-y-76)
    UI.place(gui,tip,math.min(280,math.max(170,v.X-24)),34,true)
end
layout()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

local stamina=S.new()
local toggled,sent,locked,holding=false,false,false,false
local stillFor,view,zoomed,speed=0,70,false,11
local function lastInput() return Input:GetLastInputType() end
local function menuOpen()
    return player:GetAttribute("LocalPetPanelOpen")==true or player:GetAttribute("LocalRescueJournalOpen")==true
        or player:GetAttribute("LocalFastTravelOpen")==true or player:GetAttribute("LocalUpgradeOpen")==true
end
local function mouseInput()
    local kind=lastInput()
    return kind==Enum.UserInputType.Keyboard or kind==Enum.UserInputType.MouseMovement
        or kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.MouseButton2 or kind==Enum.UserInputType.MouseButton3
        or kind==Enum.UserInputType.MouseWheel
end
local function rightDragging() return Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
local function busy()
    local camera=workspace.CurrentCamera
    return Menu.MenuIsOpen or Input:GetFocusedTextBox()~=nil
        or menuOpen()
        or (camera~=nil and camera.CameraType~=Enum.CameraType.Custom)
end
-- Armed for a few seconds, so tapping RUN before moving works.
local function toggleRun()
    toggled=not toggled
    stillFor=-3
end
runButton.Activated:Connect(toggleRun)
lockButton.Activated:Connect(function() locked=not locked end)
Input.InputBegan:Connect(function(input,consumed)
    if consumed or Input:GetFocusedTextBox() then return end
    local k=input.KeyCode
    if k==Enum.KeyCode.LeftControl or k==Enum.KeyCode.DPadLeft then locked=not locked
    elseif k==Enum.KeyCode.ButtonL3 then toggleRun() end
end)
-- The server's answer wins when the two disagree by more than normal delay.
player:GetAttributeChangedSignal("Stamina"):Connect(function()
    local value=player:GetAttribute("Stamina")
    if type(value)=="number" and math.abs(value-stamina.value)>14 then stamina.value=value end
end)
player:GetAttributeChangedSignal("Winded"):Connect(function() stamina.winded=player:GetAttribute("Winded")==true end)
local function parts()
    local character=player.Character
    local human=character and character:FindFirstChildOfClass("Humanoid")
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if human and root and human.Health>0 then return human,root end
    return nil,nil
end
local function letGo(human,preserveMouse)
    if not holding then return end
    holding=false
    dot.Visible=false
    player:SetAttribute("ShiftLock",false)
    if not preserveMouse then
        Input.MouseBehavior=Enum.MouseBehavior.Default
        Input.MouseIconEnabled=true
    end
    if human then
        human.AutoRotate=true
    end
end
-- After the default camera has moved, face the character where the camera looks.
Run:BindToRenderStep("DuckShiftLock",Enum.RenderPriority.Camera.Value+1,function()
    local human,root=parts()
    local camera=workspace.CurrentCamera
    local menu=menuOpen()
    local custom=camera~=nil and camera.CameraType==Enum.CameraType.Custom
    if not locked or not human or not camera or busy() then
        -- Release our own pose once; a default camera can reassert its lock
        -- on later frames. While a real mouse menu is open, free the cursor
        -- without stealing right-drag, controller/touch or cinematic input.
        letGo(human,menu and rightDragging())
        if menu and custom and mouseInput() and not rightDragging() then
            if Input.MouseBehavior~=Enum.MouseBehavior.Default then Input.MouseBehavior=Enum.MouseBehavior.Default end
            if not Input.MouseIconEnabled then Input.MouseIconEnabled=true end
        end
        return
    end
    holding=true
    Input.MouseBehavior=Enum.MouseBehavior.LockCenter
    Input.MouseIconEnabled=false
    human.AutoRotate=false
    if not dot.Visible then player:SetAttribute("ShiftLock",true) end -- BodyMotion moves the camera aside
    dot.Visible=true
    local look=camera.CFrame.LookVector
    local flat=Vector3.new(look.X,0,look.Z)
    if flat.Magnitude>.05 then root.CFrame=CFrame.lookAt(root.Position,root.Position+flat) end
end)
script.Destroying:Connect(function()
    Run:UnbindFromRenderStep("DuckShiftLock")
    local human=parts()
    letGo(human,rightDragging())
end)
Run.Heartbeat:Connect(function(dt)
    local human,root=parts()
    local touch=Input.TouchEnabled and not Input.KeyboardEnabled
    runButton.Visible,lockButton.Visible=touch and not busy(),touch and not busy()
    if not human then
        toggled=false
        board.Enabled=false
        if sent then sent=false event:FireServer(false) end
        return
    end
    local moving=human.MoveDirection.Magnitude>.1
    stillFor=if moving then 0 else stillFor+dt
    if stamina.winded or stillFor>.4 then toggled=false end
    local wading=C.feet(root,human)<C.WaterLine
    local wants=(toggled or Input:IsKeyDown(Enum.KeyCode.LeftShift)) and not busy()
    if wants~=sent then
        sent=wants
        event:FireServer(wants)
    end
    local _,ducks=string.gsub(player:GetAttribute("Flock") or "","%d+","")
    local flat=root.Position
    local zone=player:GetAttribute("MapZone") or "starter"
    local home=C.onBank(flat.X,flat.Z)
    if M and zone~="starter" and M.Zones[zone] then
        local p=M.Zones[zone]
        home=(flat.X-p.x)^2+(flat.Z-p.z)^2<=C.Bank^2
            or (zone=="outer" and M.RescueCells.outerBank(flat.X,flat.Z))
    end
    local running=S.step(stamina,dt,wants and not wading,moving,ducks,home)
    -- Build up speed over a few steps instead of snapping to it. Slowing down stays instant.
    local goal=S.speed(stamina,wading,C.Wade)
    speed=if moving then speed+(goal-speed)*(1-math.exp(-dt*8)) else math.min(goal,11)
    human.WalkSpeed=math.min(speed,goal)
    -- Fatigue bar: mint, then gold, then red until recovered.
    local share=stamina.value/S.Max
    board.Adornee=root
    board.Enabled=share<.995
    fill.Size=UDim2.fromScale(1,math.max(.02,share))
    fill.BackgroundColor3=if stamina.winded then red elseif share<.35 then gold else mint
    runRing.Color=if stamina.winded then red elseif running then gold else mint
    lockRing.Color=if locked then gold else mint
    runButton.Text=if stamina.winded then "TIRED" else "RUN"
    -- A small widening of the view sells the speed. Off with Light effects.
    local camera=workspace.CurrentCamera
    if camera and camera.CameraType==Enum.CameraType.Custom then
        local target=if running and player:GetAttribute("LowFX")~=true then 77 else 70
        if zoomed or target~=70 then
            view+=(target-view)*(1-math.exp(-dt*7))
            zoomed=math.abs(view-70)>.1
            camera.FieldOfView=if zoomed then view else 70
        end
    end
end)
-- One reminder after the first rescue, worded for the device in hand.
local shown=false
player:GetAttributeChangedSignal("Saved"):Connect(function()
    if shown or (player:GetAttribute("Saved") or 0)<1 then return end
    shown=true
    local kind=lastInput()
    task.delay(2.5,function()
        tip.Text=if kind==Enum.UserInputType.Touch then "Tap RUN to sprint. Ducks tire you out!"
            elseif kind==Enum.UserInputType.Gamepad1 then "Click the left stick to sprint" else "Shift to sprint  Ã¢â‚¬Â¢  Ctrl for shift lock"
        tip.Visible=not UI.blocked(player,gui,false) and not UI.activity(gui)
        task.wait(6)
        tip.Visible=false
    end)
end)
print("[Ducks] Sprint ready")
