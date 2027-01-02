-- Local UI only. Drive real PetClient with replicated state and record submitted requests.
VERBOSE=false
local function tickUI(seconds) for _=1,math.ceil(seconds*30) do step(1/30) end end
local p,r=addPlayer("Market",844,330,2)
local ctx=petContext(p)
local catalog=assert(loadstring(SRC.PetCatalog))()
local holder=make("Folder");holder.Name="PetEggs";holder.Parent=workspace
for _,egg in ipairs(catalog.Eggs) do
    local part=make("Part");part.Name=egg.name;part.CFrame=CFrame.new(egg.position);part.Parent=holder
end
local mod=make("Folder");mod.Name="MapExpansionPolicy";mod.Parent=shared;data[mod].mod=mod.Name
local submitted={}
Rep.Dock.PetAction.OnServerEvent:Connect(function(_,action,id)
    if action=="Hatch" then table.insert(submitted,id) end
end)
os=setmetatable({clock=function() return clock end},{__index=os})
p:SetAttribute("Saved",1)
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow())
local client=runScript("PetClient",ctx)
local gui=assert(p.PlayerGui:FindFirstChild("PetLookout"))
for _,o in ipairs(gui:GetDescendants()) do
    if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end
end
local function balance(tokens,phase)
    Rep.Dock.PetState:FireClient(p,{tokens=tokens,owned={},equipped="",phase=phase or "",cooldownUntil=0,marks={},preview=""})
end
local function findText(s)
    for _,o in ipairs(gui:GetDescendants()) do
        if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text==s then return o end
    end
end
local function inspect(i)
    holder:FindFirstChild(catalog.Eggs[i].name).InspectEggClient.Triggered:Fire()
    tickUI(.25)
    check(p:GetAttribute("LocalPetPanelOpen"),"inspect did not open")
end
local function move(i,d)
    local pos=catalog.Eggs[i].position
    r.CFrame=CFrame.new(pos.X+d,pos.Y,pos.Z)
    tickUI(.24)
end
setSize(gui,750,330)
balance(40)
tickUI(1.2)
move(1,18.25)
inspect(1)
local function card(i)
    local name="EggCard_"..catalog.Eggs[i].id
    for _,obj in ipairs(gui:GetDescendants()) do if obj.Name==name then return obj end end
    error("missing "..name)
end
local function checkCard(i,label)
    local item=card(i)
    local button=item.HatchEgg
    check(item.EggStatus.Visible and item.EggStatus.Text==label,"expected "..label..", saw "..item.EggStatus.Text)
    check(button.Position.Y.Offset+button.Size.Y.Offset+4<=item.Parent.Size.Y.Offset,"hatch below first screen")
    check(button.Size.Y.Offset>=44 and button.Size.X.Offset>=120,"small hatch button")
    check(button.Text:find(catalog.Eggs[i].cost.." tokens",1,true),"missing price")
    return button
