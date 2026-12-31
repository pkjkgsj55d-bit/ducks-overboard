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
local Catalog=require(Rep.Shared:WaitForChild("PetCatalog"))
local FirstEgg=Catalog.Eggs[1]
local Mission=require(Rep.Shared:WaitForChild("Mission"))
local Net=Rep:WaitForChild("Dock")
local feedback=Net:WaitForChild("Feedback")
local trimEvent=Net:WaitForChild("Trim")
local swapEvent=Net:WaitForChild("Swap")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local function now() return workspace:GetServerTimeNow()-epoch end

-- Rescue navigation belongs to the same expedition visual system as PetLookout.
local hex=Color3.fromHex
local ink,mid,cream,gold,mint,red=hex("0A182A"),hex("142C43"),hex("F5F6F5"),hex("F3CC79"),hex("6DE9D9"),hex("FF777C")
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
local function animate(object,time,props,kind)
    if player:GetAttribute("LowFX") then for k,v in pairs(props) do object[k]=v end; return end
    Tween:Create(object,TweenInfo.new(time,kind or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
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
-- Single compact panel: route instruction, six rescue slots and the shared tally.
-- It does not grow to fill a large display; look ahead at the wave, not at the HUD.
local top,topEdge=glass(gui,0,0,338,76,13)
center(top,5)
local ts=scale(top)
local pulse=line(top,9,8,3,60,mint)
local album=button(top,17,8,48,60,"",gold)
-- Original geometric rescue-log mark, kept small and distinct from the instruction.
box(album,15,8,19,17,cream,9)
box(album,11,17,26,9,cream,5)
box(album,29,15,9,5,red,3)
box(album,26,12,3,3,ink,2)
txt(album,0,30,48,23,"LOG",12,ink,false,Enum.Font.GothamBlack)
local status=txt(top,76,5,253,21,"Find a duck on any pier",15,cream,true,Enum.Font.GothamBlack)
local hint=txt(top,76,26,253,17,"Save 3 to light the lighthouse",11,mint,true,Enum.Font.GothamMedium)
local pips={}
for i=1,C.Limit do pips[i]=line(top,76+42*(i-1),47,37,5,hex("294557")) end
local tally=txt(top,76,57,253,14,"",10,mutedText,true,Enum.Font.GothamMedium)
local toast=glass(gui,0,0,278,37,9)
local zs=scale(toast)
local toastRest=UDim2.new(.5,0,0,76)
local toastStripe=line(toast,8,6,3,25,gold)
local notice=txt(toast,18,0,251,37,"",13,cream,true)
toast.Visible=false
local shade=make(gui,"Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=hex("05101A"),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,Active=false})
local book=glass(gui,0,0,440,410,16)
book.AnchorPoint=Vector2.new(.5,.5)
book.Position=UDim2.fromScale(.5,.5)
book.Visible=false
book.Name="RescueLog"
book.ZIndex=10
book.Active=true
local bs=scale(book)
local bookTarget=1
line(book,21,15,30,3,gold)
txt(book,21,21,298,16,"EXPEDITION   /   RESCUE",10,mint,true,Enum.Font.GothamMedium)
txt(book,21,40,308,30,"Flock journal",23,cream,true,Enum.Font.GothamBlack)
local close=button(book,354,20,65,48,"CLOSE",cream)
-- Keep the journal's controls comfortably sized; long contents scroll independently.
local pageHeight=688
local page=make(book,"ScrollingFrame",{
    Position=U(0,77),Size=UDim2.new(1,0,1,-87),CanvasSize=U(0,pageHeight),BackgroundTransparency=1,
    BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=mint,ScrollingDirection=Enum.ScrollingDirection.Y,
})
local infoPlate=box(page,20,0,400,28,hex("081B2A"),7)
stroke(infoPlate,hex("5D8599"),.72)
local info=txt(infoPlate,8,0,384,28,"",12,gold,true,Enum.Font.GothamBold)
local rankInfo=txt(page,20,31,400,26,"",13,gold,true,Enum.Font.GothamMedium)
local orderCard=glass(page,20,62,400,86,10)
line(orderCard,9,11,3,65,gold)
txt(orderCard,20,6,265,17,"CURRENT ORDER",11,mint,true,Enum.Font.GothamMedium)
local orderName=txt(orderCard,20,23,270,28,"",14,cream,true,Enum.Font.GothamBlack)
local orderTip=txt(orderCard,20,53,270,28,"",11,mutedText,true,Enum.Font.GothamMedium)
local swap=button(orderCard,303,20,85,47,"SWAP",cream)
swap.Activated:Connect(function() swapEvent:FireServer() end)
-- The mission sits above the collection.
local lightCard=glass(page,20,154,400,74,10)
line(lightCard,9,11,3,53,mint)
local lightStep=txt(lightCard,20,6,360,17,"",11,mint,true,Enum.Font.GothamMedium)
local lightName=txt(lightCard,20,23,360,24,"",14,cream,true,Enum.Font.GothamBlack)
line(lightCard,20,55,360,6,hex("294557"))
local lightBar=line(lightCard,20,55,0,6,gold)
local lower=make(page,"Frame",{Position=U(0,80),Size=U(440,608),BackgroundTransparency=1})
txt(lower,20,154,400,22,"RESCUE COLLECTION   /   EIGHT SPECIES",11,mint,true,Enum.Font.GothamMedium)
local icons={}
for i,b in ipairs(C.Birds) do
    local x,y=20+(i-1)%4*102,178+math.floor((i-1)/4)*61
    local tile=box(lower,x,y,94,55,hex("0E2639"),9)
    grad(tile,hex("284A5F"),hex("0B2233"),100)
    local trim=stroke(tile,hex("668A9B"),.7)
    local body=box(tile,31,15,26,13,mid,7)
    local head=box(tile,43,7,15,17,mid,8)
    local beak=box(tile,55,15,8,5,hex("AF7D53"),3)
    local eye=box(tile,52,11,3,3,ink,2)
    icons[i]={body,txt(tile,4,31,86,19,"?",11,cream),head,beak,eye,trim}
end
txt(lower,20,298,400,20,"Gold border = golden version rescued",11,gold,true,Enum.Font.GothamMedium)
line(lower,21,329,30,3,gold)
txt(lower,59,318,350,24,"DUCK HATS   /   unlocked by rescues",12,mutedText,true)
local styles={}
for i in ipairs(C.Hats) do
    styles[i]=button(lower,20+(i-1)%3*135,344+math.floor((i-1)/3)*54,128,47,"",cream)
    styles[i].Activated:Connect(function()
        if (player:GetAttribute("Saved") or 0)>=Unlocks[i] then trimEvent:FireServer(i) end
    end)
end
local sound=button(lower,20,458,195,46,"Audio • On",mint)
local effects=button(lower,225,458,195,46,"Effects • Full",mint)
local save=txt(lower,20,510,400,24,"",12,mutedText,true,Enum.Font.GothamMedium)
line(lower,21,542,30,3,gold)
txt(lower,59,533,345,22,"HOW XP WORKS",11,mint,true,Enum.Font.GothamMedium)
txt(lower,20,555,400,16,"Longer lines pay more. Six ducks = 21 XP.",11,cream,true)
txt(lower,20,571,400,16,"Jump a wave with ducks: +1 XP for each.",11,cream,true)
txt(lower,20,587,400,16,"Golden duck +8. Home together, 3+ each: +3.",11,cream,true)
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
    player:SetAttribute("LocalRescueJournalOpen",open)
    if open then
        shade.Visible=true
        shade.BackgroundTransparency=1
        bs.Scale=bookTarget*.94
        book.Position=UDim2.new(.5,0,.5,10)
        animate(shade,.16,{BackgroundTransparency=.58})
        animate(bs,.18,{Scale=bookTarget},Enum.EasingStyle.Quart)
        animate(book,.18,{Position=UDim2.fromScale(.5,.5)},Enum.EasingStyle.Quart)
        if Input.GamepadEnabled then Select.SelectedObject=close end
    else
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
    local s=math.clamp(math.min((v.X-18)/338,v.Y/440),math.min(.60,(v.X-18)/338),.90)
    ts.Scale,zs.Scale=s,s
    -- Scroll the journal instead of reducing its controls to tiny phone targets.
    bookTarget=math.clamp((v.X-18)/440,.47,if v.Y<430 then .94 else 1.02)
    local h=math.clamp((v.Y-16)/bookTarget,260,570)
    bookTarget=math.min(bookTarget,(v.Y-16)/h)
    book.Size=U(440,h)
    bs.Scale=bookTarget
    center(toast,9+76*s)
    toastRest=toast.Position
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
    toast.Visible=true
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
        pop(string.format("%d safe    +%d XP    +%d tokens",n,score,n*Catalog.RescueTokens),mint)
        play("volume_slider.ogg",1.85,.4,false)
        confetti()
    elseif event=="Shield" then
        pop("Sanctuary caught the wave! Flock safe",mint)
        play("volume_slider.ogg",.92,.34,true)
    elseif event=="Leap" then
        pop(if n>0 then string.format("Clean jump!  +%d if you get home",n) else "Clean jump!",mint)
        play("action_jump.mp3",1.5,.34,true)
    elseif event=="Order" then
        pop("Order done!     +"..n.." XP",gold)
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
        pop(Mission.Stages[n].done,gold)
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
    local o,_,words=C.order(player:GetAttribute("Order") or 1)
    if o.goal>1 then words..="  "..(player:GetAttribute("OrderCount") or 0).."/"..o.goal end
    return words,o
end
local function refreshBook(total)
    local points=player:GetAttribute("Score") or 0
    info.Text=string.format("%d rescued    /    %d XP    /    best trip %d",total,points,player:GetAttribute("Best") or 0)
    local rank=C.rank(points)
    local level=Mission.level(points)
    rankInfo.TextColor3=hex(C.Ranks[rank].color)
    rankInfo.Text=string.format("Level %d  %s    /    %d XP to level %d",level,C.Ranks[rank].name,Mission.need(level+1)-points,level+1)
    local goal,left,share=Mission.goal(total)
    lightStep.Text="LIGHTHOUSE REPAIR   "..Mission.stage(total).."/"..#Mission.Stages
    lightName.Text=if goal then goal.name.."   /   "..left..(if left==1 then " more duck" else " more ducks") else "Fully restored. Thank you, Captain!"
    lightBar.Size=U(360*(share or 1),6)
    local words,o=currentOrder()
    orderName.Text=words.."   +"..o.reward
    orderTip.Text=o.tip
    local mask=player:GetAttribute("Album") or ""
    local golden=player:GetAttribute("GoldAlbum") or ""
    for i,b in ipairs(C.Birds) do
        local got=mask:sub(i,i)=="1"
        local color=if got then hex(b.color) else hex("365064")
        icons[i][1].BackgroundColor3=color
        icons[i][3].BackgroundColor3=color
        icons[i][4].BackgroundColor3=if got then gold else hex("6B7781")
        icons[i][2].Text=if got then b.name else ({"Pier","Pier","Poppy","Honey","Lilac","Bluebell","Side dock","Far end"})[i]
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
        b.TextColor3=if open then ink else mutedText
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
    for i,v in ipairs(pips) do v.BackgroundColor3=if kinds[i] then hex(C.Birds[kinds[i]].color) else hex("294557") end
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
    local reward=if boost>0 then "2x XP  "..math.ceil(boost).."s" else "Crew  "..(Net:GetAttribute("Tally") or 0).."/"..C.Goal
    if (boost>0)~=wasBright then
        wasBright=boost>0
        if wasBright then
            pop("Crew goal! Double XP",gold)
            confetti()
        end
    end
    local goal,left=Mission.goal(total)
    tally.Text=string.format("%s  •  Level %d  •  %s",if goal then "Lighthouse "..total.."/"..goal.need else total.." safe",Mission.level(player:GetAttribute("Score") or 0),reward)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local v=root.Position
    local lane,r=C.locate(v.X,v.Z)
    local dist,eta,num=C.wave(t,lane)
    local count=#kinds
    local title,tip="Find a duck on any pier","Save "..(left or 3).." to light the lighthouse"
    local danger=false
    if count>0 then
        title=if count==C.Limit then "Full flock! Head home" else count.."/"..C.Limit.."   •   "
            ..(if banks==0 then "Back to the ring" else (player:GetAttribute("Worth") or 0).." XP at risk")
        tip=if banks==0 then "Turn around to rescue your flock" else "Go further for more XP"
    elseif banks>0 then
        title=if goldOpen then "Golden duck: "..goldLane.name.."  "..math.ceil(goldLeft).."s" elseif goal then "Save "..left.." "..goal.next else "Choose your next pier"
        tip=currentOrder()
    end
    -- One pointer to the first egg, as soon as the player has banked and can afford it.
    if count==0 and banks>0 and player:GetAttribute("HasPet")==false and (player:GetAttribute("PetTokens") or 0)>=FirstEgg.cost then
        title,tip="Hatch your first pet!",FirstEgg.name.." is under the lighthouse"
    end
    local human=player.Character:FindFirstChildOfClass("Humanoid")
    if human and C.feet(root,human)<C.WaterLine then
        title,tip="Get out of the water!","Swim to a pier and jump up"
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
    hint.TextColor3=if danger then cream else mint
    pulse.BackgroundColor3=if danger then red else mint
    topEdge.Color=if danger then red else hex("6F9CB1")
    topEdge.Transparency=if danger then .1 else .56
    -- The distinct danger stripe keeps jump instructions visible without dismissing queued feed.
end
task.spawn(function()
    while gui.Parent do render(); task.wait(.05) end
end)
require(script.Parent:WaitForChild("Ocean")).start(C,player,epoch)
print("[Ducks] Lookout ready")