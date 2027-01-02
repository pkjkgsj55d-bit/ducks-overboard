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
local CarryCredit=require(Shared:WaitForChild("CarryCapacity"))
local Config=require(Shared:WaitForChild("Config"))
local hasHub,Hub=pcall(function() return require(Shared.MapExpansionPolicy) end)
local Visuals=require(script.Parent:WaitForChild("PetVisuals"))
local Art=require(script.Parent:WaitForChild("PetUiArt"))
local Policy=require(script.Parent:WaitForChild("PetUiPolicy"))
local Rail=require(script.Parent:WaitForChild("HarborRail"))
local Inventory=require(script.Parent:WaitForChild("PetUiInventory"))
local function creditLabel(id,tier,compact)
    local bps=type(CarryCredit.speciesBps)=="function" and CarryCredit.speciesBps(id,tier or "Normal")
    return Inventory.creditLabel(bps,compact)
end
local Weather=require(Shared:WaitForChild("WorldEvents"))
local Expedition=require(script.Parent:WaitForChild("ExpeditionUi"))
local Shop=require(script.Parent:WaitForChild("ExpeditionShopUi"))
local Route=require(script.Parent:WaitForChild("ExpeditionRouteUi"))
local EggPrompts=require(script.Parent:WaitForChild("PetEggPromptLifecycle"))
local stopped=false
local connections={}
local function listen(signal,callback)
    local c=signal:Connect(function(...) if not stopped then callback(...) end end)
    table.insert(connections,c)
    return c
end
-- Original harbor cartoon theme. Bright surfaces, dark stroke and foam caps;
-- retain existing rarity/state colors and native action hitboxes.
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("091722"),hex("153442"),hex("FFF4D7"),hex("EBC27A"),hex("8CE8DA"),hex("FF8E81")
local muted=hex("B1C7C9")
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
    local heading=(font==Enum.Font.FredokaOne or size>=18)
    return make(parent,"TextLabel",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=size,TextColor3=color or cream,BackgroundTransparency=1,TextWrapped=true,
        Font=font or Enum.Font.GothamBold,TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if heading then .16 else 1,
        TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center})
end
local activeTweens=setmetatable({},{__mode="k"})
local function ease(target,time,props,style)
    if stopped then return end
    local previous=activeTweens[target]
    if previous then activeTweens[target]=nil; previous.tween:Cancel() end
    if player:GetAttribute("LowFX") then for k,v in pairs(props) do target[k]=v end; return end
    local tween=Tween:Create(target,TweenInfo.new(time,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
    local record={tween=tween,props=props}
    activeTweens[target]=record
    tween.Completed:Connect(function() if activeTweens[target]==record then activeTweens[target]=nil end end)
    tween:Play()
end
local function button(parent,x,y,w,h,str,bg)
    -- The root launchers are decorated separately by the frozen HarborRail.
    local launcher=parent:IsA("ScreenGui") and (str=="COMPANIONS" or str=="SHOP")
    local b=rounded(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=14,TextColor3=if launcher then ink else cream,BackgroundColor3=bg or cream,BorderSizePixel=0,TextWrapped=true,Font=Enum.Font.FredokaOne,Selectable=true,AutoButtonColor=false,
        TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if launcher then 1 else 0}),10)
    if launcher then gradient(b,Color3.new(1,1,1),hex("B4C0B9"),105);edge(b,hex("FFE6AD"),.54,1) else
        local bevel=Rail.rim(b,Rail.Palette.ink,2.5);bevel.Name="HarborButtonRim";bevel.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        -- Tint only the decorative child, never the direct white action text.
        local gloss=Rail.shape(b,.08,.06,.84,.10,"FFFFFF",.5);gloss.Name="HarborGloss";gloss.BackgroundTransparency=.42
        Rail.gradient(gloss,"FFFFFF","B8C8DF",90)
    end
    local st=edge(b,cream,.72,1.25)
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
    -- White base avoids multiplying a colored gradient by a dark RGB panel.
    local p=frame(parent,x,y,w,h,Color3.new(1,1,1),16)
    Rail.gradient(p,"377A97","143047",112)
    local rim=Rail.rim(p,Rail.Palette.ink,2.8);rim.Name="HarborSurfaceRim"
    edge(p,hex(Rail.Palette.spray),.42,1)
    return p
