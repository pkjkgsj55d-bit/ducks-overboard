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
local Net=Rep:WaitForChild("Dock")
local feedback=Net:WaitForChild("Feedback")
local trimEvent=Net:WaitForChild("Trim")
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
local hint=txt(top,116,37,304,20,"Walk up to bring it along",15,mint,true)
local pips={}
for i=1,C.Limit do pips[i]=box(top,116+50*(i-1),66,44,10,mid,5) end
local sub=box(gui,0,0,342,32,ink,16)
local ss=scale(sub)
local tally=txt(sub,6,0,330,32,"",14,cream)
local toast=box(gui,0,0,320,44,gold,16)
local zs=scale(toast)
local notice=txt(toast,0,0,320,44,"",18,ink)
toast.Visible=false
local book=box(gui,0,0,432,390,ink,22)
book.AnchorPoint=Vector2.new(.5,.5)
book.Position=UDim2.fromScale(.5,.5)
book.Visible=false
book.ZIndex=10
local bs=scale(book)
txt(book,20,14,306,32,"RESCUE LOG",23,gold,true)
local close=button(book,347,12,70,42,"Back",cream)
local info=txt(book,20,53,398,24,"",15,cream,true)
local icons={}
for i,b in ipairs(C.Birds) do
    local x,y=16+(i-1)%4*101,86+math.floor((i-1)/4)*62
    local tile=box(book,x,y,95,56,mid,12)
    local dot=box(tile,37,6,21,21,ink,11)
    icons[i]={dot,txt(tile,0,26,95,26,"?",14,cream)}
end
txt(book,18,209,390,21,"DUCK HATS     /     unlock by rescuing",14,mint,true)
local styles={}
local unlocks={0,5,20}
for i=1,3 do
    styles[i]=button(book,16+(i-1)*135,237,128,44,"",cream)
    styles[i].Activated:Connect(function()
        if (player:GetAttribute("Saved") or 0)>=unlocks[i] then trimEvent:FireServer(i) end
    end)
end
local sound=button(book,16,294,194,43,"Sound on",mint)
local effects=button(book,221,294,194,43,"Full effects",mint)
local save=txt(book,10,344,412,35,"",14,cream)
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
    local s=math.clamp(math.min((v.X-16)/432,v.Y/535),.58,1.16)
    ts.Scale,ss.Scale,zs.Scale=s,s,s
    bs.Scale=math.clamp(math.min((v.X-18)/432,(v.Y-12)/390),.52,1.15)
    center(sub,6+94*s)
    center(toast,6+132*s)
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
local expiry=0
local function pop(message,bg)
    notice.Text=message
    toast.BackgroundColor3=bg
    toast.Visible=true
    expiry=now()+1.65
    if not player:GetAttribute("LowFX") then
        toast.Size=U(320,32)
        Tween:Create(toast,TweenInfo.new(.21,Enum.EasingStyle.Back),{Size=U(320,44)}):Play()
    end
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
        pop(C.Birds[n].name.." joined the flock!",hex(C.Birds[n].color):Lerp(cream,.35))
        play("volume_slider.ogg",1.25+n*.08,.34,true)
    elseif event=="Home" then
        banks+=1
        pop(string.format("%d rescued     +%d stars",n,score),mint)
        play("volume_slider.ogg",1.85,.4,false)
        confetti()
    elseif event=="Shield" then
        pop("Sanctuary caught the wave! Flock safe",mint)
        play("volume_slider.ogg",.92,.34,true)
    elseif event=="Leap" then
        pop("Clean jump!",mint)
        play("action_jump.mp3",1.5,.34,true)
    else
        pop(if n>0 then "Washed back! Flock scattered" else "Back on dry land!",red)
        play("impact_water.mp3",1.18,.4,true)
    end
end)
local function refreshBook(total)
    info.Text=string.format("%d rescued    /    %d stars    /    best trip %d",total,player:GetAttribute("Score") or 0,player:GetAttribute("Best") or 0)
    local mask=player:GetAttribute("Album") or ""
    for i,b in ipairs(C.Birds) do
        local got=mask:sub(i,i)=="1"
        icons[i][1].BackgroundColor3=if got then hex(b.color) else ink
        icons[i][2].Text=if got then b.name else ({"Pier","Pier","Poppy","Honey","Lilac","Bluebell","Side dock","Far end"})[i]
    end
    for i,b in ipairs(styles) do
        b.BackgroundColor3=if player:GetAttribute("Trim")==i then gold elseif total>=unlocks[i] then cream else hex("7EB3BF")
        b.Text=if total>=unlocks[i] then ({"Plain","Visor","Crown"})[i] else ({"","Visor","Crown"})[i].." at "..unlocks[i]
    end
    local mode=player:GetAttribute("Storage")
    save.Text=if mode=="Online" then "Progress saves automatically" elseif mode=="Save delayed" then "Save delayed • stay connected" else (mode or "Joining").."  /  progress lasts this session"
end
local lastAlert=""
local lastClose=0
local function render()
    local t=now()
    if t>=expiry then toast.Visible=false end
    local total=player:GetAttribute("Saved") or 0
    if book.Visible then refreshBook(total) end
    local kinds={}
    for id in (player:GetAttribute("Flock") or ""):gmatch("%d+") do table.insert(kinds,tonumber(id)) end
    for i,v in ipairs(pips) do v.BackgroundColor3=if kinds[i] then hex(C.Birds[kinds[i]].color) else mid end
    local boost=(Net:GetAttribute("Bright") or 0)-t
    local reward=if boost>0 then "2x stars  "..math.ceil(boost).."s" else "Crew  "..(Net:GetAttribute("Tally") or 0).."/"..C.Goal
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
        title=if count==C.Limit then "Full flock! Head home" else count.."/"..C.Limit.."   •   Back to the ring"
        tip=if banks==0 then "Turn around to rescue your flock" else "Go further for more stars"
    elseif banks>0 then
        title="Choose your next pier"
        tip=if total<5 then "Rescue 5 to unlock the visor" else "Find every color • open Flock"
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
