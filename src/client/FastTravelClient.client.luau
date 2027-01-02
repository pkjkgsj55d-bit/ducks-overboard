-- One low-noise navigation surface, also opened from the existing earned shop.
-- Only displays server projection; requests never include position/ownership/unlocks.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Rail=require(script.Parent:WaitForChild("HarborRail"))
local Dock=Rep:WaitForChild("Dock")
local Action=Dock:WaitForChild("FastTravelAction")
local State=Dock:WaitForChild("FastTravelState")
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,muted=hex("091722"),hex("153442"),hex("FFF4D7"),hex("EBC27A"),hex("8CE8DA"),hex("B1C7C9")
local U=UDim2.fromOffset
local function make(parent,kind,props)
    local item=Instance.new(kind)
    for k,v in pairs(props) do item[k]=v end
    item.Parent=parent
    return item
end
local function round(item,n)
    make(item,"UICorner",{CornerRadius=UDim.new(0,n or 12)})
    return item
end
local function frame(parent,x,y,w,h,col,n)
    return round(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=col,BorderSizePixel=0}),n)
end
local function txt(parent,x,y,w,h,str,size,col,left)
    local headline=size>=17
    return make(parent,"TextLabel",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=size,
        TextColor3=col or cream,BackgroundTransparency=1,TextWrapped=true,Font=if headline then Enum.Font.FredokaOne else Enum.Font.GothamMedium,
        TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if headline then .16 else 1,
        TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center})
end
local function button(parent,x,y,w,h,str,col)
    local launcher=parent:IsA("ScreenGui")
    local b=round(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),Text=str,TextSize=14,
        TextColor3=if launcher and col~=mid then ink else cream,BackgroundColor3=col,BorderSizePixel=0,
        TextWrapped=true,Font=if launcher then Enum.Font.GothamBold else Enum.Font.FredokaOne,TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if launcher then 1 else 0,
        Selectable=true,AutoButtonColor=true}),9)
    if not launcher then
        local rim=Rail.rim(b,Rail.Palette.ink,2.5);rim.Name="HarborButtonRim";rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        local gloss=Rail.shape(b,.08,.06,.84,.10,"FFFFFF",.5);gloss.Name="HarborGloss";gloss.BackgroundTransparency=.42
        Rail.gradient(gloss,"FFFFFF","B8C8DF",90)
    end
    return b
end
local function surface(o,major)
    o.BackgroundColor3=Color3.new(1,1,1);Rail.gradient(o,"377A97","143047",112)
    local rim=Rail.rim(o,Rail.Palette.ink,if major then 3 else 2);rim.Name="HarborSurfaceRim"
    if major then
        local header=Rail.shape(o,.025,.018,.95,.105,"FFFFFF",.22);header.Name="HarborHeaderBand"
        Rail.gradient(header,"FF947B","CD3B50",90);Rail.rim(header,Rail.Palette.ink,1.5)
        local coral=Rail.shape(o,.025,.006,.95,.024,Rail.Palette.coral,.45);coral.Name="HarborCoralRim"
        local foam=Rail.shape(o,.035,.007,.93,.012,Rail.Palette.foam,.5);foam.Name="HarborFoamCap";Rail.rim(foam,Rail.Palette.spray,1)
    end
end
local function setEnabled(b,on)
    b.Active=on
    b.Selectable=on
    b.AutoButtonColor=on
    b.BackgroundColor3=if on then gold else mid
    b.TextColor3=if on then cream else muted
