-- Actual PetClient, follower models, skill art and HUD with synthetic private server messages.
VERBOSE=false
os=setmetatable({clock=function() return clock end},{__index=os})
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local p,r=addPlayer("Rescuer",844,390,2)
raw[p].p.UserId=1
r.CFrame=CFrame.new(0,9,-23)
local cam=Instance.new("Camera")
cam.CFrame=CFrame.new(0,11,-15)
raw[workspace].p.CurrentCamera=cam
function methods.GetMouseLocation()
    return setmetatable({X=700,Y=180},{__sub=function(a,b) return Vector2.new(a.X-b.X,a.Y-b.Y) end})
end
function methods.ViewportPointToRay() return {Origin=cam.CFrame.Position,Direction=Vector3.new(0,-.2,-1)} end
local ctx=petContext(p)
local snapshots={}
function methods.JSONDecode(_,encoded) return assert(snapshots[encoded]) end
local function equip(rows)
    local encoded=methods.JSONEncode(nil,rows)
    snapshots[encoded]=rows
    p:SetAttribute("EquippedPetSlots",encoded)
    p:SetAttribute("EquippedPet",rows[1] and rows[1].species or "")
end
p:SetAttribute("Saved",1)
p:SetAttribute("CarryLimit",3)
p:SetAttribute("Flock","")
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow())
local requests=0
Rep.Dock.PetAction.OnServerEvent:Connect(function(_,action) if action~="State" then requests+=1 end end)
local client=runScript("PetClient",ctx)
local gui=assert(p.PlayerGui:FindFirstChild("PetLookout"))
local strip
for _,o in ipairs(gui:GetDescendants()) do
    if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end
    if o.Name=="AutoRescue" then strip=o end
end
assert(strip)
setSize(gui,844,390)
local dock=strip.Parent
local rates={Normal=10,Gold=5,Diamond=4,Prismatic=3}
local function copy(tier,key)
    return {key=key,species="sproutling",variant="Normal",tier=tier,count=2}
end
local a,b,c,d=copy("Normal","a"),copy("Gold","b"),copy("Diamond","c"),copy("Prismatic","d")
local loadout={a,a,c,d}
local function snapshot(zone,times)
    local s={zone=zone,enabled=true,character=p.Character,slots={}}
    for i,pet in ipairs(loadout) do
        s.slots[i]={key=pet.key,readyAt=workspace:GetServerTimeNow()+times[i]}
    end
    return s
end
local state={inventoryVersion=2,tokens=0,owned={sproutling=5},inventory={a=a,b=b,c=c,d=d},
    phase="",preview="",marks={},equipped="",equippedSlots={},passiveIntervals=rates}
local function update()
    Rep.Dock.PetState:FireClient(p,table.clone(state))
    wait(.25)
end
update()
wait(1.1)
check(not strip.Visible and not dock.Visible,"empty roster")
equip(loadout)
state.equipped="sproutling";state.equippedSlots={"a","a","c","d"}
state.passiveClock=snapshot("",{0,0,0,0})
update()
local function status(i) return strip["AutoSlot"..i].Status.Text end
check(dock.Visible and strip.Visible and status(1)=="–" and strip.Hint.Text:find("lane"),"no readiness before first deck")
local function reset(zone,times)
    state.passiveClock=snapshot(zone,times)
    Rep.Dock.PetEffect:FireClient(p,"PassiveClock",p,state.equipped,r.Position,{passiveClock=state.passiveClock})
    wait(.25)
end
reset("starter",{10,10,4,3})
check(status(1)=="10s" and status(2)=="10s" and status(3)=="4s" and status(4)=="3s","separate tier times")
local function layout(input,w,h)
    LASTINPUT=input
    setSize(gui,w,h)
    wait(.25)
    local edge=0
    for i=1,4 do
        local cell=strip["AutoSlot"..i]
        check(cell.Visible and cell.Position.X.Offset>=edge and cell.Status.Size.X.Offset>=30,"chip overlap")
        edge=cell.Position.X.Offset+cell.Size.X.Offset
    end
    check(edge<=strip.Size.X.Offset and strip.Position.Y.Offset+strip.Size.Y.Offset<=dock.Size.Y.Offset,"outside dock")
    local found=false
    for _,o in ipairs(dock:GetChildren()) do
        if o:IsA("TextButton") and o.Visible~=false then
            found=true
            check(o.Position.Y.Offset>=strip.Position.Y.Offset+strip.Size.Y.Offset,"covers manual skill")
            local scale=dock:FindFirstChildOfClass("UIScale").Scale
            check(o.Size.X.Offset*scale>=44 and o.Size.Y.Offset*scale>=44,"actual 44px minimum skill target")
            local offset=dock.Size.Y.Offset-o.Position.Y.Offset
            check(offset==o.Size.Y.Offset+(if input==Enum.UserInputType.Touch then 9 else 8),"manual button moved")
        end
    end
    check(found,"missing manual control")
end
layout(Enum.UserInputType.Touch,280,500)
layout(Enum.UserInputType.Touch,620,304)
layout(Enum.UserInputType.Touch,320,568)
layout(Enum.UserInputType.Touch,750,330)
layout(Enum.UserInputType.Gamepad1,1280,720)
layout(Enum.UserInputType.Keyboard,1440,900)
local note=Instance.new("ScreenGui")
note.Name="SecretNote";note.Enabled=true;note.Parent=p.PlayerGui
wait(.2)
check(not strip.Visible and dock.Size.Y.Offset==68,"secret note takes precedence")
note:Destroy()
wait(2.1)
check(status(4)=="Ready" and status(1)~="Ready" and strip.AutoSlot1.Charge.Visible,"mixed charge")
wait(7.2)
check(status(1)=="Ready" and status(2)=="Ready" and strip.Hint.Text:find("Move"),"ready requires motion")
local function fire(owner,info)
    Rep.Dock.PetEffect:FireClient(p,"PassivePulse",owner,"sproutling",r.Position,info)
