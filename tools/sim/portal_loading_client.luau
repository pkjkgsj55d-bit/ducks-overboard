-- Actual receipt-driven loader and static local render partition. The engine
-- supplies replicated attributes, player movement and local raycast results.
local function advance(seconds)
    for _=1,math.ceil(seconds*30) do step(1/30) end
end
local handle=make("Folder");handle.Name="MapExpansionPolicy";handle.Parent=shared;data[handle].mod="MapExpansionPolicy"
local function run(n,p)
    local parent={}
    function parent:WaitForChild(name) assert(SRC[name]); return {__mod=name,Parent=parent} end
    local scriptObj={Parent=parent,Destroying=signal()}
    local ctx={player=p}
    local f=assert(loadstring(SRC[n],n))
    local env=envFor(ctx,n,scriptObj)
    env.os={clock=function() return clock end}
    env.RaycastParams={new=function() return {} end}
    setfenv(f,env)
    resume(coroutine.create(f),ctx)
    return scriptObj
end
local P,r=addPlayer("Traveler",844,390,2)
local expansion=Instance.new("Model");expansion.Name="MapExpansionPreview";expansion.Parent=workspace
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local function area(name,parent,x,z)
    local g=Instance.new("Model");g.Name=name;g.Parent=parent
    local f=Instance.new("Part");f.Name="Walkable island";f.Size=Vector3.new(40,1,40);f.CFrame=CFrame.new(x,5.5,z)
    f.Anchored=true;f.CanCollide=true;f.CanQuery=true;f.CanTouch=false;f.LocalTransparencyModifier=.15;f.Parent=g
    local b=Instance.new("BillboardGui");b.Name="Sign";b.Enabled=true;b.Parent=f
    return g,f,b
end
local main,mainPart=area("Main",harbor,0,0)
local link,linkPart=area("StarterLink",expansion,0,114)
local outer,outerPart,outerSign=area("outer",expansion,0,420)
local storm,stormPart,stormSign=area("stormglass",expansion,1680,1200)
local gate,gatePart=area("storm_return",expansion,1680,1228)
gate:SetAttribute("GateId","storm_return")
local peer,peerRoot=addPlayer("OtherTraveler",844,390,2)
peerRoot.CanCollide=true;peerRoot.CanQuery=true
local rayEnabled=true
local waterOnly=false
local peerInTheWay=false
function methods.Raycast(_,from,direction,params)
    if not rayEnabled then return nil end
    assert(direction.Y<0 and params.FilterType==Enum.RaycastFilterType.Include,"destination support roots must be included")
    local function included(part)
        for _,rootModel in ipairs(params.FilterDescendantsInstances) do
            if part:IsDescendantOf(rootModel) then return true end
        end
        return false
    end
    -- A collidable/queryable limb at the arrival spot would intercept a
    -- broad exclude-own-character ray. Exact support roots ignore it.
    if peerInTheWay and included(peerRoot) then return {Instance=peerRoot,Position=peerRoot.Position} end
    for _,floor in ipairs({mainPart,linkPart,outerPart,stormPart}) do
        local pos=floor.Position
        if included(floor) and math.abs(pos.X-from.X)<=floor.Size.X/2 and math.abs(pos.Z-from.Z)<=floor.Size.Z/2 then
            return {Instance=floor,Position=Vector3.new(from.X,if waterOnly then 1.6 else 6,from.Z)}
        end
    end
    return nil
end
P:SetAttribute("MapZone","starter")
local loader=run("PortalLoading",P)
local function get() return P.PlayerGui:FindFirstChild("PortalTravel") end
local function card() return get().OceanTransit.Passport end
local function status() return card().StatusCard.Status.Text end
assert(not get(),"idle overlay")
P:SetAttribute("PortalTransition","1|loading|outer")
advance(.08)
assert(get() and status():find("Portal accepted"),"accepted loading missing")
local function color(v,hex)
 local want=Color3.fromHex(hex)
 return v and math.abs(v.R-want.R)<.0001 and math.abs(v.G-want.G)<.0001 and math.abs(v.B-want.B)<.0001
