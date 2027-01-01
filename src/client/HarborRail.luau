-- Harbor cartoon theme. Original native vector primitives; no external art.
-- A single layout decision for all four existing action surfaces and earned currency.
local R={}
R.Palette=table.freeze({ink="291B24",deep="731F31",coral="FF7D65",ruby="D7334C",foam="FFFDF1",spray="86DFF1",gold="FFD847",lime="92E94A",gems="37D8FF"})
local keys={"shop","pets","upgrades","travel"}
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function R.layout(w,h,touch)
    local out={nav={}}
    local function grid(x,y,bw,bh,cols,gap)
        for i,k in ipairs(keys) do out.nav[k]=rect(x+(i-1)%cols*(bw+gap),y+math.floor((i-1)/cols)*(bh+gap),bw,bh) end
    end
    local side=math.max(0,(w-math.clamp(math.floor(w-16),300,420)*math.min(1,math.max(.1,(w-6)/math.clamp(math.floor(w-16),300,420))))/2)
    if w>=940 and h>=550 then
        local s=math.clamp(math.min(w/1600,h/850),1,1.5)
        local y=math.max(56,math.floor(h*.09));local bh=math.min(math.floor(84*s),math.max(66,math.floor((h-230-y)/4)))
        local gap,bw,ww,wh=math.floor(7*s),math.floor(96*s),math.floor(180*s),math.floor(138*s)
        grid(12,y,bw,bh,1,gap);out.wallet=if touch then rect(w-ww-12,8,ww,wh) else rect(12,math.max(y+4*(bh+gap)+12,h-wh-20),ww,wh)
    elseif w>=940 and h>=410 then
        -- Wide but short safe-area: keep launchers and wallet on the fringe
        -- instead of the compact centered row. Preserve 44px controls.
        local wh=96
        local bh=math.clamp(math.floor((h-56-wh-20)/4)-5,44,66)
        grid(12,56,96,bh,1,5)
        out.wallet=if touch then rect(w-162,8,150,wh) else rect(12,56+4*(bh+5)+7,150,wh)
    elseif w<h and h>=740 and w>=372 then
        local y=202;grid(8,y,82,58,1,5);out.wallet=rect(8,y+4*63+13,146,108)
    elseif h<410 and w>=h and side>=99 then
        local bw=math.min(76,math.floor((side-12)/2));grid(6,5,bw,46,2,4)
        out.wallet=rect(w-side+6,7,math.max(88,side-12),90)
    elseif h<410 and w>=h and side>=54 then
        grid(5,5,math.min(65,math.floor(side-10)),44,1,4)
        out.wallet=rect(w-side+4,6,math.floor(side-8),90)
    else
        -- Compact portrait/mid-size screens: reflow to keep the thumb lane and
        -- existing event/repair toast free rather than shrink tap targets.
        local y=if w<372 then 148 else 197
        if h-y<220 then y=math.max(116,h-225) end
        local bw=math.max(50,math.min(78,math.floor((w*.53-14)/2)))
        -- Portrait Sprint uses right inset 26 (RUN 66), and inset 104
        -- (LOCK 50). Keep the left nav outside LOCK even on short phones.
        if touch and w<h and w<=500 and h-y<296 then
            bw=math.max(44,math.min(bw,math.floor((w-154-8-4-4)/2)))
        end
        grid(8,y,bw,46,2,4)
        local x=math.max(8+2*(bw+4)+5,math.floor(w*.55))
        local wy,wh=y,96
        if touch and w<h and w<=500 then
            -- Above actual RUN/LOCK top (h-208). A short portrait can put
            -- its counters in the unused right lane alongside the weather.
            if w>=372 then x=math.max(x,13+math.min(238,w-164));wy=149 end
            wh=math.min(96,math.max(0,h-212-wy))
        end
        out.wallet=rect(x,wy,math.max(74,w-x-8),math.max(66,wh))
        out.walletVisible=wh>=66 -- only at an exceptionally cramped height; balances remain in menus.
    end
    return out
