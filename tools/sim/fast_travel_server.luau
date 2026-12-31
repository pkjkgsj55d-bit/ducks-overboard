-- Actual FastTravelServer network + real body/raycast/mover adapter under
-- explicit configured-platform and canonical-session fixtures. This does not
-- claim native Marketplace/physics, nor replace the later full portal integration.
for _,n in ipairs({"MapExpansionPolicy"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local A,ar,ah=addPlayer("FastA",390,844)
local B,br,bh=addPlayer("FastB",750,330)
raw[A].p.UserId=101;raw[B].p.UserId=202
local M=assert(loadstring(SRC.MapExpansionPolicy))()
assert(assert(loadstring(SRC.FastTravelProduct))().GamePassId==0)
local dummy=make("Model");dummy.Name="Harbor";dummy.Parent=workspace
local part=make("Part");part.Name="Deck";part.CanCollide=true;part.Parent=dummy
local expansion=make("Folder");expansion.Name="MapExpansionPreview";expansion.Parent=workspace
local outer=make("Model");outer.Name="outer";outer.Parent=expansion
local outerDeck=make("Part");outerDeck.Name="Deck";outerDeck.CanCollide=true;outerDeck.Parent=outer
RaycastParams={new=function() return {} end}
local allowRaycast=true
function methods.Raycast(_,from,ray,params)
    if not allowRaycast then return nil end
    local source=params.FilterDescendantsInstances[1]
    local zone=if source==dummy then "starter" else "outer"
    if M.onWalkable(zone,from.X,from.Z) and from.Y+ray.Y<=M.Floor then
        return {Instance=if source==dummy then part else outerDeck,Position=Vector3.new(from.X,M.Floor,from.Z)}
    end
end
local state={
 [A]={zone="starter",generation=0,phase="idle",unlocked={starter=true,outer=true}},
 [B]={zone="starter",generation=0,phase="idle",unlocked={starter=true}},
}
local proof={}
local function fresh(pl,r)
    local s=state[pl]
    proof[pl]={zone=s.zone,characterIdentity=pl.Character,supported=true,supportKind="deck",
        x=r.Position.X,z=r.Position.Z,feetY=r.Position.Y-3}
end
fresh(A,ar);fresh(B,br)
local S={}
function S.ready() return true end
local auth
local calls=0
local held={}
local owners={[101]=true,[202]=false}
local promptCount=0
local market={PromptGamePassPurchaseFinished=signal()}
function market:UserOwnsGamePassAsync(uid,id) assert(id==999999);return owners[uid] end
function market:PromptGamePassPurchase(pl,id) assert(pl==B and id==999999);promptCount+=1 end
-- Deliberately fake the published non-Studio platform in this test only.
game.GameId=123;methods.IsStudio=function() return false end
local oldGet=game.GetService
game.GetService=function(self,n) if n=="MarketplaceService" then return market end return oldGet(self,n) end
function S.bindFastTravelAuthorizer(f) auth=f end
function S.snapshot(pl) return state[pl] end
function S.travelDestinations(pl)
    local s=state[pl]
    return {{id="starter",name="Harbor",unlocked=true,current=s.zone=="starter"},{id="outer",name="Outer",unlocked=s.unlocked.outer==true,current=s.zone=="outer"},{id="stormglass",name="Stormglass",unlocked=false,current=false}}
end
function S.fastTravel(pl,id,p,m)
    assert(auth(pl) and not auth(pl))
    calls+=1
    if held[pl] then return false,"BANK_FIRST" end
    local s=state[pl];assert(s.unlocked[id] and p.grounded)
    assert(m(M.arrival(id)),"actual server mover did not move")
    s.zone=id;s.generation+=1
    pl:SetAttribute("MapTransitGeneration",s.generation)
    return true,"OK"
end
local server={cache={MapExpansionSession=S,AcceptedMovementEvidence={read=function(pl)return proof[pl]end},FastTravelProduct={GamePassId=999999}}}
local parent={}
for _,n in ipairs({"MapExpansionSession","AcceptedMovementEvidence","FastTravelProduct","FastTravelService"}) do parent[n]={__mod=n,Parent=parent} end
local f=assert(loadstring(SRC.FastTravelServer,"FastTravelServer"))
local env=envFor(server,"FastTravelServer",{Parent=parent})
env.os=table.clone(os);env.os.clock=function()return clock end
setfenv(f,env);resume(coroutine.create(f),server)
local action=net.FastTravelAction
local outbound=net.FastTravelState
local projection={}
for _,pl in ipairs({A,B}) do
    resume(coroutine.create(function()outbound.OnClientEvent:Connect(function(s) projection[pl]=s end)end),{player=pl})
end
local function req(pl,a,b,...)
    step(.8)
    action.OnServerEvent:Fire(pl,a,b,...)
end
req(A,"state");req(B,"state")
assert(projection[A].owned and not projection[B].owned)
req(B,"travel","outer");assert(calls==0)
req(A,"travel","stormglass");assert(calls==0)
req(A,"travel","outer",true);assert(calls==0)
local old=proof[A]
proof[A]=nil;req(A,"travel","outer");assert(calls==0 and projection[A].notice:find("solid ground"))
proof[A]=old;ar.CFrame=CFrame.new(10,9,0);req(A,"travel","outer");assert(calls==0)
ar.CFrame=CFrame.new(0,9,0);fresh(A,ar);allowRaycast=false
req(A,"travel","outer");assert(calls==0)
allowRaycast=true;held[A]=true
req(A,"travel","outer");assert(calls==1 and state[A].zone=="starter")
held[A]=false
req(A,"travel","outer")
local arrival=M.arrival("outer")
assert(calls==2 and state[A].zone=="outer" and math.abs(ar.Position.Z-arrival.z)<.01 and math.abs(ar.Position.Y-(M.Floor+3+.18))<.01)
assert(ar.AssemblyLinearVelocity==Vector3.zero and ar.AssemblyAngularVelocity==Vector3.zero)
-- Recreate proof after real adapter moved body, then return.
fresh(A,ar);req(A,"travel","starter");assert(calls==3 and state[A].zone=="starter" and state[B].zone=="starter")
owners[101]=false;fresh(A,ar);req(A,"travel","outer");assert(calls==3)
req(B,"purchase");assert(promptCount==1)
req(B,"purchase",1);assert(promptCount==1)
market.PromptGamePassPurchaseFinished:Fire(B,999999,true)
assert(not projection[B].owned)
owners[202]=true;market.PromptGamePassPurchaseFinished:Fire(B,999999,true)
assert(projection[B].owned)
req(B,"travel","outer");assert(calls==3 and state[B].zone=="starter")
print("FAST_TRAVEL actual server network/body/raycast/mover, fresh proof, own/pass prompt mock, no sequence bypass PASS")
