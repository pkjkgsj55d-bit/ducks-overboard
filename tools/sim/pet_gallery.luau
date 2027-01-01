-- Actual gallery and all native fallback/available packed companion poses.
-- Strict mock, no native render or live ownership claim.
VERBOSE=false
FAIL=SEED==1
for _,n in ipairs({"PetGallery","PetCatalog"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local G=assert(loadstring(SRC.PetGallery))()
local me,r=addPlayer("Me",1366,768,2)
raw[me].p.UserId=10;raw[me].p.DisplayName="Me"
local cam=Instance.new("Camera");cam.CFrame=CFrame.new(0,11,0);raw[workspace].p.CurrentCamera=cam
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end;assert(SRC[n]);return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function()end}}}
local chunk=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
setfenv(chunk,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx;local visual=chunk();context=nil
ctx.cache.PetVisuals=visual
local Meshes=ctx.cache.PetMeshes
local ids={"sproutling","lantern","tidecrab","comet","gull","ray","nautilus","leviathan","jackal","moth","hydra","oracle"}
local packed={sproutling=true,lantern=true,comet=true,gull=true,nautilus=true,leviathan=true,jackal=true,moth=true,hydra=true,oracle=true}
local function wait(t) for _=1,math.ceil(t*30) do step(1/30) end end
if not FAIL then
    for _,id in ipairs(ids) do
        if packed[id] then
            Meshes.request(id)
            for _=1,400 do if Meshes.get(id) then break end;wait(.05) end
            assert(Meshes.get(id),"packed gallery test needs actual cached "..id)
        end
    end
end
local requests=0
local oldRequest=Meshes.request
Meshes.request=function(...) requests+=1;return oldRequest(...) end
local container=Instance.new("Folder");container.Name="FitProbe";container.Parent=workspace
local home=CFrame.lookAt(Vector3.new(200,G.Floor+G.Height,-300),Vector3.new(200,G.Floor+G.Height,-301))
local oldBulk=methods.BulkMoveTo
local moves=0
methods.BulkMoveTo=function(self,parts,frames,mode)
    if #parts>0 and parts[1]:IsDescendantOf(container) then
        for _,cf in ipairs(frames) do assert(math.abs(cf.X-200)<G.PetRadius+1 and math.abs(cf.Z+300)<G.PetRadius+1,"transient origin move") end
        moves+=1
    end
    return oldBulk(self,parts,frames,mode)
end
local function measure(model,at)
    local lo,hi,far,n=math.huge,-math.huge,0,0
    for _,p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") then
            n+=1;assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow,"gallery part authority")
            if p.Transparency<.98 then
                local half=p.Size*.5
                for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
                    local v=(p.CFrame*CFrame.new(half.X*x,half.Y*y,half.Z*z)).Position
                    lo,hi=math.min(lo,v.Y),math.max(hi,v.Y)
                    far=math.max(far,(v.X-at.X)^2+(v.Z-at.Z)^2)
                end end end
            end
        end
    end
    assert(n>0 and math.abs(lo-at.Y)<.0005,"actual posed floor "..lo.." expected "..at.Y)
    assert(math.sqrt(far)<=G.PetRadius+.0005 and hi-lo<=G.PetHeight+.0005,"actual posed envelope")
    return n,math.sqrt(far),hi-lo
end
local total=0
for _,id in ipairs(ids) do
    local statue=visual.statue(id,G.Scale,home,container,G.PetRadius,G.PetHeight)
    assert(statue.sculpted==(not FAIL and packed[id]==true),"correct native/packed statue branch "..id)
    local model=assert(container:FindFirstChild("Pet statue"))
    local before=moves;local count,maxR,maxH=0,0,0
    for i=0,60 do
        statue.stand(i*.157)
        local n,rad,tall=measure(model,home.Position)
        count=n;maxR,maxH=math.max(maxR,rad),math.max(maxH,tall)
    end
    assert(moves-before==61,"exact one positioned bulk move per visible pose ")
    total+=count
    print("POSE",id,statue.sculpted,count,string.format("%.3f %.3f",maxR,maxH))
    statue.destroy();statue.destroy()
    assert(not container:FindFirstChild("Pet statue"))
