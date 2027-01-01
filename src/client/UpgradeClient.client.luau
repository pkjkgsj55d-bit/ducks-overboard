-- Standalone earned-duck upgrade menu. All prices, levels and balances are
-- read-only server projections; the only purchase intent is CarryUpgrade with the currently displayed server level.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Rail=require(script.Parent:WaitForChild("HarborRail"))
local Dock=Rep:WaitForChild("Dock")
local Action=Dock:WaitForChild("PetAction")
local State=Dock:WaitForChild("PetState")
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,muted,red=hex("091722"),hex("153442"),hex("FFF4D7"),hex("EBC27A"),hex("8CE8DA"),hex("B1C7C9"),hex("FF8E81")
local U=UDim2.fromOffset
local function make(parent,kind,props)
    local item=Instance.new(kind)
    for k,v in pairs(props) do item[k]=v end
    item.Parent=parent
    return item
end
local function round(o,r) make(o,"UICorner",{CornerRadius=UDim.new(0,r or 12)});return o end
local function txt(parent,name,s,size,col)
    local headline=size>=19
    return make(parent,"TextLabel",{Name=name,Text=s,TextSize=size,TextColor3=col or cream,BackgroundTransparency=1,
        Font=if headline then Enum.Font.FredokaOne else Enum.Font.GothamBold,TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if headline then .16 else 1,
        TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
end
local function button(parent,name,s)
    local launcher=name=="UpgradeButton"
    local b=round(make(parent,"TextButton",{Name=name,Text=s,TextSize=15,TextColor3=if launcher then ink else cream,BackgroundColor3=gold,BorderSizePixel=0,
        TextWrapped=true,Font=if launcher then Enum.Font.GothamBold else Enum.Font.FredokaOne,TextStrokeColor3=hex(Rail.Palette.ink),TextStrokeTransparency=if launcher then 1 else 0,
        Selectable=true,AutoButtonColor=true}),10)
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
local pg=player:WaitForChild("PlayerGui")
local gui=make(pg,"ScreenGui",{Name="UpgradeGui",ResetOnSpawn=false,DisplayOrder=5,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local open=button(gui,"UpgradeButton","UPGRADES")
open.AnchorPoint=Vector2.new(1,0)
local rail=Rail.decorate(open,"upgrades",player);Rail.label(rail,"Upgrades")
local dim=make(gui,"Frame",{Name="UpgradeDim",Size=UDim2.fromScale(1,1),BackgroundColor3=ink,BackgroundTransparency=.28,
    BorderSizePixel=0,Active=true,Visible=false})
local panel=round(make(gui,"Frame",{Name="UpgradeModal",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
    BackgroundColor3=mid,BorderSizePixel=0,Active=true,Visible=false}),16)
surface(panel,true)
local title=txt(panel,"UpgradeTitle","UPGRADES",23,cream)
local close=button(panel,"UpgradeClose","X");close.Modal=true
local scroll=make(panel,"ScrollingFrame",{Name="UpgradeScroll",BackgroundTransparency=1,BorderSizePixel=0,
    Selectable=true,ScrollBarThickness=4,ScrollBarImageColor3=mint,ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=U(0,248)})
local card=round(make(scroll,"Frame",{Name="CarryCard",BackgroundColor3=ink,BorderSizePixel=0}),12);surface(card,false)
local heading=txt(card,"CarryTitle","CARRY CAPACITY",20,mint)
local level=txt(card,"CarryLevel","Loading level...",14,gold)
local current=txt(card,"CarryCurrent","Current capacity: —",19,cream)
local nextCap=txt(card,"CarryNext","Next capacity: —",17,mint)
local track=round(make(card,"Frame",{BackgroundColor3=hex("244752"),BorderSizePixel=0}),3)
local fill=round(make(track,"Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=mint,BorderSizePixel=0}),3)
local cost=txt(card,"CarryCost","Next cost: —",15,gold)
local wallet=txt(card,"CarryWallet","Duck balance: —",15,cream)
local info=txt(card,"CarryExplanation","Carry more physical ducks per trip. Pets earn extra credited ducks when banked; they do not increase carry capacity.",13,muted)
local status=txt(panel,"UpgradeStatus","Opening rescue ledger...",13,muted)
local refresh=button(panel,"UpgradeRefresh","REFRESH")
local buy=button(panel,"CarryUpgradeBuy","WAIT")
local data=nil
local pendingUntil=0
local pendingLevel=nil
local refreshRequested=false
local requestAt=-10
local lastFocus=nil
local lastNotice=""
local function integral(n,lo,hi) return type(n)=="number" and n==n and n%1==0 and n>=lo and n<=hi end
local function sanitize(s)
    if type(s)~="table" or not integral(s.carryLevel,0,50) or s.carryUpgradeMax~=50 or not integral(s.carryCapacity,30,120)
        or not integral(s.carryNextCapacity,0,120) or not integral(s.carryUpgradeCost,0,1e13)
        or not integral(s.creditedDucks,0,1e13) or type(s.carryUpgradeAvailable)~="boolean" then return nil end
    if s.carryLevel==50 and (s.carryCapacity~=120 or s.carryNextCapacity~=0 or s.carryUpgradeCost~=0) then return nil end
    if s.carryLevel<50 and (s.carryNextCapacity<=s.carryCapacity or s.carryUpgradeCost<1) then return nil end
    return {level=s.carryLevel,cap=s.carryCapacity,nextCap=s.carryNextCapacity,cost=s.carryUpgradeCost,
        wallet=s.creditedDucks,available=s.carryUpgradeAvailable,skillActive=type(s.phase)=="string" and s.phase~="",message=if type(s.message)=="string" then s.message:sub(1,150) else ""}
end
local function formatted(n)
    local s=tostring(n)
    local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return out
end
local function blocked()
    local lookout=pg:FindFirstChild("Lookout")
    local transition=player:GetAttribute("PortalTransition")
    return not Rail.characterReady(player) or (data~=nil and data.skillActive) or player:GetAttribute("MapTransitActive")==true or (type(transition)=="string" and transition:find("|loading|",1,true)~=nil) or player:GetAttribute("SecretObbyActive")==true
        or player:GetAttribute("LocalPetPanelOpen")==true or player:GetAttribute("LocalRescueJournalOpen")==true
        or player:GetAttribute("LocalFastTravelOpen")==true or pg:FindFirstChild("HatchCinema")~=nil
        or pg:FindFirstChild("HarborLoading")~=nil or pg:FindFirstChild("PortalTravel")~=nil
        or (lookout and lookout:IsA("ScreenGui") and (not lookout.Enabled or lookout.DisplayOrder>=5)) or false
end
local function active(b,on)
    b.Active=on;b.Selectable=on;b.AutoButtonColor=on
    b.BackgroundColor3=if on then gold else mid;b.TextColor3=if on then cream else muted
end
local function render()
    local busy=os.clock()<pendingUntil
    local uncertain=pendingLevel~=nil and not busy
    local can=data~=nil and data.available and data.level<50 and data.wallet>=data.cost and pendingLevel==nil
    active(buy,can)
    if not data then
        level.Text="Level — / 50";current.Text="Current capacity: —";nextCap.Text="Next capacity: —"
        cost.Text="Next cost: —";wallet.Text="Duck balance: —";fill.Size=UDim2.new(0,0,1,0)
        buy.Text="WAITING FOR DATA";status.Text="Waiting for verified rescue ledger."
    else
        level.Text="LEVEL "..data.level.." / 50"
        current.Text="Current capacity: "..data.cap.." ducks"
        nextCap.Text=if data.level==50 then "Maximum reached" else "Next capacity: "..data.nextCap.." ducks"
        cost.Text=if data.level==50 then "No further upgrades" else "Next cost: "..formatted(data.cost).." ducks"
        wallet.Text="Duck balance: "..formatted(data.wallet)
        fill.Size=UDim2.new(data.level/50,0,1,0)
        buy.Text=if busy then "REQUESTING..." elseif uncertain then "VERIFY PURCHASE" elseif data.level==50 then "MAX LEVEL" elseif not data.available then "UNAVAILABLE"
            elseif data.wallet<data.cost then "NEED MORE DUCKS" else "UPGRADE  /  "..formatted(data.cost).." DUCKS"
        status.Text=if busy then "Waiting for verified purchase..." elseif uncertain then "Outcome unconfirmed. Refresh before buying again." elseif lastNotice~="" then lastNotice
            elseif data.level==50 then "Carry capacity fully upgraded." elseif not data.available then "Upgrades are unavailable right now."
            elseif data.wallet<data.cost then "Bank "..formatted(data.cost-data.wallet).." more credited ducks." else "Spend earned ducks only. No Robux."
    end
    if GuiService.SelectedObject==buy and not can then GuiService.SelectedObject=close end
    refresh.Active=not busy;refresh.Selectable=not busy
    open.Text=if data then "UPGRADES\nLv "..data.level else "UPGRADES"
end
local function layout()
    local s=gui.AbsoluteSize
    local w,h=s.X,s.Y
    if w<100 or h<100 then return end
    local width,height=math.min(430,w-16),math.min(414,h-12)
    panel.Size=U(width,height)
    title.Position=U(15,8);title.Size=U(width-76,44)
    close.Position=U(width-54,8);close.Size=U(46,44)
    scroll.Position=U(12,58);scroll.Size=U(width-24,math.max(0,height-155))
    local cw=width-31
    card.Position=U(0,0);card.Size=U(cw,248)
    heading.Position=U(12,8);heading.Size=U(cw-24,27)
    level.Position=U(12,38);level.Size=U(cw-24,22)
    current.Position=U(12,62);current.Size=U(cw-24,27)
    nextCap.Position=U(12,91);nextCap.Size=U(cw-24,25)
    track.Position=U(12,122);track.Size=U(cw-24,6)
    cost.Position=U(12,136);cost.Size=U(cw-24,24)
    wallet.Position=U(12,161);wallet.Size=U(cw-24,24)
    info.Position=U(12,187);info.Size=U(cw-24,56)
    status.Position=U(12,height-94);status.Size=U(width-24,38)
    refresh.Position=U(12,height-50);refresh.Size=U(86,44)
    buy.Position=U(104,height-50);buy.Size=U(width-116,44)
    Rail.place(rail,w,h)
end
local function hide()
    if not panel.Visible then return end
    panel.Visible=false;dim.Visible=false;player:SetAttribute("LocalUpgradeOpen",false)
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
        GuiService.SelectedObject=if lastFocus and lastFocus.Parent and lastFocus.Selectable then lastFocus else nil
    end
    lastFocus=nil
end
local function sync()
    local deny=blocked()
    gui.DisplayOrder=if deny then 4 else 5
    if deny then hide() end
    open.Visible=not deny and not panel.Visible and not Rail.blocked(player,pg)
end
local function requestState()
    if blocked() or os.clock()-requestAt<.35 then return end
    requestAt=os.clock();Action:FireServer("State");return true
end
open.Activated:Connect(function()
    if blocked() or Rail.blocked(player,pg) then return end
    lastFocus=GuiService.SelectedObject;panel.Visible=true;dim.Visible=true
    player:SetAttribute("LocalUpgradeOpen",true)
    scroll.CanvasPosition=Vector2.zero;layout();render();sync();GuiService.SelectedObject=close
    requestState()
end)
close.Activated:Connect(function() hide();sync() end)
refresh.Activated:Connect(function()
    if os.clock()<pendingUntil or blocked() then return end
    if os.clock()-requestAt<.35 then return end
    lastNotice=""
    -- Only this explicit refresh can reconcile an uncertain same-level quote.
    -- The server verifies the expected level on every purchase, so an old
    -- request arriving after the refresh cannot buy a second level.
    refreshRequested=pendingLevel~=nil
    requestState()
end)
buy.Activated:Connect(function()
    if blocked() or not panel.Visible or not data or not data.available or data.level>=50 or data.wallet<data.cost or pendingLevel~=nil then return end
    if os.clock()-requestAt<.35 then return end
    lastNotice="";requestAt=os.clock();pendingLevel=data.level;refreshRequested=false;pendingUntil=os.clock()+3
    render()
    Action:FireServer("CarryUpgrade",pendingLevel)
end)
State.OnClientEvent:Connect(function(s)
    local clean=sanitize(s)
    if not clean or (data and clean.level<data.level) then return end
    if pendingLevel~=nil then
        local advanced=clean.level>pendingLevel
        local denied=clean.level==pendingLevel and (clean.message=="Carry upgrade: quote changed; review again"
            or clean.message=="Carry upgrade: not enough earned duck credits" or clean.message=="Carry upgrade unavailable")
        local refreshed=refreshRequested and clean.level==pendingLevel and clean.message==""
        if advanced or denied or refreshed then
            pendingUntil=0;pendingLevel=nil;refreshRequested=false
            lastNotice=if refreshed then "Balance verified. Review the current quote." else clean.message
        end
    end
    data=clean
    -- Local presentation only; server never reads this attribute.
    player:SetAttribute("LocalCarryUpgradeLevel",clean.level)
    render();sync()
end)
Input.InputBegan:Connect(function(k,consumed)
    if not consumed and panel.Visible and (k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.ButtonB) then hide();sync() end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
for _,attr in ipairs({"MapTransitActive","SecretObbyActive","LocalPetPanelOpen","LocalRescueJournalOpen","LocalFastTravelOpen","PortalTransition"}) do
    player:GetAttributeChangedSignal(attr):Connect(sync)
end
player.CharacterAdded:Connect(function() hide();sync() end)
-- Immediate layer changes precede the next render; polling is fallback only.
local watched,orderConnection,enabledConnection
local function watchLookout(item)
    if not item or not item:IsA("ScreenGui") or item.Name~="Lookout" or item==watched then return end
    if orderConnection then orderConnection:Disconnect() end
    if enabledConnection then enabledConnection:Disconnect() end
    watched=item
    orderConnection=item:GetPropertyChangedSignal("DisplayOrder"):Connect(sync)
    enabledConnection=item:GetPropertyChangedSignal("Enabled"):Connect(sync)
    sync()
end
watchLookout(pg:FindFirstChild("Lookout"))
pg.DescendantAdded:Connect(function(item)
    if item.Parent==pg then
        if item.Name=="Lookout" then watchLookout(item)
        elseif item.Name=="HatchCinema" or item.Name=="PortalTravel" or item.Name=="HarborLoading" then sync() end
    end
end)
local last=0
Run.Heartbeat:Connect(function(dt)
    last+=dt
    if last>=.1 then
        last=0;sync()
        if pendingUntil>0 and os.clock()>=pendingUntil then pendingUntil=0;lastNotice="No response yet. Refresh to verify your balance.";render() end
    end
end)
player:SetAttribute("LocalUpgradeOpen",false)
layout();render();sync();requestState()
