-- Pet collection and rescue skills. All purchases, rolls and gameplay effects are server authoritative.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Inputs=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Context=game:GetService("ContextActionService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local Dock=Rep:WaitForChild("Dock")
local Action=Dock:WaitForChild("PetAction")
local State=Dock:WaitForChild("PetState")
local Effects=Dock:WaitForChild("PetEffect")
local Shared=Rep:WaitForChild("Shared")
local Catalog=require(Shared:WaitForChild("PetCatalog"))
local Config=require(Shared:WaitForChild("Config"))
local Visuals=require(script.Parent:WaitForChild("PetVisuals"))
-- Original marine expedition visual system. One style, rarity accents used sparingly.
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("0A182A"),hex("142C43"),hex("F5F6F5"),hex("F3CC79"),hex("6DE9D9"),hex("FF777C")
local muted=hex("98ADC0")
local U=UDim2.fromOffset
local function make(parent,kind,props)
    local item=Instance.new(kind)
    for k,v in pairs(props) do item[k]=v end
    item.Parent=parent
    return item
end
local function rounded(item,r)
    make(item,"UICorner",{CornerRadius=UDim.new(0,r or 14)})
    return item
end
local function gradient(item,a,b,rotation)
    return make(item,"UIGradient",{Color=ColorSequence.new(a,b),Rotation=rotation or 90})
end
local function edge(item,c,transparency,thickness)
    return make(item,"UIStroke",{Color=c or muted,Transparency=transparency or .6,Thickness=thickness or 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function frame(parent,x,y,w,h,color,r)
    return rounded(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=color,BorderSizePixel=0}),r)
end
local function text(parent,x,y,w,h,str,size,color,left,font)
    return make(parent,"TextLabel",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=size,TextColor3=color or cream,BackgroundTransparency=1,TextWrapped=true,Font=font or Enum.Font.GothamBold,TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center})
end
local function ease(target,time,props,style)
    if player:GetAttribute("LowFX") then for k,v in pairs(props) do target[k]=v end; return end
    Tween:Create(target,TweenInfo.new(time,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function button(parent,x,y,w,h,str,bg)
    local b=rounded(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=14,TextColor3=ink,BackgroundColor3=bg or cream,BorderSizePixel=0,TextWrapped=true,Font=Enum.Font.GothamBold,Selectable=true,AutoButtonColor=false}),10)
    local g=gradient(b,Color3.new(1,1,1),hex("B4C9CF"),90)
    local st=edge(b,cream,.72)
    local scale=if parent:IsA("ScreenGui") then nil else make(b,"UIScale",{Scale=1})
    b.MouseEnter:Connect(function() if scale then ease(scale,.12,{Scale=1.025}) end; ease(st,.16,{Transparency=.25}) end)
    b.MouseLeave:Connect(function() if scale then ease(scale,.13,{Scale=1}) end; ease(st,.16,{Transparency=.72}) end)
    b.SelectionGained:Connect(function() ease(st,.12,{Transparency=0,Color=mint}) end)
    b.SelectionLost:Connect(function() ease(st,.12,{Transparency=.72,Color=cream}) end)
    b.MouseButton1Down:Connect(function() if scale then ease(scale,.075,{Scale=.95}) end end)
    b.MouseButton1Up:Connect(function() if scale then ease(scale,.14,{Scale=1},Enum.EasingStyle.Back) end end)
    return b
end
local function glass(parent,x,y,w,h)
    local p=frame(parent,x,y,w,h,mid,16)
    gradient(p,hex("203D57"),hex("0C1C30"),116)
    edge(p,hex("6699AE"),.5,1)
    return p
