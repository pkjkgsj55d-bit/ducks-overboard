-- Client presentation of an authoritative portal receipt. No reverse remote,
-- movement, entitlement or rewards. Rendering readiness is a local witness.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local player=Players.LocalPlayer
local P=require(script.Parent:WaitForChild("PortalLoadingPolicy"))
local M=require(Rep.Shared.MapExpansionPolicy)
local pg=player:WaitForChild("PlayerGui",5)
if not pg then return end
local state=P.new()
local gui,notice,selection,skip,spinner,status,detail,stages
local layoutConnection,skipConnection
local links={}
local last=0
local stopped=false
local noticeEnd=0
local function known(zone)
    return zone=="starter" or (zone and M.Zones[zone]~=nil)
end
local function title(zone)
    if zone=="starter" then return "Harbor District" end
    local z=M.Zones[zone]
    return if z then z.title or zone else "Harbor District"
end
local U,S=UDim2.fromOffset,UDim2.fromScale
local hex=Color3.fromHex
-- Same palette as the early loader; no additional module/readiness dependency.
local navy,mid,deep,teal,glass,gold,cream=hex("102239"),hex("1E648A"),hex("203F56"),hex("216C9C"),hex("83D5F6"),hex("FFC348"),hex("FFFDF5")
local ink,shadow,foam,aqua,muted=hex("152338"),hex("0D2033"),hex("F1FBFF"),hex("3EC7DD"),hex("D5E6EC")
local coral=hex("FF686C")
local function make(parent,class,props)
    local v=Instance.new(class)
    for k,x in pairs(props) do v[k]=x end
    v.Parent=parent
    return v
end
local function box(parent,name,color,pos,size,radius,rotation)
    local f=make(parent,"Frame",{Name=name,Position=pos,Size=size,BackgroundColor3=color,BorderSizePixel=0,Rotation=rotation or 0})
    if radius then make(f,"UICorner",{CornerRadius=UDim.new(radius,0)}) end
    return f