end
local pg=player:WaitForChild("PlayerGui")
local gui=make(pg,"ScreenGui",{Name="FastTravelGui",ResetOnSpawn=false,
    DisplayOrder=5,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local open=button(gui,0,0,106,44,"FAST TRAVEL\nLOCKED",mid)
open.Name="FastTravelButton";open.AnchorPoint=Vector2.new(1,0)
local rail=Rail.decorate(open,"travel",player);Rail.label(rail,"Travel")
local dim=make(gui,"Frame",{Name="FastTravelDim",Size=UDim2.fromScale(1,1),BackgroundColor3=ink,
    BackgroundTransparency=.28,BorderSizePixel=0,Active=true,Visible=false})
local panel=frame(gui,0,0,420,480,mid,16);panel.Name="FastTravelModal"
panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Active=true;panel.Visible=false
surface(panel,true)
local title=txt(panel,16,10,276,38,"FAST TRAVEL",23,cream,true)
local close=button(panel,350,8,46,44,"X",gold);close.Name="FastTravelClose";close.Modal=true
local description=txt(panel,16,56,388,52,"Only travel to areas already unlocked through their portals. Free portals always stay available.",13,cream,true)
local list=make(panel,"ScrollingFrame",{Name="Destinations",Position=U(12,116),Size=U(396,295),
    CanvasSize=U(0,0),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,
    ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarImageColor3=mint})
local refresh=button(panel,12,418,126,44,"REFRESH",gold);refresh.Name="FastTravelRefresh"
local status=txt(panel,145,418,260,44,"",12,muted,true)
local rows={}
local state={revision=-1,status="checking",owned=false,canPurchase=false,busy=false,destinations={},notice=""}
local allowed={checking=true,owned=true,locked=true,error=true,unavailable=true}
local requestedUntil=0
local lastFocus=nil
local function validId(v) return type(v)=="string" and #v>0 and #v<=40 and v:match("^[%w_%-]+$")~=nil end
local function sanitize(s)
    if type(s)~="table" or type(s.revision)~="number" or s.revision%1~=0 or s.revision<=state.revision or not allowed[s.status] then return nil end
    local result={revision=s.revision,status=s.status,owned=s.status=="owned" and s.owned==true,
        canPurchase=s.status=="locked" and s.canPurchase==true and s.practice~=true,
        busy=s.busy==true,practice=s.practice==true,promptPending=s.promptPending==true,notice=if type(s.notice)=="string" then s.notice:sub(1,160) else "",
        destinations={}}
    local seen={}
    if type(s.destinations)=="table" then for _,r in ipairs(s.destinations) do
        if #result.destinations==16 then break end
        if type(r)=="table" and validId(r.id) and not seen[r.id] then
            seen[r.id]=true
            table.insert(result.destinations,{id=r.id,name=if type(r.name)=="string" then r.name:sub(1,48) else r.id,
                unlocked=r.unlocked==true,current=r.current==true,reason=if type(r.reason)=="string" then r.reason:sub(1,140) else ""})
        end
    end end
    return result
end
local function phase()
    local value=player:GetAttribute("PortalTransition")
    return if type(value)=="string" then value:match("^%d+|(%w+)|") else nil
end
local function travelling() return player:GetAttribute("MapTransitActive")==true or phase()=="loading" end
-- Lookout raises its real urgent water/wave warnings to DisplayOrder 5.
-- Observe that local rendering signal without touching its gameplay or shared HUD.
local function blockedByHud()
    local lookout=pg:FindFirstChild("Lookout")
    return pg:FindFirstChild("HatchCinema")~=nil
        or (lookout~=nil and lookout:IsA("ScreenGui") and (lookout.Enabled==false or lookout.DisplayOrder>=5))
end
local function normalVisibility()
    gui.DisplayOrder=if blockedByHud() then 4 else 5
    open.Visible=not panel.Visible and not travelling() and not blockedByHud() and player:GetAttribute("LocalPetPanelOpen")~=true
        and player:GetAttribute("LocalRescueJournalOpen")~=true and player:GetAttribute("LocalUpgradeOpen")~=true and not Rail.blocked(player,pg)
    open.Text=if state.owned then "FAST TRAVEL" else "FAST TRAVEL\nLOCKED"
    open.BackgroundColor3=if state.owned then mint else mid
    open.TextColor3=if state.owned then ink else cream
    Rail.badge(rail,if state.owned then nil else "LOCK")
end
local function hide()
    panel.Visible=false;dim.Visible=false
    player:SetAttribute("LocalFastTravelOpen",false)
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
        GuiService.SelectedObject=if lastFocus and lastFocus.Parent and lastFocus.Selectable then lastFocus else nil
    end
    lastFocus=nil
    normalVisibility()
end
local function request(kind,id)
    if travelling() or blockedByHud() or os.clock()<requestedUntil then return false end
    requestedUntil=os.clock()+.65
    if id then Action:FireServer(kind,id) else Action:FireServer(kind) end
    return true
end
local function clearRows()
    for _,r in ipairs(rows) do r:Destroy() end
    table.clear(rows)
end
local function render()
    local selected=GuiService.SelectedObject
    local selectedName=selected and selected:IsDescendantOf(list) and selected.Name or nil
    clearRows()
    local w=panel.Size.X.Offset
    local y=0
    local inner=w-29
    local product=frame(list,0,y,inner,154,ink,10);product.Name="FastTravelPassCard";surface(product,false)
    table.insert(rows,product)
    txt(product,10,4,inner-20,31,"FAST TRAVEL PASS",17,gold,true)
    local copy=if state.practice then "Practice entitlement only. No purchases or Robux are available here."
        elseif state.status=="unavailable" then "Not yet for sale. Pass ID is not configured for this test build."
        elseif state.owned then "Ownership verified. Travel to maps you earned through physical portals."
        elseif state.status=="error" then "Ownership could not be verified. Refresh to retry."
        elseif state.status=="checking" then "Checking your pass status..."
        else "Optional game pass. One purchase; never unlocks a map. Roblox shows the actual price."
    txt(product,10,36,inner-20,62,copy,12,cream,true)
    local buy=button(product,10,104,inner-20,44,if state.owned then "PASS VERIFIED" elseif state.promptPending then "PURCHASE PROMPT OPEN" elseif state.canPurchase then "REVIEW ROBLOX PASS" else "LOCKED / UNAVAILABLE",mid)
    buy.Name="FastTravelPurchase"
    local purchasable=state.canPurchase and not state.busy and not state.promptPending
    setEnabled(buy,purchasable)
    buy.Activated:Connect(function() if purchasable then request("purchase") end end)
    y+=162
    for _,r in ipairs(state.destinations) do
        local card=frame(list,0,y,inner,142,ink,10);card.Name="FastTravelDestination_"..r.id;surface(card,false)
        table.insert(rows,card)
        txt(card,10,5,inner-20,25,r.name,17,if r.unlocked then mint else muted,true)
        -- MapExpansionSession's locked-destination enum is server evidence,
        -- not player-facing prose. Current/unlocked labels take precedence.
        local access=if r.current then "Current location" elseif r.unlocked then "Earned portal access"
            elseif r.reason=="VISIT_BY_PORTAL" then "Walk through its portal once to unlock it"
            elseif r.reason~="" then r.reason else "Unlock its preceding portal first"
        txt(card,10,30,inner-20,56,access,12,cream,true)
        local enabled=state.owned and r.unlocked and not r.current and not state.busy
        local action=button(card,10,92,inner-20,44,if r.current then "YOU ARE HERE" elseif not r.unlocked then "AREA LOCKED" elseif not state.owned then "PASS REQUIRED" elseif state.busy then "WAIT" else "TRAVEL",mid)
        action.Name="FastTravelTo_"..r.id;setEnabled(action,enabled)
        action.Activated:Connect(function()
            if enabled and request("travel",r.id) then status.Text="Requesting verified travel..." end
        end)
        y+=150
    end
    if #state.destinations==0 then
        local empty=frame(list,0,y,inner,64,ink,10);surface(empty,false);table.insert(rows,empty)
        txt(empty,10,4,inner-20,54,"Destination access is still loading. Refresh to try again.",12,muted,true)
        y+=72
    end
    list.CanvasSize=U(0,y)
    if selectedName then
        local focus=nil;for _,d in ipairs(list:GetDescendants()) do if d.Name==selectedName then focus=d;break end end
        GuiService.SelectedObject=if focus and focus:IsA("TextButton") and focus.Selectable then focus else close
    end
    refresh.Active=not state.busy;refresh.Selectable=not state.busy
    refresh.TextColor3=if state.busy then muted else cream;refresh.BackgroundColor3=if state.busy then mid else gold
    status.Text=if state.notice~="" then state.notice elseif state.busy then "Checking..." else "Bank your flock before travelling."
    normalVisibility()
end
local function layout()
    local size=gui.AbsoluteSize
    local w,h=size.X,size.Y
    if w<100 or h<100 then return end
    local width=math.min(470,w-16)
    local height=math.min(540,h-12)
    -- Safe area reflow; touch targets never shrunk with UIScale.
    panel.Size=U(width,height)
    title.Size=U(width-76,38)
    close.Position=U(width-54,8)
    description.Size=U(width-32,52)
    local listHeight=math.max(0,height-181)
    list.Position=U(12,116);list.Size=U(width-24,listHeight)
    refresh.Position=U(12,height-54);refresh.Size=U(96,44)
    status.Position=U(116,height-56);status.Size=U(width-128,48)
    Rail.place(rail,w,h)
    if panel.Visible then render() end
end
local function show()
    if not Rail.characterReady(player) or Rail.transitionBusy(player,pg) or travelling() or blockedByHud() or player:GetAttribute("LocalUpgradeOpen")==true then return end
    if not panel.Visible then lastFocus=GuiService.SelectedObject end
    panel.Visible=true;dim.Visible=true
    player:SetAttribute("LocalFastTravelOpen",true)
    layout();render()
    GuiService.SelectedObject=close
    request("state")
end
-- Close rather than obscure any newly urgent warning. Do not auto-reopen
-- after it passes; lower our own layer immediately, independently of modal state.
local watched,orderConnection,enabledConnection
local function reconcileHud()
    if blockedByHud() and panel.Visible then hide() else normalVisibility() end
end
local function watchLookout(item)
    if not item or not item:IsA("ScreenGui") or item.Name~="Lookout" or item==watched then return end
    if orderConnection then orderConnection:Disconnect() end
    if enabledConnection then enabledConnection:Disconnect() end
    watched=item
    orderConnection=item:GetPropertyChangedSignal("DisplayOrder"):Connect(reconcileHud)
    enabledConnection=item:GetPropertyChangedSignal("Enabled"):Connect(reconcileHud)
    reconcileHud()
end
watchLookout(pg:FindFirstChild("Lookout"))
pg.DescendantAdded:Connect(function(item)
    if item.Parent~=pg then return end
    if item.Name=="Lookout" then watchLookout(item)
    elseif item.Name=="HatchCinema" or item.Name=="HarborLoading" or item.Name=="PortalTravel" then reconcileHud() end
end)
pg.DescendantRemoving:Connect(function(item)
    if item:IsA("ScreenGui") and (item.Name=="Lookout" or item.Name=="HatchCinema" or item.Name=="HarborLoading" or item.Name=="PortalTravel") then
        task.delay(0,reconcileHud)
    end
end)
open.Activated:Connect(function() if not Rail.blocked(player,pg) then show() end end)
close.Activated:Connect(hide)
refresh.Activated:Connect(function() if not state.busy then request("state") end end)
gui:GetAttributeChangedSignal("OpenStoreRequest"):Connect(show)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
for _,attr in ipairs({"MapTransitActive","PortalTransition","SecretObbyActive"}) do
    player:GetAttributeChangedSignal(attr):Connect(function()
        if travelling() or phase()=="arrived" then hide() else normalVisibility() end
    end)
end
for _,attr in ipairs({"LocalRescueJournalOpen","LocalPetPanelOpen","LocalUpgradeOpen"}) do
    player:GetAttributeChangedSignal(attr):Connect(function()
        if panel.Visible and player:GetAttribute(attr)==true then hide() else normalVisibility() end
    end)
end
Input.InputBegan:Connect(function(k,consumed)
    if not consumed and panel.Visible and (k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.ButtonB) then hide() end
end)
player.CharacterAdded:Connect(hide)
State.OnClientEvent:Connect(function(rawState)
    local clean=sanitize(rawState)
    if not clean then return end
    state=clean
    if panel.Visible then render() else normalVisibility() end
end)
player:SetAttribute("LocalFastTravelOpen",false)
layout();normalVisibility()
-- A detached transitional ScreenGui can disappear without a Lookout layer
-- change. Reconcile the closed launcher only; never auto-open the modal.
local elapsed,railLink=0,nil
railLink=Run.Heartbeat:Connect(function(dt)
    if not gui.Parent then railLink:Disconnect();return end
    elapsed+=dt
    if elapsed>=.15 then
        elapsed=0
        if panel.Visible and (not Rail.characterReady(player) or Rail.transitionBusy(player,pg)) then hide()
        elseif not panel.Visible then normalVisibility() end
    end
end)
gui.Destroying:Connect(function() if railLink then railLink:Disconnect() end end)
-- Fetch projection after subscribing, not just relying on the join RemoteEvent.
request("state")
