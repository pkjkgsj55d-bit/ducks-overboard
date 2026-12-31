-- Pet collection and rescue skills. All purchases, rolls and gameplay effects are server authoritative.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Inputs=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Context=game:GetService("ContextActionService")
local player=Players.LocalPlayer
local Dock=Rep:WaitForChild("Dock")
local Action=Dock:WaitForChild("PetAction")
local State=Dock:WaitForChild("PetState")
local Effects=Dock:WaitForChild("PetEffect")
local Shared=Rep:WaitForChild("Shared")
local Catalog=require(Shared:WaitForChild("PetCatalog"))
local Config=require(Shared:WaitForChild("Config"))
local Visuals=require(script.Parent:WaitForChild("PetVisuals"))
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("10334B"),hex("20526A"),hex("FFF8E4"),hex("FFD045"),hex("63EDD3"),hex("FF795E")
local U=UDim2.fromOffset
local function make(parent,kind,props)
    local item=Instance.new(kind)
    for k,v in pairs(props) do item[k]=v end
    item.Parent=parent
    return item
end
local function rounded(item,r)
    make(item,"UICorner",{CornerRadius=UDim.new(0,r or 12)})
    return item
end
local function frame(parent,x,y,w,h,color)
    return rounded(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=color,BorderSizePixel=0}))
end
local function text(parent,x,y,w,h,str,size,color,left)
    return make(parent,"TextLabel",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=size,TextColor3=color or cream,BackgroundTransparency=1,TextWrapped=true,Font=Enum.Font.GothamBold,TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center})
