-- Server-only entitlement + request adapter. Never trusts client ownership, unlocks,
-- position, receipts, or destination state. The canonical session owns every move.
local F={}
local function validId(n)
    return type(n)=="number" and n>0 and n<1e13 and n%1==0
end
local function validDestination(s)
    return type(s)=="string" and #s>0 and #s<=40 and s:match("^[%w_%-]+$")~=nil
end
local function safeText(s,limit)
    return if type(s)=="string" then string.sub(s,1,limit) else ""
end
local reasons={
    NOT_BOUND="Travel is not ready. Try again on solid ground.",
    BUSY="Already travelling. Please wait.",
    MOTION_NOT_ACCEPTED="Stand still on dry solid ground, then retry.",
    AUTHORITY_NOT_READY="Travel is not ready. Please retry.",
    BANK_FIRST="Bank your flock before travelling.",
    ACTIVE_ACTIVITY="Finish your current activity or companion skill first.",
    TOO_FAR_OR_NOT_SUPPORTED="Stand on dry solid ground, then retry.",
    WRONG_ZONE="This destination cannot be reached here.",
    LOCKED_DESTINATION="Unlock this area through its portal first.",
    DESTINATION_LOCKED="Unlock this area through its portal first.",
    NOT_UNLOCKED="Unlock this area through its portal first.",
    NOT_OWNED="Fast Travel Pass is required.",
    STALE_RECEIPT="Your travel state changed. Please retry.",
    RECOVERY_REQUIRED="Travel was interrupted. Follow the server recovery instructions.",
}
-- This constructor is private to ServerScriptService. Production passes only the
-- release-verified ID. Practice injection is deliberately unavailable in a
-- published place (and has no purchase prompt or DataStore representation).
function F.new(o)
    assert(type(o)=="table" and type(o.session)=="table")
    local S=o.session
    local configured=validId(o.productId)
    local practice=o.practiceOwners~=nil
    if practice then
        local runtime=getfenv().game
        local unsaved=runtime==nil or (runtime.GameId==0 and runtime:GetService("RunService"):IsStudio())
        assert(unsaved and o.isStudio==true and o.gameId==0 and type(o.practiceOwners)=="function",
            "practice entitlement only in a private unsaved Studio fixture")
    end
    local states={}
    local auth={}
    local now=o.clock or os.clock
    local function current(pl,r)
        return states[pl]==r and pl.Parent~=nil
    end
    local function state(pl)
        local r=states[pl]
        if not r then
            r={owned=false,available=false,checking=false,working=false,revision=0,last=-math.huge,notice="",status=if configured or practice then "checking" else "unavailable"}
            states[pl]=r
        end
        return r
    end
    local function snapshot(pl)
        local ok,result=pcall(S.snapshot,pl)
        if ok and type(result)=="table" and type(result.generation)=="number" and type(result.zone)=="string" then return result end
        return nil
    end
    local function destinations(pl)
        local list={}
        local ok,rows=pcall(S.travelDestinations,pl)
        if not ok or type(rows)~="table" then
            -- Honest backward-compatible pre-integration status, not unlock proof.
            local s=snapshot(pl)
            rows={{id="starter",name="Harbor",unlocked=true,current=s and s.zone=="starter",reason="Starting area"},
                {id="outer",name="Outer Harbor",unlocked=false,current=s and s.zone=="outer",reason="Explore the outer harbor first"},
                {id="stormglass",name="Stormglass",unlocked=false,current=s and s.zone=="stormglass",reason="Unlock through its earned portal"}}
        end
        local seen={}
        for _,row in ipairs(rows) do
            if #list>=16 then break end
            if type(row)=="table" and validDestination(row.id) and not seen[row.id] then
                seen[row.id]=true
                table.insert(list,{id=row.id,name=safeText(row.name,48),unlocked=row.unlocked==true,current=row.current==true,reason=safeText(row.reason,140)})
            end
        end
        return list
    end
    local bound=false
    local function linkedReady()
        if not bound or type(S.ready)~="function" then return false end
        local ok,ready=pcall(S.ready)
        return ok and ready==true
    end
    local function send(pl,r,notice)
        if not current(pl,r) then return end
        if notice~=nil then r.notice=safeText(notice,160) end
        r.revision+=1
        local available=linkedReady()
        o.send(pl,{revision=r.revision,status=if available then r.status else "unavailable",owned=available and r.owned==true,practice=practice,
            canPurchase=available and configured and not practice and r.status=="locked" and not r.working and not r.promptPending,
            busy=r.working or r.checking,promptPending=r.promptPending==true,
            destinations=destinations(pl),notice=r.notice})
    end
    local function checkOwned(pl,r)
        if not linkedReady() then
            r.status="unavailable";r.owned=false;r.checking=false
            return false
        end
        r.checking=true
        r.status="checking"
        r.owned=false
        send(pl,r)
        -- Platform lookup may yield; repeat on every requested use, never save benefits.
        local ok,owned
        if practice then ok,owned=pcall(o.practiceOwners,pl)
        elseif configured then ok,owned=pcall(function() return o.market:UserOwnsGamePassAsync(pl.UserId,o.productId) end)
        else ok,owned=true,false end
        if not current(pl,r) then return false end
        r.checking=false
        r.owned=linkedReady() and ok and owned==true
        r.status=if not linkedReady() or (not configured and not practice) then "unavailable" elseif not ok then "error" elseif r.owned then "owned" else "locked"
        return r.owned
    end
    if type(S.bindFastTravelAuthorizer)=="function" and type(S.fastTravel)=="function" and type(S.travelDestinations)=="function" then
        S.bindFastTravelAuthorizer(function(pl)
            -- One-use synchronous permission, valid ONLY inside the server checked
            -- request. No attribute, remote argument, client or persistent flag.
            if auth[pl]==nil then return false end
            auth[pl]=nil
            return true
        end)
        bound=true
    end
    local api={}
    function api.join(pl)
        local r=state(pl)
        send(pl,r)
    end
    function api.leave(pl)
        states[pl]=nil
        auth[pl]=nil
    end
    function api.project(pl)
        local r=state(pl)
        send(pl,r)
    end
    function api.handle(pl,kind,target,...)
        if pl.Parent==nil or type(kind)~="string" or select("#",...)~=0 then return false end
        if kind~="state" and kind~="travel" and kind~="purchase" then return false end
        if kind=="travel" then if not validDestination(target) then return false end
        elseif target~=nil then return false end
        local r=state(pl)
        local t=now()
        if r.working or t-r.last<.45 then return false end
        r.last=t
        if (kind=="travel" or kind=="purchase") and not linkedReady() then
            send(pl,r,"The map travel service is not linked yet.")
            return false
        end
        if kind=="travel" and (not configured and not practice) then
            send(pl,r,"Fast Travel Pass is not yet available for sale.")
            return false
        end
        if kind=="purchase" and (not configured or practice) then
            send(pl,r,"Fast Travel Pass is not yet available for sale.")
            return false
        end
        if r.promptPending and t-(r.promptAt or t)>120 then r.promptPending=false end
        if kind=="purchase" and r.promptPending then return false end
        -- Snapshot private zone/generation BEFORE ownership lookup yields, so an
        -- old request cannot unexpectedly teleport after crossing a real portal.
        local before=snapshot(pl)
        local beforeGen,beforeZone=if before then before.generation else nil,if before then before.zone else nil
        r.notice=""
        r.working=true
        local owns=checkOwned(pl,r)
        if not current(pl,r) then return false end
        if kind=="state" then
            r.working=false; send(pl,r)
            return true
        end
        if kind=="purchase" then
            if owns then r.working=false; send(pl,r,"Fast Travel Pass is already owned.");return false end
            if r.status~="locked" or not linkedReady() then r.working=false; send(pl,r,"Ownership or travel readiness could not be verified. Please retry.");return false end
            -- Only this explicit click can prompt, fixed configured ID, never a
            -- supplied ID. Platform displays actual price/confirmation.
            r.promptPending=true; r.promptAt=t
            local ok=pcall(function() o.market:PromptGamePassPurchase(pl,o.productId) end)
            if not current(pl,r) then return false end
            r.working=false
            if not ok then r.promptPending=false end
            send(pl,r,if ok then "Review the Roblox purchase prompt." else "Purchase prompt unavailable. Try again later.")
            return ok
        end
        if not owns or not linkedReady() then
            r.working=false; send(pl,r,if r.status=="error" then "Ownership check failed. Please retry." else reasons.NOT_OWNED)
            return false
        end
        local after=snapshot(pl)
        if not before or not after or after.generation~=beforeGen or after.zone~=beforeZone or after.phase~="idle" then
            r.working=false; send(pl,r,reasons.STALE_RECEIPT);return false
        end
        local chosen
        for _,row in ipairs(destinations(pl)) do if row.id==target then chosen=row;break end end
        if not chosen or not chosen.unlocked or chosen.current then
            r.working=false;send(pl,r,if chosen and chosen.current then "You are already here." else reasons.LOCKED_DESTINATION);return false
        end
        -- Server-owned body + fresh accepted evidence, no client position.
        local pOk,position,mover=pcall(o.movement,pl,after.zone)
        if not pOk or type(position)~="table" or type(mover)~="function" then
            r.working=false;send(pl,r,reasons.MOTION_NOT_ACCEPTED);return false
        end
        local latest=snapshot(pl)
        if not latest or latest.generation~=after.generation or latest.zone~=after.zone or latest.phase~="idle" then
            r.working=false;send(pl,r,reasons.STALE_RECEIPT);return false
        end
        auth[pl]=r
        local ok,arrived,why=pcall(S.fastTravel,pl,target,position,mover)
        auth[pl]=nil
        if not current(pl,r) then return false end
        r.working=false
        if ok and arrived==true then send(pl,r,"Arrived at "..chosen.name..".");return true end
        send(pl,r,if ok then reasons[why] or "Travel unavailable. Use an earned portal or try again." else "Travel failed. Please retry.")
        return false
    end
    function api.purchaseFinished(pl,passId,wasPurchased)
        if not configured or practice or passId~=o.productId or pl.Parent==nil then return false end
        local r=state(pl)
        r.promptPending=false
        if r.working then return false end
        -- The event is not an ownership token. Recheck on server regardless of result.
        r.working=true
        checkOwned(pl,r)
        if not current(pl,r) then return false end
        r.working=false
        send(pl,r,if r.owned then "Fast Travel Pass verified." elseif wasPurchased==true then "Ownership not confirmed yet. Refresh to check again." else "Purchase not completed.")
        return r.owned
    end
    return table.freeze(api)
end
return table.freeze(F)