end
local function text(parent,name,body,color,size,font)
    return make(parent,"TextLabel",{Name=name,Text=body,TextColor3=color,TextSize=size,Font=font or Enum.Font.Gotham,
        BackgroundTransparency=1,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
end
local function reduced()
    local ok,value=pcall(function() return GuiService.ReducedMotionEnabled end)
    return (ok and value==true) or player:GetAttribute("LowFX")==true
end
local function close()
    if layoutConnection then layoutConnection:Disconnect(); layoutConnection=nil end
    if skipConnection then skipConnection:Disconnect(); skipConnection=nil end
    if selection and GuiService.SelectedObject==skip then
        pcall(function() GuiService.SelectedObject=selection.previous end)
    end
    selection=nil
    if gui then gui:Destroy(); gui=nil end
    skip,spinner,status,detail,stages=nil,nil,nil,nil,nil
end
local function clearNotice()
    if notice then notice:Destroy(); notice=nil end
    noticeEnd=0
end
local function warnLocal(reason,now)
    clearNotice()
    notice=make(pg,"ScreenGui",{Name="PortalTravelNotice",ResetOnSpawn=false,DisplayOrder=910,
        ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,ClipToDeviceSafeArea=true})
    local f=box(notice,"MessageCard",deep,UDim2.new(.5,-140,.08,0),U(280,72),.12)
    make(f,"UIStroke",{Name="WarningRim",Color=ink,Thickness=3})
    make(f,"UIGradient",{Color=ColorSequence.new(foam,glass),Rotation=90})
    box(f,"WarningStripe",if reason=="failed" then coral else gold,S(0,.1),U(5,58),.5)
    local heading=text(f,"MessageTitle",if reason=="failed" then "Travel cancelled" else "Arrival not confirmed",if reason=="failed" then coral else gold,15,Enum.Font.GothamBold)
    heading.Position,heading.Size=U(12,6),UDim2.new(1,-24,0,21)
    local msg=text(f,"Message",if reason=="failed" then "You can continue playing." else "The loading view closed. Try again if the area is missing.",cream,12)
    msg.Position,msg.Size=U(12,27),UDim2.new(1,-24,0,40)
    noticeEnd=now+6
end
local function show(now)
    if gui then return end
    clearNotice()
    gui=make(nil,"ScreenGui",{Name="PortalTravel",ResetOnSpawn=false,DisplayOrder=990,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset=true,ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,ClipToDeviceSafeArea=true})
    local bg=box(gui,"OceanTransit",mid,S(0,0),S(1,1))
    bg.Active=true
    make(bg,"UIGradient",{Color=ColorSequence.new(foam,glass),Rotation=18})
    local panel=box(bg,"Passport",deep,U(0,0),U(0,0),.07)
    make(panel,"UIStroke",{Name="CollectibleRim",Color=ink,Thickness=3})
    make(panel,"UIGradient",{Color=ColorSequence.new(foam,glass),Rotation=90})
    local foamCap=box(panel,"FoamCap",foam,U(12,3),UDim2.new(1,-24,0,2),.5)
    foamCap.BackgroundTransparency=.42
    local art=box(panel,"PortalArt",mid,U(0,0),U(0,0),.06)
    art.ClipsDescendants=true
    make(art,"UIStroke",{Name="ArtRim",Color=ink,Thickness=3})
    make(art,"UIGradient",{Color=ColorSequence.new(hex("153D54"),hex("3A707B")),Rotation=78})
    box(art,"SkyLight",gold,S(.68,.07),S(.23,.23),.5)
    box(art,"Water",hex("16475D"),S(0,.52),S(1,.48))
    box(art,"Wave",glass,S(-.05,.59),S(.82,.025),.5,-4)
    box(art,"Pier",hex("9B755A"),S(.1,.82),S(.8,.20),.14)
    local arch=box(art,"PortalArch",gold,S(.33,.08),S(.34,.69),.22)
    make(arch,"UIStroke",{Color=ink,Thickness=3})
    local lit=box(arch,"PortalInterior",aqua,S(.09,.075),S(.82,.85),.23)
    make(lit,"UIGradient",{Color=ColorSequence.new(hex("B2FFEC"),hex("36758B")),Rotation=60})
    box(art,"PortalFoot",hex("E6B75D"),S(.28,.80),S(.44,.06),.3)
    -- Fixed original shapes, no external art downloads or artificial load percentage.
    local cap=text(panel,"Eyebrow","DUCKS OVERBOARD!   /   WORLD TRAVEL",glass,12,Enum.Font.GothamBold)
    local heading=text(panel,"Destination",title(state.zone),cream,29,Enum.Font.GothamBlack)
    heading.TextStrokeColor3=ink; heading.TextStrokeTransparency=.12
    local card=box(panel,"StatusCard",navy,U(0,0),U(0,0),.12)
    make(card,"UIStroke",{Name="StatusRim",Color=ink,Thickness=2})
    make(card,"UIGradient",{Color=ColorSequence.new(foam,glass),Rotation=90})
    box(card,"LowerLip",shadow,UDim2.new(0,8,1,-4),UDim2.new(1,-16,0,3),.5)
    spinner=box(card,"CompassSpinner",aqua,U(12,14),U(24,24),.5)
    make(spinner,"UIStroke",{Color=ink,Thickness=2})
    box(spinner,"Needle",gold,S(.43,.04),S(.14,.45),.5)
    status=text(card,"Status","Portal accepted",cream,15,Enum.Font.GothamBold)
    detail=text(card,"Detail","Awaiting server arrival",muted,12)
    stages={}
    for i=1,3 do
        stages[i]=box(panel,"Stage"..i,glass,U(0,0),U(0,0),.5)
        make(stages[i],"UIStroke",{Color=ink,Thickness=1})
    end
    skip=make(panel,"TextButton",{Name="HideWaiting",Text="SHOW GAME WHILE WAITING",Font=Enum.Font.GothamBold,TextSize=13,
        TextColor3=ink,BackgroundColor3=aqua,BorderSizePixel=0,AutoButtonColor=true,Visible=false,Selectable=true})
    make(skip,"UICorner",{CornerRadius=UDim.new(0,10)})
    make(skip,"UIStroke",{Name="ActionRim",Color=ink,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
    make(skip,"UIGradient",{Color=ColorSequence.new(foam,hex("D5E6EC")),Rotation=90})
    local function layout()
        if not gui then return end
        local v=gui.AbsoluteSize
        if v.X<40 or v.Y<40 then
            local cam=workspace.CurrentCamera
            v=if cam then cam.ViewportSize else Vector2.new(1024,720)
        end
        local margin=math.clamp(math.floor(math.min(v.X,v.Y)*.035),7,22)
        local w=math.max(180,math.min(560,v.X-2*margin))
        local tall=v.Y>=390
        local h=math.min(v.Y-2*margin,if tall then 396 else 184)
        h=math.max(132,h)
        panel.Position,panel.Size=U(math.floor((v.X-w)/2),math.floor((v.Y-h)/2)),U(w,h)
        local pad=12
        local artH=if tall and h>=300 then math.min(168,h-200) else 0
        art.Visible=artH>0; art.Position,art.Size=U(pad,pad),U(w-2*pad,artH)
        local y=pad+artH+(if artH>0 then 8 else 0)
        cap.Visible=h>=164; cap.Position,cap.Size=U(pad,y),U(w-2*pad,16)
        heading.Position,heading.Size=U(pad,y+(if cap.Visible then 17 else 0)),U(w-2*pad,30)
        heading.TextSize=math.clamp(math.floor(w/13),17,29)
        local cardY=h-112
        if h<170 then cardY=h-103; heading.Position=U(pad,5); cap.Visible=false; heading.Size=U(w-2*pad,24); heading.TextSize=17 end
        card.Position,card.Size=U(pad,cardY),U(w-2*pad,52)
        status.Position,status.Size=U(44,4),U(w-2*pad-50,20)
        detail.Position,detail.Size=U(44,24),U(w-2*pad-50,25)
        local sw=(w-2*pad-12)/3
        for i,m in ipairs(stages) do m.Position,m.Size=U(pad+(i-1)*(sw+6),cardY+52),U(sw,4) end
        skip.Position,skip.Size=U(pad,h-44),U(w-2*pad,44)
    end
    skipConnection=skip.Activated:Connect(function()
        if P.canHide(state,os.clock()) then P.tick(state,os.clock(),false,true);close() end
    end)
    layoutConnection=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    gui.Parent=pg
    layout()
end
-- Check the actual floor under the CURRENT character, not a replicated ready bit.
-- Server arrival is already authoritative; this is a visual readiness witness only.
local function present(zone)
    if player:GetAttribute("MapZone")~=zone then return false end
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local a=M.arrival(zone)
    if not root or not root:IsA("BasePart") or not a then return false end
    local pos=root.Position
    if not M.onWalkable(zone,pos.X,pos.Z) then return false end
    -- Normal movement after server arrival is permitted: don't hold the loader
    -- if the player walks off the exact landing pad onto another valid support.
    local expansion=workspace:FindFirstChild("MapExpansionPreview")
    local model=if zone=="starter" then workspace:FindFirstChild("Harbor") else expansion and expansion:FindFirstChild(zone)
    if not model then return false end
    local linked=if zone=="starter" and expansion then expansion:FindFirstChild("StarterLink") else nil
    -- Mirror the server's exact support roots. Another player's queryable
    -- limbs or an unrelated local effect must not hide a valid streamed floor.
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances=if linked then {model,linked} else {model}
    params.RespectCanCollide=true
    local hit=workspace:Raycast(pos,Vector3.new(0,-16,0),params)
    local part=hit and hit.Instance
    if not part or not part:IsA("BasePart") or not part.Anchored or not part.CanCollide or not part.CanQuery then return false end
    if not (part:IsDescendantOf(model) or (linked and part:IsDescendantOf(linked))) then return false end
    -- A remaining wade floor is not the destination deck.
    return math.abs(hit.Position.Y-M.Floor)<=.15
end
local function poll(force,dt)
    if stopped then return end
    local now=os.clock()
    if not force and now-last<.10 then
        if spinner then spinner.Rotation=if reduced() then 0 else (spinner.Rotation+math.clamp(dt or 0,0,.10)*115)%360 end
        return
    end
    last=now
    local oldSeq=state.seq
    local changed=P.consume(state,player:GetAttribute("PortalTransition"),known,now)
    if changed then
        if oldSeq~=state.seq or not state.active then close();clearNotice() end
        if state.reason=="failed" then warnLocal("failed",now) end
    end
    if notice and now>=noticeEnd then clearNotice() end
    if not state.active then return end
    local good,ready=true,false
    if state.phase=="arrived" then good,ready=pcall(present,state.zone) end
    local reason=P.tick(state,now,good and ready==true,false)
    if reason then
        close()
        if reason=="timeout" then warnLocal(reason,now) end
        return
    end
    -- The ReplicatedFirst loader retains priority if a receipt arrives while joining.
    if pg:FindFirstChild("HarborLoading") then close(); return end
    show(now)
    local arrived=state.phase=="arrived"
    status.Text=if arrived then "Arriving" else "Portal accepted"
    detail.Text=if arrived then "Waiting for local deck" else "Awaiting server arrival"
    local flags={true,arrived,good and ready==true}
    for i,m in ipairs(stages) do m.BackgroundColor3=if flags[i] then gold else glass end
    skip.Visible=P.canHide(state,now)
    if skip.Visible and Input.GamepadEnabled and not selection then
        selection={previous=GuiService.SelectedObject}
        pcall(function() GuiService.SelectedObject=skip end)
    end
end
local function safe(force,dt)
    local ok,err=pcall(poll,force,dt)
    if not ok then
        -- Do not trap the player on presentation errors. Same receipt cannot
        -- remount indefinitely, but a fresh authoritative receipt may retry.
        warn("[Ducks] Portal loading presentation unavailable",err)
        state.active=false
        close()
    end
end
table.insert(links,player:GetAttributeChangedSignal("PortalTransition"):Connect(function() safe(true) end))
table.insert(links,Run.RenderStepped:Connect(function(dt) safe(false,dt) end))
script.Destroying:Connect(function()
    stopped=true
    for _,c in ipairs(links) do c:Disconnect() end
    table.clear(links)
    close();clearNotice()
end)
safe(true)