end
local function stripe(parent,x,y,w,h,c)
    return rounded(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=c,BorderSizePixel=0}),2)
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{Name="PetLookout",ResetOnSpawn=false,DisplayOrder=4,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local openBtn=button(gui,0,0,116,56,"EXPEDITION\nCOMPANIONS",gold)
openBtn.AnchorPoint=Vector2.new(1,0)
openBtn.Position=UDim2.new(1,-12,0,151)
local dockScale=make(openBtn,"UIScale",{Scale=1})
local skillDock=glass(gui,0,0,370,126)
skillDock.AnchorPoint=Vector2.new(.5,1)
skillDock.Position=UDim2.new(.5,0,1,-16)
local skillScale=make(skillDock,"UIScale",{Scale=1})
local skillAccent=stripe(skillDock,14,9,31,3,mint)
local skillName=text(skillDock,52,1,305,30,"",16,gold,true)
local skillHint=text(skillDock,14,34,342,30,"",13,cream,true,Enum.Font.GothamMedium)
local cast=button(skillDock,10,74,350,44,"SKILL",mint)
local undo=button(skillDock,157,74,83,44,"Undo",cream)
undo.Visible=false
local commit=button(skillDock,246,74,114,44,"Release",gold)
commit.Visible=false
local timerBar=frame(skillDock,12,67,346,4,hex("223B4F"),2)
local timerFill=frame(timerBar,0,0,346,4,mint,2)
timerBar.Visible=false
skillDock.Visible=false
local reticle=frame(gui,0,0,22,22,ink,11)
reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.Position=UDim2.fromScale(.5,.5)
reticle.BackgroundTransparency=.8
make(reticle,"UIStroke",{Color=mint,Thickness=1.5})
stripe(reticle,8,8,6,6,mint)
reticle.Visible=false
local dim=make(gui,"Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=hex("03111D"),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,Active=false})
local panel=glass(gui,0,0,500,562)
panel.AnchorPoint=Vector2.new(.5,.5)
panel.Position=UDim2.fromScale(.5,.5)
panel.Visible=false
local panelScale=make(panel,"UIScale",{Scale=1})
local accent=stripe(panel,22,18,37,3,gold)
local eyebrow=text(panel,22,25,376,19,"COLLECTION   /   HARBOR EXPEDITION",11,mint,true,Enum.Font.GothamMedium)
local headline=text(panel,22,42,385,36,"Companions",29,cream,true,Enum.Font.GothamBlack)
local close=button(panel,431,21,49,52,"CLOSE",cream)
local balancePlate=frame(panel,22,86,456,39,hex("091A27"),9)
edge(balancePlate,hex("617E89"),.73)
local balance=text(balancePlate,13,0,430,39,"Loading collection…",14,gold,true)
local eggsTab=button(panel,22,137,145,48,"01  /  EGGS",gold)
local collectionTab=button(panel,176,137,146,48,"02  /  COLLECTION",cream)
local previewTab=button(panel,331,137,147,48,"03  /  PREVIEW",cream)
previewTab.Visible=Run:IsStudio()
if not previewTab.Visible then eggsTab.Size=U(224,48); collectionTab.Position=U(255,137); collectionTab.Size=U(223,48) end
local sectionTitle=text(panel,22,193,456,25,"",13,muted,true,Enum.Font.GothamMedium)
local scroller=rounded(make(panel,"ScrollingFrame",{Position=U(16,224),Size=U(468,269),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=mint,CanvasSize=U(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y}),8)
local list=make(scroller,"UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
local grid=nil
make(scroller,"UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,7)})
local fx=button(panel,22,502,145,46,"Effects • Full",mint)
local mute=button(panel,176,502,146,46,"Audio • On",mint)
local unequip=button(panel,331,502,147,46,"Unequip",cream)
local notice=glass(gui,0,0,370,54)
notice.AnchorPoint=Vector2.new(.5,0)
notice.Position=UDim2.new(.5,0,0,187)
notice.Visible=false
stripe(notice,8,9,4,35,gold)
local noticeText=text(notice,20,2,344,50,"",14,gold,true)
local noticeScale=make(notice,"UIScale",{Scale=1})
local reveal=glass(gui,0,0,396,123)
reveal.AnchorPoint=Vector2.new(.5,0)
reveal.Position=UDim2.new(.5,0,0,177)
reveal.Visible=false
local revealScale=make(reveal,"UIScale",{Scale=1})
local revealStripe=stripe(reveal,13,13,4,96,gold)
local revealViewport=make(reveal,"ViewportFrame",{Position=U(20,14),Size=U(114,96),BackgroundTransparency=1})
local revealRarity=text(reveal,143,15,235,20,"",13,gold,true,Enum.Font.GothamBlack)
local revealName=text(reveal,143,37,238,41,"",20,cream,true,Enum.Font.GothamBlack)
local revealStatus=text(reveal,143,82,237,26,"",12,muted,true)
local revealCleanup=nil
local revealUntil=0
local pendingReveal=nil
local hatchSequence=0
local panelTarget=1
local skip=button(gui,0,0,180,49,"SKIP REVEAL",cream)
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-18)
skip.Visible=false
local skipScale=make(skip,"UIScale",{Scale=1})
local skipUntil=0
local messageUntil=0
local tab="Eggs"
local state={tokens=0,owned={},equipped="",cooldownUntil=0,phase="",expiresAt=0,marks={},preview=""}
local received=false
local lastSend=0
local eggButtons={}
local collectionButtons={}
local petIds={}
for id in pairs(Catalog.Pets) do table.insert(petIds,id) end
table.sort(petIds,function(a,b)
    local x,y=Catalog.Pets[a],Catalog.Pets[b]
    if x.rarity==y.rarity then return x.name<y.name end
    return tostring(x.rarity)<tostring(y.rarity)
end)
local chaseIds={"leviathan","jackal","moth","hydra"}
local function announce(str)
    if str and str~="" then
        noticeText.Text=str
        notice.Visible=true
        messageUntil=os.clock()+3.4
    end
end
local function send(action,...)
    local t=os.clock()
    if t-lastSend<.16 then return end
    lastSend=t
    Action:FireServer(action,...)
end
local function root()
    return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local lastMouseAim=nil
local function aim(usePrevious)
    local camera=workspace.CurrentCamera
    local r=root()
    if not camera then return if r then r.Position+r.CFrame.LookVector*24 else Vector3.zero end
    local last=Inputs:GetLastInputType()
    local ray
    if last==Enum.UserInputType.Keyboard or last==Enum.UserInputType.MouseMovement or last==Enum.UserInputType.MouseButton1 or last==Enum.UserInputType.MouseButton2 then
        local point=Inputs:GetMouseLocation()
        ray=camera:ScreenPointToRay(point.X, point.Y)
    else
        local size=camera.ViewportSize
        ray=camera:ViewportPointToRay(size.X*.5,size.Y*.5)
    end
    local origin=ray.Origin
    local direction=ray.Direction
    -- Aim at the harbor floor instead of trusting client hits against arbitrary geometry.
    local floor=9
    local t=if math.abs(direction.Y)>.025 then (floor-origin.Y)/direction.Y else -1
    local p=if usePrevious and lastMouseAim and (last==Enum.UserInputType.MouseButton1 or last==Enum.UserInputType.MouseMovement) then lastMouseAim else if t>0 and t<180 then origin+direction*t else origin+direction*42
    if r then
        local delta=Vector3.new(p.X-r.Position.X,0,p.Z-r.Position.Z)
        local reach=(Catalog.AimDistance or 30)-.35
        if delta.Magnitude>reach then delta=delta.Unit*reach end
        return Vector3.new(r.Position.X+delta.X,floor,r.Position.Z+delta.Z)
    end
    return p
end
local function activeId()
    if Run:IsStudio() and type(state.preview)=="string" and Catalog.Pets[state.preview] then return state.preview end
    return state.equipped
end
local function castSkill(commitNow,buttonPress)
    if skip.Visible or panel.Visible or not received then return end
    local pet=Catalog.Pets[activeId()]
    if not pet then return end
    if commitNow then
        if activeId()=="jackal" and state.phase~="" then send("Commit",aim(buttonPress)) end
    else
        if state.phase=="" and (state.cooldownUntil or 0)>workspace:GetServerTimeNow() then return end
        send("Skill",aim(buttonPress))
    end
end
cast.Activated:Connect(function() castSkill(false,true) end)
commit.Activated:Connect(function() castSkill(true,true) end)
local function undoRoute()
    if state.phase=="route" and not panel.Visible and not skip.Visible then send("Undo",aim()) end
end
undo.Activated:Connect(undoRoute)
local previewCleanups={}
local function row(height,order,accentColor)
    local r=glass(scroller,0,0,449,height)
    r.Size=UDim2.new(1,-5,0,height)
    r.LayoutOrder=order
    r.ClipsDescendants=true
    if accentColor then stripe(r,0,13,3,height-26,accentColor) end
    return r
end
local function mount(viewport,id,animated)
    if type(Visuals.mountPreview)=="function" then
        local success,cleanup=pcall(Visuals.mountPreview,viewport,id,animated)
        if success and type(cleanup)=="function" then table.insert(previewCleanups,cleanup) end
    end
end
local function clearRows()
    for _,cleanup in ipairs(previewCleanups) do cleanup() end
    table.clear(previewCleanups)
    for _,child in scroller:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
    eggButtons={}
    collectionButtons={}
end
local function percent(weight,total)
    local p=100*weight/math.max(1,total)
    if p<1 then return string.format("%.2f%%",p) end
    if p%1==0 then return string.format("%.0f%%",p) end
    return string.format("%.1f%%",p)
end
local function rarityColor(pet)
    if pet.rarity=="Mythic" then return hex("F5D690") elseif pet.rarity=="Rare" then return hex("7AC8FF") end
    return hex("A8CFBF")
end
local function eggArt(parent,egg,c)
    local inset=frame(parent,12,12,124,131,hex("081C2D"),12)
    edge(inset,c,.72)
    local view=make(inset,"ViewportFrame",{Position=U(0,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Ambient=hex("9CB6D4"),LightColor=hex("FFF2D2"),LightDirection=Vector3.new(-1,-1,-.8)})
    local world=make(view,"WorldModel",{})
    local camera=make(view,"Camera",{CFrame=CFrame.lookAt(Vector3.new(4,2.3,6),Vector3.new(0,.15,0)),FieldOfView=37})
    view.CurrentCamera=camera
    local function part(size,cf,color,shape,material)
        local p=make(world,"Part",{Size=size,CFrame=cf,Color=color,Shape=shape or Enum.PartType.Block,Material=material or Enum.Material.SmoothPlastic,Anchored=true,CanCollide=false})
        return p
    end
    part(Vector3.new(2,2.85,2),CFrame.new(0,.15,0)*CFrame.Angles(0,0,-.12),c:Lerp(ink,.28),Enum.PartType.Ball)
    part(Vector3.new(.35,2.3,.3),CFrame.new(-.46,.26,.82)*CFrame.Angles(0,0,-.12),c:Lerp(cream,.2),Enum.PartType.Ball,Enum.Material.Neon)
    for i=1,6 do
        local a=i*math.pi/3
        part(Vector3.new(.27,.34,.27),CFrame.new(math.cos(a)*.93,.08+math.sin(i)*.55,math.sin(a)*.93),c,Enum.PartType.Ball,Enum.Material.Neon)
    end
    part(Vector3.new(.16,3.3,3.3),CFrame.new(0,-1.49,0)*CFrame.Angles(0,0,math.pi/2),hex("1A3447"),Enum.PartType.Cylinder)
    return inset
end
local function requestHatch(egg)
    local r=root()
    if not r or (r.Position-egg.position).Magnitude>(Catalog.EggDistance or 18) then announce("Find this egg near the lighthouse."); return end
    if not received then announce("Opening your rescue ledger."); return end
    if state.tokens<egg.cost then announce("Earn tokens by bringing ducks back safely."); return end
    send("Hatch",egg.id)
end
local function refreshRows()
    clearRows()
    if grid then grid.Parent=nil end
    if tab=="Collection" then
        list.Parent=nil
        if not grid then grid=make(scroller,"UIGridLayout",{CellSize=U(215,232),CellPadding=U(10,10),SortOrder=Enum.SortOrder.LayoutOrder,FillDirectionMaxCells=2}) else grid.Parent=scroller end
    else
        list.Parent=scroller
    end
    if tab=="Eggs" then
        for i,egg in ipairs(Catalog.Eggs) do
            local color=if egg.id=="harbor" then gold else hex("BBAAFF")
            local card=row(204,i,color)
            eggArt(card,egg,color)
            local title=text(card,149,10,286,23,egg.name,19,cream,true,Enum.Font.GothamBlack)
            local sum=0
            for _,v in ipairs(egg.pool) do sum+=v.weight end
            text(card,150,36,281,15,"DROP TABLE                 BASE ODDS",10,muted,true,Enum.Font.GothamMedium)
            for n,v in ipairs(egg.pool) do
                local pet=Catalog.Pets[v.id]
                local y=55+(n-1)*19
                local c=if pet then rarityColor(pet) else cream
                if n%2==0 then local shade=frame(card,145,y,288,18,hex("0B2031"),4); shade.BackgroundTransparency=.38 end
                stripe(card,151,y+5,3,9,c)
                text(card,159,y,204,18,pet and pet.name or v.id,12,c,true,Enum.Font.GothamMedium)
                text(card,363,y,69,18,percent(v.weight,sum),12,c)
            end
            local b=button(card,12,149,124,45,"HATCH  /  "..egg.cost,color)
            local distance=text(card,150,170,282,24,"",12,muted,true,Enum.Font.GothamMedium)
            eggButtons[i]={button=b,distance=distance,egg=egg,accent=color}
            b.Activated:Connect(function() requestHatch(egg) end)
        end
    elseif tab=="Collection" then
        for i,id in ipairs(petIds) do
            local pet=Catalog.Pets[id]
            local count=(state.owned or {})[id] or 0
            local isEquipped=state.equipped==id
            local c=rarityColor(pet)
            local card=row(232,i)
            card.Size=U(215,232)
            if isEquipped then edge(card,mint,.08,2) end
            local well=frame(card,8,8,199,97,hex("081D2E"),9)
            gradient(well,hex("19354C"),hex("0A1828"),105)
            local view=make(well,"ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
            mount(view,id,false)
            if count==0 then
                local veil=frame(well,0,0,199,97,ink,9)
                veil.BackgroundTransparency=.58
            end
            local rarityTag=frame(card,12,12,105,19,hex("030D18"),5)
            text(rarityTag,0,0,105,19,string.upper(pet.rarity),11,c,true)
            if count>0 then
                local badge=frame(card,165,12,38,19,hex("07121F"),6)
                text(badge,0,0,38,19,"×"..count,11,cream)
            end
            stripe(card,13,110,26,3,c)
            text(card,12,118,190,34,pet.name,15,cream,true,Enum.Font.GothamBlack)
            text(card,12,150,190,20,tostring(pet.skill or "Companion"),11,muted,true,Enum.Font.GothamMedium)
            local b=button(card,10,174,195,50,if isEquipped then "EQUIPPED" elseif count>0 then "EQUIP" else "UNDISCOVERED",if isEquipped then mint elseif count>0 then cream else hex("284454"))
            if count<=0 then b.TextColor3=muted; b.Selectable=false end
            collectionButtons[id]=b
            b.Activated:Connect(function() if ((state.owned or {})[id] or 0)>0 then send("Equip",id) end end)
        end
    elseif tab=="Preview" and Run:IsStudio() then
        for i,id in ipairs(chaseIds) do
            local pet=Catalog.Pets[id]
            if pet then
                local card=row(100,i,rarityColor(pet))
                local view=make(card,"ViewportFrame",{Position=U(10,8),Size=U(100,84),BackgroundTransparency=1})
                mount(view,id,false)
                text(card,120,6,308,25,pet.name,16,cream,true,Enum.Font.GothamBlack)
                text(card,120,31,308,17,pet.skill,11,muted,true,Enum.Font.GothamMedium)
                local h=button(card,119,52,144,40,"PLAY HATCH",cream)
                local sk=button(card,271,52,159,40,"TRY SKILL",mint)
                h.Activated:Connect(function()
                    panel.Visible=false
                    player:SetAttribute("LocalPetPanelOpen",false)
                    dim.Visible=false
                    GuiService.SelectedObject=nil
                    clearRows()
                    send("Preview",id,"Hatch")
                end)
                sk.Activated:Connect(function()
                    panel.Visible=false
                    player:SetAttribute("LocalPetPanelOpen",false)
                    dim.Visible=false
                    GuiService.SelectedObject=nil
                    clearRows()
                    send("Preview",id,"Skill")
                    announce("Practice mode • use the same skill controls")
                end)
            end
        end
    end
end
local function setTab(value)
    tab=value
    eggsTab.BackgroundColor3=if tab=="Eggs" then gold else cream
    collectionTab.BackgroundColor3=if tab=="Collection" then gold else cream
    previewTab.BackgroundColor3=if tab=="Preview" then gold else cream
    sectionTitle.Text=if tab=="Eggs" then "Base odds shown  •  Guarantees count hatches from both eggs" elseif tab=="Collection" then "Equip one companion  /  Discover all eight species" else "Studio only  /  Cinematics and skill practice"
    scroller.CanvasPosition=Vector2.zero
    if panel.Visible then refreshRows() end
end
local function closePanel()
    panel.Visible=false
    player:SetAttribute("LocalPetPanelOpen",false)
    dim.Visible=false
    clearRows()
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
end
local function toggle(forceOpen)
    if skip.Visible then return end
    local show=if forceOpen~=nil then forceOpen else not panel.Visible
    if show then
        if not panel.Visible then
            dim.BackgroundTransparency=1
            dim.Visible=true
            panel.Visible=true
            player:SetAttribute("LocalPetPanelOpen",true)
            panelScale.Scale=panelTarget*.94
            panel.Position=UDim2.new(.5,0,.5,14)
            ease(dim,.18,{BackgroundTransparency=.44})
            ease(panelScale,.20,{Scale=panelTarget},Enum.EasingStyle.Quart)
            ease(panel,.20,{Position=UDim2.fromScale(.5,.5)},Enum.EasingStyle.Quart)
        end
        refreshRows()
        if Inputs.GamepadEnabled then GuiService.SelectedObject=close end
    else
        closePanel()
    end
end
player:SetAttribute("LocalPetPanelOpen",false)
player:GetAttributeChangedSignal("LocalRescueJournalOpen"):Connect(function()
    if panel.Visible and player:GetAttribute("LocalRescueJournalOpen") then closePanel() end
end)
openBtn.Activated:Connect(function() toggle() end)
close.Activated:Connect(function() toggle(false) end)
eggsTab.Activated:Connect(function() setTab("Eggs") end)
collectionTab.Activated:Connect(function() setTab("Collection") end)
previewTab.Activated:Connect(function() if Run:IsStudio() then setTab("Preview") end end)
task.spawn(function()
    local holder=workspace:WaitForChild("PetEggs",15)
    if not holder then return end
    for i,egg in ipairs(Catalog.Eggs) do
        local shell=holder:WaitForChild(egg.name,10)
        if shell and shell:IsA("BasePart") then
            local prompt=make(shell,"ProximityPrompt",{Name="InspectEggClient",ActionText="Inspect odds",ObjectText=egg.name.."  /  "..egg.cost.." tokens",MaxActivationDistance=15,RequiresLineOfSight=false,HoldDuration=0,KeyboardKeyCode=Enum.KeyCode.E,GamepadKeyCode=Enum.KeyCode.ButtonR3})
            -- Do not draw a duplicate floating plaque behind the focused prompt.
            local plaque=shell:FindFirstChild("Egg plaque")
            local function promptVisible(shown)
                if plaque and plaque:IsA("BillboardGui") then
                    plaque:SetAttribute("LocalPromptShown",shown)
                    plaque.Enabled=not (shown or plaque:GetAttribute("LocalHatching")==true)
                end
            end
            prompt.PromptShown:Connect(function() promptVisible(true) end)
            prompt.PromptHidden:Connect(function() promptVisible(false) end)
            prompt.Triggered:Connect(function()
                if skip.Visible then return end
                setTab("Eggs")
                toggle(true)
                if i>1 then task.defer(function() if panel.Visible and tab=="Eggs" then scroller.CanvasPosition=Vector2.new(0,214) end end) end
            end)
        end
    end
end)
unequip.Activated:Connect(function() send("Equip",""); Visuals.skip(); skip.Visible=false end)
fx.Activated:Connect(function() player:SetAttribute("LowFX",not player:GetAttribute("LowFX")) end)
mute.Activated:Connect(function() player:SetAttribute("PetMuted",not player:GetAttribute("PetMuted")); mute.Text=if player:GetAttribute("PetMuted") then "Audio • Off" else "Audio • On" end)
local function clearReveal()
    if revealCleanup then revealCleanup(); revealCleanup=nil end
    reveal.Visible=false
end
local function showReveal(id,preview)
    clearReveal()
    local pet=Catalog.Pets[id]
    if not pet then return end
    local c=rarityColor(pet)
    revealStripe.BackgroundColor3=c
    revealRarity.TextColor3=c
    revealRarity.Text=string.upper(pet.rarity).."   /   "..(if preview then "PREVIEW" else "DISCOVERED")
    revealName.Text=pet.name
    revealStatus.Text=if preview then "Studio preview • no collection change" else "Added to your collection"
    if type(Visuals.mountPreview)=="function" then
        local success,cleanup=pcall(Visuals.mountPreview,revealViewport,id,not player:GetAttribute("LowFX"))
        if success and type(cleanup)=="function" then revealCleanup=cleanup end
    end
    notice.Visible=false
    reveal.Visible=true
    reveal.Position=UDim2.new(.5,0,0,164)
    ease(reveal,.23,{Position=UDim2.new(.5,0,0,177)},Enum.EasingStyle.Quart)
    revealUntil=os.clock()+(if pet.rarity=="Mythic" then 3.1 else 1.65)
end
local function showPendingReveal()
    if pendingReveal then
        local p=pendingReveal
        pendingReveal=nil
        showReveal(p.id,p.preview)
    end
end
local function finishHatch()
    Visuals.skip()
    skip.Visible=false
    showPendingReveal()
end
skip.Activated:Connect(finishHatch)
local function inputAction(_,phase)
    if phase~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
    if Inputs:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
    if panel.Visible or skip.Visible then return Enum.ContextActionResult.Pass end
    if not Catalog.Pets[activeId()] then return Enum.ContextActionResult.Pass end
    castSkill(false)
    return Enum.ContextActionResult.Sink
end
Context:BindAction("PetCast",inputAction,false,Enum.KeyCode.Q,Enum.KeyCode.ButtonX)
Context:BindAction("PetRouteCommit",function(_,phase)
    if phase~=Enum.UserInputState.Begin or Inputs:GetFocusedTextBox() or activeId()~="jackal" or state.phase=="" or panel.Visible or skip.Visible then return Enum.ContextActionResult.Pass end
    castSkill(true)
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.R,Enum.KeyCode.ButtonR1)
Context:BindAction("PetUndoRoute",function(_,phase)
    if phase~=Enum.UserInputState.Begin or Inputs:GetFocusedTextBox() or state.phase~="route" or panel.Visible or skip.Visible then return Enum.ContextActionResult.Pass end
    undoRoute()
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.T,Enum.KeyCode.ButtonL2)
Inputs.InputBegan:Connect(function(input,processed)
    if processed or Inputs:GetFocusedTextBox() then return end
    if input.KeyCode==Enum.KeyCode.P or input.KeyCode==Enum.KeyCode.ButtonL1 then toggle() end
    if Run:IsStudio() and input.KeyCode==Enum.KeyCode.F8 then
        toggle(true); setTab("Preview")
    end
    if panel.Visible and (input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.F or input.KeyCode==Enum.KeyCode.ButtonY) then toggle(false) end
    if skip.Visible and input.KeyCode==Enum.KeyCode.ButtonB then finishHatch() end
end)
local function resize()
    local v=gui.AbsoluteSize
    -- Desktop full height; short mobile landscape switches to compact chrome, leaving
    -- a scrollable content area while avoiding tiny globally-shrunk buttons.
    local widthScale=math.clamp((v.X-18)/500,.44,1.12)
    local compact=v.Y<500
    local h=562
    if compact then
        panelTarget=math.min(widthScale,.94)
        h=math.min(562,math.max(356,math.floor((v.Y-18)/panelTarget)))
        panelTarget=math.min(panelTarget,(v.Y-18)/h)
        eyebrow.Visible=false
        accent.Visible=false
        headline.Position=U(22,10)
        headline.TextSize=24
        close.Position=U(431,8)
        balancePlate.Position=U(22,52)
        eggsTab.Position=U(22,99)
        collectionTab.Position=U(if previewTab.Visible then 176 else 255,99)
        previewTab.Position=U(331,99)
        sectionTitle.Visible=false
        scroller.Position=U(16,154)
        scroller.Size=U(468,h-218)
    else
        panelTarget=math.min(widthScale,(v.Y-18)/h)
        eyebrow.Visible=true
        accent.Visible=true
        headline.Position=U(22,42)
        headline.TextSize=29
        close.Position=U(431,21)
        balancePlate.Position=U(22,86)
        eggsTab.Position=U(22,137)
        collectionTab.Position=U(if previewTab.Visible then 176 else 255,137)
        previewTab.Position=U(331,137)
        sectionTitle.Visible=true
        scroller.Position=U(16,224)
        scroller.Size=U(468,h-293)
    end
    panel.Size=U(500,h)
    fx.Position=U(22,h-60)
    mute.Position=U(176,h-60)
    unequip.Position=U(331,h-60)
    panelScale.Scale=panelTarget
    local s=math.clamp(math.min((v.X-22)/396,if compact then .90 else v.Y/620),.56,1)
    dockScale.Scale,skillScale.Scale,noticeScale.Scale,skipScale.Scale,revealScale.Scale=s,s,s,s,s
end
resize()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function follow(plr)
    local id=plr:GetAttribute("EquippedPet")
    Visuals.follow(plr,if Catalog.Pets[id] then id else nil,player:GetAttribute("LowFX")==true)
end
local watchers={}
local function watch(plr)
    if watchers[plr] then return end
    watchers[plr]=plr:GetAttributeChangedSignal("EquippedPet"):Connect(function() follow(plr) end)
    follow(plr)
end
for _,plr in Players:GetPlayers() do watch(plr) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(plr)
    if watchers[plr] then watchers[plr]:Disconnect(); watchers[plr]=nil end
    Visuals.cleanup(plr)
end)
player:GetAttributeChangedSignal("LowFX"):Connect(function()
    fx.Text=if player:GetAttribute("LowFX") then "Effects • Light" else "Effects • Full"
    for _,plr in Players:GetPlayers() do follow(plr) end
end)
player.CharacterRemoving:Connect(function() pendingReveal=nil; clearReveal(); finishHatch(); toggle(false) end)
local function updateState(new)
    if type(new)~="table" then return end
    local old=state
    state=new
    received=true
    if panel.Visible and tab=="Collection" then
        local changed=new.equipped~=old.equipped
        for _,id in ipairs(petIds) do if ((new.owned or {})[id] or 0)~=((old.owned or {})[id] or 0) then changed=true; break end end
        if changed then
            local scroll=scroller.CanvasPosition
            refreshRows()
            scroller.CanvasPosition=scroll
        end
    end
    if new.message and new.message~=old.message then announce(new.message) end
    if new.equipped~=old.equipped and new.equipped=="" then finishHatch() end
    -- Always visible, also on phones where the section title is hidden.
    balance.Text=string.format("%d TOKENS   /   Rare within %d   /   Mythic within %d",state.tokens or 0,
        Catalog.Guarantee.rare-(state.dryRare or 0),Catalog.Guarantee.chase-(state.dryChase or 0))
end
State.OnClientEvent:Connect(updateState)
Effects.OnClientEvent:Connect(function(event,owner,id,position,extra)
    if not Catalog.Pets[id] or typeof(position)~="Vector3" then return end
    if event=="SkillCancel" then Visuals.cancelSkill(owner); return end
    local reduced=player:GetAttribute("LowFX")==true
    local mine=owner==player
    local r=root()
    if not mine and (not r or (position-r.Position).Magnitude>140) then return end
    if event=="Hatch" then
        if mine then
            closePanel()
            clearReveal()
            local preview=type(extra)=="table" and extra.preview==true
            hatchSequence+=1
            pendingReveal={id=id,preview=preview}
        end
        local _,duration=Visuals.hatch(id,position,reduced,mine,owner)
        if mine then
            local seconds=if type(duration)=="number" then duration else (if reduced or Catalog.Pets[id].rarity~="Mythic" then .75 else 3.6)
            skip.Visible=seconds>.3
            skipUntil=os.clock()+seconds+.15
            local seq=hatchSequence
            task.delay(math.max(0,seconds*.72),function()
                if seq==hatchSequence then showPendingReveal() end
            end)
        end
    elseif event=="SkillStart" or event=="SkillMark" or event=="SkillRelease" or event=="SkillExpire" then
        extra=if type(extra)=="table" then extra else {}
        Visuals.skill(id,event,position,extra.aim,extra.points,owner)
    end
end)
local detail={
    leviathan={"Place gravity well","Release on the orbit ring • timeout pulls inward"},
    jackal={"Start route","Aim and add marks • release route with R"},
    moth={"Raise sanctuary","Keep shelter or aim to spend charged panes"},
    hydra={"Record rescue route","Move through pickups • release to replay"},
}
local function render()
    local t=os.clock()
    local server=workspace:GetServerTimeNow()
    if t>=messageUntil then notice.Visible=false end
    if reveal.Visible and t>=revealUntil then clearReveal() end
    if skip.Visible and t>=skipUntil then finishHatch() end
    openBtn.Text=if received then "COMPANIONS\n"..(state.tokens or 0).." TOKENS" else "COMPANIONS"
    local r=root()
    local inputType=Inputs:GetLastInputType()
    if r and (inputType==Enum.UserInputType.MouseMovement or inputType==Enum.UserInputType.Keyboard) and not panel.Visible and not skip.Visible then
        local pos=Inputs:GetMouseLocation()
        local over=false
        for _,obj in player.PlayerGui:GetGuiObjectsAtPosition(pos.X,pos.Y) do
            if obj:IsDescendantOf(gui) and (obj:IsDescendantOf(skillDock) or obj:IsDescendantOf(openBtn)) then over=true; break end
        end
        if not over then lastMouseAim=aim(false) end
    end
    -- Let the rescue game's existing danger warning take priority over this panel.
    local epoch=Dock:GetAttribute("Epoch")
    if panel.Visible and r and type(epoch)=="number" then
        local lane,along=Config.locate(r.Position.X,r.Position.Z)
        local dist=Config.wave(workspace:GetServerTimeNow()-epoch,lane)
        local dir=Config.Lanes[lane]
        local v=r.AssemblyLinearVelocity
        local impact=Config.contact(dist,along,v.X*dir.x+v.Z*dir.z)
        if impact and impact<1.45 then toggle(false); announce("Wave ahead • jump!") end
    end
    for _,item in ipairs(eggButtons) do
        local d=if r then math.floor((r.Position-item.egg.position).Magnitude+.5) else 999
        item.distance.Text=if d<=(Catalog.EggDistance or 18) then "At egg • "..item.egg.cost.." tokens" else d.." studs away\nNear lighthouse"
        local afford=(state.tokens or 0)>=item.egg.cost and d<=(Catalog.EggDistance or 18)
        item.button.BackgroundColor3=if afford then item.accent else hex("334D60")
        item.button.TextColor3=if afford then ink else cream
    end
    local id=activeId()
    local pet=Catalog.Pets[id]
    skillDock.Visible=not panel.Visible and not skip.Visible and pet~=nil
    local fighting=state.phase and state.phase~=""
    local input=Inputs:GetLastInputType()
    local controller=input.Name:find("Gamepad")~=nil
    local touch=input==Enum.UserInputType.Touch
    reticle.Visible=skillDock.Visible and (controller or touch)
    if not pet then return end
    skillAccent.BackgroundColor3=rarityColor(pet)
    skillName.Text=(if state.preview==id then "PRACTICE · " else "")..tostring(pet.skill or "Skill")
    local key=if controller then "X" elseif touch then "Tap" else "Q"
    local cool=math.max(0,(state.cooldownUntil or 0)-server)
    local markMode=fighting and id=="jackal"
    commit.Visible=markMode
    undo.Visible=markMode
    cast.Size=if markMode then U(138,44) else U(350,44)
    timerBar.Visible=fighting
    cast.BackgroundColor3=if cool>0 and not fighting then cream else mint
    local instructions=detail[id]
    if fighting then
        local left=math.max(0,(state.expiresAt or server)-server)
        local duration=({orbit=Catalog.Budgets.orbitTime,route=Catalog.Budgets.routeTime,shelter=Catalog.Budgets.shelterTime,record=Catalog.Budgets.recordTime})[state.phase] or 1
        local progress=math.clamp(1-left/duration,0,1)
        timerFill.Size=U(math.floor(progress*346),4)
        local sweet=id=="leviathan" and math.abs(duration-left-2.8)<=.65
        timerFill.BackgroundColor3=if sweet then gold else mint
        local explanation=if sweet then "PERFECT RELEASE NOW!" elseif id=="moth" and type(state.charge)=="number" then "Glass charge "..state.charge.."/3 • aim to spend" elseif instructions then instructions[2] else "Aim to release"
        skillHint.Text=string.format("%.1fs • %s",left,explanation)
        cast.Text=if markMode then "MARK "..#(state.marks or {}).." • "..key else "RELEASE • "..key
        commit.Text="Release • "..(if controller then "RB" elseif touch then "Tap" else "R")
        undo.Text=if controller then "Undo LT" elseif touch then "Undo" else "Undo T"
    elseif cool>0 then
        skillHint.Text="Recharging • "..string.format("%.1fs",cool)
        cast.Text=string.format("Ready in %.1fs",cool)
    else
        skillHint.Text=if instructions then instructions[1].." • Aim first" else "Aim to use companion skill"
        cast.Text="SKILL • "..key
    end
end
setTab("Eggs")
task.spawn(function()
    while gui.Parent do
        render()
        if not received then Action:FireServer("State") end
        task.wait(if received then .08 else 1)
    end
end)
print("[Ducks] Pet collection ready • P / LB opens, Q / X casts, R / RB releases Jackal, T / LT undoes mark, F8 Studio preview")