end
local viewports={{320,180},{390,844},{750,330},{844,390},{1024,768},{1366,768},{1920,1080},{3840,2160}}
local function inBounds(obj,w,h)
 local x,y=obj.Position.X.Offset,obj.Position.Y.Offset
 local a,b=obj.Size.X.Offset,obj.Size.Y.Offset
 assert(a>0 and b>0 and x>=0 and y>=0 and x+a<=w and y+b<=h,obj.Name.." outside viewport")
end
local initial=get()
local pCard=card()
assert(pCard.CollectibleRim.Thickness==3 and color(pCard.CollectibleRim.Color,"152338"))
assert(pCard.FoamCap and pCard.StatusCard.LowerLip and color(pCard.StatusCard.CompassSpinner.BackgroundColor3,"3EC7DD"))
assert(pCard.Destination.Font==Enum.Font.GothamBlack and color(pCard.Destination.TextStrokeColor3,"152338"))
assert(pCard.PortalArt.ArtRim.Thickness==3 and pCard.PortalArt.PortalArch.PortalInterior)
assert(pCard.HideWaiting.ActionRim.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and color(pCard.HideWaiting.BackgroundColor3,"3EC7DD") and pCard.HideWaiting.Selectable)
for _,v in ipairs(viewports) do
 setSize(initial,v[1],v[2]); inBounds(pCard,v[1],v[2])
 local w,h=pCard.Size.X.Offset,pCard.Size.Y.Offset
 for _,child in ipairs({pCard.Destination,pCard.Eyebrow,pCard.PortalArt,pCard.StatusCard,pCard.Stage1,pCard.Stage2,pCard.Stage3,pCard.HideWaiting}) do
  if child.Visible or child==pCard.HideWaiting then inBounds(child,w,h) end
 end
 assert(pCard.HideWaiting.Size.Y.Offset==44 and pCard.Stage1.Position.Y.Offset+pCard.Stage1.Size.Y.Offset<=pCard.HideWaiting.Position.Y.Offset)