end
local function button(parent,x,y,w,h,str,bg)
    return rounded(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=15,TextColor3=ink,BackgroundColor3=bg or cream,TextWrapped=true,Font=Enum.Font.GothamBold,Selectable=true}))
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{Name="PetLookout",ResetOnSpawn=false,DisplayOrder=4,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local openBtn=button(gui,0,0,100,48,"PET EGGS",gold)
openBtn.AnchorPoint=Vector2.new(1,0)
openBtn.Position=UDim2.new(1,-12,0,151)
local dockScale=make(openBtn,"UIScale",{Scale=1})
local skillDock=frame(gui,0,0,330,102,ink)
skillDock.AnchorPoint=Vector2.new(.5,1)
skillDock.Position=UDim2.new(.5,0,1,-18)
local skillScale=make(skillDock,"UIScale",{Scale=1})
local skillName=text(skillDock,10,4,310,24,"",16,gold)
local skillHint=text(skillDock,12,27,306,25,"",12,mint)
local cast=button(skillDock,8,56,314,39,"SKILL",mint)
local undo=button(skillDock,143,56,72,39,"Undo",cream)
undo.Visible=false
local commit=button(skillDock,222,56,100,39,"Release",gold)
commit.Visible=false
local timerBar=frame(skillDock,8,51,314,3,mid)
local timerFill=frame(timerBar,0,0,314,3,mint)
timerBar.Visible=false
skillDock.Visible=false
local reticle=frame(gui,0,0,18,18,ink)
reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.Position=UDim2.fromScale(.5,.5)
reticle.BackgroundTransparency=.66
make(reticle,"UIStroke",{Color=mint,Thickness=2})
reticle.Visible=false
local panel=frame(gui,0,0,460,480,ink)
panel.AnchorPoint=Vector2.new(.5,.5)
panel.Position=UDim2.fromScale(.5,.5)
panel.Visible=false
local panelScale=make(panel,"UIScale",{Scale=1})
text(panel,18,10,314,34,"HARBOR COMPANIONS",22,gold,true)
local close=button(panel,380,10,65,37,"Back",cream)
local balance=text(panel,18,48,424,24,"Loading collection...",15,mint,true)
local eggsTab=button(panel,16,82,136,38,"Eggs",gold)
local collectionTab=button(panel,162,82,136,38,"Collection",cream)
local previewTab=button(panel,308,82,136,38,"Preview",cream)
previewTab.Visible=Run:IsStudio()
local scroller=rounded(make(panel,"ScrollingFrame",{Position=U(12,130),Size=U(436,284),BackgroundColor3=mid,BorderSizePixel=0,ScrollBarThickness=7,ScrollBarImageColor3=mint,CanvasSize=U(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y}))
local list=make(scroller,"UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
make(scroller,"UIPadding",{PaddingTop=UDim.new(0,7),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
local fx=button(panel,16,427,138,38,"Full effects",mint)
local mute=button(panel,162,427,130,38,"Sound on",mint)
local unequip=button(panel,300,427,144,38,"Unequip",cream)
local notice=frame(gui,0,0,360,43,gold)
notice.AnchorPoint=Vector2.new(.5,0)
notice.Position=UDim2.new(.5,0,0,188)
notice.Visible=false
local noticeText=text(notice,5,0,350,43,"",14,ink)
local noticeScale=make(notice,"UIScale",{Scale=1})
local skip=button(gui,0,0,160,46,"SKIP HATCH",cream)
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-20)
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
local function row(height,order)
    return rounded(make(scroller,"Frame",{Size=UDim2.new(1,-5,0,height),BackgroundColor3=ink,BorderSizePixel=0,LayoutOrder=order}))
end
local function clearRows()
    for _,child in scroller:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
    eggButtons={}
    collectionButtons={}
end
local function percent(weight,total)
    local p=100*weight/math.max(1,total)
    if p<1 then return string.format("%.2f%%",p) end
    if p%1==0 then return string.format("%.0f%%",p) end
    return string.format("%.1f%%",p)
end
local function odds(entry)
    local total=0
    for _,v in ipairs(entry.pool) do total+=v.weight end
    local result={}
    for _,v in ipairs(entry.pool) do
        local pet=Catalog.Pets[v.id]
        table.insert(result,(pet and pet.name or v.id).."  "..percent(v.weight,total))
    end
    return table.concat(result,"\n")
end
local function refreshRows()
    clearRows()
    if tab=="Eggs" then
        for i,egg in ipairs(Catalog.Eggs) do
            local height=math.max(112,48+#egg.pool*19)
            local card=row(height,i)
            text(card,10,5,266,24,egg.name,17,gold,true)
            text(card,10,31,264,height-34,odds(egg),13,cream,true)
            local b=button(card,274,10,128,44,"Hatch • "..egg.cost,mint)
            local distance=text(card,274,57,128,44,"",12,cream)
            eggButtons[i]={button=b,distance=distance,egg=egg}
            b.Activated:Connect(function()
                local r=root()
                if not r or (r.Position-egg.position).Magnitude>(Catalog.EggDistance or 18) then announce("Walk to this egg by the lighthouse first."); return end
                if not received then announce("Your collection is loading."); return end
                if state.tokens<egg.cost then announce("Earn more pet tokens by rescuing ducks."); return end
                send("Hatch",egg.id)
            end)
        end
    elseif tab=="Collection" then
        for i,id in ipairs(petIds) do
            local pet=Catalog.Pets[id]
            local card=row(77,i)
            local accent=frame(card,9,13,12,51,if typeof(pet.color)=="Color3" then pet.color else gold)
            local count=(state.owned or {})[id] or 0
            local title=text(card,29,6,244,24,pet.name,15,if count>0 then cream else mint,true)
            text(card,29,33,238,37,tostring(pet.rarity).."   |   "..tostring(pet.skill or "Companion"),12,cream,true)
            local b=button(card,275,20,126,37,if state.equipped==id then "Equipped" elseif count>0 then "Equip ×"..count else "Not owned",if state.equipped==id then gold elseif count>0 then mint else mid)
            if count<=0 then b.TextColor3=cream; b.Selectable=false end
            collectionButtons[id]=b
            b.Activated:Connect(function() if ((state.owned or {})[id] or 0)>0 then send("Equip",id) end end)
        end
    elseif tab=="Preview" and Run:IsStudio() then
        for i,id in ipairs(chaseIds) do
            local pet=Catalog.Pets[id]
            if pet then
                local card=row(76,i)
                text(card,12,6,391,23,pet.name,17,gold,true)
                local h=button(card,11,35,188,33,"Play Hatch",cream)
                local s=button(card,211,35,190,33,"Try Skill",mint)
                h.Activated:Connect(function()
                    panel.Visible=false
                    GuiService.SelectedObject=nil
                    send("Preview",id,"Hatch")
                end)
                s.Activated:Connect(function()
                    panel.Visible=false
                    GuiService.SelectedObject=nil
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
    scroller.CanvasPosition=Vector2.zero
    refreshRows()
end
local function toggle(forceOpen)
    if skip.Visible then return end
    panel.Visible=if forceOpen~=nil then forceOpen else not panel.Visible
    if panel.Visible then
        refreshRows()
        if Inputs.GamepadEnabled then GuiService.SelectedObject=close end
    else
        if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
    end
end
openBtn.Activated:Connect(function() toggle() end)
close.Activated:Connect(function() toggle(false) end)
eggsTab.Activated:Connect(function() setTab("Eggs") end)
collectionTab.Activated:Connect(function() setTab("Collection") end)
previewTab.Activated:Connect(function() if Run:IsStudio() then setTab("Preview") end end)
unequip.Activated:Connect(function() send("Equip",""); Visuals.skip(); skip.Visible=false end)
fx.Activated:Connect(function() player:SetAttribute("LowFX",not player:GetAttribute("LowFX")) end)
mute.Activated:Connect(function() player:SetAttribute("PetMuted",not player:GetAttribute("PetMuted")); mute.Text=if player:GetAttribute("PetMuted") then "Sound off" else "Sound on" end)
local function finishHatch()
    Visuals.skip()
    skip.Visible=false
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
    panelScale.Scale=math.clamp(math.min((v.X-16)/460,(v.Y-16)/480),.45,1.05)
    local s=math.clamp(math.min((v.X-24)/360,v.Y/620),.65,1)
    dockScale.Scale,skillScale.Scale,noticeScale.Scale,skipScale.Scale=s,s,s,s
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
    fx.Text=if player:GetAttribute("LowFX") then "Light effects" else "Full effects"
    for _,plr in Players:GetPlayers() do follow(plr) end
end)
player.CharacterRemoving:Connect(function() finishHatch(); toggle(false) end)
local function updateState(new)
    if type(new)~="table" then return end
    local old=state
    state=new
    received=true
    if panel.Visible and tab=="Collection" then refreshRows() end
    if new.message and new.message~=old.message then announce(new.message) end
    if new.equipped~=old.equipped and new.equipped=="" then finishHatch() end
    balance.Text=string.format("%d pet tokens   •   Rescue ducks to earn more",state.tokens or 0)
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
            panel.Visible=false
            GuiService.SelectedObject=nil
            local preview=type(extra)=="table" and extra.preview==true
            announce(if preview then "Preview • "..Catalog.Pets[id].name else Catalog.Pets[id].name.." joined your collection!")
        end
        local _,duration=Visuals.hatch(id,position,reduced,mine,owner)
        if mine then
            local seconds=if type(duration)=="number" then duration else (if reduced or Catalog.Pets[id].rarity~="Mythic" then 1.15 else 3.6)
            skip.Visible=seconds>.3
            skipUntil=os.clock()+seconds+.15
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
    if skip.Visible and t>=skipUntil then finishHatch() end
    openBtn.Text=if received then "PETS\n"..(state.tokens or 0).." tokens" else "PET EGGS"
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
        item.button.BackgroundColor3=if afford then mint else cream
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
    skillName.Text=(if state.preview==id then "PRACTICE • " else "")..pet.name.." • "..tostring(pet.skill or "Skill")
    local key=if controller then "X" elseif touch then "Tap" else "Q"
    local cool=math.max(0,(state.cooldownUntil or 0)-server)
    local markMode=fighting and id=="jackal"
    commit.Visible=markMode
    undo.Visible=markMode
    cast.Size=if markMode then U(128,39) else U(314,39)
    timerBar.Visible=fighting
    cast.BackgroundColor3=if cool>0 and not fighting then cream else mint
    local instructions=detail[id]
    if fighting then
        local left=math.max(0,(state.expiresAt or server)-server)
        local duration=({orbit=Catalog.Budgets.orbitTime,route=Catalog.Budgets.routeTime,shelter=Catalog.Budgets.shelterTime,record=Catalog.Budgets.recordTime})[state.phase] or 1
        local progress=math.clamp(1-left/duration,0,1)
        timerFill.Size=U(math.floor(progress*314),3)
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
