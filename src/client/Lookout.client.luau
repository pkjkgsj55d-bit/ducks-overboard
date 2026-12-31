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
local Unlocks=require(Rep.Shared:WaitForChild("Rescue")).Unlocks
local Net=Rep:WaitForChild("Dock")
local feedback=Net:WaitForChild("Feedback")
local trimEvent=Net:WaitForChild("Trim")
local swapEvent=Net:WaitForChild("Swap")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local function now() return workspace:GetServerTimeNow()-epoch end

local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("10334B"),hex("20526A"),hex("FFF8E4"),hex("FFD045"),hex("63EDD3"),hex("FF795E")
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
    return round(make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=color,BorderSizePixel=0}),r or 12)
end
local function txt(parent,x,y,w,h,value,size,color,left)
    return make(parent,"TextLabel",{
        Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,Text=value,TextSize=size,
        TextColor3=color or cream,Font=Enum.Font.GothamBold,
        TextXAlignment=if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
    })
end
local function button(parent,x,y,w,h,str,bg)
    return round(make(parent,"TextButton",{Position=U(x,y),Size=U(w,h),
        BackgroundColor3=bg,Text=str,TextSize=16,Font=Enum.Font.GothamBold,TextColor3=ink}),12)
end
local function center(obj,y)
    obj.AnchorPoint=Vector2.new(.5,0)
    obj.Position=UDim2.new(.5,0,0,y)
end
local function scale(obj)
    return make(obj,"UIScale",{Scale=1})
end
local top=box(gui,0,0,432,90,ink,20)
center(top,6)
local ts=scale(top)
local album=button(top,8,8,93,74,"",gold)
-- Geometric duck badge.
box(album,27,12,33,27,cream,16)
box(album,22,25,42,15,cream,9)
box(album,51,23,16,7,red,4)
box(album,46,19,5,5,ink,3)
txt(album,0,45,93,21,"FLOCK",14,ink)
local status=txt(top,116,9,300,25,"Find a duck on any pier",20,cream,true)
local hint=txt(top,116,37,304,20,"Walk up to bring it along",16,mint,true)
local pips={}
for i=1,C.Limit do pips[i]=box(top,116+50*(i-1),66,44,10,mid,5) end
local sub=box(gui,0,0,342,32,ink,16)
local ss=scale(sub)
local tally=txt(sub,6,0,330,32,"",15,cream)
local toast=box(gui,0,0,320,44,gold,16)
local zs=scale(toast)
local notice=txt(toast,0,0,320,44,"",18,ink)
toast.Visible=false
local book=box(gui,0,0,432,390,ink,22)
book.AnchorPoint=Vector2.new(.5,.5)
book.Position=UDim2.fromScale(.5,.5)
book.Visible=false
book.ZIndex=10
book.Active=true
local bs=scale(book)
txt(book,20,14,300,40,"RESCUE LOG",23,gold,true)
local close=button(book,338,9,82,50,"Back",cream)
-- Everything below the title scrolls, so buttons stay finger-sized on a short landscape phone.
local pageHeight=632
local page=make(book,"ScrollingFrame",{
    Position=U(0,66),Size=UDim2.new(1,0,1,-76),CanvasSize=U(0,pageHeight),BackgroundTransparency=1,
    BorderSizePixel=0,ScrollBarThickness=7,ScrollBarImageColor3=mint,ScrollingDirection=Enum.ScrollingDirection.Y,
})
local info=txt(page,20,0,398,22,"",15,cream,true)
local rankInfo=txt(page,20,23,398,22,"",15,gold,true)
local card=box(page,16,54,398,78,mid,14)
txt(card,14,7,250,18,"YOUR ORDER",13,mint,true)
local orderName=txt(card,14,26,276,22,"",16,cream,true)
local orderTip=txt(card,14,51,290,18,"",13,cream,true)
local swap=button(card,306,14,80,50,"Swap",cream)
swap.Activated:Connect(function() swapEvent:FireServer() end)
local icons={}
for i,b in ipairs(C.Birds) do
    local x,y=16+(i-1)%4*101,144+math.floor((i-1)/4)*62
    local tile=box(page,x,y,95,56,mid,12)
    local dot=box(tile,37,6,21,21,ink,11)
    local ring=make(dot,"UIStroke",{Color=gold,Thickness=4,Enabled=false})
    icons[i]={dot,txt(tile,0,28,95,24,"?",14,cream),ring}
end
txt(page,18,268,396,20,"Gold ring = golden version rescued",13,mint,true)
txt(page,18,296,396,20,"DUCK HATS     /     unlock by rescuing",14,mint,true)
local styles={}
for i in ipairs(C.Hats) do
    styles[i]=button(page,16+(i-1)%3*135,322+math.floor((i-1)/3)*58,128,50,"",cream)
    styles[i].Activated:Connect(function()
        if (player:GetAttribute("Saved") or 0)>=Unlocks[i] then trimEvent:FireServer(i) end
    end)
