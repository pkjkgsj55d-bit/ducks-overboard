-- Actual Lookout and FirstTrail UI driven by replicated projection, plus
-- unchanged Map/Config/Rescue code. Does not claim native text rendering or
-- server movement acceptance; real generated elbow support is checked by build.
VERBOSE=false
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local R=assert(loadstring(SRC.Rescue))()
for _,n in ipairs({"FirstTrail","MapExpansionPolicy"}) do
    if not shared:FindFirstChild(n) then local m=make("Folder");m.Name=n;m.Parent=shared;data[m].mod=n end
end
local p,r=addPlayer("SafeBridge",844,390,2)
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function at(x,y,z) r.CFrame=CFrame.new(x,y,z);wait(.10) end
local function attrs(saved,hasPet,flock)
    p:SetAttribute("Saved",saved);p:SetAttribute("HasPet",hasPet);p:SetAttribute("Flock",flock);wait(.25)
end
p:SetAttribute("MapZone","starter")
p:SetAttribute("Saved",0);p:SetAttribute("HasPet",false);p:SetAttribute("Flock","")
p:SetAttribute("Taken",string.rep("0",#C.Spots));p:SetAttribute("PetTokens",40)
local epoch=workspace:GetServerTimeNow()
Rep.Dock:SetAttribute("Epoch",epoch)
r.CFrame=CFrame.new(-30,9,-15)
runScript("FirstTrailClient",{player=p});runScript("Lookout",{player=p})
local gui=assert(p.PlayerGui:FindFirstChild("Lookout"))
local function find(text)
    for _,q in ipairs(gui:GetDescendants()) do
        if q:IsA("TextLabel") and q.Text==text then return q end
    end
end
local function hud(text)
    local q=assert(find(text),"missing HUD "..text)
    assert(gui.Enabled and q.Visible and q.Parent.Visible,"hidden directive "..text)
    return q
end
local function safe()
    local title=hud("Safe lighthouse walkway")
    local hint=hud("Waves are harmless here")
    assert(gui.DisplayOrder==3,"safe deck claimed danger")
    return title,hint
end
local function nextWest()
    local t=workspace:GetServerTimeNow()-epoch
    local target=math.huge
    -- First interval of a real west set: center ~33.8 at time24.8.
    for cycle=0,4 do
        for _,offset in ipairs({0,15,28}) do
            local q=19+cycle*48+offset+5.8
            if q>t+.2 then target=math.min(target,q) end
        end
    end
    wait(target-t)
end
assert(M.onHubSafe(-30,-15) and M.hubDistrict(-30,-15)=="rescue","protected elbow policy")
assert(M.onLegacyStarter(-30,0) and not M.onHubSafe(-30,0),"legal pier still exposed")
-- Same actual wave center and ordinary gameplay still award/lose unchanged.
local contactTime=19+(115-30)/C.WaveSpeed
local dist=C.wave(contactTime,4)
assert(math.abs(dist-30)<.001)
local lane,along,side=C.locate(-30,0)
assert(lane==4 and along==30 and side==0 and C.onPath(along,side,-30,0))
local a,b=R.new(),R.new()
a.flock={1};a.taken[1]=math.huge;b.flock={1};b.taken[1]=math.huge
assert(R.breaker(a,C,contactTime,4,30,0,0,nil,nil)=="Wave" and #a.flock==0,"ordinary wave loss")
assert(R.breaker(b,C,contactTime,4,30,0,C.JumpClearance,nil,nil)=="Leap" and #b.flock==1,"ordinary leap retained")
-- The first guide stops permanently when the player finishes an earned
-- first egg. Exercise all three earlier directives before that lifecycle.
for _,size in ipairs({{844,390},{300,360}}) do
    setSize(gui,size[1],size[2]);wait(.25);at(-30,9,-15)
    attrs(0,false,"1")
    hud("2/3   Bring it home");hud("Lead your flock into the bank ring")
    attrs(0,false,"")
    hud("1/3   Find a duckling");hud("Follow arrows to a duckling")
    attrs(1,false,"")
    hud("3/3   Hatch your first pet")
end
attrs(1,true,"")
for _,size in ipairs({{844,390},{300,360}}) do
    setSize(gui,size[1],size[2]);wait(.15)
    at(-30,9,-15)
    local title,hint=safe()
    if size[2]<390 then
        assert(title.Size.X.Offset==211 and hint.Size.X.Offset==211
            and title.TextSize==16 and hint.TextSize==11 and title.TextWrapped and hint.TextWrapped,
            "compact existing title/hint layout changed")
    end
    attrs(1,true,"1")
    hud("Safe lighthouse walkway");hud("Bank at the nearest golden ring")
    attrs(1,true,"")
    -- Same crest, same distance and side<=19 both: safe bridge copy must
    -- remain calm but adjacent exposed pier must display real jump warning.
    at(-30,9,-15);nextWest();safe()
    local actual=C.wave(workspace:GetServerTimeNow()-epoch,4)
    assert(actual and actual>=27 and actual<=35,"wave not at the elbow")
    at(-30,9,0)
    assert(gui.DisplayOrder==5,"ordinary exposed pier does not warn")
    hud("RUN TOWARD THE WAVE") -- stationary ideal58 cannot clear full solid crest
    at(-30,4,-15)
    hud("Get out of the water!");hud("Swim to a pier and jump up")
    assert(gui.DisplayOrder==5,"unsafe water warning lost")
    at(-30,9,-15);safe()
    print("PASS SAFE WALKWAY HUD",size[1],size[2])
end
print("PASS real Lookout safety copy, ordinary wave/leap, water, carry, first guide, compact")
