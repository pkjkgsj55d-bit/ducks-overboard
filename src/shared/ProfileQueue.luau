--!nolint SameLineStatement
-- One player's record while they play: claim it, count what they do, save it, and let go. One store request at a time.
-- No Roblox calls: the store, the clocks and waiting come in through env, so tests can break all of them. Not wired to the game yet.
--   env.read()            uncached read.            Returns ok, value
--   env.update(transform) one UpdateAsync, no retry. Returns ok. An error may still have written
--   env.time()   whole seconds since 1970, which other servers compare. env.clock() seconds that never jump, for this server alone
--   env.wait(seconds)     env.random() 0 to 1     env.spawn(f) runs f in its own thread
-- session: a new ID for every join. rules: Profile.with(PetCatalog)
local scriptRef=getfenv().script
local L=if scriptRef then require(scriptRef.Parent.ProfileLease) else require("./ProfileLease")
local Q={
    Patience=40,  -- how long a join waits for the server before to let go
    Ask=3,        -- seconds between two looks while it does
    Soon=10,      -- something valuable is saved this soon, but never more often
    Leave=25}     -- Roblox stops waiting for a closing server after 30. Nothing new is asked of the store after this
-- Spending is refused first when saves are late, and saved soon when they aren't.
local Valuable=table.freeze({hatch=true,fuse=true,carryUpgrade=true,expedition=true,reward=true,obbyCredit=true})
function Q.new(env,session,rules)
    -- state: "loading", "owned", "fenced" (may walk, earns nothing, never writes again) or "closed"
    -- why "unresolved": time ran out with the last save unanswered. It may still land, but only what q.saved says is promised.
    local q={state="loading",why=nil,record=nil,saved=0}
    local closing,deadline=false,math.huge
    local confirmed=-math.huge -- when the last write that surely landed was made
    local soon=false
    -- What each bank was answered, for as long as anyone still holds its plan. Other changes in between don't push it out.
    local answers=setmetatable({},{__mode="k"})
    local function stop(state,why) q.state,q.why=state,why end
    -- Waiting ends early when the player leaves, or when a join's patience expires.
    local function pause(seconds,limit)
        local until_,was=math.min(env.clock()+seconds,limit or math.huge),closing
        while env.clock()<math.min(until_,deadline) and closing==was do env.wait(math.min(1,math.max(.05,math.min(until_,deadline)-env.clock()))) end
    end
    -- One store request. It can hang for minutes, so it gets its own thread and nobody waits for it past the deadline, or past
    -- limit, which may come sooner. A thread that only gets its turn after that asks nothing any more.
    -- Returns answered, and what the request returned.
    local function ask(limit,request,...)
        local function late() return env.clock()>=math.min(limit,deadline) end
        if late() then return false end
        local done,ok,value,args=false,nil,nil,table.pack(...)
        env.spawn(function()
            if late() then return end
            ok,value=request(table.unpack(args,1,args.n))
            done=true
        end)
        while not done do
            if late() then return false end
            env.wait(.05)
        end
        return not late(),ok,value
    end
    local function backoff(try,limit) pause(math.min(16,2^try)*(.75+.5*env.random()),limit) end
    local function claim()
        local sent,try,busy=({} :: {[number]: number}),0,false
        local limit=env.clock()+Q.Patience
        -- A claim without an answer may still land. Nobody renews it then, so it runs out by itself.
        local function gaveUp() return if next(sent) then "unresolved" elseif closing then "left" elseif busy then "busy" else "unreachable" end
        while true do
            local answered,ok,value=ask(limit,env.read)
            if not answered then return nil,gaveUp() end
            busy=ok==true
            if ok then
                local who=L.claimed(value,session)
                -- The envelope can be whole around a body the game can't read. Waiting won't help, and it is never overwritten.
                if (who=="mine" or who=="held" or who=="free") and not pcall(rules.read,value.body) then return nil,"broken" end
                if who=="mine" then
                    -- Only a claim this very run sent. A session ID that was used before proves nothing.
                    if value.rev~=0 or not sent[value.lease.at] then return nil,"reused" end
                    confirmed=sent[value.lease.at]
                    return L.start(value,session)
                end
                if who=="newer" or who=="broken" then return nil,who end
                local now=env.time()
                local want=not closing and L.request(value,session,now,rules.fresh())
                if want and L.claim(value,want,rules.begin) then
                    sent[now]=sent[now] or env.clock()
                    answered,ok=ask(limit,env.update,function(old) return L.claim(old,want,rules.begin) end)
                    if not answered then return nil,gaveUp() end
                    if ok then continue end -- look at once whether it is ours
                end
            end
            -- Leaving: only a claim that may still land is worth waiting for.
            if closing and next(sent)==nil then return nil,"left" end
            if env.clock()>=limit then return nil,if ok then "busy" else "unreachable" end
            if ok then pause(Q.Ask,limit) else try+=1 backoff(try,limit) end
        end
    end
    -- Sends the same write until a read decides what became of it. nil: time ran out.
    local function settle(snap)
        local try=0
        while true do
            if not ask(math.huge,env.update,function(old) return L.save(old,snap) end) then return nil end
            local answered,ok,stored=ask(math.huge,env.read)
            if not answered then return nil end
            local what=if ok then L.outcome(stored,snap) else "retry"
            if what~="retry" then return what end
            try+=1
            backoff(try)
        end
    end
    -- The whole visit. Start it once, in its own thread.
    function q.run()
        local last,why=claim()
        if not last then return stop(if why=="left" or closing and why=="unresolved" then "closed" else "fenced",why) end
        q.record,q.state=last.value.body,"owned"
        local due,earliest=env.clock()+L.Renew*(.5+.5*env.random()),0
        while true do
            while not closing and env.clock()<due and not (soon and env.clock()>=earliest) do env.wait(1) end
            local release,body,made=closing,q.record,env.clock()
            soon=false
            last=L.snapshot(last,env.time(),body,release)
            local what=settle(last)
            if what=="landed" or what=="passed" then q.saved=body.ops.seq end
            if release then return stop("closed",what or "unresolved") end
            if what==nil then return stop("closed","unresolved") end
            if what~="landed" then return stop("fenced",what) end
            confirmed=made
            due,earliest=made+L.Renew,env.clock()+Q.Soon
        end
    end
    -- "earn", "warn" (no spending) or "stop" (nothing counts).
    function q.trust()
        return if q.state=="owned" and not closing then L.trust(env.clock()-confirmed) else "stop"
    end
    -- Counts one thing now. It is saved once q.saved reaches the number that comes back last.
    -- once: a table that stands for this one event, such as the plan of a bank. Asked again about the same one, it gives the same
    -- answer and counts nothing, whatever else was counted in between.
    function q.apply(op,once)
        assert(once==nil or type(once)=="table","An event is told apart by its table")
        if once and answers[once] then return table.unpack(answers[once],1,3) end
        local trust=q.trust()
        if trust=="stop" or trust=="warn" and Valuable[op.kind] then return "NOT_NOW" end
        op=table.clone(op)
        op.epoch,op.seq,op.time=q.record.ops.epoch,q.record.ops.seq+1,env.time()
        local record,why,award=rules.apply(q.record,op)
        q.record=record
        if why~="OK" then return why end
        if Valuable[op.kind] then soon=true end
        if once then answers[once]=table.pack(why,award,op.seq) end
        return why,award,op.seq
    end
    -- The player leaves, or the server closes. From here on nothing counts. run() saves, lets go and ends.
    function q.close()
        if closing then return end
        closing,deadline=true,env.clock()+Q.Leave
    end
    return q
end
return table.freeze(Q)
