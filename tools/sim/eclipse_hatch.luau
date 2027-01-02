-- Real PetClient, HatchCinema and viewport rigs. Only optional texture/mesh
-- providers and input services are fixtures. No inventory grants.
VERBOSE=false
os=setmetatable({clock=function() return clock end},{__index=os})
local p,r=addPlayer("Hatcher",844,390,2)
local ctx=petContext(p)
ctx.cache.HatchCinema=nil
local catalog=require("./PetCatalog")
local cam=Instance.new("Camera")
cam.CFrame=CFrame.new(0,14,0)
raw[workspace].p.CurrentCamera=cam
local old=cam.CFrame
local hud=Instance.new("ScreenGui")
hud.Name="Lookout";hud.DisplayOrder=0;hud.Enabled=true;hud.Parent=p.PlayerGui
p:SetAttribute("Saved",1)
p:SetAttribute("PetMuted",true)
local requests=0
Rep.Dock.PetAction.OnServerEvent:Connect(function(_,action) if action~="State" then requests+=1 end end)
local scriptObject=runScript("PetClient",ctx)
local gui=assert(p.PlayerGui:FindFirstChild("PetLookout"))
local skip
for _,o in ipairs(gui:GetDescendants()) do
    if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end
    if o:IsA("TextButton") and o.Text=="SKIP REVEAL" then skip=o end
end
setSize(gui,844,390)
Rep.Dock.PetState:FireClient(p,{tokens=0,owned={},equipped="",phase="",cooldownUntil=0,marks={},preview=""})
local function advance(n) for _=1,n do step(1/30) end end
advance(31)
local function play(egg,id,preview)
    r.CFrame=CFrame.new(egg.position)
    Rep.Dock.PetEffect:FireClient(p,"Hatch",p,id,egg.position,{preview=preview,eggId=egg.id,eggOdds=egg.pool,award=if preview then nil else {key="test",species=id,variant="slime",tier="Normal"}})
end
local function restored()
    assert(not p.PlayerGui:FindFirstChild("HatchCinema") and hud.Enabled and cam.CFrame==old,"scene did not restore")
    assert(not p:GetAttribute("LocalEggHatchStation") and not skip.Visible,"station lock")
end
local function scene()
    assert(skip.Visible and not hud.Enabled,"missing skip or HUD occlusion")
    return assert(p.PlayerGui:FindFirstChild("HatchCinema"))