end
assert(color(pCard.Stage1.BackgroundColor3,"FFC348") and color(pCard.Stage2.BackgroundColor3,"83D5F6"))
setSize(initial,320,180)
assert(card().HideWaiting.Size.Y.Offset==44,"touch target size")
advance(.3); assert(card().StatusCard.CompassSpinner.Rotation>0,"spinner not animated")
P:SetAttribute("LowFX",true);advance(.2);assert(card().StatusCard.CompassSpinner.Rotation==0,"LowFX spinner")
P:SetAttribute("PortalTransition","1|arrived|outer");advance(.12)
assert(get()==initial and status():find("Arriving"),"flicker or false ready")
assert(color(card().Stage2.BackgroundColor3,"FFC348") and color(card().Stage3.BackgroundColor3,"83D5F6"))
P:SetAttribute("PortalTransition","1|loading|outer");advance(.12)
assert(get()==initial and status():find("Arriving"),"phase regressed")
P:SetAttribute("MapZone","outer");advance(.15);assert(get(),"old root incorrectly ready")
r.CFrame=CFrame.new(0,9,420);rayEnabled=false;advance(.15);assert(get(),"missing support incorrectly ready")
rayEnabled=true;waterOnly=true;advance(.2);assert(get(),"wade floor incorrectly counted as deck")
waterOnly=false;peerRoot.CFrame=CFrame.new(0,8,420);peerInTheWay=true
advance(.2);assert(not get(),"queryable peer blocked valid local destination support")
peerInTheWay=false
P:SetAttribute("PortalTransition","1|loading|outer");advance(.15);assert(not get(),"terminal same seq reopened")
P:SetAttribute("PortalTransition","2|loading|stormglass");advance(.1);assert(get())
P:SetAttribute("PortalTransition","2|failed|stormglass");advance(.15)
assert(not get() and P.PlayerGui:FindFirstChild("PortalTravelNotice"),"failure not shown")
assert(color(P.PlayerGui.PortalTravelNotice.MessageCard.WarningStripe.BackgroundColor3,"FF686C"))
P:SetAttribute("PortalTransition","2|arrived|stormglass");advance(.15);assert(not get(),"failed reopened")
P:SetAttribute("PortalTransition","3|arrived|outer");advance(.15);assert(not get(),"already available arrival has fake delay")
P:SetAttribute("PortalTransition","4|loading|stormglass");advance(8.2);assert(card().HideWaiting.Visible)
card().HideWaiting.Activated:Fire();advance(.15);assert(not get(),"hide didn't close")
P:SetAttribute("PortalTransition","4|arrived|stormglass");advance(.15);assert(not get(),"hidden receipt reopened")
P:SetAttribute("PortalTransition","5|loading|stormglass");advance(18.2)
assert(not get() and P.PlayerGui:FindFirstChild("PortalTravelNotice"),"timeout stuck")
P:SetAttribute("PortalTransition","5|arrived|stormglass");advance(.15);assert(not get(),"timeout receipt reopened")
local initialLoader=Instance.new("ScreenGui");initialLoader.Name="HarborLoading";initialLoader.Parent=P.PlayerGui
P:SetAttribute("PortalTransition","6|loading|stormglass");advance(.2);assert(not get(),"overlap first loader")
initialLoader:Destroy();advance(.2);assert(get(),"pending portal didn't resume")
P:SetAttribute("PortalTransition","6|failed|stormglass");advance(.2);assert(not get())
P:SetAttribute("PortalTransition","nil|loading|outer");advance(.2);assert(not get(),"malformed receipt parsed")
P:SetAttribute("PortalTransition","7|loading|starter");advance(.2);assert(get())
P:SetAttribute("PortalTransition","7|arrived|starter");P:SetAttribute("MapZone","starter");r.CFrame=CFrame.new(0,9,114)
advance(.2);assert(not get(),"starter link support return stuck")
P:SetAttribute("PortalTransition","8|loading|starter");advance(.15);assert(get())
r.CFrame=CFrame.new(0,9,0);P:SetAttribute("PortalTransition","8|arrived|starter");advance(.15);assert(not get(),"starter Harbor support return stuck")
loader.Destroying:Fire()
P:SetAttribute("PortalTransition","9|loading|outer");advance(.2);assert(not get(),"destroy leaked presentation")
-- Static groups remain replicated/physical. Only local draw properties change.
local originals={outerPart.CFrame,stormPart.CFrame,gatePart.CFrame}
local cull=run("PortalZoneRender",P)
advance(.4)
assert(outerPart.LocalTransparencyModifier==.15 and outerSign.Enabled,"Main1 outer was hidden")
assert(stormPart.LocalTransparencyModifier==1 and not stormSign.Enabled and gatePart.LocalTransparencyModifier==1,"other zone rendered")
local late=Instance.new("Part");late.Name="Late streamed part";late.LocalTransparencyModifier=.33;late.Parent=storm
advance(.15);assert(late.LocalTransparencyModifier==1,"new subtree ignored")
P:SetAttribute("MapZone","outer");advance(.15);assert(outerPart.LocalTransparencyModifier==.15,"linked walking changed visibility")
P:SetAttribute("MapZone","stormglass");advance(.15)
assert(outerPart.LocalTransparencyModifier==1 and not outerSign.Enabled,"outgoing draw didn't hide")
assert(stormPart.LocalTransparencyModifier==.15 and stormSign.Enabled and gatePart.LocalTransparencyModifier==.15 and late.LocalTransparencyModifier==.33,"arrival did not restore")
P:SetAttribute("MapZone","starter");advance(.15)
assert(stormPart.LocalTransparencyModifier==1 and outerPart.LocalTransparencyModifier==.15,"return culling wrong")
assert(outerPart.CFrame==originals[1] and stormPart.CFrame==originals[2] and gatePart.CFrame==originals[3],"visual gate moved support")
assert(outerPart.CanCollide and outerPart.CanQuery and stormPart.CanCollide and stormPart.CanQuery,"visual gate changed authority")
cull.Destroying:Fire();advance(.15)
assert(stormPart.LocalTransparencyModifier==.15 and stormSign.Enabled and late.LocalTransparencyModifier==.33,"culler teardown leaked modifier")
print("Portal client PASS actual receipt loading/arrival/failed/timeout/stale/hide/initial/return, local draw partition + late subtree; support unchanged")
