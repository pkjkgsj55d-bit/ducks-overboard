-- Actual shipped FastTravel client/Shop presentation + production entitlement
-- service under private two-player mock. Session stub is only this fixture.
VERBOSE=false
local A=addPlayer("A",390,844)
local B=addPlayer("B",750,330)
raw[A].p.UserId=101;raw[B].p.UserId=202
local action=Instance.new("RemoteEvent"); action.Name="FastTravelAction";action.Parent=net
local stateRemote=Instance.new("RemoteEvent");stateRemote.Name="FastTravelState";stateRemote.Parent=net
local sess={
    [A]={zone="starter",generation=0,phase="idle",unlocked={starter=true,outer=true,stormglass=true}},
    [B]={zone="starter",generation=0,phase="idle",unlocked={starter=true}},
}
local owners={[A]=true,[B]=false}
local held={}
local auth,calls
calls=0
local S={}
function S.ready() return true end
function S.bindFastTravelAuthorizer(f) assert(not auth);auth=f end
function S.snapshot(pl) return sess[pl] end
function S.travelDestinations(pl)
    local s=sess[pl]
    local out={}
    for _,row in ipairs({{"starter","Harbor"},{"outer","Outer Harbor"},{"stormglass","Stormglass"},{"embervault","Embervault"},{"aurora","Aurora"}}) do
        local id=row[1]
        table.insert(out,{id=id,name=row[2],unlocked=s.unlocked[id]==true,current=s.zone==id,reason=if s.zone==id then "ALREADY_HERE" elseif s.unlocked[id] then "OK" elseif pl==B and id=="aurora" then "Unlock through its earned portal" else "VISIT_BY_PORTAL"})
    end
    return out
end
function S.fastTravel(pl,id,p,m)
    assert(auth(pl) and not auth(pl))
    calls+=1
    if held[pl] then return false,"BANK_FIRST" end
    local s=sess[pl]
    assert(s.unlocked[id] and p.grounded)
    pl:SetAttribute("MapTransitActive",true)
    s.zone=id;s.generation+=1
    pl:SetAttribute("MapTransitGeneration",s.generation)
    pl:SetAttribute("MapTransitActive",false)
    pl:SetAttribute("PortalTransition",tostring(s.generation).."|arrived|"..id)
    return true,"OK"
end
local F=assert(loadstring(SRC.FastTravelService))()
local api=F.new({session=S,productId=0,isStudio=true,gameId=0,practiceOwners=function(pl)return owners[pl]end,
    clock=function()return clock end,movement=function()return {grounded=true},function()return true end end,
    send=function(pl,st)stateRemote:FireClient(pl,st)end})
action.OnServerEvent:Connect(api.handle)
local function client(pl,w,h)
    local ctx={player=pl}
    local f=assert(loadstring(SRC.FastTravelClient,"FastTravelClient"))
    local moduleParent={};function moduleParent:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=self} end
    local e=envFor(ctx,"FastTravelClient",{Parent=moduleParent})
    e.os=table.clone(os);e.os.clock=function()return clock end
    setfenv(f,e);resume(coroutine.create(f),ctx)
    local gui=pl.PlayerGui.FastTravelGui;setSize(gui,w,h)
    return gui,ctx
end
local ga,ca=client(A,390,844)
local gb,cb=client(B,750,330)
local function named(g,n)
    for _,d in ipairs(g:GetDescendants()) do if d.Name==n then return d end end
    error("missing "..n)
end
local function wait() step(.8) end
local function click(g,n)
    local b=named(g,n)
    assert(b.Active~=false,n.." disabled")
    b.Activated:Fire();wait()
end
assert(named(ga,"FastTravelButton").Text=="FAST TRAVEL")
assert(named(gb,"FastTravelButton").Text:find("LOCKED"))
wait();click(ga,"FastTravelButton")
assert(named(ga,"FastTravelModal").Visible)
assert(named(ga,"FastTravelTo_stormglass").Active)
assert(not named(ga,"FastTravelTo_aurora").Active)
assert(not named(ga,"FastTravelPurchase").Active)
local function cardCopy(g,id,want)
    local card=named(g,"FastTravelDestination_"..id)
    local found
    for _,d in ipairs(card:GetChildren()) do if d:IsA("TextLabel") then
        assert(d.Text~="VISIT_BY_PORTAL" and d.Text~="ALREADY_HERE" and d.Text~="OK","raw destination code visible")
        if d.Text==want then found=d end
    end end
    assert(found,"missing destination copy "..id.." / "..want)
    local button=named(card,"FastTravelTo_"..id)
    assert(found.TextWrapped and found.Position.Y.Offset+found.Size.Y.Offset<=button.Position.Y.Offset
        and found.Position.X.Offset+found.Size.X.Offset<=card.Size.X.Offset,"destination explanation overlaps action")