end
local function stripe(parent,x,y,w,h,c)
    return rounded(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=c,BorderSizePixel=0}),2)
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{Name="PetLookout",ResetOnSpawn=false,DisplayOrder=4,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local openBtn=button(gui,0,0,132,56,"COMPANIONS",gold)
openBtn.AnchorPoint=Vector2.new(1,0)
openBtn.Position=UDim2.new(1,-12,0,151)
local dockScale=make(openBtn,"UIScale",{Scale=1})
openBtn.Name="HarborPetsButton"
local shopBtn=button(gui,0,0,76,46,"SHOP",gold);shopBtn.Name="HarborShopButton"
local petRail,shopRail=Rail.decorate(openBtn,"pets",player),Rail.decorate(shopBtn,"shop",player)
Rail.label(petRail,"Pets");Rail.label(shopRail,"Shop")
local skillDock=glass(gui,0,0,370,126);skillDock.Name="OuterPetSkillDock"
local passive=require(script.Parent:WaitForChild("PetPassiveHud")).new(skillDock,player,Catalog.Pets,frame,text)
do local ok,value=pcall(function() return require(Shared.Main1HazardRules) end);if ok then passive.outerHazard=value end end
skillDock.AnchorPoint=Vector2.new(.5,1)
skillDock.Position=UDim2.new(.5,0,1,-16)
local skillScale=make(skillDock,"UIScale",{Scale=1})
local skillAccent=stripe(skillDock,14,9,31,3,mint)
local skillName=text(skillDock,52,1,305,30,"",16,gold,true)
local skillHint=text(skillDock,14,34,342,30,"",13,cream,true,Enum.Font.GothamMedium)
local cast=button(skillDock,10,74,350,44,"SKILL",mint);cast.Name="OuterPetSkillCast"
local coolProgress=make(cast,"Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,-3),Size=UDim2.new(1,0,0,3),BackgroundColor3=gold,BorderSizePixel=0,Visible=false})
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
local panel=glass(gui,0,0,680,562)
Art.forge(panel,gold)
panel.AnchorPoint=Vector2.new(.5,.5)
panel.Position=UDim2.fromScale(.5,.5)
panel.Visible=false
local panelScale=make(panel,"UIScale",{Scale=1})
local accent=stripe(panel,22,18,37,2,gold)
Art.corner(panel,9,9,gold,false)
-- The right rim is drawn by the responsive panel stroke; no fixed-width ornament.
local eyebrow=text(panel,22,25,376,19,"CAPTAIN’S CABINET   /   COMPANIONS",11,mint,true,Enum.Font.GothamMedium)
local headline=text(panel,22,42,385,36,"Companions",29,cream,true,Enum.Font.FredokaOne)
headline.Name="PanelTitle"
local close=button(panel,431,21,49,52,"CLOSE",cream);close.Modal=true
local balancePlate=frame(panel,22,86,456,39,hex("081622"),9)
Art.bearing(balancePlate,8,7,24,gold)
edge(balancePlate,gold,.66)
local balance=text(balancePlate,39,0,411,39,"Loading archive…",13,gold,true)
local eggsTab=button(panel,22,137,145,48,"EGGS",gold)
do
    local limited=button(panel,0,0,80,44,"LIMITED",hex("AB183A"))
    limited.Name="LimitedEggTab"
    limited.Visible=Catalog.eggActive(Catalog.LimitedEgg,workspace:GetServerTimeNow())
end
local collectionTab=button(panel,176,137,146,48,"PETS",cream)
local teamTab=button(panel,331,137,147,48,"TEAM",cream)
teamTab.Visible=false
local expeditionTab=button(panel,331,137,147,48,"VOYAGE",cream)
expeditionTab.Name="ExpeditionTab"
expeditionTab.Visible=false
local previewTab=button(panel,331,137,147,48,"LAB",cream)
previewTab.Visible=Run:IsStudio()
if not previewTab.Visible then eggsTab.Size=U(224,48); collectionTab.Position=U(255,137); collectionTab.Size=U(223,48) end
local sectionTitle=text(panel,22,193,456,28,"",13,cream,true,Enum.Font.GothamMedium)
local scroller=rounded(make(panel,"ScrollingFrame",{Position=U(16,224),Size=U(468,269),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=mint,CanvasSize=U(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y}),8)
local list=make(scroller,"UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
local grid=nil
make(scroller,"UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,7)})
local collectionRoot=make(panel,"Frame",{Name="CompanionCollection",BackgroundTransparency=1,BorderSizePixel=0,Visible=false})
local settings=button(panel,22,502,105,44,"SETTINGS",hex("D6E3DB"))
local fx=button(panel,135,502,105,44,"FX Full",mint)
local mute=button(panel,248,502,105,44,"Audio On",mint)
local unequip=button(panel,361,502,117,44,"Unequip",cream)
local settingsOpen=false
local function setSettings(show)
    settingsOpen=show
    settings.Text=if show then "HIDE" else "SETTINGS"
    fx.Visible, mute.Visible, unequip.Visible=show,show,show
end
settings.Activated:Connect(function() setSettings(not settingsOpen) end)
setSettings(false)
local confirmFrame=glass(panel,0,0,420,172)
confirmFrame.Name="FusionConfirm"
confirmFrame.AnchorPoint=Vector2.new(.5,.5)
confirmFrame.Position=UDim2.fromScale(.5,.5)
confirmFrame.ZIndex=20
confirmFrame.Active=true
confirmFrame.Visible=false
Art.forge(confirmFrame,gold)
local confirmTitle=text(confirmFrame,14,12,392,29,"Fuse matching copies?",20,cream,true,Enum.Font.FredokaOne)
local confirmText=text(confirmFrame,14,42,392,68,"",13,cream,true,Enum.Font.GothamMedium)
local confirmYes=button(confirmFrame,14,116,190,44,"FUSE 3 → 1",gold)
local confirmNo=button(confirmFrame,216,116,190,44,"CANCEL",cream)
local notice=glass(gui,0,0,370,54)
notice.AnchorPoint=Vector2.new(.5,0)
notice.Position=UDim2.new(.5,0,0,187)
notice.Visible=false
stripe(notice,8,9,4,35,gold)
local noticeText=text(notice,20,2,344,50,"",14,gold,true)
local noticeScale=make(notice,"UIScale",{Scale=1})
local reveal=glass(gui,0,0,520,250)
Art.forge(reveal,gold)
reveal.AnchorPoint=Vector2.new(.5,.5)
reveal.Position=UDim2.fromScale(.5,.5)
reveal.Visible=false
local revealScale=make(reveal,"UIScale",{Scale=1})
local revealStripe=stripe(reveal,10,16,3,218,gold)
local revealWell=frame(reveal,20,16,216,218,ink,10)
Art.petPortrait(revealWell,216,218,gold,hex("294A66"),"Mythic",false)
local revealViewport=make(revealWell,"ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
local revealRarity=text(reveal,250,35,251,20,"",14,gold,true,Enum.Font.GothamBlack)
local revealName=text(reveal,250,57,251,54,"",27,cream,true,Enum.Font.FredokaOne)
local revealStatus=text(reveal,250,114,251,39,"",14,muted,true,Enum.Font.GothamMedium)
local equipReveal=button(reveal,250,153,250,44,"EQUIP COMPANION",gold)
local equipProgress=make(equipReveal,"Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,2,1,-2),Size=UDim2.new(0,0,0,3),BackgroundColor3=gold,BorderSizePixel=0,Visible=false})
local laterReveal=button(reveal,250,202,250,44,"Later",cream);laterReveal.Modal=true
equipReveal.Visible=false
laterReveal.Visible=false
local revealId=nil
local revealStackKey=nil
local revealStackCount=0
local revealPersistent=false
local equipReadyAt=0
local hatchSafeAt=0
local revealTarget=1
local firstSkillDone=false
local learnedEquip=false
local invited=false
local clearReveal
local landscape=false
local portrait=false
local panelWidth=680
local selectedPet=nil
local selectedStack=nil
local confirmKey=nil
local pendingFusion=nil
local pendingInventoryUntil=0
local expeditionMode="Claims"
local expectedPrestige=nil
local expectedPurchase=nil
local expeditionSafeAt=0
local setTab
local heroFrame=nil
local heroCleanup=nil
local heroEquip=nil
local selectionBorders={}

local cardWidth=215
local shortCardHeight=150
local revealCleanup=nil
local revealUntil=0
local pendingReveal=nil
local hatchSequence=0
local hatchNotice={serial=0,message=nil,shown=false,lastEffect=nil,latestId=0,phase=nil}
local panelTarget=1
local skip=button(gui,0,0,142,49,"SKIP REVEAL",cream);skip.Modal=true
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-7)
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
    local order={Common=1,Uncommon=2,Rare=3,Epic=4,Legendary=5,Mythic=6,Secret=7}
    return (order[x.rarity] or 9)<(order[y.rarity] or 9)
end)
local labIds={Catalog.LimitedEgg.featured}
for _,id in ipairs(petIds) do if id~=labIds[1] then table.insert(labIds,id) end end
local function ownedCount()
    local count=0
    for _,id in ipairs(petIds) do if ((state.owned or {})[id] or 0)>0 then count+=1 end end
    return count
end
local function announce(str)
    if str and str~="" then
        noticeText.Text=str
        notice.Visible=true
        messageUntil=os.clock()+3.4
    end
end
-- Correlate state/FX independent of order. Delayed unrelated state is not
-- confirmation of a hatch reveal; preserve the earned result until shown.
function hatchNotice.validId(n)
    return type(n)=="number" and n>0 and n%1==0 and n<1e12
end
function hatchNotice.deliver(seq,message)
    if stopped or seq~=hatchNotice.serial or hatchNotice.message~=message then return end
    if pendingReveal or reveal.Visible or notice.Visible then
        task.delay(.2,function() hatchNotice.deliver(seq,message) end)
        return
    end
    hatchNotice.shown=true
    hatchNotice.phase="shown"
    announce(message)
end
local function send(action,...)
    if stopped then return false end
    local t=os.clock()
    if t-lastSend<.16 then return false end
    lastSend=t
    Action:FireServer(action,...)
    return true
end
local function sendInventory(action,arg)
    if os.clock()<hatchSafeAt then announce("Preparing companion…"); return false end
    if os.clock()<pendingInventoryUntil then announce("Waiting for server…"); return false end
    pendingInventoryUntil=os.clock()+2
    if not send(action,arg) then pendingInventoryUntil=0; return false end
    return true
end
local function expeditionBalance()
    if tab=="Expedition" and Expedition.available(state) then
        balance.Text=string.format("%d CREDITS / %d LIFETIME / %d GEMS",state.creditedDucks,state.lifetimeCreditedDucks,state.expedition.gems)
    else
        balance.Text=string.format("%d TOKENS   /   Rare+ within %d   /   Mythic+ within %d",state.tokens or 0,
            Policy.remaining(Catalog.Guarantee.rare,state.dryRare),Policy.remaining(Catalog.Guarantee.chase,state.dryChase))
    end
end
local function purchaseConfirm(s,q)
    return if q and q.route then Route.confirm(s,q) else Shop.confirm(s,q)
end
local function sendExpedition(action,arg,confirmMode)
    if os.clock()<hatchSafeAt or os.clock()<expeditionSafeAt then announce("Waiting for server"); return false end
    if action=="ClaimAchievement" and not Expedition.goal(state,arg) or action=="SpinMilestone" and not Expedition.spin(state,arg) or action=="RechartVoyage" and not Expedition.rechart(state,arg) then announce("Milestone changed; review again"); return false end
    if action=="BuyExpeditionItem" and (not expectedPurchase or expectedPurchase.id~=arg or not purchaseConfirm(state,expectedPurchase)) or action=="EquipExpeditionItem" and not Shop.equip(state,arg) or action=="UnequipExpeditionItem" and not Shop.unequip(state,arg) then announce("Purchase or wardrobe changed; review again"); return false end
    expeditionSafeAt=os.clock()+(if action=="SpinMilestone" then 1.35 else .30)
    if not send(action,arg,confirmMode) then expeditionSafeAt=0; return false end
    return true
end
local function closeConfirm()
    confirmFrame.Visible=false
    confirmKey=nil
    if GuiService.SelectedObject==confirmYes or GuiService.SelectedObject==confirmNo then GuiService.SelectedObject=collectionTab end
end
local function openConfirm(key)
    local info,reason=Inventory.fusion(state,key)
    if not info then announce(reason); return end
    confirmKey=key
    local pet=Catalog.Pets[info.species]
    confirmText.Text="Consume 3 unequipped "..(pet and pet.name or info.species).." • "..Inventory.label(info.variant).." "..info.fromTier.." → 1 "..info.toTier..". Equipped copies are not consumed."
    local times=state.passiveIntervals
    if times and times[info.fromTier] and times[info.toTier] then
        confirmText.Text..=" Auto rescue: "..times[info.fromTier].."s to "..times[info.toTier].."s."
    end
    confirmFrame.Visible=true
    if Inputs:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject=confirmNo end
end
confirmNo.Activated:Connect(closeConfirm)
confirmYes.Activated:Connect(function()
    local info=confirmKey and Inventory.fusion(state,confirmKey)
    if not info then announce("Fusion requirements changed"); closeConfirm(); return end
    pendingFusion=info
    if sendInventory("Fuse",confirmKey) then closeConfirm() else pendingFusion=nil end
end)
local function root()
    return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
equipReveal.Activated:Connect(function()
    if Inventory.v2(state) then
        local slots=Inventory.add(state,revealStackKey)
        if slots and os.clock()>=equipReadyAt then sendInventory("EquipSlots",slots) end
    elseif Policy.canEquip(os.clock(),equipReadyAt,revealId,state.owned or {}) then send("Equip",revealId) end
end)
local lastMouseAim=nil
local function aim(usePrevious)
    local camera=workspace.CurrentCamera
    local r=root()
    if not camera then return if r then r.Position+r.CFrame.LookVector*24 else Vector3.zero end
    local last=Inputs:GetLastInputType()
    local ray
    if last==Enum.UserInputType.Keyboard or last==Enum.UserInputType.MouseMovement or last==Enum.UserInputType.MouseButton1 or last==Enum.UserInputType.MouseButton2 then
        local point=Inputs:GetMouseLocation()
        -- GetMouseLocation is raw viewport pixels (Creator Hub Camera API).
        ray=camera:ViewportPointToRay(point.X, point.Y)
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
function passive.manualZone()
    local current=player:GetAttribute("MapZone") or "starter"
    local target=Dock:GetAttribute("FirstRescueZone") or "outer"
    local preview=Run:IsStudio() and type(state.preview)=="string" and Catalog.Pets[state.preview]~=nil
    return not player:GetAttribute("SecretObbyActive") and (current==target or (preview and current=="starter"))
end
local function castSkill(commitNow,buttonPress)
    if not passive.manualZone() or skip.Visible or panel.Visible or reveal.Visible or not received or player:GetAttribute("LocalUpgradeOpen")==true then return end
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
    if passive.manualZone() and state.phase=="route" and not panel.Visible and not skip.Visible and player:GetAttribute("LocalUpgradeOpen")~=true then send("Undo",aim()) end
end
undo.Activated:Connect(undoRoute)
local previewCleanups={}
local function row(height,order,accentColor)
    local r=glass(scroller,0,0,panelWidth-51,height)
    r.Size=UDim2.new(1,-5,0,height)
    r.LayoutOrder=order
    r.ClipsDescendants=true
    if accentColor then stripe(r,1,13,4,height-26,accentColor) end
    return r
end
local function mount(viewport,id,animated,aspectHint,variant)
    if type(Visuals.mountPreview)=="function" then
        local success,cleanup=pcall(Visuals.mountPreview,viewport,id,animated,aspectHint,variant)
        if success and type(cleanup)=="function" then table.insert(previewCleanups,cleanup) end
    end
end
local function clearRows()
    if GuiService.SelectedObject and (GuiService.SelectedObject:IsDescendantOf(scroller) or GuiService.SelectedObject:IsDescendantOf(collectionRoot)) then GuiService.SelectedObject=nil end
    if heroCleanup then heroCleanup(); heroCleanup=nil end
    heroFrame=nil; heroEquip=nil
    table.clear(selectionBorders)
    for _,child in collectionRoot:GetChildren() do child:Destroy() end
    for _,cleanup in ipairs(previewCleanups) do cleanup() end
    table.clear(previewCleanups)
    for _,child in scroller:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
    eggButtons={}
    collectionButtons={}
end
local function percent(weight,total)
    local p=100*weight/math.max(1,total)
    if math.abs(p-math.floor(p+.5))<.000001 then return string.format("%.0f%%",p) end
    return string.format("%.2f%%",p)
end
local function rarityColor(pet)
    local c=({Uncommon="71E4C7",Rare="9AD6FF",Epic="CDA4FF",Legendary="FFB85B",Mythic="F5D690",Secret="FF8FE2"})[pet.rarity]; if c then return hex(c) end
    return hex("BFEAD1")
end
local function eggArt(parent,egg,c,x,y,w,h)
    local inset=frame(parent,x,y,w,h,Color3.new(1,1,1),12)
    gradient(inset,c:Lerp(hex("8ECFE7"),.55),hex("2E546F"),120)
    local rim=Rail.rim(inset,Rail.Palette.ink,2);rim.Name="HarborPortraitRim"
    edge(inset,c,.28)
    Art.portrait(inset,w,h,c,egg.id=="rift")
    local view=make(inset,"ViewportFrame",{Name="EggIcon",Position=U(0,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
    table.insert(previewCleanups,require(script.Parent:WaitForChild("EggIdentity")).mount(view,egg))
    return inset
end
local function hatchStatus(egg,r,t)
    if not Catalog.eggActive(egg,workspace:GetServerTimeNow()) then return false,"Season ended","This egg is unavailable." end
    local d=if r then (r.Position-egg.position).Magnitude else nil
    local busy=t<hatchSafeAt or (state.phase or "")~=""
    return Policy.hatchStatus(d,Catalog.EggDistance,if received then state.tokens else nil,egg.cost,busy)
end
local function requestHatch(egg)
    local ready,_,reason=hatchStatus(egg,root(),os.clock())
    if not ready then announce(reason);return end
    if not send("Hatch",egg.id) then announce("Please try again in a moment.") end
end
local refreshHero
local function refreshRows()
    headline.Text=if tab~="Expedition" then "Companions" elseif expeditionMode=="Shop" then "Shop" else "Voyage"
    local wasGamepad=Inputs:GetLastInputType().Name:find("Gamepad")~=nil
    local expSelection=if wasGamepad and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(scroller) then GuiService.SelectedObject.Name else nil
    clearRows()
    collectionRoot.Visible=tab=="Collection" or tab=="Team"
    scroller.Visible=tab~="Collection" and tab~="Team"
    if grid then grid.Parent=nil end
    local sideEggs=not portrait and panelWidth>=620
    local count=0
    for _,egg in ipairs(Catalog.Eggs) do count=math.max(count,#egg.pool) end
    local eggRows=Policy.eggRows(count)
    local eggHeight=eggRows.height
    if sideEggs and tab=="Eggs" then
        list.Parent=nil
        if not grid then grid=make(scroller,"UIGridLayout",{CellSize=U(215,272),CellPadding=U(10,10),SortOrder=Enum.SortOrder.LayoutOrder,FillDirectionMaxCells=2}) else grid.Parent=scroller end
        local columns=2
        local w=Policy.gridWidth(panelWidth,columns)
        grid.CellSize=U(w,eggHeight)
        grid.FillDirectionMaxCells=columns
        cardWidth=w
    else
        list.Parent=scroller
    end
    if tab=="Eggs" then
        for i,egg in ipairs(Catalog.Eggs) do
            local color=egg.trim
            local card=row(eggHeight,i,color)
            local width=if sideEggs then cardWidth else panelWidth-51
            local artW=if width<280 then 78 else 91
            local left=artW+22
            local actionW=width-left-12
            card.Name="EggCard_"..egg.id
            eggArt(card,egg,color,11,10,artW,91)
            text(card,left,7,actionW,24,egg.name,if width<280 then 17 else 20,cream,true,Enum.Font.FredokaOne)
            local distance=text(card,left,eggRows.distanceY,actionW,21,"",12,mint,true,Enum.Font.GothamMedium)
            distance.Name="EggStatus"
            local b=button(card,left,eggRows.hatchY,actionW,44,"Hatch  •  "..egg.cost.." tokens",color)
            b.Name="HatchEgg"
            if actionW<155 then b.TextSize=12 end
            eggButtons[i]={button=b,distance=distance,egg=egg,accent=color}
            b.Activated:Connect(function() requestHatch(egg) end)
            local pool,adjusted=Inventory.odds(state,egg)
            eggButtons[i].adjusted=adjusted
            local sum=0
            for _,v in ipairs(pool) do sum+=v.weight end
            stripe(card,12,108,width-24,1,hex("466172"))
            text(card,13,eggRows.oddsY,width-92,18,"COMPANION  /  CREDIT",10,muted,true,Enum.Font.GothamBold)
            text(card,width-84,eggRows.oddsY,76,18,if adjusted then "LIVE ODDS" else "BASE ODDS",10,muted,false,Enum.Font.GothamBold)
            for n,v in ipairs(pool) do
                local pet=Catalog.Pets[v.id]
                local y=eggRows.start+(n-1)*eggRows.rowH
                local c=if pet then rarityColor(pet) else cream
                local lineH=eggRows.rowH
                if n%2==0 then local shade=frame(card,9,y,width-18,lineH,ink,4); shade.BackgroundTransparency=.38 end
                stripe(card,13,y+5,3,20,c)
                text(card,23,y,width-101,lineH,pet and (pet.name.."\n"..pet.rarity.." / "..creditLabel(v.id,nil,true)) or v.id,11,c,true,Enum.Font.GothamMedium)
                text(card,width-78,y,64,lineH,percent(v.weight,sum),13,cream)
            end
            local mythics={}
            for _,entry in ipairs(pool) do
                local pet=Catalog.Pets[entry.id]
                if pet.rarity=="Mythic" and entry.weight>0 then table.insert(mythics,pet.name) end
            end
            text(card,9,eggRows.rosterY,width-18,34,"MYTHICS  •  "..table.concat(mythics," + "),11,cream,true,Enum.Font.GothamMedium)
        end
    elseif tab=="Limited" then
        local build=require(script.Parent:WaitForChild("FrostbellOffer"))
        eggButtons[1]=build({row=row,frame=frame,make=make,text=text,button=button,edge=edge,gradient=gradient,
            mount=mount,cleanups=previewCleanups,request=requestHatch,percent=percent,rarity=rarityColor},
            state,panelWidth-51,player:GetAttribute("LowFX"))
        if wasGamepad then GuiService.SelectedObject=eggButtons[1].button end
    elseif tab=="Collection" then
        local displayIds=table.clone(petIds)
        table.sort(displayIds,function(a,b)
            local ea,eb=state.equipped==a,state.equipped==b
            if ea~=eb then return ea end
            local oa,ob=((state.owned or {})[a] or 0)>0,((state.owned or {})[b] or 0)>0
            if oa~=ob then return oa end
            return table.find(petIds,a)<table.find(petIds,b)
        end)
        selectedPet=Policy.selectPet(selectedPet,displayIds,state.owned or {},state.equipped,false)
        if Inventory.v2(state) then selectedStack=Inventory.select(state,selectedPet,selectedStack) end
        local size=collectionRoot.Size
        local g=Policy.collectionLayout(size.X.Offset,size.Y.Offset,portrait)
        heroFrame=glass(collectionRoot,0,0,g.heroW,g.heroH)
        heroFrame.ClipsDescendants=true
        local wellGrid=make(collectionRoot,"ScrollingFrame",{Name="BrowseGrid",Position=U(g.gridX,g.gridY),Size=U(g.gridW,g.gridH),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=U(0,math.ceil(#displayIds/4)*(g.cellH+g.gap)),ScrollingDirection=Enum.ScrollingDirection.Y})
        for i,id in ipairs(displayIds) do
            local pet=Catalog.Pets[id]
            local count=(state.owned or {})[id] or 0
            local equipped=state.equipped==id
            if Inventory.v2(state) then
                for _,key in ipairs(Inventory.slots(state)) do local st=Inventory.inventory(state)[key]; if st and st.species==id then equipped=true; break end end
            end
            local c=rarityColor(pet)
            local x=((i-1)%4)*(g.cellW+g.gap)
            local y=math.floor((i-1)/4)*(g.cellH+g.gap)
            local b=button(wellGrid,x,y,g.cellW,g.cellH,"",hex("203D49"))
            b.Name="Browse_"..id
            b.ClipsDescendants=true
            local activeBorder=edge(b,if equipped then mint else c,if id==selectedPet then 0 else .64,if id==selectedPet then 2 else 1)
            selectionBorders[id]={border=activeBorder,color=c,equipped=equipped}
            local imageH=math.max(22,g.cellH-37)
            local well=frame(b,5,5,g.cellW-10,imageH,ink,5)
            Art.petPortrait(well,g.cellW-10,imageH,c,pet.color,pet.rarity,count==0)
            local view=make(well,"ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
            mount(view,id,false,(g.cellW-10)/imageH)
            if count==0 then view.ImageColor3=hex("637D8B") end
            -- Compact cards remain selectable even when undiscovered, but only the hero can equip.
            Art.medal(b,6,6,14,c,pet.rarity)
            local label=text(b,4,imageH+5,g.cellW-8,16,if count>0 then pet.name else "???",if g.cellW>=88 then 12 else 10,cream,false,Enum.Font.GothamBold)
            label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd
            text(b,4,g.cellH-17,g.cellW-8,15,if equipped and Inventory.v2(state) then "TEAM • ×"..count elseif equipped then "EQUIPPED" elseif count>0 then "×"..count.." OWNED" else string.upper(pet.rarity),if g.cellW>=88 then 10 else 9,if equipped then mint else c,false,Enum.Font.GothamMedium)
            collectionButtons[id]=b
            b.Activated:Connect(function()
                if selectedPet==id then return end
                selectedPet=id
                selectedStack=Inventory.select(state,id,selectedStack)
                refreshHero()
                for key,item in pairs(selectionBorders) do
                    item.border.Color=if key==id or item.equipped then mint else item.color
                    item.border.Thickness=if key==id then 2 else 1
                    ease(item.border,.14,{Transparency=if key==id then 0 else .64})
                end
            end)
        end
        refreshHero()
        if wasGamepad and not GuiService.SelectedObject then GuiService.SelectedObject=if heroEquip and heroEquip.Selectable then heroEquip else collectionButtons[selectedPet] end
    elseif tab=="Team" and Inventory.v2(state) then
        local w,h=collectionRoot.Size.X.Offset,collectionRoot.Size.Y.Offset
        local l=Inventory.teamLayout(w,h,portrait)
        local slots=Inventory.slots(state)
        local info=Inventory.inventory(state)
        local banner=text(collectionRoot,5,0,w-10,l.banner-3,
            (if state.practiceOnly then "PRACTICE  •  " else "")..tostring(state.creditedDucks or 0).." credited ducks  •  "..tostring(state.duckMultiplier or 1).."x credit  •  "..tostring(state.luckMultiplier or 1).."x earned luck",13,gold,false,Enum.Font.GothamBold)
        for i=1,4 do
            local x=((i-1)%l.columns)*(l.cellW+l.gap)
            local y=l.banner+math.floor((i-1)/l.columns)*(l.cellH+l.gap)
            local key=slots[i]
            local stack=key and info[key]
            local pet=stack and Catalog.Pets[stack.species]
            local card=glass(collectionRoot,x,y,l.cellW,l.cellH)
            card.Name="TeamSlot"..i
            card.ClipsDescendants=true
            local c=if pet then rarityColor(pet) else muted
            stripe(card,7,7,3,20,c)
            local header=if i==1 then "PRIMARY" else "SLOT "..i
            local interval=stack and state.passiveIntervals and state.passiveIntervals[stack.tier]
            if interval then header..=" • AUTO "..interval.."s" end
            text(card,16,3,l.cellW-24,19,header,10,c,true,Enum.Font.GothamBold)
            if pet then
                local imgH=if l.cellH<150 then math.max(25,l.cellH-96) else math.max(45,l.cellH-125)
                local imgW=if l.cellH<150 then math.floor(l.cellW*.36) else l.cellW-16
                local well=frame(card,8,24,imgW,imgH,ink,5)
                Art.petPortrait(well,imgW,imgH,c,pet.color,pet.rarity,false)
                local view=make(well,"ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
                mount(view,stack.species,false,imgW/imgH,stack.variant)
                local tx=if l.cellH<150 then imgW+13 else 8
                local ty=if l.cellH<150 then 21 else imgH+21
                local tw=l.cellW-tx-7
                text(card,tx,ty,tw,26,pet.name,if l.cellH<150 then 11 else 14,cream,true,Enum.Font.FredokaOne)
                text(card,tx,ty+26,tw,17,Inventory.label(stack.variant).." • "..stack.tier.." / "..creditLabel(stack.species,stack.tier,true),10,c,true,Enum.Font.GothamMedium)
            else
                text(card,8,26,l.cellW-16,30,"EMPTY",17,muted,false,Enum.Font.FredokaOne)
                if l.cellH>=150 then Art.bearing(card,math.floor(l.cellW/2)-20,65,40,muted) end
            end
            local action=button(card,7,l.cellH-49,l.cellW-14,44,if pet then "REMOVE" else "CHOOSE PET",if pet then cream else gold)
            action.Name=if pet then "RemoveSlot"..i else "ChooseSlot"..i
            action.Activated:Connect(function()
                if pet then
                    local updated=Inventory.remove(state,i)
                    if updated then sendInventory("EquipSlots",updated) end
                else
                    setTab(if ownedCount()>0 then "Collection" else "Eggs")
                end
            end)
        end
    elseif tab=="Stacks" and Inventory.v2(state) then
        local keys=Inventory.forSpecies(state,selectedPet)
        for i,key in ipairs(keys) do
            local stack=Inventory.inventory(state)[key]
            local card=row(128,i,rarityColor(Catalog.Pets[stack.species]))
            local width=panelWidth-51
            local tx=12
            local label=Inventory.label(stack.variant).." • "..stack.tier
            text(card,tx,5,width-24,27,label,17,cream,true,Enum.Font.FredokaOne)
            text(card,tx,31,width-24,20,"Owned ×"..stack.count.."  /  Equipped ×"..Inventory.count(state,key).."  /  Free ×"..Inventory.free(state,key),12,muted,true,Enum.Font.GothamMedium)
            text(card,tx,51,width-24,20,creditLabel(stack.species,stack.tier)..(if stack.variant~="Normal" then " / equipped event 250x, luck 10x" else ""),12,mint,true,Enum.Font.GothamMedium)
            local bw=math.floor((width-31)/2)
            local selected=key==selectedStack
            local pick=button(card,10,76,bw,44,if selected then "SELECTED" else "SELECT STACK",if selected then mint else gold)
            pick.Name="ChooseStack"..i
            pick.Activated:Connect(function() selectedStack=key; setTab("Collection") end)
            local canFuse=Inventory.fusion(state,key)
            local fuse=button(card,17+bw,76,bw,44,if canFuse then "FUSE → "..canFuse.toTier else if stack.tier=="Prismatic" then "MAX TIER" else "NEED 3 FREE",if canFuse then gold else hex("415660"))
            fuse.Name="FuseStack"..i
            fuse.Active=canFuse~=nil
            fuse.Selectable=canFuse~=nil
            if not canFuse then fuse.TextColor3=muted end
            fuse.Activated:Connect(function() openConfirm(key) end)
        end
        if #keys==0 then
            local card=row(100,1,muted)
            text(card,10,8,panelWidth-72,35,"No discovered stacks for this species.",14,cream,true)
            local back=button(card,10,49,140,44,"BACK TO PETS",gold)
            back.Activated:Connect(function() setTab("Collection") end)
        end
    elseif tab=="Expedition" and Expedition.available(state) then
        local expFocus=Expedition.render({state=state,mode=expeditionMode,expected=expectedPrestige,shopQuote=expectedPurchase,jumpUnlocked=player:GetAttribute("JumpUnlockedStage"),jumpApplied=player:GetAttribute("JumpAppliedStage"),width=panelWidth-51,row=row,text=text,button=button,frame=frame,stripe=stripe,make=make,U=U,mount=mount,catalog=Catalog.Pets,hex=hex,cream=cream,gold=gold,mint=mint,muted=muted,ink=ink,mid=mid,
            select=function(value) if value=="Shop" and not Shop.available(state) or value=="Routes" and not Route.present(state) then return end; expeditionMode=value; expectedPrestige=nil; expectedPurchase=nil; scroller.CanvasPosition=Vector2.zero; refreshRows(); if value=="Routes" then send("State") end end,
            review=function() if Expedition.rechart(state,state.expedition.prestige) then expectedPrestige=state.expedition.prestige; refreshRows() end end,
            cancel=function() expectedPrestige=nil; refreshRows() end,
            shopReview=function(id) expectedPurchase=if expeditionMode=="Routes" then Route.quote(state,id) else Shop.quote(state,id); if expectedPurchase then refreshRows() end end,
            shopCancel=function() expectedPurchase=nil; refreshRows() end,
            send=sendExpedition})
        if wasGamepad and not GuiService.SelectedObject then
            if expSelection then for _,item in ipairs(scroller:GetDescendants()) do if item.Name==expSelection and item:IsA("TextButton") and item.Selectable then expFocus=item; break end end end
            GuiService.SelectedObject=expFocus or expeditionTab
        end
    elseif tab=="Preview" and Run:IsStudio() then
        for i,id in ipairs(labIds) do
            local pet=Catalog.Pets[id]
            if pet then
                local card=row(100,i,rarityColor(pet))
                local view=make(card,"ViewportFrame",{Position=U(10,8),Size=U(80,84),BackgroundTransparency=1})
                mount(view,id,false)
                local width=panelWidth-51
                text(card,98,6,width-110,25,pet.name,16,cream,true,Enum.Font.GothamBlack)
                text(card,98,31,width-110,17,pet.skill,11,muted,true,Enum.Font.GothamMedium)
                local bw=if pet.rarity=="Mythic" then math.floor((width-118)/2) else width-110
                local h=button(card,98,52,bw,44,"PLAY HATCH",cream)
                h.Activated:Connect(function()
                    panel.Visible=false
                    setSettings(false)
                    player:SetAttribute("LocalPetPanelOpen",false)
                    dim.Visible=false
                    GuiService.SelectedObject=nil
                    clearRows()
                    send("Preview",id,"Hatch")
                end)
                if pet.rarity~="Mythic" then continue end
                local sk=button(card,104+bw,52,bw,44,"TRY SKILL",mint)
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
refreshHero=function()
    if heroCleanup then heroCleanup(); heroCleanup=nil end
    if heroEquip and GuiService.SelectedObject==heroEquip then GuiService.SelectedObject=collectionButtons[selectedPet] end
    heroEquip=nil
    if not heroFrame or not selectedPet then return end
    for _,child in heroFrame:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
    local pet=Catalog.Pets[selectedPet]
    if not pet then return end
    local id=selectedPet
    local count=(state.owned or {})[id] or 0
    local equipped=state.equipped==id
    local isV2=Inventory.v2(state)
    if isV2 then selectedStack=Inventory.select(state,id,selectedStack) end
    local stack=selectedStack and Inventory.inventory(state)[selectedStack]
    local c=rarityColor(pet)
    local w,h=heroFrame.Size.X.Offset,heroFrame.Size.Y.Offset
    local horizontal=h<220 or portrait
    local pw,ph=if horizontal then math.clamp(math.floor(w*.40),80,125) else w-18,if horizontal then h-18 else math.max(84,h-136)
    local preview=frame(heroFrame,9,9,pw,ph,ink,9)
    edge(preview,c,.26,1)
    Art.petPortrait(preview,pw,ph,c,pet.color,pet.rarity,count==0)
    local view=make(preview,"ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
    if count==0 then view.ImageColor3=hex("637D8B") end
    local ok,cleanup=pcall(Visuals.mountPreview,view,id,not player:GetAttribute("LowFX") and count>0,pw/ph,stack and stack.variant)
    if ok and type(cleanup)=="function" then heroCleanup=cleanup end
    local x=if horizontal then pw+17 else 11
    local y=if horizontal then 8 else ph+12
    local tw=w-x-9
    Art.medal(heroFrame,x,y,16,c,pet.rarity)
    text(heroFrame,x+20,y,tw-20,18,string.upper(pet.rarity).." / "..creditLabel(id,stack and stack.tier,true),11,c,true,Enum.Font.GothamBold)
    local name=text(heroFrame,x,y+18,tw,if horizontal then 30 else 28,if count>0 then pet.name else "Uncharted companion",if horizontal then 16 else 21,cream,true,Enum.Font.FredokaOne)
    local status=if isV2 and stack then Inventory.label(stack.variant).." • "..stack.tier.." ×"..stack.count elseif equipped then "Equipped • ×"..count elseif count>0 then "Owned ×"..count else "Not discovered"
    text(heroFrame,x,y+(if horizontal then 48 else 45),tw,15,status,11,if equipped then mint else muted,true,Enum.Font.GothamMedium)
    local actionY=h-50
    local skillY=y+(if horizontal then 63 else 60)
    if skillY+15<=actionY then text(heroFrame,x,skillY,tw,math.min(27,actionY-skillY-1),if isV2 and stack then "Free ×"..Inventory.free(state,selectedStack).."  •  Team ×"..Inventory.count(state,selectedStack) elseif count>0 then pet.skill else "Find in the egg list",12,cream,true,Enum.Font.GothamMedium) end
    local bw=if isV2 and stack then math.floor((tw-5)/2) else tw
    local b=button(heroFrame,x,actionY,bw,44,if isV2 and stack then "ADD" elseif equipped then "EQUIPPED" elseif count>0 then "EQUIP" else "UNDISCOVERED",if equipped then mint elseif count>0 then gold else hex("415660"))
    b.Name="SelectedPetEquip"
    heroEquip=b
    b.Selectable=if isV2 then stack~=nil and Inventory.add(state,selectedStack)~=nil else count>0 and not equipped
    b.Active=b.Selectable
    if count==0 then b.TextColor3=muted end
    b.Activated:Connect(function()
        if Inventory.v2(state) then
            local slots,reason=Inventory.add(state,selectedStack)
            if slots then sendInventory("EquipSlots",slots) else announce(reason) end
            return
        end
        if id==state.equipped or not Policy.canEquip(os.clock(),hatchSafeAt,id,state.owned or {}) then
            if os.clock()<hatchSafeAt then announce("Preparing companion…") end
            return
        end
        send("Equip",id)
    end)
    if isV2 and stack then
        local stacks=button(heroFrame,x+bw+5,actionY,tw-bw-5,44,"STACKS",cream)
        stacks.Name="SelectedPetStacks"
        stacks.Activated:Connect(function() setTab("Stacks") end)
    end
    -- No paywall or fake action: undiscoved creatures remain inspectable; odds live in Eggs.
    if not player:GetAttribute("LowFX") then
        name.TextTransparency=.18
        ease(name,.17,{TextTransparency=0})
    end
end
setTab=function(value)
    closeConfirm()
    if (value=="Team" or value=="Stacks") and not Inventory.v2(state) then value="Collection" end
    if value=="Expedition" and not Expedition.available(state) then value="Collection" end
    expectedPrestige=nil
    expectedPurchase=nil
    if expeditionMode=="Routes" and not Route.present(state) then expeditionMode=if Shop.available(state) then "Shop" else "Claims" end
    if expeditionMode=="Shop" and not Shop.available(state) then expeditionMode="Claims" end
    if value=="Limited" and not panel.LimitedEggTab.Visible then value="Eggs" end
    tab=value
    panel.LimitedEggTab.BackgroundColor3=if tab=="Limited" then gold else hex("A81637")
    panel.LimitedEggTab.TextColor3=cream
    if tab=="Collection" then selectedPet=Policy.selectPet(selectedPet,petIds,state.owned or {},state.equipped,true) end
    for _,entry in ipairs({{eggsTab,"Eggs"},{collectionTab,"Collection"},{teamTab,"Team"},{expeditionTab,"Expedition"},{previewTab,"Preview"}}) do
        local active=tab==entry[2] or (tab=="Stacks" and entry[2]=="Collection")
        entry[1].BackgroundColor3=if active then gold else hex("294B55")
        entry[1].TextColor3=if active then cream else muted
    end
    sectionTitle.Text=if tab=="Eggs" then "Current or base odds shown  •  Guarantees count hatches from both eggs" elseif tab=="Limited" then "Limited Egg  ?  Shared hatch guarantees" elseif tab=="Collection" then "Select a companion" elseif tab=="Team" then "TEAM / first slot powers your skill" elseif tab=="Stacks" then "Choose a stack or fuse three free copies" elseif tab=="Expedition" then "PRACTICE / Earned expedition rewards" else "Studio only  /  Cinematics and skill practice"
    expeditionBalance()
    scroller.CanvasPosition=Vector2.zero
    if panel.Visible then refreshRows(); if Inputs:GetLastInputType().Name:find("Gamepad") and not GuiService.SelectedObject then GuiService.SelectedObject=close end end
end
local function closePanel()
    panel.Visible=false
    expectedPrestige=nil
    expectedPurchase=nil
    closeConfirm()
    setSettings(false)
    player:SetAttribute("LocalPetPanelOpen",false)
    dim.Visible=false
    clearRows()
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
end
local function toggle(forceOpen)
    if skip.Visible then return end
    local show=if forceOpen~=nil then forceOpen else not panel.Visible
    if show and (player:GetAttribute("LocalUpgradeOpen")==true or not Rail.characterReady(player) or Rail.transitionBusy(player,gui.Parent)) then return end
    if show then
        if reveal.Visible and clearReveal then clearReveal() end
        if not panel.Visible then
            dim.BackgroundTransparency=1
            dim.Visible=true
            panel.Visible=true
            player:SetAttribute("LocalPetPanelOpen",true)
            panelScale.Scale=panelTarget*.94
            panel.Position=UDim2.new(.5,0,.5,14)
            ease(dim,.18,{BackgroundTransparency=1})
            ease(panelScale,.20,{Scale=panelTarget},Enum.EasingStyle.Quart)
            ease(panel,.20,{Position=UDim2.fromScale(.5,.5)},Enum.EasingStyle.Quart)
        end
        refreshRows()
        if Route.present(state) then send("State") end
        if Inputs:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject=if tab=="Collection" and heroEquip and heroEquip.Selectable then heroEquip else if tab=="Collection" then collectionButtons[selectedPet] else close end
    else
        closePanel()
    end
end
player:SetAttribute("LocalPetPanelOpen",false)
listen(player:GetAttributeChangedSignal("LocalRescueJournalOpen"),function()
    if player:GetAttribute("LocalRescueJournalOpen") then
        if panel.Visible then closePanel() end
        if reveal.Visible and clearReveal then clearReveal() end
    end
end)
openBtn.Activated:Connect(function()
    if Rail.blocked(player,gui.Parent) or skip.Visible or reveal.Visible then return end
    if not panel.Visible then
        if ownedCount()>0 and ((state.equipped or "")=="" or tab=="Expedition") then setTab("Collection")
        elseif tab=="Expedition" then setTab("Eggs") end
    end
    toggle()
end)
shopBtn.Activated:Connect(function()
    if Rail.blocked(player,gui.Parent) or skip.Visible or reveal.Visible or not Shop.available(state) or not Expedition.available(state) then return end
    expeditionMode="Shop";setTab("Expedition");toggle(true)
end)
close.Activated:Connect(function() toggle(false) end)
panel.LimitedEggTab.Activated:Connect(function() setTab("Limited") end)
eggsTab.Activated:Connect(function() setTab("Eggs") end)
collectionTab.Activated:Connect(function() setTab("Collection") end)
teamTab.Activated:Connect(function() setTab("Team") end)
expeditionTab.Activated:Connect(function() setTab("Expedition") end)
previewTab.Activated:Connect(function() if Run:IsStudio() then setTab("Preview") end end)
local stopEggPrompts=EggPrompts.bind(player,Catalog.Eggs,function(i)
    if stopped or skip.Visible then return end
    setTab("Eggs")
    toggle(true)
    if i>1 and (portrait or panelWidth<620) then
        task.defer(function()
            if not stopped and panel.Visible and tab=="Eggs" and (portrait or panelWidth<620) then
                local rowH=Policy.eggRows(#Catalog.Eggs[1].pool).height
                scroller.CanvasPosition=Vector2.new(0,(i-1)*(rowH+list.Padding.Offset))
            end
        end)
    end
end)
unequip.Activated:Connect(function()
    if Inventory.v2(state) then setSettings(false); setTab("Team"); return end
    send("Equip",""); Visuals.skip(); skip.Visible=false
end)
fx.Activated:Connect(function() player:SetAttribute("LowFX",not player:GetAttribute("LowFX")) end)
mute.Activated:Connect(function() player:SetAttribute("PetMuted",not player:GetAttribute("PetMuted")); mute.Text=if player:GetAttribute("PetMuted") then "Audio Off" else "Audio On" end)
clearReveal=function()
    if revealCleanup then revealCleanup(); revealCleanup=nil end
    reveal.Visible=false
    revealId=nil
    revealStackKey=nil
    revealStackCount=0
    equipReveal.Visible=false
    laterReveal.Visible=false
    revealPersistent=false
    if not panel.Visible then player:SetAttribute("LocalPetPanelOpen",false) end
    if GuiService.SelectedObject==equipReveal or GuiService.SelectedObject==laterReveal then GuiService.SelectedObject=nil end
end
laterReveal.Activated:Connect(clearReveal)
local function showReveal(id,preview,award)
    clearReveal()
    local pet=Catalog.Pets[id]
    if not pet then return end
    local c=rarityColor(pet)
    revealStripe.BackgroundColor3=c
    revealRarity.TextColor3=c
    Art.tintPortrait(revealWell,pet.color,pet.rarity,false)
    revealRarity.Text=string.upper(pet.rarity).."   /   "..(if preview then "PREVIEW" else "DISCOVERED")
    revealName.Text=pet.name
    revealId=if preview then nil else id
    if not preview and type(award)=="table" and award.species==id and type(award.key)=="string" then
        revealStackKey=award.key
        revealStackCount=Inventory.count(state,revealStackKey)
    end
    revealPersistent=Policy.keepReveal(preview,learnedEquip,state.equipped)
    equipReadyAt=hatchSafeAt
    equipReveal.Visible=not preview and (if Inventory.v2(state) then revealStackKey~=nil else state.equipped~=id)
    equipReveal.Active=false; equipReveal.Selectable=false
    laterReveal.Visible=revealPersistent
    revealStatus.Text=if preview then "Practice • no collection change" elseif revealStackKey then Inventory.label(award.variant).." • "..tostring(award.tier).."\nSkill: "..pet.skill elseif equipReveal.Visible then "Rescue skill: "..pet.skill else "Added to your collection"
    if type(Visuals.mountPreview)=="function" then
        local success,cleanup=pcall(Visuals.mountPreview,revealViewport,id,not player:GetAttribute("LowFX"),216/218,award and award.variant)
        if success and type(cleanup)=="function" then revealCleanup=cleanup end
    end
    notice.Visible=false
    reveal.Visible=true
    if revealPersistent then player:SetAttribute("LocalPetPanelOpen",true) end
    reveal.Position=if revealPersistent then UDim2.fromScale(.5,.5) else UDim2.new(.5,0,.35,0)
    local target=if revealPersistent then revealTarget else revealTarget*.7
    revealScale.Scale=target*.91
    ease(revealScale,.22,{Scale=target},Enum.EasingStyle.Back)
    revealUntil=if revealPersistent then math.huge else os.clock()+(if (pet.rarity=="Mythic" or pet.rarity=="Secret") then 5 else 3)
    if revealPersistent and Inputs:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject=laterReveal end
end
local function showPendingReveal()
    if pendingReveal then
        local p=pendingReveal
        pendingReveal=nil
        showReveal(p.id,p.preview,p.award)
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
    if panel.Visible or skip.Visible or reveal.Visible or player:GetAttribute("LocalUpgradeOpen")==true then return Enum.ContextActionResult.Pass end
    if not passive.manualZone() or not Catalog.Pets[activeId()] then return Enum.ContextActionResult.Pass end
    castSkill(false)
    return Enum.ContextActionResult.Sink
end
Context:BindAction("PetCast",inputAction,false,Enum.KeyCode.Q,Enum.KeyCode.ButtonX)
Context:BindAction("PetRouteCommit",function(_,phase)
    if phase~=Enum.UserInputState.Begin or not passive.manualZone() or Inputs:GetFocusedTextBox() or activeId()~="jackal" or state.phase=="" or panel.Visible or skip.Visible or reveal.Visible or player:GetAttribute("LocalUpgradeOpen")==true then return Enum.ContextActionResult.Pass end
    castSkill(true)
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.R,Enum.KeyCode.ButtonR1)
Context:BindAction("PetUndoRoute",function(_,phase)
    if phase~=Enum.UserInputState.Begin or not passive.manualZone() or Inputs:GetFocusedTextBox() or state.phase~="route" or panel.Visible or skip.Visible or reveal.Visible or player:GetAttribute("LocalUpgradeOpen")==true then return Enum.ContextActionResult.Pass end
    undoRoute()
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.T,Enum.KeyCode.ButtonL2)
listen(Inputs.InputBegan,function(input,processed)
    if processed or Inputs:GetFocusedTextBox() then return end
    if input.KeyCode==Enum.KeyCode.P or input.KeyCode==Enum.KeyCode.ButtonL1 then
        if panel.Visible then toggle(false)
        elseif not Rail.blocked(player,gui.Parent) and not skip.Visible and not reveal.Visible then
            if ownedCount()>0 and ((state.equipped or "")=="" or tab=="Expedition") then setTab("Collection")
            elseif tab=="Expedition" then setTab("Eggs") end
            toggle(true)
        end
    end
    if Run:IsStudio() and input.KeyCode==Enum.KeyCode.F8 then
        toggle(true); setTab("Preview")
    end
    if panel.Visible and input.KeyCode==Enum.KeyCode.ButtonB then if confirmFrame.Visible then closeConfirm() elseif expectedPrestige~=nil or expectedPurchase~=nil then expectedPrestige=nil; expectedPurchase=nil; refreshRows() else toggle(false) end end
    if reveal.Visible and input.KeyCode==Enum.KeyCode.ButtonB and not skip.Visible then clearReveal() end
    if skip.Visible and input.KeyCode==Enum.KeyCode.ButtonB then finishHatch() end
end)
local function layoutTabs(x,y,width,gap,height)
    local tabs={eggsTab}
    if panel.LimitedEggTab.Visible then table.insert(tabs,panel.LimitedEggTab) end
    table.insert(tabs,collectionTab)
    if teamTab.Visible then table.insert(tabs,teamTab) end
    if expeditionTab.Visible then table.insert(tabs,expeditionTab) end
    if previewTab.Visible then table.insert(tabs,previewTab) end
    if width/#tabs<61 then gap=3 end
    local w=math.floor((width-gap*(#tabs-1))/#tabs)
    panel.LimitedEggTab.Text=if w<60 then "NEW" else "LIMITED"
    expeditionTab.Text=if w<51 then "TRIP" else "VOYAGE"
    for i,b in ipairs(tabs) do b.Position=U(x+(i-1)*(w+gap),y); b.Size=U(w,height); b.TextSize=if w<65 then 11 else 14 end
end
local function resize()
    local v=gui.AbsoluteSize
    -- Wide short screens use real pixel reflow, not the old globally scaled layout.
    -- At 750x330 both egg buttons and the first four collection actions fit on screen.
    if v.X<100 or v.Y<100 then return end
    local wasLandscape,oldWidth,oldCard,wasPortrait=landscape,panelWidth,shortCardHeight,portrait
    local oldBodyH=collectionRoot.Size.Y.Offset
    local h
    landscape,portrait,panelWidth,h,panelTarget,shortCardHeight=Policy.measure(v.X,v.Y)
    local compact=v.Y<500
    if landscape then
        eyebrow.Visible=false; accent.Visible=false
        headline.Position=U(18,8); headline.TextSize=24
        headline.Size=U(216,44)
        close.Position=U(panelWidth-58,7); close.Size=U(48,45)
        balancePlate.Position=U(240,12); balancePlate.Size=U(panelWidth-310,37)
        balance.Position=U(39,0); balance.Size=U(panelWidth-356,37)
        layoutTabs(18,51,panelWidth-36,8,44)
        sectionTitle.Visible=true; sectionTitle.Position=U(18,96); sectionTitle.Size=U(panelWidth-36,20)
        scroller.Position=U(12,114); scroller.Size=U(panelWidth-24,h-162)
        local footerW=math.floor((panelWidth-46)/3)
        fx.Position=U(12,h-40); fx.Size=U(footerW,33)
        mute.Position=U(20+footerW,h-40); mute.Size=U(footerW,33)
        unequip.Position=U(28+footerW*2,h-40); unequip.Size=U(footerW,33)
    elseif portrait then
        eyebrow.Visible=true; accent.Visible=false
        eyebrow.Position=U(16,11); eyebrow.Size=U(panelWidth-86,18)
        headline.Position=U(16,29); headline.Size=U(panelWidth-80,33); headline.TextSize=26
        close.Position=U(panelWidth-58,10); close.Size=U(48,48)
        balancePlate.Position=U(14,69); balancePlate.Size=U(panelWidth-28,43)
        balance.Size=U(panelWidth-74,43)
        layoutTabs(16,121,panelWidth-36,6,45)
        sectionTitle.Visible=true; sectionTitle.Position=U(16,170); sectionTitle.Size=U(panelWidth-32,37)
        scroller.Position=U(12,210); scroller.Size=U(panelWidth-24,h-267)
        local fw=math.floor((panelWidth-44)/3)
        fx.Position=U(12,h-50); fx.Size=U(fw,44)
        mute.Position=U(20+fw,h-50); mute.Size=U(fw,44)
        unequip.Position=U(28+fw*2,h-50); unequip.Size=U(fw,44)
    else
        eyebrow.Position=U(22,25); eyebrow.Size=U(376,19)
        eyebrow.Visible=not compact; accent.Visible=not compact
        headline.Position=U(22,if compact then 10 else 42); headline.TextSize=if compact then 24 else 29
        headline.Size=U(panelWidth-115,36)
        close.Position=U(panelWidth-69,if compact then 8 else 21); close.Size=U(49,52)
        balancePlate.Position=U(22,if compact then 52 else 86); balancePlate.Size=U(panelWidth-44,39)
        balance.Position=U(39,0); balance.Size=U(panelWidth-89,39)
        local tabY=if compact then 99 else 137
        layoutTabs(22,tabY,panelWidth-44,8,48)
        sectionTitle.Visible=not compact; sectionTitle.Position=U(22,193); sectionTitle.Size=U(panelWidth-44,28)
        scroller.Position=U(16,if compact then 154 else 224)
        scroller.Size=U(panelWidth-32,h-(if compact then 218 else 293))
        fx.Position=U(22,h-60); fx.Size=U(145,46)
        mute.Position=U(176,h-60); mute.Size=U(146,46)
        unequip.Position=U(331,h-60); unequip.Size=U(147,46)
    end
    panel.Size=U(panelWidth,h)
    local cw=math.min(420,panelWidth-26)
    confirmFrame.Size=U(cw,172)
    confirmTitle.Size=U(cw-28,29); confirmText.Size=U(cw-28,68)
    local bw=math.floor((cw-34)/2)
    confirmYes.Position=U(14,116); confirmYes.Size=U(bw,44)
    confirmNo.Position=U(20+bw,116); confirmNo.Size=U(bw,44)
    collectionRoot.Position=scroller.Position
    collectionRoot.Size=scroller.Size
    local footerY=if landscape then h-46 else h-52
    local settingsW=if portrait then 76 else 104
    local fw=math.floor((panelWidth-36-settingsW-18)/3)
    settings.Position=U(12,footerY); settings.Size=U(settingsW,44)
    fx.Position=U(18+settingsW,footerY); fx.Size=U(fw,44)
    mute.Position=U(24+settingsW+fw,footerY); mute.Size=U(fw,44)
    unequip.Position=U(30+settingsW+2*fw,footerY); unequip.Size=U(fw,44)
    panelScale.Scale=panelTarget
    local scale=math.clamp(math.min((v.X-22)/396,if compact then .90 else v.Y/620),.56,1)
    dockScale.Scale=1
    Rail.place(petRail,v.X,v.Y);Rail.place(shopRail,v.X,v.Y)
    skillScale.Scale=scale
    noticeScale.Scale=scale
    skipScale.Scale=math.max(.91,scale)
    if portrait then
        -- Reflow horizontally before scaling. A 320px safe area used to
        -- shrink the persistent Later button to 38.5px; keep the 44px action.
        local revealWidth=math.clamp(math.floor(v.X-24),256,338)
        local contentWidth=revealWidth-36
        reveal.Size=U(revealWidth,456)
        revealStripe.Size=U(3,422)
        revealWell.Position=U(math.floor((revealWidth-216)/2),10)
        revealRarity.Position=U(18,235); revealRarity.Size=U(contentWidth,22)
        revealName.Position=U(18,261); revealName.Size=U(contentWidth,52)
        revealStatus.Position=U(18,315); revealStatus.Size=U(contentWidth,37)
        equipReveal.Position=U(18,354); equipReveal.Size=U(contentWidth,52)
        laterReveal.Position=U(18,408); laterReveal.Size=U(contentWidth,44)
        revealTarget=math.clamp(math.min((v.X-24)/revealWidth,(v.Y-24)/456,1),.4,1)
    else
        reveal.Size=U(520,250)
        revealStripe.Size=U(3,218)
        revealWell.Position=U(20,16)
        revealRarity.Position=U(250,35); revealRarity.Size=U(251,20)
        revealName.Position=U(250,57); revealName.Size=U(251,54)
        revealStatus.Position=U(250,114); revealStatus.Size=U(251,39)
        equipReveal.Position=U(250,153); equipReveal.Size=U(250,44)
        laterReveal.Position=U(250,202); laterReveal.Size=U(250,44)
        revealTarget=math.clamp(math.min((v.X-24)/520,(v.Y-24)/250,1),.4,1)
    end
    revealScale.Scale=if revealPersistent then revealTarget else revealTarget*.7
    if panel.Visible and (wasLandscape~=landscape or wasPortrait~=portrait or oldWidth~=panelWidth or oldCard~=shortCardHeight or oldBodyH~=collectionRoot.Size.Y.Offset) then refreshRows() end
end
resize()
listen(gui:GetPropertyChangedSignal("AbsoluteSize"),resize)
local function follow(plr)
    if stopped then return end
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
listen(Players.PlayerAdded,watch)
listen(Players.PlayerRemoving,function(plr)
    if watchers[plr] then watchers[plr]:Disconnect(); watchers[plr]=nil end
    Visuals.cleanup(plr)
end)
listen(player:GetAttributeChangedSignal("LowFX"),function()
    fx.Text=if player:GetAttribute("LowFX") then "FX Light" else "FX Full"
    for target,record in pairs(activeTweens) do
        if player:GetAttribute("LowFX") then activeTweens[target]=nil; record.tween:Cancel(); if target.Parent then for k,v in pairs(record.props) do target[k]=v end end end
    end
    if panel.Visible and tab=="Collection" then refreshHero() end
    for _,plr in Players:GetPlayers() do follow(plr) end
end)
listen(player.CharacterRemoving,function() hatchNotice.serial+=1;hatchNotice.message=nil;hatchNotice.shown=false;hatchNotice.lastEffect=nil;hatchNotice.phase="fx"; pendingReveal=nil; clearReveal(); finishHatch(); toggle(false) end)
local function updateState(new)
    if type(new)~="table" then return end
    local old=state
    state=new
    passive:sync(new.passiveClock)
    received=true
    pendingInventoryUntil=0
    local v2=Inventory.v2(new)
    local exp=Expedition.available(new)
    if teamTab.Visible~=v2 or expeditionTab.Visible~=exp then
        teamTab.Visible=v2
        expeditionTab.Visible=exp
        resize()
        if not v2 and (tab=="Team" or tab=="Stacks") or not exp and tab=="Expedition" then setTab("Collection") end
    end
    unequip.Text=if v2 then "Manage team" else "Unequip"
    if pendingFusion then
        if new.message=="Fusion complete" then
            selectedStack=Inventory.findStack(new,pendingFusion.species,pendingFusion.variant,pendingFusion.toTier)
            selectedPet=pendingFusion.species
            announce("Fusion complete • "..pendingFusion.toTier.." tier")
            pendingFusion=nil
        elseif type(new.message)=="string" and new.message:find("Need three",1,true) then pendingFusion=nil end
    end
    if confirmKey and not Inventory.fusion(new,confirmKey) then closeConfirm() end
    if expectedPrestige~=nil and not Expedition.rechart(new,expectedPrestige) then expectedPrestige=nil end
    if expectedPurchase~=nil and not purchaseConfirm(new,expectedPurchase) then expectedPurchase=nil end
    if expeditionMode=="Routes" and not Route.present(new) then expeditionMode=if Shop.available(new) then "Shop" else "Claims" end
    if expeditionMode=="Shop" and not Shop.available(new) then expeditionMode="Claims" end
    if panel.Visible and tab=="Expedition" and exp then
        local last=new.expedition.lastReceipt
        local oldLast=old.expedition and old.expedition.lastReceipt
        local fresh=last and (not oldLast or last.id~=oldLast.id)
        local scroll=scroller.CanvasPosition
        refreshRows()
        scroller.CanvasPosition=if fresh then Vector2.zero else scroll
    end
    if panel.Visible and (tab=="Collection" or tab=="Team" or tab=="Stacks" or tab=="Eggs" or tab=="Limited") then
        local changed=new.equipped~=old.equipped or Inventory.changed(old,new) or ((tab=="Eggs" or tab=="Limited") and not Inventory.sameOdds(old,new,Catalog.allEggs()))
        for _,id in ipairs(petIds) do if ((new.owned or {})[id] or 0)~=((old.owned or {})[id] or 0) then changed=true; break end end
        if changed then
            local scroll=scroller.CanvasPosition
            refreshRows()
            scroller.CanvasPosition=scroll
        end
    end
    if new.message and new.message:match("^Hatched ") then
        local id=new.hatchPresentationId
        local seen=hatchNotice.validId(id)
        local fresh=if seen then id>hatchNotice.latestId else
            new.message~=old.message or (type(new.tokens)=="number" and type(old.tokens)=="number" and new.tokens<old.tokens)
        if fresh then
            if notice.Visible and noticeText.Text:match("^Hatched ") then notice.Visible=false end
            hatchNotice.serial+=1
            hatchNotice.message=new.message
            hatchNotice.shown=false
            hatchNotice.phase="waiting"
            if seen then hatchNotice.latestId=id end
            if not seen and hatchNotice.lastEffect==new.message then
                -- Legacy test/older packet: match the next corresponding
                -- state, without a short wall-clock cutoff.
                hatchNotice.message=nil
                hatchNotice.lastEffect=nil
                hatchNotice.phase="fx"
            else
                local seq,message=hatchNotice.serial,new.message
                task.delay(8,function() hatchNotice.deliver(seq,message) end)
            end
        end
    elseif new.message and new.message~=old.message and not new.message:match("^%+%d+ pet tokens$") and new.message~="Fusion complete" then
        announce(new.message)
    end
    if new.equipped~=old.equipped and new.equipped=="" then finishHatch() end
    if new.equipped~="" and new.equipped~=nil then
        learnedEquip=true
        if Inventory.v2(new) then
            if revealStackKey and Inventory.count(new,revealStackKey)>revealStackCount then clearReveal(); announce("Added to your companion team") end
        elseif revealId==new.equipped then clearReveal(); announce(if passive.manualZone() then "Equipped • aim and try your companion skill" else "Equipped • rescue skills are available in Outer Harbor") end
    end
    -- Always visible, also on phones where the section title is hidden.
    expeditionBalance()
end
listen(State.OnClientEvent,updateState)
for _,attr in ipairs({"JumpUnlockedStage","JumpAppliedStage"}) do
    listen(player:GetAttributeChangedSignal(attr),function()
        if panel.Visible and tab=="Expedition" and expeditionMode=="Routes" then
            local scroll=scroller.CanvasPosition; refreshRows(); scroller.CanvasPosition=scroll
        end
    end)
end
listen(Effects.OnClientEvent,function(event,owner,id,position,extra)
    if not Catalog.Pets[id] or typeof(position)~="Vector3" then return end
    if event=="PassiveClock" then
        if owner==player and type(extra)=="table" then passive:sync(extra.passiveClock) end
        return
    end
    if event=="SkillCancel" then Visuals.cancelSkill(owner); return end
    if event=="PassivePulse" then
        if owner==player and passive:pulse(state,id,extra) then Visuals.passive(id,position,extra,owner) end
        return
    end
    local reduced=player:GetAttribute("LowFX")==true
    local mine=owner==player
    local r=root()
    if not mine and (not r or (position-r.Position).Magnitude>140) then return end
    if event=="Hatch" then
        local alreadyNamed=false
        if mine then
            local preview=type(extra)=="table" and extra.preview==true
            if not preview then
                local presentation=type(extra)=="table" and extra.hatchPresentationId
                local variant=type(extra)=="table" and type(extra.award)=="table" and extra.award.variant
                local message="Hatched "..Catalog.Pets[id].name..(if variant and variant~="Normal" then " ["..variant.."]" else "")
                if hatchNotice.validId(presentation) then
                    if presentation<hatchNotice.latestId or (presentation==hatchNotice.latestId and hatchNotice.phase=="fx") then return end
                    alreadyNamed=presentation==hatchNotice.latestId and hatchNotice.shown
                    hatchNotice.latestId=presentation
                    hatchNotice.phase="fx"
                    hatchNotice.serial+=1
                    hatchNotice.message=nil
                    hatchNotice.shown=false
                    hatchNotice.lastEffect=nil
                elseif hatchNotice.message==message then
                    alreadyNamed=hatchNotice.shown
                    hatchNotice.serial+=1
                    hatchNotice.message=nil
                    hatchNotice.shown=false
                    hatchNotice.phase="fx"
                else
                    hatchNotice.lastEffect=message
                end
            end
            if notice.Visible and noticeText.Text:match("^Hatched ") then notice.Visible=false end
            closePanel()
            clearReveal()
            hatchSequence+=1
            hatchSafeAt=os.clock()+1.3
            pendingReveal={id=id,preview=preview,award=if type(extra)=="table" then extra.award else nil}
        end
        if alreadyNamed then
            -- A missing FX packet already showed the saved result; a late
            -- effect may present its final actionable card, not a closed egg.
            finishHatch()
            return
        end
        local ok,_,duration=pcall(Visuals.hatch,id,position,reduced,mine,owner,extra)
        if not ok then
            if mine then finishHatch() end
            return
        end
        if mine then
            local seconds=if type(duration)=="number" then duration else (if reduced or Catalog.Pets[id].rarity~="Mythic" then .75 else 3.6)
            skip.Visible=seconds>.3
            notice.Visible=false
            skipUntil=os.clock()+seconds+.15
            local seq=hatchSequence
            task.delay(math.max(0,seconds*.72),function()
                if not stopped and seq==hatchSequence and not skip.Visible then showPendingReveal() end
            end)
        end
    elseif event=="SkillStart" or event=="SkillMark" or event=="SkillRelease" or event=="SkillExpire" then
        if mine and event=="SkillRelease" and (state.preview or "")=="" then firstSkillDone=true end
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
hatchNotice.seasonCheck=0
local function render()
    local t=os.clock()
    local server=workspace:GetServerTimeNow()
    if server>=hatchNotice.seasonCheck then
        hatchNotice.seasonCheck=math.floor(server)+1
        local available=Catalog.eggActive(Catalog.LimitedEgg,server)
        if panel.LimitedEggTab.Visible~=available then
            panel.LimitedEggTab.Visible=available
            if not available and tab=="Limited" then setTab("Eggs") end
            resize()
        end
    end
    if t>=messageUntil then notice.Visible=false end
    if reveal.Visible and t>=revealUntil then clearReveal() end
    if reveal.Visible and equipReveal.Visible then
        local slots,reason=Inventory.add(state,revealStackKey)
        local isV2=Inventory.v2(state)
        local ready=if isV2 then slots~=nil and t>=equipReadyAt and t>=pendingInventoryUntil else Policy.canEquip(t,equipReadyAt,revealId,state.owned or {})
        local justReady=ready and not equipReveal.Selectable
        equipReveal.Active=ready==true
        equipReveal.Selectable=ready==true
        if justReady and revealPersistent and GuiService.SelectedObject==laterReveal and Inputs:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject=equipReveal end
        equipReveal.BackgroundColor3=if ready then gold else hex("514461")
        equipReveal.TextColor3=if ready then cream else muted
        equipReveal.Text=if ready then (if isV2 then "ADD TO TEAM" else "EQUIP COMPANION") elseif isV2 and reason=="Team full" then "TEAM FULL" elseif isV2 and reason=="No free copy" then "ALREADY EQUIPPED" else "Preparing companion…"
        equipProgress.Visible=not ready and t<equipReadyAt
        equipProgress.Size=UDim2.new(math.clamp(1-(equipReadyAt-t)/1.3,0,1),0,0,3)
    end
    if skip.Visible then
        notice.Visible=false
        if t>=skipUntil or (Visuals.hatchRunning and not Visuals.hatchRunning()) then finishHatch() end
    end
    if heroEquip and heroEquip.Parent and selectedPet and ((state.owned or {})[selectedPet] or 0)>0 then
        if Inventory.v2(state) then
            local slots,reason=Inventory.add(state,selectedStack)
            local ready=slots~=nil and t>=hatchSafeAt and t>=pendingInventoryUntil
            heroEquip.Active=ready
            heroEquip.Selectable=ready
            heroEquip.Text=if ready then "ADD" elseif reason=="Team full" then "FULL" elseif reason=="No free copy" then "NO FREE" else "WAIT"
            heroEquip.BackgroundColor3=if ready then gold else hex("415660")
            heroEquip.TextColor3=if ready then cream else muted
        elseif state.equipped~=selectedPet then
            local ready=Policy.canEquip(t,hatchSafeAt,selectedPet,state.owned or {})
            heroEquip.Active=ready
            heroEquip.Selectable=ready
            heroEquip.Text=if ready then "EQUIP" else "PREPARING…"
            heroEquip.BackgroundColor3=if ready then gold else hex("415660")
            heroEquip.TextColor3=if ready then cream else muted
        end
    end
    local saved=(player:GetAttribute("Saved") or 0)>0
    local step=Policy.firstStep(saved,ownedCount(),state.equipped,firstSkillDone)
    -- CharacterRemoving can arrive after the wrapper has detached. Clear
    -- only this invalid menu; ordinary hatch controls and close remain live.
    if panel.Visible and (not Rail.characterReady(player) or Rail.transitionBusy(player,gui.Parent)) then closePanel() end
    local railVisible=not panel.Visible and not skip.Visible and not reveal.Visible and not Rail.blocked(player,gui.Parent)
    openBtn.Visible=railVisible;shopBtn.Visible=railVisible
    Rail.available(petRail,railVisible)
    local shopReady=Shop.available(state) and Expedition.available(state)
    Rail.available(shopRail,railVisible and shopReady)
    Rail.badge(shopRail,if shopReady then nil else "WAIT")
    Rail.label(petRail,if received and step=="equip" then "Equip" else "Pets")
    if saved and not invited then
        invited=true

    end
    openBtn.Text=if received and step=="equip" then "EQUIP PET\n"..(state.tokens or 0).." TOKENS" elseif received and step~="rescue" then "COMPANIONS\n"..(state.tokens or 0).." TOKENS" elseif received then "PET TOKENS\n"..(state.tokens or 0) else "COMPANIONS"
    if panel.Visible then
        if tab=="Eggs" or tab=="Limited" then
            local adjusted=eggButtons[1] and eggButtons[1].adjusted
            local oddsText=if adjusted then (if (state.luckMultiplier or 1)>1 then "Luck and guarantees included" else "Guarantees included") else "All hatches count toward guarantees"
            if Inventory.v2(state) and state.practiceOnly then
                local event=Weather.at(server).event
                if event then oddsText..="  |  Practice "..string.format("%.0f%%",event.variantBps/100).." "..Inventory.label(event.variant).." variant • separate earned roll" end
            end
            sectionTitle.Text="Pet Egg Market  •  "..oddsText
        elseif tab=="Collection" then
            local chosen=selectedPet and Catalog.Pets[selectedPet]
            local learned=selectedPet and ((state.owned or {})[selectedPet] or 0)>0
            if Inventory.v2(state) then
                local stack=selectedStack and Inventory.inventory(state)[selectedStack]
                sectionTitle.Text="TEAM "..#Inventory.slots(state).."/4  •  "..(if stack and chosen then "Free ×"..Inventory.free(state,selectedStack).." / Equipped ×"..Inventory.count(state,selectedStack).." • "..chosen.skill else ownedCount().." of "..#petIds.." discovered")
            else
                sectionTitle.Text=if learned and chosen then "ARCHIVE  /  "..ownedCount().." of "..#petIds.." discovered • "..chosen.skill elseif state.equipped=="" and ownedCount()>0 then "02  /  Equip a companion for your next rescue" else "ARCHIVE  /  "..ownedCount().." of "..#petIds.." discovered"
            end
        elseif tab=="Team" then sectionTitle.Text="TEAM "..#Inventory.slots(state).."/4 • first slot manual / move near ducks for auto rescue"
        elseif tab=="Stacks" then sectionTitle.Text="STACKS / "..(selectedPet and Catalog.Pets[selectedPet].name or "Companion").." • fuse exactly 3 free copies"
        elseif tab=="Expedition" then sectionTitle.Text=if expeditionMode=="Routes" then "PRACTICE / Stormglass gate certificates" elseif expeditionMode=="Shop" then "PRACTICE / Earned shop / one item per slot" elseif expeditionMode=="Wheel" then "PRACTICE / Free physical milestones" elseif expeditionMode=="Voyage" then "PRACTICE / Rebirth keeps lifetime progress" else "PRACTICE / Earned expedition rewards"
        end
    end
    local r=root()
    local inputType=Inputs:GetLastInputType()
    if r and (inputType==Enum.UserInputType.MouseMovement or inputType==Enum.UserInputType.Keyboard) and not panel.Visible and not skip.Visible then
        local inset=GuiService:GetGuiInset()
        local pos=Inputs:GetMouseLocation()-inset
        local over=false
        for _,obj in player.PlayerGui:GetGuiObjectsAtPosition(pos.X,pos.Y) do
            if obj:IsDescendantOf(gui) and (obj:IsDescendantOf(skillDock) or obj:IsDescendantOf(openBtn) or obj:IsDescendantOf(shopBtn) or obj:IsDescendantOf(reveal)) then over=true; break end
        end
        if not over then lastMouseAim=aim(false) end
    end
    -- Let the rescue game's existing danger warning take priority over this panel.
    local epoch=Dock:GetAttribute("Epoch")
    if (panel.Visible or reveal.Visible) and r and type(epoch)=="number" then
        local human=player.Character:FindFirstChildOfClass("Humanoid")
        if human and Config.feet(r,human)<Config.WaterLine then
            if panel.Visible then toggle(false) end
            if reveal.Visible then clearReveal() end
        end
        local lane,along,side=Config.locate(r.Position.X,r.Position.Z)
        local dist=Config.wave(workspace:GetServerTimeNow()-epoch,lane)
        local dir=Config.Lanes[lane]
        local v=r.AssemblyLinearVelocity
        local starter=(player:GetAttribute("MapZone") or "starter")=="starter"
        local safe=hasHub and Hub.onHubSafe(r.Position.X,r.Position.Z)
        local impact=starter and not safe and Config.contact(dist,along,v.X*dir.x+v.Z*dir.z,side)
        if not starter and passive.outerHazard and player:GetAttribute("MapZone")=="outer" then
            local f=passive.outerHazard.forecast(workspace:GetServerTimeNow(),r.Position.X,r.Position.Z,tonumber(player:GetAttribute("JumpAppliedPower")) or 58,v.Z)
            impact=f and f.active and f.seconds or nil
        end
        if impact and impact<1.45 then if panel.Visible then toggle(false) end; if reveal.Visible then clearReveal() end; announce("Wave ahead • jump!") end
    end
    for _,item in ipairs(eggButtons) do
        local afford,label=hatchStatus(item.egg,r,t)
        item.distance.Text=label
        item.distance.TextColor3=if afford then mint else cream
        item.button.BackgroundColor3=if afford then item.accent else hex("334D60")
        item.button.TextColor3=if afford then cream else muted
    end
    local id=activeId()
    local pet=Catalog.Pets[id]
    skillDock.Visible=not panel.Visible and not skip.Visible and not reveal.Visible and pet~=nil and player:GetAttribute("LocalUpgradeOpen")~=true
    local manual=passive.manualZone()
    local fighting=manual and state.phase and state.phase~=""
    local input=Inputs:GetLastInputType()
    local controller=input.Name:find("Gamepad")~=nil
    local touch=input==Enum.UserInputType.Touch
    local compactSkill=not fighting
    local width=if touch then 210 else 288
    local controlMin=math.ceil(44/math.max(.56,skillScale.Scale))
    local compactCastHeight=math.max(controlMin,if touch then 72 else 52)
    local compactCastWidth=math.max(controlMin,70)
    local baseHeight=math.max(if touch then 89 else 68,compactCastHeight+16)
    local fightHeight=math.max(126,74+controlMin+8)
    local extraHeight=passive:render(state,server,skillDock.Visible and compactSkill and (player:GetAttribute("MapZone") or "starter")~="starter",width)
    -- Outer Harbor supports active and passive rescue; later expeditions retain passive only.
    if not manual and extraHeight==0 then skillDock.Visible=false end
    local height=if not manual then 48 elseif compactSkill then baseHeight+extraHeight else fightHeight
    if passive.dockHeight~=height or passive.dockTouch~=touch or passive.dockManual~=manual or passive.controlMin~=controlMin then
        passive.dockHeight,passive.dockTouch,passive.dockManual,passive.controlMin=height,touch,manual,controlMin
        skillAccent.Visible,skillName.Visible,skillHint.Visible,cast.Visible=manual,manual,manual,manual
        if compactSkill then
            skillDock.Size=U(width,height)
            skillDock.Position=UDim2.new(.5,0,1,-12)
            -- Grow upward so the cast target stays fixed when the auto row appears.
            skillAccent.Position=U(10,7+extraHeight); skillAccent.Size=U(21,2)
            skillName.Position=U(10,11+extraHeight); skillName.Size=U(width-24-compactCastWidth,20); skillName.TextSize=14
            skillHint.Position=U(10,32+extraHeight); skillHint.Size=U(width-24-compactCastWidth,if touch then 48 else 31); skillHint.TextSize=12
            cast.Position=U(width-8-compactCastWidth,8+extraHeight); cast.Size=U(compactCastWidth,compactCastHeight)
        else
            skillDock.Size=U(370,fightHeight)
            skillDock.Position=UDim2.new(.5,0,1,if touch then -100 else -16)
            skillAccent.Position=U(14,9); skillAccent.Size=U(31,3)
            skillName.Position=U(52,1); skillName.Size=U(305,30); skillName.TextSize=16
            skillHint.Position=U(14,34); skillHint.Size=U(342,30); skillHint.TextSize=13
            cast.Position=U(10,74)
        end
    end
    reticle.Visible=manual and skillDock.Visible and (controller or touch)
    if not pet then return end
    skillAccent.BackgroundColor3=rarityColor(pet)
    skillName.Text=(if state.preview==id then "PRACTICE · " else "")..tostring(pet.skill or "Skill")
    local key=if controller then "X" elseif touch then "Tap" else "Q"
    local cool=math.max(0,(state.cooldownUntil or 0)-server)
    coolProgress.Visible=manual and cool>0 and not fighting
    coolProgress.Size=UDim2.new(math.clamp(1-cool/math.max(1,pet.cooldown or 1),0,1),0,0,3)
    local markMode=fighting and id=="jackal"
    commit.Visible=markMode
    undo.Visible=markMode
    if fighting then
        local controlH=math.max(44,controlMin)
        cast.Size=if markMode then U(138,controlH) else U(350,controlH)
        undo.Size=U(83,controlH);commit.Size=U(114,controlH)
    end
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
        cast.Text=string.format("%.1fs",cool)
    else
        skillHint.Text=if instructions then instructions[1].." • Aim first" elseif not firstSkillDone then "Aim near ducks → "..(if touch then "tap skill" else key) else (if pet.scoopCap then string.format("Up to %d ducks / %d studs",pet.scoopCap,pet.scoopRadius) else "Scoop nearby ducks")
        cast.Text="SKILL\n"..key
    end
end
local function teardown()
    if stopped then return end
    stopped=true;hatchSequence+=1;pendingReveal=nil
    stopEggPrompts()
    for _,c in ipairs(connections) do c:Disconnect() end
    table.clear(connections)
    for plr,c in pairs(watchers) do c:Disconnect();Visuals.cleanup(plr);watchers[plr]=nil end
    Visuals.skip()
    for target,record in pairs(activeTweens) do activeTweens[target]=nil;record.tween:Cancel() end
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject=nil end
    clearRows();clearReveal()
    player:SetAttribute("LocalPetPanelOpen",false)
    Context:UnbindAction("PetCast");Context:UnbindAction("PetRouteCommit");Context:UnbindAction("PetUndoRoute")
    if gui.Parent then gui:Destroy() end
end
script.Destroying:Connect(teardown)
listen(gui.Destroying,teardown)
setTab("Eggs")
task.spawn(function()
    while not stopped and gui.Parent do
        render()
        if not received then Action:FireServer("State") end
        task.wait(if received then .08 else 1)
    end
end)
print("[Ducks] Pet collection ready • P / LB opens, Q / X casts, R / RB releases Jackal, T / LT undoes mark, F8 Studio preview")