end
local function same(a,b) return a.R==b.R and a.G==b.G and a.B==b.B end
local n=0
for _,egg in ipairs(catalog.allEggs()) do
    for _,entry in ipairs(egg.pool) do
        local id=entry.id
        play(egg,id,false)
        local g=scene()
        local size=({{390,844},{1024,768},{1280,720},{750,330}})[1+n%4]
        setSize(g,size[1],size[2])
        local now=0
        local function seek(frame)
            step((frame-now)/30)
            now=frame
            assert(scene()==g,"scene ended early at "..now)
        end
        assert(#g.EclipseArena:GetDescendants()<=2,"arena prebuilt during spin setup")
        if n%2==0 then
            for f=10,23 do seek(f) end
            assert(#g.EclipseArena:GetDescendants()>150,"hidden set never prepared")
        end
        seek(81)
        assert(g.EggRoll.Visible and g.EggRoll.RollTitle.Text:find(string.upper(egg.name),1,true))
        assert(g.EggRoll.EggIcon:GetAttribute("EggId")==egg.id)
        assert(not g.EggRoll.Rail:FindFirstChild("Winner"),"early winner spoiler")
        assert(not g.EggRoll.Selector.Visible,"early outcome selector")
        for _,slot in ipairs(g.EggRoll.Rail:GetChildren()) do
            local portrait=slot:FindFirstChild("Portrait")
            if portrait then
                local eligible=false
                for _,row in ipairs(egg.pool) do if row.id==portrait:GetAttribute("PetId") then eligible=true end end
                assert(eligible and portrait.CurrentCamera and portrait:GetAttribute("Variant")=="Normal","unrelated, blank or premature awarded variant")
            end
        end
        seek(121)
        assert(g.Sky.Moon.Visible and not g.EggRoll.Visible and g.Witness.Visible)
        seek(200)
        assert(g.Sky.Moon.Transit.Visible and not g.EclipseArena.Visible)
        seek(254)
        local arena=g.EclipseArena
        assert(arena.Visible and not g.Sky.Moon.Visible)
        local sculpt
        for _,obj in ipairs(arena:GetDescendants()) do if obj.Name=="Bloodmoon" then sculpt=obj end end
        assert(sculpt and same(sculpt.Crown.Color,egg.shell) and same(sculpt.Seal.Color,egg.trim),"wrong altar palette")
        assert((sculpt:FindFirstChild("Bell")~=nil)==(egg.id=="frostbell"))
        local count=created
        for _,frame in ipairs({310,350,420,481,486,534}) do seek(frame) end
        assert(created==count,"arena allocated during camera moves")
        seek(601)
        assert(not g.AwardedPet.Visible and g.Impact.BackgroundTransparency==1)
        seek(604)
        assert(g.AwardedPet.Visible and g.Impact.BackgroundTransparency<.25)
        assert(g.AwardedPet:GetAttribute("PetId")==id and g.AwardedPet:GetAttribute("Variant")=="slime")
        seek(660)
        assert(g.Result.Visible and not arena.Visible and g.Result.Companion.Text==string.upper(catalog.Pets[id].name))
        assert(g.Result.Source.Text=="SLIME  •  "..string.upper(egg.name))
        assert(g.Result.Seal.Tier.Text==string.upper(catalog.Pets[id].rarity))
        advance(41)
        restored()
        n+=1
    end
end
print("PASS all catalog pool entries",n)
-- Actual shared state/FX serial stays correlated across the old 8s missing-FX timeout.
local egg=catalog.Eggs[1]
local correlated={tokens=0,owned={sproutling=1},equipped="",phase="",cooldownUntil=0,marks={},preview="",message="Hatched Sproutling",hatchPresentationId=1000}
Rep.Dock.PetState:FireClient(p,correlated)
Rep.Dock.PetEffect:FireClient(p,"Hatch",p,"sproutling",egg.position,{eggId=egg.id,eggOdds=egg.pool,hatchPresentationId=1000,award={species="sproutling",variant="Normal",tier="Normal",key="test"}})
local active=scene()
setSize(active,844,390)
advance(270)
assert(scene()==active and not active.AwardedPet.Visible and not active.Result.Visible,"old fallback interrupted or spoiled active cinema")
Rep.Dock.PetState:FireClient(p,correlated)
local function visible(o)
    while o and o~=gui do if o:IsA("GuiObject") and not o.Visible then return false end;o=o.Parent end
    return o==gui
end
for _,o in ipairs(gui:GetDescendants()) do
    if o:IsA("TextLabel") and visible(o) then assert(not o.Text:match("^Hatched "),"visible premature state notice") end
end
skip.Activated:Fire();restored()
print("PASS actual 23s correlation survives 8s missing-FX timeout")

-- Replaying the same forced guarantee across frame rates may never drift
-- onto an adjacent slot, even if a frame crosses the braking transition.
for _,fps in ipairs({20,30,60}) do
    local egg=catalog.LimitedEgg
    local odds={}
    for _,row in ipairs(egg.pool) do table.insert(odds,{id=row.id,weight=if row.id=="jackal" then 10000 else 0}) end
    Rep.Dock.PetEffect:FireClient(p,"Hatch",p,"jackal",egg.position,{eggId=egg.id,eggOdds=odds,award={species="jackal",variant="Normal",tier="Normal",key="test"}})
    local g=scene()
    setSize(g,750,330)
    for _=1,math.ceil(2.7*fps) do step(1/fps) end
    local rail=g.EggRoll.Rail
    assert(not rail:FindFirstChild("Winner") and rail.EggCard.Portrait:GetAttribute("PetId")=="jackal")
    assert(not g.EggRoll.Selector.Visible)
    skip.Activated:Fire();restored()
end
print("PASS guaranteed single result, 20/30/60 Hz")
for _,f in ipairs({1,91,180,306,421,535,600,604,674}) do
    play(catalog.Eggs[1],"sproutling",true)
    step(f/30)
    local g=scene()
    if f>640 then assert(g.Result.Source.Text:find("PREVIEW")) end
    skip.Activated:Fire();restored()
end
play(catalog.Eggs[2],"hydra",false)
advance(3);p:SetAttribute("LowFX",true);advance(6);restored()
play(catalog.Eggs[1],"sproutling",false)
assert(not p.PlayerGui:FindFirstChild("HatchCinema"))
advance(36);restored()
p:SetAttribute("LowFX",false)
play(catalog.Eggs[1],"sproutling",false)
local first=scene()
play(catalog.Eggs[2],"hydra",false)
assert(first.Parent==nil and scene()~=first)
scriptObject.Destroying:Fire()
assert(not p.PlayerGui:FindFirstChild("HatchCinema") and hud.Enabled and requests==0)
print("PASS owner eclipse, real mount, title, skip at nine beats, LowFX, replacement and teardown")