end
container:Destroy();methods.BulkMoveTo=oldBulk
assert(requests==0,"gallery must not request new mesh content")
print("PASS all twelve posed gallery models, one world move, exact floor and envelope",total)
-- Actual gallery script: direct validated loadouts, stable slots, nearest
-- animation budget, LowFX static pose, away/reentry and script teardown.
local snaps={}
function methods.JSONDecode(_,s) return assert(snaps[s],"unknown fixture payload") end
local function publish(plr,species,tier,variant)
    local slots=if species then {{key=species..":"..variant..":"..tier,species=species,variant=variant,tier=tier}} else {}
    local j=methods.JSONEncode(nil,slots);snaps[j]=slots
    plr:SetAttribute("EquippedPetSlots",j);plr:SetAttribute("EquippedPet",species or "")
end
local peers={}
for i=1,7 do
    local p=addPlayer("Peer"..i,1366,768,2)
    raw[p].p.UserId=20+i;raw[p].p.DisplayName="Peer"..i
    peers[i]=p
    publish(p,ids[i],"Normal","Normal")
end
publish(me,nil)
me:SetAttribute("MapZone","starter");me:SetAttribute("LowFX",true)
r.CFrame=CFrame.new(0,9,-192)
local galleryScript=runScript("PetStands",ctx)
wait(.6)
local function gallery() return workspace:FindFirstChild("Pet gallery") end
local function at(i) return assert(gallery():FindFirstChild("Companion stand "..i)) end
local function label(i)
    for _,d in ipairs(at(i):GetDescendants()) do if d.Name=="Who" then local rim=assert(d:FindFirstChild("HarborLabelRim"));assert(d.Font==Enum.Font.FredokaOne and d.TextStrokeTransparency==.12 and d.TextWrapped and rim.Thickness==2 and d.Parent.MaxDistance==65,"actual companion label");return d.Text end end
end
assert(#gallery():GetChildren()==6 and label(1)=="Your companion here\nEquip one to display it")
assert(label(2):find("Peer1",1,true))
local oldPeer=at(2):FindFirstChild("Pet statue")
publish(me,"oracle","Prismatic","crimson");wait(.6)
assert(label(1)=="Your companion\nCrimson Prismatic Abyss Oracle")
local rimColor=at(1):FindFirstChild("Edition rim").Color;local wantColor=Color3.fromHex("FF768C")
assert(rimColor.R==wantColor.R and rimColor.G==wantColor.G and rimColor.B==wantColor.B,"event rim")
assert(at(2):FindFirstChild("Pet statue")==oldPeer,"local equip doesn't shuffle peers")
local kept=at(3):FindFirstChild("Pet statue")
local junior=addPlayer("Junior",1366,768,2);raw[junior].p.UserId=1;raw[junior].p.DisplayName="Junior";publish(junior,"gull","Gold","Normal")
wait(.6)
assert(at(2):FindFirstChild("Pet statue")==oldPeer and at(3):FindFirstChild("Pet statue")==kept,"new earlier id doesn't shuffle stands")
publish(peers[1],nil);wait(.6)
assert(label(2):find("Junior",1,true),"earlier eligible peer fills free stand")
assert(at(3):FindFirstChild("Pet statue")==kept,"other peer remains stable")
local before=created;local lowMoves=bulk or 0
wait(.9);assert(created==before and (bulk or 0)==lowMoves,"stationary LowFX no allocations or pose writes")
me:SetAttribute("LowFX",false);wait(.4)
local activeMoves=(bulk or 0)-lowMoves
assert(activeMoves>0 and activeMoves<=3*6,"nearest three animation budget")
me:SetAttribute("LowFX",true);wait(.2)
local settled=bulk or 0;wait(.6);assert((bulk or 0)==settled,"LowFX settles once")
for i,spot in ipairs(G.Spots) do
    local model=at(i):FindFirstChild("Pet statue")
    if model then measure(model,Vector3.new(spot.x,G.Floor+G.Height,spot.z)) end
end
-- No parked instances when away/current zone changes.
local former=gallery();r.CFrame=CFrame.new(200,9,0);wait(.1)
assert(not gallery() and raw[former].dead,"away destroys gallery")
r.CFrame=CFrame.new(0,9,-192);wait(.6);assert(gallery() and gallery()~=former)
me:SetAttribute("MapZone","outer");wait(.1);assert(not gallery(),"zone departure destroys gallery")
me:SetAttribute("MapZone","starter");wait(.6);assert(gallery())
galleryScript.Destroying:Fire();wait(.1);assert(not gallery(),"script teardown")
local count=created;wait(1);assert(created==count,"no allocation after teardown")
assert(requests==0,"gallery made no mesh requests")
print("PASS actual gallery six stable slots, labels/edition, budget, static LowFX, away/zone/teardown")
