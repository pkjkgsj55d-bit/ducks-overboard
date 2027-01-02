-- Built once per player. Standard movement + jump remain under Roblox's controls.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Input=game:GetService("UserInputService")
local Select=game:GetService("GuiService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local C=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local hasHub,Hub=pcall(function() return require(Rep.Shared.MapExpansionPolicy) end)
local hasHazard,Hazard=pcall(function() return require(Rep.Shared.Main1HazardRules) end)
local hasOuter,Outer=pcall(function() return require(Rep.Shared.OuterRescueRoute) end)
local Unlocks=require(Rep.Shared:WaitForChild("Rescue")).Unlocks
local Catalog=require(Rep.Shared:WaitForChild("PetCatalog"))
local FirstEgg=Catalog.Eggs[1]
local Mission=require(Rep.Shared:WaitForChild("Mission"))
local Layout=require(script.Parent:WaitForChild("HudLayout"))
local Rail=require(script.Parent:WaitForChild("HarborRail"))
local Net=Rep:WaitForChild("Dock")
local feedback=Net:WaitForChild("Feedback")
local trimEvent=Net:WaitForChild("Trim")
local swapEvent=Net:WaitForChild("Swap")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local function now() return workspace:GetServerTimeNow()-epoch end

-- Rescue navigation belongs to the same expedition visual system as PetLookout.
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("091722"),hex("153442"),hex("FFF4D7"),hex("EBC27A"),hex("8CE8DA"),hex("FF8E81")
local mutedText=hex("9CAFC1")
local U=UDim2.fromOffset
local function make(parent,cls,props)
    local i=Instance.new(cls)
    for k,v in pairs(props) do i[k]=v end
    i.Parent=parent
    return i
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{
    Name="Lookout",ResetOnSpawn=false,DisplayOrder=3,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,
})
local function round(obj,r)
    make(obj,"UICorner",{CornerRadius=UDim.new(0,r)})
    return obj
end
local function box(parent,x,y,w,h,color,r)
    return round(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=color,BorderSizePixel=0}),r or 9)
end
local function line(parent,x,y,w,h,color)
    return box(parent,x,y,w,h,color,2)
end
local function txt(parent,x,y,w,h,value,size,color,left,font)
    return make(parent,"TextLabel",{
        Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,Text=value,TextSize=size,TextWrapped=true,
        TextColor3=color or cream,Font=font or Enum.Font.GothamBold,
        TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
    })
end
local function grad(obj,a,b,angle)
    return make(obj,"UIGradient",{Color=ColorSequence.new(a,b),Rotation=angle or 90})