end
for _,sz in ipairs({{280,500},{320,568},{390,844},{620,304},{750,330},{844,390},{1366,768}}) do
    setSize(ga,sz[1],sz[2]);local p=named(ga,"FastTravelModal")
    assert(p.Size.X.Offset<=sz[1]-16 and p.Size.Y.Offset<=sz[2]-12)
    assert(named(ga,"FastTravelClose").Size.Y.Offset>=44 and named(ga,"FastTravelTo_aurora").Size.Y.Offset>=44)
    cardCopy(ga,"starter","Current location");cardCopy(ga,"stormglass","Earned portal access")
    cardCopy(ga,"aurora","Walk through its portal once to unlock it")
    assert(named(ga,"FastTravelTo_starter").Text=="YOU ARE HERE" and not named(ga,"FastTravelTo_starter").Selectable)
    assert(named(ga,"FastTravelTo_stormglass").Text=="TRAVEL" and named(ga,"FastTravelTo_stormglass").Selectable)
    assert(named(ga,"FastTravelTo_aurora").Text=="AREA LOCKED" and not named(ga,"FastTravelTo_aurora").Selectable)
end
setSize(ga,390,844)
click(gb,"FastTravelButton")
assert(named(gb,"FastTravelModal").Visible and not named(gb,"FastTravelTo_outer").Active)
assert(not named(gb,"FastTravelPurchase").Active)
cardCopy(gb,"outer","Walk through its portal once to unlock it")
cardCopy(gb,"aurora","Unlock through its earned portal")
assert(named(gb,"FastTravelTo_outer").Text=="AREA LOCKED" and not named(gb,"FastTravelTo_outer").Selectable)
-- Disabled buttons never trigger a client request; spoofed direct server action
-- still fails independent entitlement or sequence.
named(gb,"FastTravelTo_outer").Activated:Fire();wait();assert(calls==0)
assert(not api.handle(B,"travel","outer") and calls==0)
wait();assert(not api.handle(A,"travel","aurora") and calls==0)
wait();held[A]=true;click(ga,"FastTravelTo_stormglass")
assert(calls==1 and sess[A].zone=="starter" and named(ga,"FastTravelModal").Visible)
held[A]=false;wait();click(ga,"FastTravelTo_stormglass")
assert(calls==2 and sess[A].zone=="stormglass" and sess[B].zone=="starter")
assert(not named(ga,"FastTravelModal").Visible and named(gb,"FastTravelModal").Visible)
wait();click(ga,"FastTravelButton");assert(named(ga,"FastTravelTo_starter").Active)
wait();click(ga,"FastTravelTo_starter")
assert(sess[A].zone=="starter" and calls==3 and not sess[A].unlocked.aurora)
wait();owners[A]=false;click(ga,"FastTravelButton")
assert(not named(ga,"FastTravelTo_stormglass").Active and not named(ga,"FastTravelPurchase").Active)
-- Existing shop row opens actual FastTravel modal through client-only GUI signal.
local shopRoot=Instance.new("Frame");shopRoot.Parent=ga
local pf=assert(loadstring(SRC.ExpeditionShopUi,"ExpeditionShopUi"))
setfenv(pf,envFor(ca,"ExpeditionShopUi",{Parent={}}))
local Shop=pf()
local c={width=312,state={practiceOnly=true,creditedDucks=100,expedition={version=1,purchasesEnabled=true,accessoryEffectsAvailable=true,catalog={},wearables={},ownedItems={},accessories={},gems=0,physical=0,prestige=0}},
    hex=Color3.fromHex,ink=Color3.new(.1,.1,.1),mid=Color3.new(.2,.2,.2),cream=Color3.new(1,1,1),gold=Color3.new(1,.8,0),mint=Color3.new(0,1,.5),muted=Color3.new(.5,.5,.5)}
c.frame=function(parent,x,y,w,h,col,r)local f=Instance.new("Frame");f.Size=UDim2.fromOffset(w,h);f.Parent=parent;return f end
c.stripe=c.frame
local function card(h,col)return c.frame(shopRoot,0,0,312,h,col,0)end
local function label(p,x,y,w,h,s,sz,col,bold)local t=Instance.new("TextLabel");t.Text=s;t.Parent=p end
local function actionButton(p,x,y,w,h,caption,id,enabled,cb)
    local b=Instance.new("TextButton");b.Name=id;b.Text=caption;b.Active=enabled;b.Parent=p;b.Activated:Connect(cb);return b
end
resume(coroutine.create(function() Shop.render(c,card,label,actionButton)end),ca)
click(ga,"FastTravelClose")
assert(not named(ga,"FastTravelModal").Visible)
click(ga,"FastTravelStoreOpen")
assert(named(ga,"FastTravelModal").Visible)
A:SetAttribute("PortalTransition","99|loading|outer")
assert(not named(ga,"FastTravelModal").Visible and not named(ga,"FastTravelButton").Visible)
A:SetAttribute("PortalTransition","99|arrived|outer")
assert(not named(ga,"FastTravelModal").Visible)
print("FAST_TRAVEL actual two-client UI/Shop, seven viewport reflows, denied/authorized/return/loading presentation PASS")
