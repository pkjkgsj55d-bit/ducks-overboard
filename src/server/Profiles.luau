local DSS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local Shared=game:GetService("ReplicatedStorage").Shared
local C=require(Shared.Config)
local Ledger=require(Shared.Ledger)
local Run=game:GetService("RunService")
local enabled=C.SaveEnabled and game.GameId~=0 and not Run:IsStudio()
local store=if enabled then DSS:GetDataStore("Dock_1") else nil
local Profiles={}
-- Explicit unsaved-Studio strict fixture injection only. No live store is
-- created by this branch; no client can select a persistence authority.
local shadow,activeShadow=nil,nil
function Profiles.configureShadowForTest(api,clock,snapshot)
    assert(not shadow and not C.SaveEnabled and game.GameId==0 and Run:IsStudio(),"Shadow QA unavailable")
    assert(type(api)=="table" and type(api.migrate)=="function" and type(api.acquire)=="function" and type(api.commit)=="function")
    assert(type(clock)=="function" and type(snapshot)=="function")
    shadow={api=api,clock=clock,snapshot=snapshot}
end
function Profiles.isShadow(p) return p.shadowQA~=nil end
function Profiles.shadowCanMove(p)
    local q=p.shadowQA
    return not q or (not q.failed and not q.busy)
end
local function hydrate(p,d,initial)
    p.total,p.best,p.points=d.dock.total,d.dock.best,d.dock.points
    for i=1,#C.Birds do
        p.seen[i]=d.dock.seen[tostring(i)]
        p.gold[i]=d.dock.gold[tostring(i)]
    end
    if initial then p.rank=C.rank(p.points) end
end
local function unavailable(player,p)
    local q=p.shadowQA
    q.failed=true;p.ready=false
    if q.record then hydrate(p,q.record,true) end
    -- Do not publish unconfirmed success or write a stale snapshot back.
    -- Hold only this quarantined strict-fixture player until rejoin.
    if player.Parent then
        player:SetAttribute("Storage","Shadow QA unavailable - rejoin")
        player:SetAttribute("PetStorage","Shadow QA unavailable")
        local function hold(model)
            local root=model and model:WaitForChild("HumanoidRootPart",5)
            if root and p.shadowQA==q and q.failed and player.Parent then
                root.AssemblyLinearVelocity=Vector3.zero;root.Anchored=true
            end
        end
        if player.Character then hold(player.Character) end
        if not q.holdConnection then q.holdConnection=player.CharacterAdded:Connect(hold) end
    end
end
function Profiles.shadowFailed(p) return p.shadowQA~=nil and p.shadowQA.failed end
function Profiles.failShadow(player,p) if p.shadowQA and not p.shadowQA.failed then unavailable(player,p) end end
function Profiles.shadowData(p)
    local q=p.shadowQA
    return if q and q.record then q.record.pets else nil
end
function Profiles.shadowRequest(player,p,payload)
    local q=p.shadowQA
    if not q or q.failed or q.busy or not q.record then return nil,"UNAVAILABLE" end
    q.busy=true
    local request=table.clone(payload)
    local timed,now=pcall(shadow.clock)
    if not timed then q.busy=false;unavailable(player,p);return nil,"UNAVAILABLE" end
    request.time=now
    local revision=q.record.revision
    local epoch=q.record.epoch
    -- One immutable revision/request. A lost response retries exactly this,
    -- not a new receipt, random roll, debit or bank.
    local ok,record,code,accepted=pcall(shadow.api.commit,q.key,q.owner,epoch,revision,request)
    if ok and not record and code=="AMBIGUOUS" then
        ok,record,code,accepted=pcall(shadow.api.commit,q.key,q.owner,epoch,revision,request)
    end
    q.busy=false
    if not ok or not record then unavailable(player,p);return nil,"UNAVAILABLE" end
    q.record=record
    hydrate(p,record,false)
    return record,code,accepted,"durable:"..epoch..":"..(revision+1)
end
function Profiles.shadowBank(player,p,n)
    local q=p.shadowQA
    if not q or q.failed or q.busy or not q.record then return nil end
    local d=q.record.dock
    if p.total~=d.total+n or p.points<d.points then unavailable(player,p);return nil end
    local seen,gold={},{}
    for i=1,#C.Birds do
        if p.seen[i] then seen[tostring(i)]=true end
        if p.gold[i] then gold[tostring(i)]=true end
    end
    return Profiles.shadowRequest(player,p,{kind="bank",physical=n,xp=p.points-d.points,seen=seen,gold=gold})
end
-- Non-bank accepted starter XP (for example leap orders) is an ordered
-- operation. A bank includes its own order XP before commit. No generic remote.
function Profiles.shadowReconcile(player,p)
    local q=p.shadowQA
    if not q then return true end
    if q.failed or q.busy or not q.record then return false end
    local d=q.record.dock
    if p.total~=d.total or p.best~=d.best or p.points<d.points then unavailable(player,p);return false end
    for i=1,#C.Birds do
        if (p.seen[i]==true)~=(d.seen[tostring(i)]==true) or (p.gold[i]==true)~=(d.gold[tostring(i)]==true) then unavailable(player,p);return false end
    end
    local timed,now=pcall(shadow.clock)
    if not timed or type(now)~="number" or now~=now or now%1~=0 then unavailable(player,p);return false end
    local request
    if p.points>d.points then request={kind="xp",xp=p.points-d.points}
    elseif now>=q.record.lease.at+30 then request={kind="renew"} end
    if request then
        local record,_,accepted=Profiles.shadowRequest(player,p,request)
        if not record or not accepted then Profiles.failShadow(player,p);return false end
        return true
    end
    return true
end
local function shadowLoad(player,p)
    local q={key="p"..player.UserId,owner=Http:GenerateGUID(false),failed=false,busy=false}
    p.shadowQA=q
    -- This vertical QA is one active player/server. Multi-key crew awards,
    -- side courses and remote routes require a separate coordinated journal.
    if activeShadow then unavailable(player,p);return false end
    activeShadow=p
    local ok,record=pcall(function()
        local migrated=shadow.api.migrate(q.key,shadow.snapshot(player))
        if not migrated then return nil end
        return shadow.api.acquire(q.key,q.owner,migrated.epoch)
    end)
    if not ok or not record then unavailable(player,p);activeShadow=nil;return false end
    q.record=record
    hydrate(p,record,true)
    player:SetAttribute("Storage","Shadow QA (test only)")
    return true
end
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
    if shadow then return shadowLoad(player,p) end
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
function Profiles.flush(player,p,closing)
    if p.shadowQA then
        local q=p.shadowQA
        if not q.failed and not q.busy and q.record and activeShadow==p then
            if Profiles.shadowReconcile(player,p) and closing==true then
                Profiles.shadowRequest(player,p,{kind="release"})
            end
        end
        if closing==true then
            if q.holdConnection then q.holdConnection:Disconnect();q.holdConnection=nil end
            if activeShadow==p then activeShadow=nil end
        end
        return
    end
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