end
function R.format(n)
    if type(n)~="number" or n~=n or n<0 or n>=1e13 or n%1~=0 then return "--" end
    if n<1000000 then return (tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")) end
    local divisor,unit=1000000,"M"
    if n>=1e12 then divisor,unit=1e12,"T" elseif n>=1e9 then divisor,unit=1e9,"B" end
    return string.format("%.1f%s",math.floor(n/divisor*10)/10,unit)
end
local function hex(c) return Color3.fromHex(c) end
local function make(parent,class,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function corner(o,r) make(o,"UICorner",{CornerRadius=UDim.new(r,0)}) end
local function rim(o,color,width) return make(o,"UIStroke",{Color=hex(color),Thickness=width,Transparency=0}) end
local function gradient(o,a,b,rotation) make(o,"UIGradient",{Color=ColorSequence.new(hex(a),hex(b)),Rotation=rotation or 90}) end
function R.shape(parent,x,y,w,h,c,r,rot)
    local o=make(parent,"Frame",{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=hex(c),BorderSizePixel=0,Active=false,Selectable=false,Rotation=rot or 0})
    if r and r>0 then corner(o,r) end;return o
end
local S=R.shape
local function outlined(parent,x,y,w,h,c,r,rot,dark)
    local o=S(parent,x,y,w,h,c,r,rot);rim(o,dark or R.Palette.ink,2);return o
end
R.rim,R.gradient,R.outlined=rim,gradient,outlined
local function label(parent,n,text,size,color)
    return make(parent,"TextLabel",{Name=n,BackgroundTransparency=1,Text=text,TextSize=size,TextColor3=hex(color or "FFFFFF"),TextStrokeColor3=hex("241923"),TextStrokeTransparency=0,Font=Enum.Font.FredokaOne,TextWrapped=true,Active=false,Selectable=false})
end
R.text=label
function R.icon(parent,kind)
    local i=make(parent,"Frame",{Name="HarborIcon_"..kind,BackgroundTransparency=1,Active=false,Selectable=false})
    if kind=="shop" then
        -- A harbor market basket, not a copied branded asset.
        outlined(i,.31,.04,.39,.43,"597C90",.15,-12);S(i,.38,.14,.25,.22,"2B3141",.12,-12)
        local body=outlined(i,.14,.37,.73,.51,"F34D45",.15,0);gradient(body,"FF9A54","C72D36",90)
        outlined(i,.09,.31,.83,.20,"FF775C",.16,0)
        for n=0,3 do S(i,.25+n*.14,.54,.065,.27,"9B2938",.23,0) end
        S(i,.19,.35,.58,.055,"FFE2AD",.5,0)
    elseif kind=="pets" then
        local body=outlined(i,.11,.43,.68,.42,"FFD64A",.5,-8);gradient(body,"FFF58E","FFB22E")
        local head=outlined(i,.39,.12,.47,.51,"FFE35E",.5);gradient(head,"FFFCAA","FFCF43")
        outlined(i,.71,.36,.25,.15,"F98C32",.4);S(i,.65,.25,.085,.123,"25202B",.5);S(i,.67,.26,.031,.041,"FFFFFF",.5)
        S(i,.23,.53,.29,.14,"F9AF37",.5,-18);S(i,.27,.48,.25,.056,"FFF9B9",.5,-14)
    elseif kind=="upgrades" then
        outlined(i,.19,.23,.62,.59,"F6B846",.15);gradient(i:GetChildren()[1],"FFF0A1","E28B2B")
        outlined(i,.41,.10,.18,.66,"8CEB55",.09);outlined(i,.22,.22,.31,.19,"8CEB55",.08,-43);outlined(i,.47,.22,.31,.19,"8CEB55",.08,43)
        S(i,.45,.28,.06,.36,"D7FFBD",.5)
    elseif kind=="travel" then
        local dial=outlined(i,.12,.10,.76,.76,"FFE8AD",.50);gradient(dial,"FFF9DC","DCA76B")
        outlined(i,.24,.22,.52,.52,"3F99B7",.5);S(i,.43,.20,.18,.54,"F95854",.04,40);S(i,.44,.48,.13,.27,"FFF7E9",.04,40)
        S(i,.45,.44,.10,.10,"29232F",.5);S(i,.46,.45,.05,.04,"FFFFFF",.5)
    elseif kind=="rebirth" then
        outlined(i,.17,.25,.65,.20,"7DDE43",.26);outlined(i,.59,.26,.20,.42,"7DDE43",.24);outlined(i,.09,.18,.27,.27,"C0F76D",.08,45)
        outlined(i,.19,.57,.64,.20,"4CC332",.23);outlined(i,.18,.34,.20,.41,"4CC332",.24);outlined(i,.65,.52,.27,.27,"92E94A",.08,45)
        S(i,.31,.27,.39,.05,"E3FFBB",.5)
    elseif kind=="credits" then
        local coin=outlined(i,.12,.10,.76,.78,"F8A924",.27,-12);gradient(coin,"FFF272","E39B29")
        local inlay=outlined(i,.22,.20,.56,.58,"FFD847",.24,-12,"B97716");gradient(inlay,"FFEC80","FFBF25")
        S(i,.33,.44,.31,.19,"E9A72B",.5,-10);S(i,.52,.32,.18,.17,"E9A72B",.5);S(i,.65,.39,.09,.06,"D1841D",.4)
        S(i,.29,.22,.30,.08,"FFFAAF",.5,-12)
    elseif kind=="gems" then
        local gem=outlined(i,.23,.19,.54,.58,"169BE9",.06,45);gradient(gem,"83F3FF","1267CC")
        S(i,.31,.22,.38,.31,"55E5FC",.03,45);S(i,.52,.36,.23,.34,"0368C8",.02,45);S(i,.25,.22,.35,.15,"E6FFFF",.03,-17)
        S(i,.31,.30,.13,.07,"FFFFFF",.04,-17)
    end
    return i
end
function R.decorate(button,kind,player)
    for _,o in ipairs(button:GetChildren()) do if o:IsA("UICorner") or o:IsA("UIGradient") or o:IsA("UIStroke") then o:Destroy() end end
    button.TextTransparency=1;button.BackgroundTransparency=1;button.BorderSizePixel=0;button.AutoButtonColor=false
    local dark=R.Palette.deep
    local shadow=S(button,.015,.085,.97,.88,dark,.14);rim(shadow,R.Palette.ink,2)
    local face=S(button,.015,.025,.97,.87,"FFFFFF",.14);local edge=rim(face,R.Palette.ink,2.5);gradient(face,R.Palette.coral,R.Palette.ruby)
    local top=S(face,.04,.045,.92,.14,"E5FBFF",.49);rim(top,"4D8EA1",1.5);gradient(top,"FFFFFF","8CD9F2")
    for _,x in ipairs({.17,.57,.82}) do S(face,x,.105,.10,.11,"B7F1FF",.50) end
    S(face,.08,.20,.06,.57,"FFAD87",.45)
    local ico=R.icon(face,kind)
    local caption=label(face,"HarborLabel",kind,14,"FFFFFF")
    local badge=label(face,"HarborStatus","LOCK",8,"FFEBC2")
    badge.Position=UDim2.new(1,-29,0,1);badge.Size=UDim2.fromOffset(27,12);badge.Visible=false
    local v={button=button,face=face,edge=edge,icon=ico,caption=caption,badge=badge,kind=kind}
    local selected,hover=false,false
    local function emphasis()
        if not button.Parent then return end
        edge.Color=hex(if selected then "FFF7B4" elseif hover then "FFBC83" else R.Palette.ink)
        edge.Thickness=if selected then 3.5 else 2.5
    end
    button.MouseEnter:Connect(function() hover=true;emphasis() end)
    button.MouseLeave:Connect(function() hover=false;face.Position=UDim2.fromScale(.015,.025);emphasis() end)
    button.SelectionGained:Connect(function() selected=true;emphasis() end)
    button.SelectionLost:Connect(function() selected=false;face.Position=UDim2.fromScale(.015,.025);emphasis() end)
    button.MouseButton1Down:Connect(function() if player:GetAttribute("LowFX")~=true then face.Position=UDim2.fromScale(.015,.065) end end)
    button.MouseButton1Up:Connect(function() face.Position=UDim2.fromScale(.015,.025) end)
    return v
end
function R.place(v,w,h,kind)
    if w<100 or h<100 then return end
    local q=R.layout(w,h,game:GetService("UserInputService").TouchEnabled==true).nav[kind or v.kind]
    local b=v.button;b.AnchorPoint=Vector2.new(1,0);b.Size=UDim2.fromOffset(q.w,q.h);b.Position=UDim2.new(1,q.x+q.w-w,0,q.y)
    local tall=q.h>=58
    local large=q.h>=95
    local side=if tall then math.min(if large then 61 else 42,math.floor(q.h*.87-(if large then 35 else 24))) else 18
    local stacked=tall or q.w<86
    v.caption.TextWrapped=false
    if stacked then
        local captionH=if large then 31 elseif q.h>=70 then 24 elseif tall then 18 else 14
        v.icon.Size=UDim2.fromOffset(side,side);v.icon.Position=UDim2.new(.5,-side/2,0,if q.h>=70 then 7 elseif tall then 4 else 3)
        v.caption.Position=UDim2.new(0,2,1,-captionH);v.caption.Size=UDim2.new(1,-4,0,captionH)
        local size=if large then 22 elseif q.h>=70 then 17 elseif tall then 14 else 10
        v.caption.TextSize=if q.w<86 then math.max(8,math.min(size,math.floor((q.w-6)/5))) else size
    else
        v.icon.Size=UDim2.fromOffset(25,25);v.icon.Position=UDim2.fromOffset(5,8)
        v.caption.Position=UDim2.fromOffset(31,8);v.caption.Size=UDim2.new(1,-32,1,-10);v.caption.TextSize=11
    end
end
function R.label(v,s) if v.caption.Text~=s then v.caption.Text=s end end
function R.badge(v,s) v.badge.Visible=s~=nil;if s then v.badge.Text=s end end
function R.available(v,on)
    v.button.Active=on;v.button.Selectable=on
    v.face.BackgroundTransparency=if on then 0 else .28
    v.caption.TextColor3=hex(if on then "FFFFFF" else "D2C5C3")
end
function R.characterReady(player)
    local character=player.Character
    if not character or not character:IsDescendantOf(workspace) then return false end
    local root=character:FindFirstChild("HumanoidRootPart")
    local human=character:FindFirstChildOfClass("Humanoid")
    return root~=nil and root:IsA("BasePart") and root.Parent==character and human~=nil and human.Parent==character and human.Health>0
end
function R.transitionBusy(player,pg)
    if not pg or player:GetAttribute("MapTransitActive")==true or player:GetAttribute("SecretObbyActive")==true then return true end
    local t=player:GetAttribute("PortalTransition")
    if type(t)=="string" and t:find("|loading|",1,true) then return true end
    return pg:FindFirstChild("HarborLoading")~=nil or pg:FindFirstChild("PortalTravel")~=nil
end
function R.blocked(player,pg)
    if not R.characterReady(player) or R.transitionBusy(player,pg) then return true end
    for _,a in ipairs({"LocalPetPanelOpen","LocalRescueJournalOpen","LocalUpgradeOpen","LocalFastTravelOpen"}) do if player:GetAttribute(a)==true then return true end end
    if pg:FindFirstChild("HatchCinema") then return true end
    local lookout=pg:FindFirstChild("Lookout")
    return lookout and lookout:IsA("ScreenGui") and (not lookout.Enabled or lookout.DisplayOrder>=5) or false
end
function R.wallet(parent)
    local f=make(parent,"Frame",{Name="HarborCurrencyRail",AnchorPoint=Vector2.zero,BackgroundTransparency=1,Active=false,Selectable=false,Visible=false})
    local rows={}
    for _,d in ipairs({{"rebirth","Rebirths","ExpeditionPrestige","B9F566"},{"credits","Credits","CreditedDucks","FFD847"},{"gems","Gems","ExpeditionGems","37D8FF"}}) do
        local row=make(f,"Frame",{Name="Harbor"..d[2],BackgroundTransparency=1,Active=false,Selectable=false})
        local icon=R.icon(row,d[1]);local title=label(row,"CurrencyName",d[2],13,"FFFFFF");title.TextXAlignment=Enum.TextXAlignment.Left
        local count=label(row,"CurrencyAmount","--",22,d[4]);count.TextXAlignment=Enum.TextXAlignment.Left;count.TextWrapped=false
        table.insert(rows,{row=row,icon=icon,title=title,count=count,attr=d[3]})
    end
    return {frame=f,rows=rows,w=0,h=0,touch=nil}
end
function R.updateWallet(v,player,w,h,visible)
    if w<100 or h<100 then v.frame.Visible=false;return end
    local touch=game:GetService("UserInputService").TouchEnabled==true
    if v.w~=w or v.h~=h or touch~=v.touch then
        v.w,v.h,v.touch=w,h,touch;local layout=R.layout(w,h,touch);v.allowed=layout.walletVisible~=false;local q=layout.wallet;v.frame.Position=UDim2.fromOffset(q.x,q.y);v.frame.Size=UDim2.fromOffset(q.w,q.h)
        local rh=math.floor(q.h/3);local side=math.min(rh-3,if q.w<85 then 19 elseif rh>=54 then 51 else 36)
        for i,r in ipairs(v.rows) do
            r.row.Position=UDim2.fromOffset(0,(i-1)*rh);r.row.Size=UDim2.fromOffset(q.w,rh)
            r.icon.Position=UDim2.fromOffset(0,1);r.icon.Size=UDim2.fromOffset(side,side)
            local ty=if rh>=54 then 20 elseif rh>=36 then 15 else 11
            r.title.Position=UDim2.fromOffset(side+4,0);r.title.Size=UDim2.fromOffset(q.w-side-4,ty);r.title.TextSize=if rh>=54 then 17 elseif rh>=36 then 13 else 9
            r.count.Position=UDim2.fromOffset(side+4,ty-1);r.count.Size=UDim2.fromOffset(q.w-side-4,rh-ty+1);r.count.TextSize=if rh>=54 then 29 elseif rh>=36 then 21 else 13
        end
    end
    for _,r in ipairs(v.rows) do local s=R.format(player:GetAttribute(r.attr));if r.count.Text~=s then r.count.Text=s end end
    v.frame.Visible=visible==true and v.allowed
end
return table.freeze(R)