end
local function pulse(i,times)
    local pet=loadout[i]
    return {slot=i,key=pet.key,variant=pet.variant,tier=pet.tier,interval=rates[pet.tier],
        aim=Vector3.new(4,9,-28),passiveClock=snapshot("starter",times)}
end
local fx=workspace.PetPresentation.Effects
local hit=pulse(2,{0,10,0,0})
local wrong=table.clone(hit);wrong.key="b"
fire(nil,hit);fire(p,wrong);wait(.2)
check(#fx:GetChildren()==0 and status(2)=="Ready","reject peer or stale copy")
state.passiveClock=hit.passiveClock;update()
fire(p,hit);fire(p,hit);wait(.14)
check(#fx:GetChildren()==1 and status(2)=="+1" and status(1)=="Ready","single pickup on second copy")
check(strip.Hint.Text=="Sproutling  +1 duck","named rescuer")
local pearl=fx.Auto_sproutling.RescuePearl
check(pearl.Anchored and not pearl.CanTouch and not pearl.CanQuery and not pearl.CanCollide,"nonphysical pearl")
local start=pearl.Position
wait(.15)
check((pearl.Position-start).Magnitude>.1,"return flight")
wait(1.2)
check(#fx:GetChildren()==0 and status(2)=="9s","charge resumes and effects expire")
-- A follower attribute may replicate before PetState. Do not animate a replacement copy.
equip({a,a,b,d});wait(.2)
fire(p,pulse(3,{0,8,4,0}));wait(.2)
check(#fx:GetChildren()==0,"same species in a different tier played the old rescue")
equip(loadout);wait(.2)
p:SetAttribute("Flock","1,2g,1");wait(.25)
check(strip.Hint.Text:find("Bank") and status(1)=="Full","full flock prompt")
p:SetAttribute("Flock","")
p:SetAttribute("LowFX",true)
local fourth=pulse(4,{0,8,0,3})
fire(p,fourth);wait(.24)
check(status(4)=="+1" and not fx.Auto_sproutling:FindFirstChild("RescuePearl"),"light effects retain credit cue")
local second=pulse(1,{10,7,0,3})
second.passiveClock.slots[4]=fourth.passiveClock.slots[4]
fire(p,second);wait(.2)
check(status(1)=="+1" and status(4)=="+1" and strip.Hint.Text=="Auto • 2 ducks joined","independent recent pickups")
state.passiveClock=second.passiveClock
wait(1.2)
check(#fx:GetChildren()==0,"reduced effects cleaned up")
state.phase="route";state.expiresAt=workspace:GetServerTimeNow()+3;update()
check(not strip.Visible and dock.Size.Y.Offset==126,"manual cast takes priority")
LASTINPUT=Enum.UserInputType.Touch;setSize(gui,280,500);wait(.25)
for _,o in ipairs(dock:GetChildren()) do
    if o:IsA("TextButton") and o.Visible then
        local scale=dock:FindFirstChildOfClass("UIScale").Scale
        check(o.Size.X.Offset*scale>=44 and o.Size.Y.Offset*scale>=44,"active manual actual 44px")
        check(o.Position.Y.Offset+o.Size.Y.Offset<=dock.Size.Y.Offset,"active manual hit target fits")
    end
end
LASTINPUT=Enum.UserInputType.Keyboard;setSize(gui,1440,900);wait(.25)
state.phase="";state.preview="sproutling";update()
check(not strip.Visible,"practice has no automatic rescues")
state.preview="";update()
p:SetAttribute("MapZone","outer");wait(.25)
check(status(1)=="–","old zone clock hidden")
reset("outer",{10,10,4,3})
check(status(1)=="10s" and strip.Hint.Text:find("Auto only") and dock.Size.Y.Offset==48,"expedition auto only")
check(actions.PetCast(nil,Enum.UserInputState.Begin)==Enum.ContextActionResult.Pass,"expedition cast key should be free")
for _,o in ipairs(dock:GetChildren()) do
    if o:IsA("TextButton") then check(not o.Visible,"expedition still invites manual cast") end
end
p:SetAttribute("SecretObbyActive",true);wait(.25)
check(not strip.Visible and not dock.Visible,"no skill display in obby")
p:SetAttribute("SecretObbyActive",false)
loadout={b};equip(loadout)
state.equippedSlots={"b"};state.passiveClock=snapshot("outer",{5});update()
check(status(1)=="5s" and not strip.AutoSlot2.Visible,"fusion and shrink")
check(strip.AutoSlot1.Rescuer.Text=="Sproutling","name on single-pet dock")
state.passiveClock.character=nil;update()
check(status(1)=="–","respawn cannot retain ready state")
p:SetAttribute("MapZone","starter")
state.passiveClock=nil;update()
check(dock.Visible and not strip.Visible and dock.Size.Y.Offset==68,"legacy snapshot uses old dock")
state.passiveClock={enabled=true,zone="starter"};update()
check(not strip.Visible,"malformed clock uses no passive display")
check(requests==0,"display must never request rescues or awards")
client.Destroying:Fire()
print("PASS passive HUD, independent copies, real pearl movement, cleanup, FX Light, full flock, reset, touch, keyboard, controller and manual priority")
