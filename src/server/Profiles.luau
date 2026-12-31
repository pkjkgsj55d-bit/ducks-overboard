local DSS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local Shared=game:GetService("ReplicatedStorage").Shared
local C=require(Shared.Config)
local Ledger=require(Shared.Ledger)
local Run=game:GetService("RunService")
local enabled=C.SaveEnabled and game.GameId~=0 and not Run:IsStudio()
local store=if enabled then DSS:GetDataStore("Dock_1") else nil
local Profiles={}
local function attempt(operation)
    local failure
    for n=1,3 do
        local ok,result=pcall(operation)
        if ok then return true,result end
        failure=result
        if n<3 then task.wait(n*1.5) end
    end
    warn("[Ducks] Profile request failed",failure)
    return false
end
function Profiles.load(player,p)
    player:SetAttribute("Storage","Practice")
    if not store then return end
    player:SetAttribute("Storage","Loading")
    local key="p"..player.UserId
    local ok,d=attempt(function() return Ledger.read(store:GetAsync(key)) end)
    if not ok then
        player:SetAttribute("Storage","Save offline")
        return
    end
    p.total,p.best,p.points=d.total,d.best,d.points
    for i=1,#C.Birds do
        p.seen[i]=d.seen[tostring(i)]
        p.gold[i]=d.gold[tostring(i)]
    end
    p.rank=C.rank(p.points)
    p.session={key=key,id=Http:GenerateGUID(false),total=p.total,points=p.points,written=p.total,writtenPoints=p.points}
    player:SetAttribute("Storage","Online")
end
function Profiles.flush(player,p)
    local session=p.session
    if not session then return end
    while session.busy do task.wait(.1) end
    local current=p.total
    local points=p.points
    if current==session.written and points==session.writtenPoints then return end
    session.busy=true
    local s={id=session.id,total=current-session.total,points=points-session.points,
        best=p.best,seen=table.clone(p.seen),gold=table.clone(p.gold),time=os.time()}
    local ok=attempt(function()
        store:UpdateAsync(session.key,function(old) return Ledger.apply(old,s) end)
    end)
    if ok then session.written,session.writtenPoints=current,points end
    session.busy=false
    if player.Parent then player:SetAttribute("Storage", if ok then "Online" else "Save delayed") end
end
return Profiles