end
local sound=button(page,16,450,194,50,"Sound on",mint)
local effects=button(page,221,450,194,50,"Full effects",mint)
local save=txt(page,10,508,412,24,"",14,cream)
txt(page,20,540,392,20,"HOW STARS WORK",13,mint,true)
txt(page,20,562,392,20,"Longer lines pay more. Six ducks = 21 stars",13,cream,true)
txt(page,20,582,392,20,"Jump a wave with ducks: +1 star for each",13,cream,true)
txt(page,20,602,392,20,"Golden duck +8. Home with a friend, 3+ each: +3",13,cream,true)
local muted=false
sound.Activated:Connect(function()
    muted=not muted
    sound.Text=if muted then "Sound off" else "Sound on"
end)
effects.Activated:Connect(function()
    local low=not player:GetAttribute("LowFX")
    player:SetAttribute("LowFX",low)
    effects.Text=if low then "Light effects" else "Full effects"
end)
local function toggle()
    book.Visible=not book.Visible
    if Input.GamepadEnabled then Select.SelectedObject=if book.Visible then close else nil end
end
album.Activated:Connect(toggle)
close.Activated:Connect(toggle)
Input.InputBegan:Connect(function(input,consumed)
    if consumed then return end
    local k=input.KeyCode
    if k==Enum.KeyCode.F or k==Enum.KeyCode.ButtonY or (book.Visible and k==Enum.KeyCode.ButtonB) then toggle() end
end)
local function resize()
    local v=gui.AbsoluteSize
    local s=math.clamp(math.min((v.X-16)/432,v.Y/535),math.min(.74,(v.X-16)/432),1.16)
    ts.Scale,ss.Scale,zs.Scale=s,s,s
    local b=math.clamp((v.X-18)/432,.6,if v.Y<430 then .92 else 1.15)
    bs.Scale=b
    book.Size=U(432,math.min(76+pageHeight,(v.Y-12)/b))
    -- A short, wide phone has spare room beside the bar and none below it.
    local beside=v.Y<430 and (v.X-432*s)/2>=342*s+8
    if beside then
        sub.AnchorPoint=Vector2.new(0,0)
        sub.Position=UDim2.new(.5,216*s+6,0,6)
        center(toast,6+94*s)
    else
        center(sub,6+94*s)
        center(toast,6+132*s)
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
    toast.BackgroundColor3=bg
    toast.Visible=true
    shownAt=now()
    expiry=shownAt+(if #waiting>0 then 1.2 else 1.65)
    if not player:GetAttribute("LowFX") then
        toast.Size=U(320,32)
        Tween:Create(toast,TweenInfo.new(.21,Enum.EasingStyle.Back),{Size=U(320,44)}):Play()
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
    for i=1,18 do
        local speck=box(gui,0,0,7,13,({gold,mint,red,cream})[i%4+1],2)
        speck.Position=UDim2.fromScale(.5,.47)
        Tween:Create(speck,TweenInfo.new(.65,Enum.EasingStyle.Quad),{
            Position=UDim2.fromScale(.5+.225*math.cos(i*2.4),.42+.18*math.sin(i*2.4)),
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
            pop(bird.name.." joined the flock!",hex(bird.color):Lerp(cream,.35),"quiet")
            play("volume_slider.ogg",1.25+n*.08,.34,true)
        end
    elseif event=="Home" then
        banks+=1
        pop(string.format("%d rescued     +%d stars",n,score),mint)
        play("volume_slider.ogg",1.85,.4,false)
        confetti()
    elseif event=="Leap" then
        pop(if n>0 then string.format("Clean jump!  +%d if you get home",n) else "Clean jump!",mint)
        play("action_jump.mp3",1.5,.34,true)
    elseif event=="Order" then
        pop("Order done!     +"..n.." stars",gold)
        play("volume_slider.ogg",2.2,.4,false)
    elseif event=="Buddy" then
        pop("Home together!     +"..n.." stars",hex("FF8194"))
    elseif event=="Rank" then
        pop("New rank: "..C.Ranks[n].name.."!",hex(C.Ranks[n].color))
        play("volume_slider.ogg",1.6,.45,false)
        confetti()
    elseif event=="Splash" or event=="Wave" then
        pop(if n>0 then "Washed back! Flock scattered" else "Back on dry land!",red,"now")
        play("impact_water.mp3",1.18,.4,true)
    end
end)
local function currentOrder()
    local o,_,words=C.order(player:GetAttribute("Order") or 1)
    if o.goal>1 then words..="  "..(player:GetAttribute("OrderCount") or 0).."/"..o.goal end
    return words,o
end
local function refreshBook(total)
    local points=player:GetAttribute("Score") or 0
    info.Text=string.format("%d rescued    /    %d stars    /    best trip %d",total,points,player:GetAttribute("Best") or 0)
    local rank=C.rank(points)
    local nextRank=C.Ranks[rank+1]
    rankInfo.Text=C.Ranks[rank].name..(if nextRank then "    /    "..nextRank.need-points.." stars to "..nextRank.name else "    /    top rank!")
    local words,o=currentOrder()
    orderName.Text=words.."   +"..o.reward
    orderTip.Text=o.tip
    local mask=player:GetAttribute("Album") or ""
    local golden=player:GetAttribute("GoldAlbum") or ""
    for i,b in ipairs(C.Birds) do
        local got=mask:sub(i,i)=="1"
        icons[i][1].BackgroundColor3=if got then hex(b.color) else ink
        icons[i][2].Text=if got then b.name else ({"Pier","Pier","Poppy","Honey","Lilac","Bluebell","Side dock","Far end"})[i]
        icons[i][3].Enabled=golden:sub(i,i)=="1"
    end
    for i,b in ipairs(styles) do
        local open=total>=Unlocks[i]
        b.BackgroundColor3=if player:GetAttribute("Trim")==i then gold elseif open then cream else hex("7EB3BF")
        b.Text=if open then C.Hats[i] else C.Hats[i].." at "..Unlocks[i]
    end
    local mode=player:GetAttribute("Storage")
    save.Text=if mode=="Online" then "Progress saves automatically" elseif mode=="Save delayed" then "Save delayed • stay connected" else (mode or "Joining").."  /  progress lasts this session"
end
local lastAlert=""
local lastGold,wasBright=0,false
local lastClose=0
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
    if book.Visible then refreshBook(total) end
    local kinds={}
    for id in (player:GetAttribute("Flock") or ""):gmatch("%d+") do table.insert(kinds,tonumber(id)) end
    for i,v in ipairs(pips) do v.BackgroundColor3=if kinds[i] then hex(C.Birds[kinds[i]].color) else mid end
    -- Keep the golden arrival out of the first lesson.
    local goldSpot,goldLeft,goldNumber=C.golden(t)
    local goldOpen=goldSpot and total>0 and (player:GetAttribute("GoldDone") or 0)~=goldNumber
    local goldLane=goldSpot and C.Lanes[C.Spots[goldSpot].lane]
    if goldOpen and lastGold~=goldNumber then
        lastGold=goldNumber
        if goldLeft>8 then
            pop("Golden duck on "..goldLane.name.." pier!",gold)
            play("volume_slider.ogg",2.1,.3,false)
        end
    end
    local boost=(Net:GetAttribute("Bright") or 0)-t
    local reward=if boost>0 then "2x stars  "..math.ceil(boost).."s" else "Crew  "..(Net:GetAttribute("Tally") or 0).."/"..C.Goal
    if (boost>0)~=wasBright then
        wasBright=boost>0
        if wasBright then
            pop("Crew goal! Double stars",gold)
            confetti()
        end
    end
    tally.Text=string.format("%d safe    •    %d stars    •    %s",total,player:GetAttribute("Score") or 0,reward)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local v=root.Position
    local lane,r=C.locate(v.X,v.Z)
    local dist,eta,num=C.wave(t,lane)
    local count=#kinds
    local title,tip="Find a duck on any pier","Walk up to bring it along"
    local danger=false
    if count>0 then
        title=if count==C.Limit then "Full flock! Head home" else count.."/"..C.Limit.."   •   "
            ..(if banks==0 then "Back to the ring" else (player:GetAttribute("Worth") or 0).." stars at risk")
        tip=if banks==0 then "Turn around to rescue your flock" else "Go further for more stars"
    elseif banks>0 then
        title=if goldOpen then "Golden duck: "..goldLane.name.."  "..math.ceil(goldLeft).."s" else "Choose your next pier"
        tip=currentOrder()
    end
    if r>C.Bank then
        local velocity=root.AssemblyLinearVelocity
        local dir=C.Lanes[lane]
        local impact=C.contact(dist,r,velocity.X*dir.x+velocity.Z*dir.z)
        if impact then
            tip="Wave approaching  /  "..math.max(0,math.floor(dist-r)).." studs"
            if impact<1.45 then
                title=if impact<=.48 then "JUMP NOW!" else "Wave ahead • get ready"
                if book.Visible and t-lastClose>1.5 then
                    toggle()
                    lastClose=t
                end
                danger=true
                local id=lane.."/"..num
                if lastAlert~=id then
                    lastAlert=id
                    play("impact_water.mp3",.88,.18,false)
                end
            end
        elseif count>0 and banks>0 then
            tip=C.Lanes[lane].name.."  /  next wave in "..math.ceil(eta).."s"
        end
    end
    if player:GetAttribute("Storage")=="Loading" then
        title,tip="Opening rescue log…","Your crew will be ready soon"
    end
    status.Text=title
    status.TextColor3=if danger then gold else cream
    hint.Text=tip
end
task.spawn(function()
    while gui.Parent do render(); task.wait(.05) end
end)
require(script.Parent:WaitForChild("Ocean")).start(C,player,epoch)
print("[Ducks] Lookout ready")