end
local function stroke(obj,c,alpha,width)
    return make(obj,"UIStroke",{Color=c,Transparency=alpha or .6,Thickness=width or 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function glass(parent,x,y,w,h,r)
    local f=box(parent,x,y,w,h,mid,r)
    grad(f,hex("21445C"),hex("091A2B"),110)
    local border=stroke(f,hex("6F9CB1"),.56,1)
    return f,border
end
-- A new transition replaces the old one; changing motion settings snaps the current state.
local activeTweens=setmetatable({}, {__mode="k"})
local function animate(object,time,props,kind)
    local previous=activeTweens[object]
    if previous and previous.tween.Cancel then previous.tween:Cancel() end
    activeTweens[object]=nil
    if time<=0 or player:GetAttribute("LowFX") then
        for k,v in pairs(props) do object[k]=v end
        return
    end
    local tw=Tween:Create(object,TweenInfo.new(time,kind or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
    local record={tween=tw,props=props}
    activeTweens[object]=record
    if tw.Completed then tw.Completed:Connect(function() if activeTweens[object]==record then activeTweens[object]=nil end end) end
    tw:Play()
end
player:GetAttributeChangedSignal("LowFX"):Connect(function()
    if not player:GetAttribute("LowFX") then return end
    for object,data in pairs(activeTweens) do
        if data.tween.Cancel then data.tween:Cancel() end
        if object.Parent then for k,v in pairs(data.props) do object[k]=v end end
    end
    table.clear(activeTweens)
end)
local function scale(obj)
    return make(obj,"UIScale",{Scale=1})
end
local function button(parent,x,y,w,h,str,bg)
    local b=round(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),BorderSizePixel=0,AutoButtonColor=false,Selectable=true,
        BackgroundColor3=bg,Text=str,TextSize=14,TextWrapped=true,Font=Enum.Font.GothamBold,TextColor3=ink}),9)
    grad(b,Color3.new(1,1,1),hex("B6C9D0"),90)
    local ring=stroke(b,cream,.75)
    local s=scale(b)
    b.MouseEnter:Connect(function() animate(s,.13,{Scale=1.025}); animate(ring,.13,{Transparency=.2}) end)
    b.MouseLeave:Connect(function() animate(s,.13,{Scale=1}); animate(ring,.13,{Transparency=.75}) end)
    b.MouseButton1Down:Connect(function() animate(s,.08,{Scale=.95}) end)
    b.MouseButton1Up:Connect(function() animate(s,.15,{Scale=1},Enum.EasingStyle.Back) end)
    b.SelectionGained:Connect(function() animate(ring,.1,{Color=mint,Transparency=0}) end)
    b.SelectionLost:Connect(function() animate(ring,.1,{Color=cream,Transparency=.75}) end)
    return b
end
local function center(obj,y)
    obj.AnchorPoint=Vector2.new(.5,0)
    obj.Position=UDim2.new(.5,0,0,y)
end
-- Nautical instrument plate: immediate directive, physical duck silhouettes and separate earned totals.
-- Never turn the HUD into a dashboard; the harbor, flock and incoming wave are the hero.
local top,topEdge=glass(gui,0,0,386,108,12)
center(top,5)
local ts=scale(top)
local pulse=line(top,7,8,3,45,mint)
local album=button(top,318,7,48,50,"",gold)
album.Name="RescueJournalButton"
box(album,13,6,21,15,cream,8)
box(album,9,14,28,8,cream,4)
box(album,31,12,8,5,red,3)
box(album,28,9,3,3,ink,2)
txt(album,0,24,48,24,"JOURNAL",10,ink,false,Enum.Font.GothamBlack)
local status=txt(top,17,5,298,29,"Find a duckling",17,cream,true,Enum.Font.GothamBlack)
local hint=txt(top,17,34,298,23,"Save 3 to light the lighthouse",12,mint,true,Enum.Font.GothamMedium)
local flockPlate=box(top,8,59,370,22,hex("0B202F"),6)
local held=txt(flockPlate,5,0,98,22,"WITH YOU  0/6",12,cream,true,Enum.Font.GothamBlack)
local safe=txt(flockPlate,287,0,70,22,"SAFE  0/3",11,mint,false,Enum.Font.GothamBlack)
safe.Name="RepairSafeCounter"
local pips={}
local pipCount=math.min(6,C.Limit)
for i=1,pipCount do
    local cell=box(flockPlate,106+24*(i-1),2,21,18,hex("19354A"),5)
    cell.Name="CarryPip"..i
    local rim=stroke(cell,hex("6F9CB1"),.7)
    local body=box(cell,3,9,13,7,hex("39586A"),4)
    local head=box(cell,10,3,8,10,hex("39586A"),5)
    local beak=box(cell,17,7,4,3,hex("617180"),1)
    pips[i]={cell,rim,body,head,beak}
end
-- More than six ducks cannot fit as individual icons on a small phone.
-- The exact count/cap always remains visible; show a bounded progress meter
-- instead of tiny misleading extra pips. Upgrades never imply pet capacity.
local carryMeter=box(flockPlate,106,4,170,14,hex("19354A"),5)
carryMeter.Name="CarryCapacityMeter"
carryMeter.Visible=false
local carryFill=box(carryMeter,0,0,0,14,hex("285666"),5)
carryFill.Name="CarryCapacityFill"
local carryBonus=txt(carryMeter,0,0,170,14,"",10,cream,false,Enum.Font.GothamBlack)
carryBonus.Name="CarryPetBonus"
held.Name="RescueCarryCount"
local function capacity()
    local v=player:GetAttribute("CarryLimit")
    return if type(v)=="number" and v%1==0 and v>=C.Limit and v<=120 then v else C.Limit
end
local statRim=line(top,10,85,366,1,hex("507786"))
local wallet=txt(top,10,86,115,19,"Tokens  0",12,gold,true,Enum.Font.GothamBlack)
local currencyRail=Rail.wallet(gui)
local stars=txt(top,136,86,110,19,"LV 1 • 0 XP",12,mutedText,false,Enum.Font.GothamBold)
local crew=txt(top,250,86,126,19,"Crew  0/24",12,mint,false,Enum.Font.GothamBold)
local toast=glass(gui,0,0,300,32,8)
local zs=scale(toast)
local toastRest=UDim2.new(.5,0,0,117)
local toastStripe=line(toast,7,5,3,22,gold)
local notice=txt(toast,18,0,276,32,"",13,cream,true)
toast.Visible=false
local shade=make(gui,"Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=hex("05101A"),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,Active=false})
-- Only the journal family is restyled here. The objective/urgent HUD and
-- peripheral rail retain their exact existing sizing and presentation priority.
local function journalSurface(o,major)
    o.BackgroundColor3=Color3.new(1,1,1)
    local g=o:FindFirstChildOfClass("UIGradient")
    if g then g.Color=ColorSequence.new(hex("377A97"),hex("143047"))
    else Rail.gradient(o,"377A97","143047",110) end
    local border=Rail.rim(o,Rail.Palette.ink,if major then 3 else 2);border.Name="HarborSurfaceRim"
    if major then
        local header=Rail.shape(o,.025,.018,.95,.105,"FFFFFF",.22);header.Name="HarborHeaderBand"
        Rail.gradient(header,"FF947B","CD3B50",90);Rail.rim(header,Rail.Palette.ink,1.5)
        local rim=Rail.shape(o,.025,.006,.95,.024,Rail.Palette.coral,.45);rim.Name="HarborCoralRim"
        local foam=Rail.shape(o,.035,.007,.93,.012,Rail.Palette.foam,.5);foam.Name="HarborFoamCap"
        Rail.rim(foam,Rail.Palette.spray,1)
    end
end
local function journalAction(b)
    b.Font=Enum.Font.FredokaOne;b.TextColor3=cream;b.TextStrokeColor3=hex(Rail.Palette.ink);b.TextStrokeTransparency=0
    -- Original journal helper placed a UIGradient on the direct text button.
    -- Keep the real text solid; only the noninteractive sheen is shaded.
    for _,child in ipairs(b:GetChildren()) do if child:IsA("UIGradient") then child:Destroy() end end
    local border=Rail.rim(b,Rail.Palette.ink,2.5);border.Name="HarborButtonRim";border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local gloss=Rail.shape(b,.08,.06,.84,.10,"FFFFFF",.5);gloss.Name="HarborGloss";gloss.BackgroundTransparency=.42
    Rail.gradient(gloss,"FFFFFF","B8C8DF",90)
end
local function journalHeading(o)
    o.Font=Enum.Font.FredokaOne;o.TextStrokeColor3=hex(Rail.Palette.ink);o.TextStrokeTransparency=.16
end
local book=glass(gui,0,0,440,410,16)
journalSurface(book,true)
book.AnchorPoint=Vector2.new(.5,.5)
book.Position=UDim2.fromScale(.5,.5)
book.Visible=false
book.Name="RescueLog"
book.ZIndex=10
book.Active=true
local bs=scale(book)
local bookTarget=1
local bookPosition=UDim2.fromScale(.5,.5)
local refreshJournal
local chatBypass=false
local bookMark=line(book,21,15,30,3,gold)
local bookEyebrow=txt(book,21,21,298,16,"HARBOR  /  RESCUE",11,mint,true,Enum.Font.GothamMedium)
local bookTitle=txt(book,21,40,308,30,"Rescue journal",24,cream,true,Enum.Font.GothamBlack)
journalHeading(bookTitle)
local close=button(book,354,20,65,48,"CLOSE",cream);close.Modal=true;journalAction(close)
local chatHint=txt(book,16,30,100,26,"Chat open",13,cream,true,Enum.Font.GothamMedium)
chatHint.Name="JournalChatHint"
chatHint.Visible=false
local showAnyway=button(book,16,54,180,44,"SHOW LOG ANYWAY",mint);journalAction(showAnyway)
showAnyway.Name="JournalChatOverride"
showAnyway.Visible=false
showAnyway.Activated:Connect(function()
    chatBypass=true
    if refreshJournal then refreshJournal(true) end
end)
-- Keep the journal's controls comfortably sized; long contents scroll independently.
local pageHeight=608
local page=make(book,"ScrollingFrame",{
    Position=U(0,77),Size=UDim2.new(1,0,1,-87),CanvasSize=U(0,pageHeight),BackgroundTransparency=1,
    BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=mint,ScrollingDirection=Enum.ScrollingDirection.Y,
})
local infoPlate=box(page,16,0,400,46,hex("081B2A"),7)
stroke(infoPlate,hex("5D8599"),.72);journalSurface(infoPlate,false)
local info=txt(infoPlate,8,0,384,23,"",13,cream,true,Enum.Font.GothamBold)
local tokensInfo=txt(infoPlate,8,23,384,23,"",13,gold,true,Enum.Font.GothamBlack)
local rankInfo=txt(page,16,47,400,30,"",13,gold,true,Enum.Font.GothamMedium)
local orderCard=glass(page,20,62,400,86,10);journalSurface(orderCard,false)
local orderStripe=line(orderCard,9,11,3,65,gold)
local orderLabel=txt(orderCard,20,6,265,17,"ACTIVE MISSION",12,mint,true,Enum.Font.GothamBold)
local orderName=txt(orderCard,20,23,270,28,"",14,cream,true,Enum.Font.GothamBlack)
local orderTip=txt(orderCard,20,53,270,28,"",11,mutedText,true,Enum.Font.GothamMedium)
journalHeading(orderName)
local swap=button(orderCard,303,20,85,48,"SWAP",cream);journalAction(swap)
swap.Activated:Connect(function() swapEvent:FireServer() end)
-- Real canonical lighthouse objective, inserted as a responsive card above the archive.
local lightCard=glass(page,16,182,400,74,10);journalSurface(lightCard,false)
local lightStripe=line(lightCard,9,11,3,53,mint)
local lightStep=txt(lightCard,20,6,360,17,"",12,mint,true,Enum.Font.GothamBold)
local lightName=txt(lightCard,20,23,360,26,"",14,cream,true,Enum.Font.GothamBlack)
journalHeading(lightName)
local lightTrack=line(lightCard,20,55,360,6,hex("294557"))
local lightBar=line(lightCard,20,55,0,6,gold)
local collectionLabel=txt(page,16,154,400,22,"DUCKLINGS  /  EIGHT SPECIES",12,mint,true,Enum.Font.GothamBold)
local icons={}
for i,b in ipairs(C.Birds) do
    local x,y=20+(i-1)%4*102,178+math.floor((i-1)/4)*61
    local tile=box(page,x,y,94,55,hex("0E2639"),9)
    grad(tile,hex("284A5F"),hex("0B2233"),100);journalSurface(tile,false)
    local trim=stroke(tile,hex("668A9B"),.7)
    local body=box(tile,31,15,26,13,mid,7)
    local head=box(tile,43,7,15,17,mid,8)
    local beak=box(tile,55,15,8,5,hex("AF7D53"),3)
    local eye=box(tile,52,11,3,3,ink,2)
    icons[i]={body,txt(tile,4,31,86,23,"?",12,cream),head,beak,eye,trim,tile}
end
local goldLabel=txt(page,16,298,400,24,"Gold border = golden duckling rescued",12,gold,true,Enum.Font.GothamMedium)
local hatLabel=txt(page,16,318,350,24,"DUCK HATS  /  rescue milestones",12,mint,true,Enum.Font.GothamBold)
local styles={}
for i in ipairs(C.Hats) do
    styles[i]=button(page,20+(i-1)%3*135,344+math.floor((i-1)/3)*54,128,47,"",cream);journalAction(styles[i])
    styles[i].Activated:Connect(function()
        if (player:GetAttribute("Saved") or 0)>=Unlocks[i] then trimEvent:FireServer(i) end
    end)
end
local sound=button(page,20,458,195,46,"Audio • On",mint)
local effects=button(page,225,458,195,46,"Effects • Full",mint)
journalAction(sound);journalAction(effects)
local save=txt(page,20,510,400,24,"",12,mutedText,true,Enum.Font.GothamMedium)
local rulesLabel=txt(page,16,533,400,22,"RESCUE TOKENS / XP LEVELS",12,mint,true,Enum.Font.GothamBold)
local rules={
    txt(page,16,555,400,26,"Spend Rescue Tokens at the east Pet Egg Market.",12,cream,true),
    txt(page,16,581,400,26,"XP unlocks levels and titles; it is not spent.",12,cream,true),
    txt(page,16,607,400,26,"Six ducks = 21 XP; each extra duck adds 6 XP.",12,cream,true),
    txt(page,16,581,400,26,"Jump a wave with ducklings: +1 XP for each.",12,cream,true),
    txt(page,16,607,400,30,"Golden duck +8. Home together (3+ each): +3.",12,cream,true),
}
local muted=false
sound.Activated:Connect(function()
    muted=not muted
    player:SetAttribute("SoundOff",muted)
    sound.Text=if muted then "Audio • Off" else "Audio • On"
end)
effects.Activated:Connect(function()
    local low=not player:GetAttribute("LowFX")
    player:SetAttribute("LowFX",low)
    effects.Text=if low then "Effects • Light" else "Effects • Full"
end)
player:GetAttributeChangedSignal("LowFX"):Connect(function()
    effects.Text=if player:GetAttribute("LowFX") then "Effects • Light" else "Effects • Full"
end)
local function setBook(open)
    if open==book.Visible then return end
    book.Visible=open
    if open then toast.Visible=false end
    player:SetAttribute("LocalRescueJournalOpen",open)
    if open then
        if refreshJournal then refreshJournal(true) end
        shade.Visible=true
        shade.BackgroundTransparency=1
        bs.Scale=bookTarget*.94
        book.Position=bookPosition
        animate(shade,.16,{BackgroundTransparency=.58})
        animate(bs,.18,{Scale=bookTarget},Enum.EasingStyle.Quart)
        if Input.GamepadEnabled then Select.SelectedObject=close end
    else
        chatBypass=false
        shade.Visible=false
        if Select.SelectedObject and Select.SelectedObject:IsDescendantOf(book) then Select.SelectedObject=nil end
    end
end
player:SetAttribute("LocalRescueJournalOpen",false)
player:GetAttributeChangedSignal("LocalPetPanelOpen"):Connect(function()
    if player:GetAttribute("LocalPetPanelOpen") then setBook(false) end
end)
local function toggle()
    setBook(not book.Visible)
end
album.Activated:Connect(toggle)
close.Activated:Connect(function() setBook(false) end)
Input.InputBegan:Connect(function(input,consumed)
    if consumed or Input:GetFocusedTextBox() then return end
    local k=input.KeyCode
    if k==Enum.KeyCode.F or k==Enum.KeyCode.ButtonY or (book.Visible and k==Enum.KeyCode.ButtonB) then toggle() end
end)
local function resize()
    local v=gui.AbsoluteSize
    if v.X<24 or v.Y<24 then return end
    local a=Layout.top(v.X,v.Y,pipCount)
    local w=a.width
    top.Size=U(w,a.height)
    ts.Scale,zs.Scale=a.scale,a.scale
    status.Position=U(17,if a.compact then 2 else 5)
    status.Size=U(a.titleW,if a.compact then 26 else 29)
    status.TextSize=if a.compact then 16 else 17
    hint.Position=U(17,if a.compact then 27 else 34)
    hint.Size=U(a.titleW,if a.compact then 19 else 23)
    hint.TextSize=if a.compact then 11 else 12
    pulse.Size=U(3,a.slotY-11)
    album.Position=U(w-57,if a.compact then 1 else 5)
    album.Size=U(48,50)
    flockPlate.Position=U(8,a.slotY)
    flockPlate.Size=U(w-16,22)
    safe.Position=U(a.safeX-8,0)
    carryMeter.Position=U(a.slotsX+1,4)
    carryMeter.Size=U(a.safeX-a.slotsX-13,14)
    carryBonus.Size=U(a.safeX-a.slotsX-13,14)
    for i,pip in ipairs(pips) do
        local sw=a.slotW
        pip[1].Position=U(a.slotsX-8+(i-1)*(sw+3),2)
        pip[1].Size=U(sw,18)
        local iconX=math.max(0,math.floor((sw-18)/2))
        pip[3].Position=U(iconX,9)
        pip[3].Size=U(math.min(13,sw-3),7)
        pip[4].Position=U(iconX+math.min(9,sw-9),3)
        pip[5].Position=U(iconX+math.min(16,sw-5),7)
    end
    statRim.Position=U(10,a.statsY-1); statRim.Size=U(w-20,1)
    local col=math.floor((w-20)/3)
    for i,label in ipairs({wallet,stars,crew}) do
        label.Position=U(10+(i-1)*col,a.statsY)
        label.Size=U(col,20)
        label.TextSize=if w<325 then 11 else 12
    end
    toast.Size=U(a.toastWidth,32)
    notice.Size=U(a.toastWidth-23,32)
    center(toast,a.toastY); toastRest=toast.Position
    animate(toast,0,{Position=toastRest})
    if refreshJournal then refreshJournal(true) end
end
local chatService
pcall(function() chatService=game:GetService("TextChatService") end)
local function chatBounds(v)
    -- Public TextChatService geometry only; never change chat or inspect messages.
    local ok,bounds,ready=pcall(function()
        if not chatService then return nil,false end
        local rects={}
        local available=false
        for _,class in ipairs({"ChatWindowConfiguration","ChatInputBarConfiguration"}) do
            local cfg=chatService:FindFirstChildOfClass(class)
            if cfg then
                available=true
                if cfg.Enabled then
                    local pos,size=cfg.AbsolutePosition,cfg.AbsoluteSize
                    table.insert(rects,{x=pos.X,y=pos.Y,w=size.X,h=size.Y})
                end
            end
        end
        return Layout.chatBounds(v.X,v.Y,rects),available
    end)
    if ok and ready then return bounds end
    return Layout.fallbackChat(v.X,v.Y)
end
local lastJournalLayout
refreshJournal=function(force)
    local v=gui.AbsoluteSize
    if v.X<24 or v.Y<24 then return end
    local j=Layout.journalPlacement(v.X,v.Y,if chatBypass then nil else chatBounds(v))
    -- Only reflow on geometry changes, not every frame of gameplay.
    local signature=string.format("%.1f:%.1f:%d:%d:%.3f:%s",j.x,j.y,j.width,j.height,j.scale,tostring(j.chatNotice))
    if not force and signature==lastJournalLayout then return end
    lastJournalLayout=signature
    bookTarget=j.scale
    bookPosition=U(j.x,j.y)
    animate(bs,0,{Scale=bookTarget})
    animate(book,0,{Position=bookPosition})
    book.Size=U(j.width,j.height)
    local paused=j.chatNotice==true
    bookMark.Visible=not paused
    bookEyebrow.Visible=not paused
    page.Visible=not paused
    chatHint.Visible=paused
    showAnyway.Visible=paused
    if paused then
        bookTitle.Text="Rescue log"
        bookTitle.TextSize=16
        bookTitle.Position=U(16,8)
        bookTitle.Size=U(j.width-96,22)
        close.Position=U(j.width-74,8)
        chatHint.Position=U(16,30)
        chatHint.Size=U(j.width-96,24)
        showAnyway.Position=U(16,j.height-48)
        showAnyway.Size=U(j.width-32,44)
        return
    end
    -- Journal uses real 2-column phone layout and a scrollable viewport rather than microscopic UIScale.
    bookTitle.Text="Rescue journal"
    bookTitle.TextSize=24
    bookTitle.Position=U(21,40)
    bookEyebrow.Size=U(j.width-110,16)
    bookTitle.Size=U(j.width-109,30)
    close.Position=U(j.width-74,19)
    page.CanvasSize=U(0,j.canvasH)
    infoPlate.Size=U(j.content,46)
    info.Size=U(j.content-16,23); tokensInfo.Size=U(j.content-16,23)
    rankInfo.Size=U(j.content,30)
    orderCard.Position=U(j.pad,j.orderY); orderCard.Size=U(j.content,j.orderH)
    orderStripe.Size=U(3,j.orderH-22)
    orderLabel.Size=U(j.content-105,19)
    orderName.Position=U(20,25); orderName.Size=U(j.content-105,if j.orderH>100 then 39 else 30)
    orderTip.Position=U(20,if j.orderH>100 then 67 else 55)
    orderTip.Size=U(j.content-105,if j.orderH>100 then 40 else 34)
    swap.Position=U(j.content-78,math.floor((j.orderH-48)/2)); swap.Size=U(70,48)
    lightCard.Position=U(j.pad,j.lightY); lightCard.Size=U(j.content,j.lightH)
    lightStripe.Size=U(3,j.lightH-22)
    lightStep.Size=U(j.content-32,17); lightName.Size=U(j.content-32,26)
    lightTrack.Size=U(j.content-32,6)
    collectionLabel.Position=U(j.pad,j.collectionY); collectionLabel.Size=U(j.content,24)
    for i,icon in ipairs(icons) do
        local x=j.pad+(i-1)%j.cols*(j.cellW+8)
        local y=j.tilesY+math.floor((i-1)/j.cols)*65
        icon[7].Position=U(x,y); icon[7].Size=U(j.cellW,58)
        local shift=math.floor((j.cellW-94)/2)
        icon[1].Position=U(31+shift,15)
        icon[3].Position=U(43+shift,7)
        icon[4].Position=U(55+shift,15)
        icon[5].Position=U(52+shift,11)
        icon[2].Position=U(4,31); icon[2].Size=U(j.cellW-8,23)
    end
    goldLabel.Position=U(j.pad,j.goldY); goldLabel.Size=U(j.content,24)
    hatLabel.Position=U(j.pad,j.hatTitleY); hatLabel.Size=U(j.content,25)
    for i,b in ipairs(styles) do
        b.Position=U(j.pad+(i-1)%j.hatCols*(j.hatW+8),j.hatsY+math.floor((i-1)/j.hatCols)*54)
        b.Size=U(j.hatW,48)
    end
    sound.Position=U(j.pad,j.settingsY); sound.Size=U(j.settingW,46)
    effects.Position=U(j.pad+j.settingW+8,j.settingsY); effects.Size=U(j.settingW,46)
    save.Position=U(j.pad,j.saveY); save.Size=U(j.content,37)
    rulesLabel.Position=U(j.pad,j.rulesY); rulesLabel.Size=U(j.content,22)
    for i,label in ipairs(rules) do
        label.Position=U(j.pad,j.rulesY+23+(i-1)*28); label.Size=U(j.content,28)
    end
end
resize()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

local function play(name,pitch,volume,spatial)
    if muted then return end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local s=make(if spatial and root then root else gui,"Sound",{
        SoundId="rbxasset://sounds/"..name,Volume=volume,PlaybackSpeed=pitch,RollOffMinDistance=14,
    })
    s:Play()
    Debris:AddItem(s,3)
end
-- Short messages take turns. A wave loss always cuts in, a pickup never hides something bigger.
local expiry,shownAt,busy=0,0,false
local waiting={}
local function present(message,bg)
    notice.Text=message
    toastStripe.BackgroundColor3=bg
    notice.TextColor3=bg:Lerp(cream,.45)
    toast.Visible=not book.Visible and player:GetAttribute("LocalPetPanelOpen")~=true
    shownAt=now()
    expiry=shownAt+(if #waiting>0 then 1.2 else 1.65)
    if not player:GetAttribute("LowFX") then
        toast.Position=toastRest-UDim2.fromOffset(0,5)
        animate(toast,.19,{Position=toastRest},Enum.EasingStyle.Quart)
    end
end
local function pop(message,bg,priority)
    local showing=toast.Visible and now()<expiry
    if priority=="now" then
        table.clear(waiting)
    elseif showing and busy then
        if priority~="quiet" and #waiting<4 then
            table.insert(waiting,{message,bg})
            expiry=math.min(expiry,shownAt+1.2)
        end
        return
    end
    busy=priority~="quiet"
    present(message,bg)
end
local function confetti()
    if player:GetAttribute("LowFX") then return end
    for i=1,10 do
        local speck=box(gui,0,0,7,13,({gold,mint,red,cream})[i%4+1],2)
        speck.Position=UDim2.new(.5,0,0,toastRest.Y.Offset+12)
        Tween:Create(speck,TweenInfo.new(.65,Enum.EasingStyle.Quad),{
            Position=UDim2.new(.5,65*math.cos(i*2.4),0,toastRest.Y.Offset+12+18*math.sin(i*2.4)),
            Rotation=180+i*30,BackgroundTransparency=1,
        }):Play()
        Debris:AddItem(speck,.7)
    end
end
local banks=0
feedback.OnClientEvent:Connect(function(event,n,score)
    if event=="Found" then
        local bird=C.Birds[n]
        if score then
            pop("Golden "..bird.name.."! Get it home",gold)
            play("volume_slider.ogg",2.1,.45,true)
        else
            pop(bird.name.." is with you!",hex(bird.color):Lerp(cream,.35),"quiet")
            play("volume_slider.ogg",1.25+n*.08,.34,true)
        end
    elseif event=="Home" then
        banks+=1
        pop(string.format("%d duckling%s safe!  +%d XP",n,if n==1 then "" else "s",score),mint)
        play("volume_slider.ogg",1.85,.4,false)
        confetti()
        if not player:GetAttribute("LowFX") then
            wallet.TextColor3=cream
            animate(wallet,.42,{TextColor3=gold})
        end
    elseif event=="Shield" then
        pop("Sanctuary caught the wave! Flock safe",mint)
        play("volume_slider.ogg",.92,.34,true)
    elseif event=="Leap" then
        pop(if n>0 then string.format("Clean jump!  +%d XP if you get home",n) else "Clean jump!",mint)
        play("action_jump.mp3",1.5,.34,true)
    elseif event=="CitadelKeeper" then
        pop("Citadel Keeper!  +"..n.." XP",gold)
        if not player:GetAttribute("LowFX") then confetti() end
    elseif event=="Order" then
        pop("Mission complete!  +"..n.." XP",gold)
        play("volume_slider.ogg",2.2,.4,false)
    elseif event=="Buddy" then
        pop("Home together!     +"..n.." XP",hex("FF8194"))
    elseif event=="Rank" then
        pop("Level "..Mission.level(C.Ranks[n].need)..": "..C.Ranks[n].name.."!",hex(C.Ranks[n].color))
        play("volume_slider.ogg",1.6,.45,false)
        confetti()
    elseif event=="Level" then
        pop("Level "..n.."!",mint)
        play("volume_slider.ogg",1.6,.4,false)
    elseif event=="Repair" then
        if Mission.Stages[n] then pop(Mission.Stages[n].done,gold) end
        play("volume_slider.ogg",1.3,.5,false)
        confetti()
    elseif event=="Soak" then
        pop("Cold water!     "..n.."% health left",red)
        play("impact_water.mp3",1.05,.34,true)
    elseif event=="Splash" or event=="Wave" then
        pop(if n>0 then "Washed back! Flock scattered" else "Back on dry land!",red,"now")
        play("impact_water.mp3",1.18,.4,true)
    end
end)
local function currentOrder()
    local orders=if hasOuter and Outer.order and player:GetAttribute("FirstRescueZone")=="outer" then Outer else C
    local o,_,words=orders.order(player:GetAttribute("Order") or 1)
    if o.goal>1 then words..="  "..(player:GetAttribute("OrderCount") or 0).."/"..o.goal end
    return words,o
end
local function refreshBook(total)
    local points=player:GetAttribute("Score") or 0
    info.Text=string.format("%d safe  /  best trip %d",total,player:GetAttribute("Best") or 0)
    tokensInfo.Text=string.format("Tokens: %d  /  XP: %d",player:GetAttribute("PetTokens") or 0,points)
    local rank=C.rank(points)
    local level=Mission.level(points)
    rankInfo.TextColor3=hex(C.Ranks[rank].color)
    rankInfo.Text=string.format("Level %d • %s  /  %d XP to next level",level,C.Ranks[rank].name,math.max(0,Mission.need(level+1)-points))
    local goal,left,share=Mission.goal(total)
    lightStep.Text="LIGHTHOUSE REPAIR   "..Mission.stage(total).."/"..#Mission.Stages
    lightName.Text=if goal then goal.name.."   /   "..left..(if left==1 then " more duck" else " more ducks") else "Fully restored. Thank you, Captain!"
    lightBar.Size=U(math.floor(lightTrack.Size.X.Offset*math.clamp(share or 1,0,1)),6)
    local words,o=currentOrder()
    orderName.Text=words.."  (+"..o.reward.." XP)"
    orderTip.Text=o.tip
    local mask=player:GetAttribute("Album") or ""
    local golden=player:GetAttribute("GoldAlbum") or ""
    for i,b in ipairs(C.Birds) do
        local got=mask:sub(i,i)=="1"
        local color=if got then hex(b.color) else hex("365064")
        icons[i][1].BackgroundColor3=color
        icons[i][3].BackgroundColor3=color
        icons[i][4].BackgroundColor3=if got then gold else hex("6B7781")
        icons[i][2].Text=if got then b.name elseif player:GetAttribute("FirstRescueZone")=="outer" then "Unknown" else ({"Pier","Pier","Poppy","Honey","Lilac","Bluebell","Side dock","Far end"})[i]
        icons[i][2].TextColor3=if got then cream else mutedText
        local isGolden=golden:sub(i,i)=="1"
        icons[i][6].Color=if isGolden then gold elseif got then color else hex("668A9B")
        icons[i][6].Thickness=if isGolden then 2.5 else 1
        icons[i][6].Transparency=if isGolden then .06 elseif got then .25 else .7
    end
    for i,b in ipairs(styles) do
        local open=total>=Unlocks[i]
        b.BackgroundColor3=if player:GetAttribute("Trim")==i then gold elseif open then cream else hex("294557")
        b.Text=if open then C.Hats[i] else C.Hats[i].." at "..Unlocks[i]
        b.TextColor3=if open then cream else mutedText
    end
    local mode=player:GetAttribute("Storage")
    save.Text=if mode=="Online" then "Progress saves automatically" elseif mode=="Save delayed" then "Save delayed • stay connected" else (mode or "Joining").."  /  progress lasts this session"
end
local lastAlert=""
local lastGold,wasBright=0,false
local lastClose=0
local nextChatLayout=0
local function render()
    local t=now()
    if t>=expiry then
        local item=table.remove(waiting,1)
        if item then
            busy=true
            present(item[1],item[2])
        else
            toast.Visible=false
        end
    end
    local total=player:GetAttribute("Saved") or 0
    local goal,left=Mission.goal(total)
    local otherModal=player:GetAttribute("LocalPetPanelOpen")==true or player:GetAttribute("LocalUpgradeOpen")==true
    top.Visible=not (otherModal or book.Visible)
    if otherModal or book.Visible then toast.Visible=false end
    if book.Visible then
        if t>=nextChatLayout then
            nextChatLayout=t+.25
            refreshJournal(false)
        end
        refreshBook(total)
    end
    local kinds={}
    for id in (player:GetAttribute("Flock") or ""):gmatch("%d+") do table.insert(kinds,tonumber(id)) end
    local carryLimit=capacity()
    local overflow=#kinds>carryLimit
    local showMeter=C.Limit>6 or carryLimit>C.Limit or #kinds>C.Limit
    carryMeter.Visible=showMeter
    carryFill.Size=UDim2.new(math.min(#kinds/carryLimit,1),0,1,0)
    carryFill.BackgroundColor3=if overflow then red else hex("285666")
    local upgradeLevel=player:GetAttribute("LocalCarryUpgradeLevel")
    carryBonus.Text=if overflow then "BANK FIRST" elseif type(upgradeLevel)=="number" and upgradeLevel%1==0 and upgradeLevel>=0 and upgradeLevel<=50 and carryLimit==30+math.floor(upgradeLevel*90/50) then "CARRY LV "..upgradeLevel else "CARRY"
    for i,pip in ipairs(pips) do
        pip[1].Visible=not showMeter
        local bird=kinds[i] and C.Birds[kinds[i]]
        local color=if bird then hex(bird.color) else hex("39586A")
        pip[1].BackgroundColor3=if bird then hex("285666") else hex("19354A")
        pip[2].Color=if bird then color else hex("6F9CB1")
        pip[2].Transparency=if bird then .15 else .7
        pip[3].BackgroundColor3=color; pip[4].BackgroundColor3=color
        pip[5].BackgroundColor3=if bird then gold else hex("617180")
    end
    held.Text="WITH YOU  "..#kinds.."/"..carryLimit
    held.TextColor3=if overflow then red else cream
    held.TextSize=if showMeter then 11 else 12
    safe.Text=if goal then "SAFE "..total.."/"..goal.need else "SAFE "..Layout.compact(total)
    wallet.Text="Tokens  "..Layout.compact(player:GetAttribute("PetTokens"))
    local points=player:GetAttribute("Score") or 0
    stars.Text="Lv "..Mission.level(points).." • "..Layout.compact(points).." XP"
    -- Keep the golden arrival out of the first lesson.
    local outerFirst=hasOuter and player:GetAttribute("FirstRescueZone")=="outer"
    local goldSpot,goldLeft,goldNumber
    if outerFirst and Outer.golden then goldSpot,goldLeft,goldNumber=Outer.golden(t)
    elseif not outerFirst then goldSpot,goldLeft,goldNumber=C.golden(t) end
    local inOuter=player:GetAttribute("MapZone")=="outer"
    local inStorm=player:GetAttribute("MapZone")=="stormglass"
    local mapZone=player:GetAttribute("MapZone")
    local inLater=mapZone=="embervault" or mapZone=="aurora"
    local inRemote=inOuter or inStorm or inLater
    local goldOpen=(if outerFirst then inOuter else not inRemote) and goldSpot and total>0 and (player:GetAttribute("GoldDone") or 0)~=goldNumber
    local goldLane=goldSpot and (if outerFirst then {name=Outer.LaneNames[Outer.Spots[goldSpot-Outer.StartId].lane]} else C.Lanes[C.Spots[goldSpot].lane])
    if goldOpen and lastGold~=goldNumber then
        lastGold=goldNumber
        if goldLeft>8 then
            pop(if outerFirst then "Golden duck: "..goldLane.name.."!" else "Golden duck on "..goldLane.name.." pier!",gold)
            play("volume_slider.ogg",2.1,.3,false)
        end
    end
    local boost=(Net:GetAttribute("Bright") or 0)-t
    local reward=if boost>0 then  "2x XP  "..math.ceil(boost).."s" else "Crew  "..(Net:GetAttribute("Tally") or 0).."/"..C.Goal
    if (boost>0)~=wasBright then
        wasBright=boost>0
        if wasBright then
            pop("Crew goal! Double XP",gold)
            confetti()
        end
    end
    crew.Text=reward
    crew.TextColor3=if boost>0 then gold else mint
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local human=character and character:FindFirstChildOfClass("Humanoid")
    if not character or not character:IsDescendantOf(workspace) or not root or not root:IsA("BasePart")
        or root.Parent~=character or not human or human.Parent~=character or human.Health<=0 then
        if gui.DisplayOrder~=3 then gui.DisplayOrder=3 end
        Rail.updateWallet(currencyRail,player,gui.AbsoluteSize.X,gui.AbsoluteSize.Y,false)
        if status.Text:match("^[123]/3   ") then
            status.Text,hint.Text="Waiting for your character","Your rescue route will return"
        end
        return
    end
    local v=root.Position
    local lane,r,side=C.locate(v.X,v.Z)
    local dist,eta,num=C.wave(t,lane)
    local count=#kinds
    local title,tip="Find a duckling",if goal then "Save "..left.." "..goal.next else "Walk up to bring it along"
    -- Canonical first goal copy is used by the first-session tutorial and simulator.
    if total==0 and goal then tip="Save "..left.." to light the lighthouse" end
    local danger=false
    local started=banks>0 or total>0
    if count>0 then
        title=if count>=carryLimit then "Full flock! Head home" else "Bring ducklings home"
        tip=if overflow then "Bank before collecting more" elseif not started then "Return to the lighthouse ring" else "Return safely or collect more"
    elseif started then
        local words,order=currentOrder()
        title=if goldOpen then "Golden duck: "..goldLane.name.."  "..math.ceil(goldLeft).."s" elseif goal then "Save "..left.." "..goal.next else words
        tip=order.tip
    end
    -- First hatch is a single suggested action, not a competing set of tutorials.
    if count==0 and started and player:GetAttribute("HasPet")==false and (player:GetAttribute("PetTokens") or 0)>=FirstEgg.cost then
        title,tip="Hatch your first companion",FirstEgg.name.."  /  "..FirstEgg.cost.." tokens at Pet Egg Market"
    end
    local inWater=C.feet(root,human)<C.WaterLine
    if inWater then
        title,tip="Get out of the water!","Swim to a pier and jump up"
        danger=true
    end
    local hub=hasHub and not inRemote and Hub.onHubSafe(v.X,v.Z)
    local localCell=hasHub and not inRemote and Hub.starterCell(v.X,v.Z)
    local localOuter=inOuter and hasHub and Hub.outerCell(v.X,v.Z)
    local localTrunk=hasHub and not inRemote and not localCell and math.abs(v.X)>115 and Hub.RescueCells.starterDeck(v.X,v.Z)
    local outerTrunk=inOuter and hasHub and not localOuter and Hub.RescueCells.outerDeck(v.X,v.Z)
    if not outerFirst and r>C.Bank and not inRemote and not hub and not localCell and not localTrunk then
        local velocity=root.AssemblyLinearVelocity
        local dir=C.Lanes[lane]
        local outward=velocity.X*dir.x+velocity.Z*dir.z
        local bodyRadius=math.max(root.Size.X,root.Size.Z)/2
        local impact=C.contact(dist,r,outward,side,bodyRadius)
        local power=tonumber(player:GetAttribute("JumpAppliedPower")) or 58
        local jumpAt,canClear=C.starterCue(power,outward,bodyRadius)
        if impact then
            if not inWater then tip="Wave approaching  /  "..math.max(0,math.floor(dist-r)).." studs" end
            if impact<1.45 then
                title=if not canClear then "RUN TOWARD THE WAVE" elseif impact<=jumpAt+.075 then "JUMP NOW!" else "Wave ahead • get ready"
                tip="Wave approaching  /  "..math.max(0,math.floor(dist-r)).." studs"
                danger=true
                local id=lane.."/"..num
                if lastAlert~=id then
                    lastAlert=id
                    play("impact_water.mp3",.88,.18,false)
                end
            end
        elseif count>0 and started and not inWater then
            tip=C.Lanes[lane].name.."  /  next wave in "..math.ceil(eta).."s"
        end
    end
    if localCell and not inWater and not outerFirst then
        title=localCell.title..(if count>0 then " / bank your flock" else " / rescue ducks")
        tip=if count>0 then "Return to this island's golden bank ring" else "Follow the paths to waiting ducklings"
    end
    if localTrunk and not inWater and not outerFirst then
        title="Rescue bank causeway"
        tip=if count>0 then "Bank at the next island's golden ring" else "Turn north or south into a rescue district"
    end
    if hub and not inWater then
        local d=Hub.hubDistrict(v.X,v.Z)
        title=if d=="eggs" then "Pet Egg Market" elseif d=="portals" then "Map Portals" elseif d=="vista" then "Grand Rescue Coast" elseif d=="rescue" then "Safe lighthouse walkway" else "Grand Harbor Plaza"
        tip=if count>0 then "Bank at the nearest golden ring" elseif d=="eggs" then "Hatch with earned Rescue Tokens"
            elseif d=="portals" then "Stormglass: earn access before travel"
            elseif d=="vista" then "Left: Bluebell coast / Right: Honey coast"
            elseif d=="rescue" then "Waves are harmless here"
            else "Forward: Grand Rescue Coast / side bridges: eggs and maps"
    end
    if outerFirst and not inRemote and not inWater then
        title,tip="Harbor Plaza","Free ferry to Outer Harbor for duck collecting"
        local d=hasHub and Hub.hubDistrict(v.X,v.Z)
        if d=="eggs" then title,tip="Pet Egg Market","Hatch with earned Rescue Tokens"
        elseif d=="portals" then title,tip="Map Portals","Stormglass: earn access before travel" end
    end
    if not inRemote and not inWater and not danger and v.Z>=99 and math.abs(v.X)<=14 then
        title="Outer Harbor boardwalk"
        tip=if count>0 then "Bank your flock before crossing" else "Walk south to Outer Harbor - free"
    end
    if inOuter and not inWater then
        title=if count>0 then "Outer Harbor: bank your flock" else "Outer Harbor: rescue route"
        tip=if count>0 then "Return to the coral bank ring" else "Three calm routes; south challenge"
        if localOuter then
            title=localOuter.title..(if count>0 then " / bank your flock" else " / rescue ducks")
            tip=if count>0 then "Return to this island's golden bank ring" else "Wide rescue grounds / local bank"
        end
        if outerTrunk then
            title="Outer rescue causeway"
            tip=if count>0 then "Bank at the next island's golden ring" else "Follow the bridge to the next rescue island"
        end
        if outerFirst and count==0 and started and not localOuter and not outerTrunk then
            local words,order=currentOrder()
            title,tip=words,order.tip
        end
        if outerFirst and goldOpen and count==0 then
            title,tip="Golden duck: "..goldLane.name.."  "..math.ceil(goldLeft).."s","Look for the GOLDEN DUCK marker"
        end
        if hasHazard and Net:GetAttribute("HazardsWired")==true and Hazard.inRoute(v.X,v.Z) then
            local f=Hazard.forecast(workspace:GetServerTimeNow(),v.X,v.Z,player:GetAttribute("JumpAppliedPower") or 58,root.AssemblyLinearVelocity.Z)
            title=if count>0 then "South challenge: bank your flock" else "South challenge: six ducklings"
            tip="North / east / west are calm"
            if f and f.active and f.seconds>1.8 and f.seconds<=5 then
                title="Incoming "..f.wave.." wave"
                tip="About "..math.ceil(f.seconds).."s away - prepare to "..(if f.canClear then "jump" else "dodge")
            elseif f and f.active and f.seconds<=1.8 then
                danger=true
                title=if f.canClear then (if f.jumpNow then "JUMP NOW!" else "Get ready: "..f.wave.." wave") else "DODGE: "..f.wave.." wave"
                tip=if f.canClear then "Full crest clearance needed" else "Too high for your jump - retreat or dodge"
            end
        end
    end
    if inStorm and not inWater then
        title=if count>0 then "Stormglass: bank your flock" else "Stormglass: rescue route"
        local marks=player:GetAttribute("StormBeacons") or ""
        local completed=0
        for i=1,9 do if marks:sub(i,i)=="1" then completed+=1 end end
        if completed==9 then
            title=if count>0 then "Stormglass: bank your flock" else "Citadel Keeper"
            tip=if count>0 then "All three beacons restored" else "3 beacons lit - session complete"
        else
            local names={"Thunder Observatory","Glass Reef","Eclipse Bastion"}
            local nextRoute=""
            for lane=1,3 do
                if marks:sub((lane-1)*3+1,lane*3)~="111" then nextRoute=names[lane];break end
            end
            tip=if count>0 then "Bank distinct ducks: "..completed.."/9" else completed.."/9 banked - "..nextRoute
        end
    end
    if inLater and not inWater then
        local ember=mapZone=="embervault"
        local name=if ember then "Embervault" else "Aurora"
        local marks=player:GetAttribute(if ember then "EmberMarks" else "AuroraMarks") or ""
        local completed=0
        for i=1,9 do if marks:sub(i,i)=="1" then completed+=1 end end
        title=name..(if count>0 then ": bank your flock" else ": rescue route")
        tip=if completed==9 then (if ember then "9 sites banked - earn Aurora requirements" else "All 9 sanctuary sites banked")
            else tostring(completed).."/9 distinct sites banked"
    end
    -- Use the existing HUD, after district copy but below water and wave alerts.
    if outerFirst and not danger and not inWater and (inOuter or not inRemote) and top.Visible and gui.Enabled
        and not gui.Parent:FindFirstChild("HatchCinema") and not player:GetAttribute("SecretObbyActive")
        and (player:GetAttribute("DashLeg") or 0)==0 and player:GetAttribute("HasPet")==false then
        local trail=workspace:FindFirstChild("FirstTrail")
        local step=trail and trail:GetAttribute("Objective")
        if step=="ferry" and count==0 then
            title="1/3   Take the free ferry"
            local f=Hub.Ferry
            local near=(v.X-f.PlazaX)^2+(v.Z-f.PlazaZ)^2<=12^2 or (v.X-f.SouthX)^2+(v.Z-f.SouthZ)^2<=12^2
            tip=if near then "Use the Travel prompt" else "Free ferry beside the spawn plaza"
        elseif step=="cross" and count==0 then
            title,tip="1/3   Walk to Outer Harbor","Continue south along the boardwalk"
        elseif step=="duck" and count==0 then
            title,tip="1/3   Find a duckling","Follow arrows to a calm rescue route"
        elseif step=="bank" and count>0 then
            title,tip="2/3   Bring it home","Lead your flock into the bank ring"
        elseif step=="return" and count==0 then
            title="3/3   Return for your first pet"
            local f=Hub.Ferry
            tip=if (v.X-f.ReturnX)^2+(v.Z-f.ReturnZ)^2<=12^2 then "Use the Travel prompt" else "Follow arrows to the FREE RETURN gate"
        elseif not inRemote and count==0 and total>0 and (player:GetAttribute("PetTokens") or 0)>=FirstEgg.cost and step=="egg" then
            title="3/3   Hatch your first pet"
            tip=if (v-FirstEgg.position).Magnitude<=(Catalog.EggDistance or 18) then "Companions \u{2192} Eggs \u{2192} "..FirstEgg.name else "Follow arrows to the Egg Market"
        end
    end
    if not outerFirst and not danger and not inWater and not inRemote and top.Visible and gui.Enabled
        and not gui.Parent:FindFirstChild("HatchCinema") and not player:GetAttribute("SecretObbyActive")
        and (player:GetAttribute("DashLeg") or 0)==0
        and (hub or localCell or localTrunk) and (total==0 or player:GetAttribute("HasPet")==false) then
        local trail=workspace:FindFirstChild("FirstTrail")
        local step=trail and trail:GetAttribute("Objective")
        if step=="duck" and count==0 and total==0 then
            title,tip="1/3   Find a duckling","Follow arrows to a duckling"
        elseif step=="bank" and count>0 and total==0 then
            title,tip="2/3   Bring it home","Lead your flock into the bank ring"
        elseif player:GetAttribute("HasPet")==false and (step=="egg" and count==0
            or trail and count>0 and total>0 and (player:GetAttribute("PetTokens") or 0)>=FirstEgg.cost) then
            -- Carrying another duck hides the FirstTrail arrow objective by design,
            -- but does not invalidate an already affordable hatch.
            local egg=FirstEgg.position
            local near=(v-egg).Magnitude<=(Catalog.EggDistance or 18)
            title="3/3   Hatch your first pet"
            tip=if near then "Companions → Eggs → "..FirstEgg.name elseif count>0 then "Head to the Egg Market" else "Follow arrows to the Egg Market"
        end
    end
    if danger then
        local closeJournal,showHud=Layout.hazardVisibility(book.Visible,otherModal,true)
        if closeJournal then setBook(false); lastClose=t end
        top.Visible=showHud
        toast.Visible=false
    end
    -- PetLookout is layer 4 and can cover the upper HUD on short screens.
    -- Elevate only urgent physical warnings; never interrupt a hatch cinematic.
    local order=if danger and gui.Enabled and not gui.Parent:FindFirstChild("HatchCinema") then 5 else 3
    if gui.DisplayOrder~=order then gui.DisplayOrder=order end
    if player:GetAttribute("Storage")=="Loading" and not danger then
        title,tip="Opening rescue log…","Your crew will be ready soon"
    end
    status.Text=title
    status.TextColor3=if danger then gold else cream
    hint.Text=tip
    hint.TextColor3=if danger then cream else mint
    pulse.BackgroundColor3=if danger then red else mint
    topEdge.Color=if danger then red else hex("6F9CB1")
    topEdge.Transparency=if danger then .1 else .56
    Rail.updateWallet(currencyRail,player,gui.AbsoluteSize.X,gui.AbsoluteSize.Y,not danger and top.Visible and not Rail.blocked(player,gui.Parent))
    -- The distinct danger stripe keeps jump instructions visible without dismissing queued feed.
end
task.spawn(function()
    while gui.Parent do render(); task.wait(.05) end
end)
require(script.Parent:WaitForChild("Ocean")).start(C,player,epoch)
print("[Ducks] Lookout ready")