end
local function click(i,label,expected)
    local before=#submitted
    checkCard(i,label).Activated:Fire()
    if expected then
        check(#submitted==before+1 and submitted[#submitted]==catalog.Eggs[i].id,"wrong action sent")
    else check(#submitted==before,"unavailable action sent") end
end
click(1,"19 studs away",false)
local header=false
for _,obj in ipairs(gui:GetDescendants()) do
    if obj:IsA("TextLabel") and obj.Text:find("^Pet Egg Market") then header=true end
end
check(header,"missing market heading")
check(findText("Move within 18 studs of this egg at the east Pet Egg Market."),"wrong market feedback")
for _,size in ipairs({{280,500},{320,568},{390,844},{620,304},{644,304},{750,330},{844,390},{1366,768}}) do
    setSize(gui,size[1],size[2])
    tickUI(.25)
    checkCard(1,"19 studs away")
    checkCard(2,"28 studs away")
    local rows=0
    for _,obj in ipairs(card(1):GetChildren()) do
        if obj:IsA("TextLabel") and obj.Text:sub(-1)=="%" then rows+=1 end
    end
    check(rows==#catalog.Eggs[1].pool,"missing odds rows")
end
move(1,18);click(1,"Ready to hatch",true)
move(1,17.99);click(1,"Ready to hatch",true)
balance(39);tickUI(.24);click(1,"Earn 1 more token",false)
balance(40,"route");tickUI(.24);click(1,"Action in progress",false)
balance(40);move(1,18)
-- Step away between the last display refresh and activation.
r.CFrame=CFrame.new(124.25,9,-182)
click(1,"Ready to hatch",false)
setSize(gui,320,568)
move(2,0);inspect(2)
local second=card(2)
local stride=ctx.cache.PetUiPolicy.eggRows(#catalog.Eggs[1].pool).height+10
check(second.Parent.CanvasPosition.Y==stride,"portrait prompt did not scroll to Rift Egg")
click(2,"Earn 50 more tokens",false)
balance(90);move(2,18);click(2,"Ready to hatch",true)
move(2,18.25);click(2,"19 studs away",false)
print("PASS actual PetClient, eight sizes, two prices, odds, portrait anchor, action and distance boundaries")
local seasonal
for _,o in ipairs(gui:GetDescendants()) do if o.Name=="LimitedEggTab" then seasonal=o end end
assert(seasonal and seasonal.Visible)
local egg=catalog.LimitedEgg
local function offerState(pool)
    Rep.Dock.PetState:FireClient(p,{tokens=90,owned={},equipped="",phase="",cooldownUntil=0,marks={},preview="",
        inventoryVersion=2,inventory={},equippedSlots={},eggOdds={[egg.id]=pool},passiveIntervals={Normal=10}})
    tickUI(.21)
end
offerState(egg.pool)
move(1,0)
seasonal.Activated:Fire()
local function offer()
    for _,o in ipairs(gui:GetDescendants()) do if o.Name=="EggCard_frostbell" then return o end end
    error("missing seasonal page")
end
for _,size in ipairs({{280,500},{320,568},{390,844},{620,304},{644,304},{750,330},{844,390},{1024,768},{1366,768}}) do
    setSize(gui,size[1],size[2])
    tickUI(.24)
    local c=offer()
    local names={}
    for _,o in ipairs(c:GetDescendants()) do names[o.Name]=o end
    check(names.EggIcon.CurrentCamera and names.EggIcon.EggStudio.Bell,"missing wrapped egg")
    check(names.FeaturedPet.CurrentCamera and names.AutoRescue.Text:find("10s") and names.AutoRescue.Text:find("14 studs"),"missing rescue stats")
    check(names.HatchEgg.Size.Y.Offset>=44 and names.HatchEgg.Text:find("90 tokens"),"missing limited purchase")
    check(names.HatchEgg.Position.Y.Offset+45<=c.Parent.Size.Y.Offset,"seasonal CTA below viewport")
    for _,e in ipairs(egg.pool) do
        local tile=names["Chance_"..e.id]
        check(tile and tile.Position.Y.Offset+117<=c.Size.Y.Offset,"tile clipped "..e.id)
        local found=false
        for _,v in ipairs(tile:GetChildren()) do
            if v:IsA("TextLabel") and v.Text==string.format("%.0f%%",e.weight/100) then found=true end
        end
        check(found and tile.ViewportFrame.CurrentCamera,"missing portrait or odds "..e.id)
    end
    check(not names.Chance_nautilus,"wrong egg")
end
local before=#submitted
local button
for _,v in ipairs(offer():GetDescendants()) do if v.Name=="HatchEgg" then button=v end end
button.Activated:Fire()
check(#submitted==before+1 and submitted[#submitted]==egg.id,"wrong limited purchase")
local forced={}
for i,v in ipairs(egg.pool) do forced[i]={id=v.id,weight=if v.id=="jackal" then 10000 else 0} end
offerState(forced)
check(not offer():FindFirstChild("Chance_frostbell") and offer():FindFirstChild("Chance_jackal"),"guarantee not respected")
print("PASS seasonal offer, 9 sizes, chance tiles, hero, rescue stats, CTA and guarantee filter")
-- At 13 s a lane-2 wave is at 115, but the near coast is not the classic pier.
r.CFrame=CFrame.new(100,9,-100)
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow()-13)
tickUI(.15)
check(p:GetAttribute("LocalPetPanelOpen"),"false pier alert closed a menu on Honey Commons")
-- The real pier, same wave timing.
r.CFrame=CFrame.new(94,9,0)
tickUI(.25)
check(not p:GetAttribute("LocalPetPanelOpen") and findText("Wave ahead • jump!"),"missing real pier alert")
client.Destroying:Fire()
print("PASS meadow stays open, real pier still closes menu on wave")
