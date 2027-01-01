-- Pure, immutable reward catalog. Each logical set has one lifetime payout;
-- its stored version selects the exact historical member list, never the
-- current list by accident. Only the static trusted GameRewards builds this.
local P={}
local function whole(n,min,max)
    return type(n)=="number" and n>=min and n<=max and n%1==0
end
function P.build(bottles,registry,current)
    assert(type(bottles)=="table" and type(registry)=="table" and whole(current,1,1000))
    local G={PerLevel=3,FirstRace=10,FasterRace=3,RaceStep=1000,Most=36,MaxRaceMillis=150000}
    local levels=table.freeze({["game:echo"]=true,["game:glade"]=true})
    local race="game:dash"
    local singles,versions={},{}
    for id,amount in pairs(bottles) do
        assert(type(id)=="string" and id:match("^secret:[%w_%-]+$") and whole(amount,1,1000000))
        singles[id]=amount
    end
    table.freeze(singles)
    for version in pairs(registry) do assert(whole(version,1,current),"Unknown set version") end
    for version=1,current do
        assert(type(registry[version])=="table","Missing set version")
        local sets={}
        for source,spec in pairs(registry[version]) do
            assert(type(source)=="string" and source:match("^secrets:[%w_%-]+$") and type(spec)=="table"
                and whole(spec.amount,1,1000000) and type(spec.needs)=="table")
            local seen,needs={},{}
            for i,id in pairs(spec.needs) do
                assert(whole(i,1,#spec.needs) and singles[id] and not seen[id],"Invalid set member")
                seen[id]=true;needs[i]=id
            end
            assert(#needs>=2 and #needs==#spec.needs,"Invalid set membership")
            for i=1,#needs do assert(needs[i],"Missing set member") end
            sets[source]=table.freeze({amount=spec.amount,needs=table.freeze(needs)})
        end
        assert(sets["secrets:all"],"Missing global set")
        versions[version]=table.freeze(sets)
    end
    table.freeze(versions)
    local active=versions[current]
    local historical=versions[1]
    local legacySingles={}
    for _,id in ipairs(historical["secrets:all"].needs) do legacySingles[id]=true end
    -- Existing sets may gain members but keep their logical one-time key.
    -- Current all-set is exactly the current bottle catalog; historical
    -- membership must never be removed from or inferred from that catalog.
    local currentAll={}
    for _,id in ipairs(active["secrets:all"].needs) do currentAll[id]=true end
    for id in pairs(singles) do assert(currentAll[id],"Bottle absent from current all-set") end
    for version=1,current do
        local all={}
        for _,id in ipairs(versions[version]["secrets:all"].needs) do all[id]=true end
        if version>1 then
            for source,old in pairs(versions[version-1]) do
                local nextSet=versions[version][source]
                assert(nextSet,"Removed historical reward set")
                local nextMembers={}
                for _,id in ipairs(nextSet.needs) do nextMembers[id]=true end
                for _,id in ipairs(old.needs) do assert(nextMembers[id],"Removed historical set member") end
            end
        end
        for source,spec in pairs(versions[version]) do
            assert(active[source],"Removed logical reward set")
            for _,id in ipairs(spec.needs) do assert(all[id],"Set member absent from version all-set") end
        end
    end
    function G.valid(source,value)
        if type(source)~="string" then return false end
        if levels[source] then return whole(value,1,1000000) end
        if source==race then return whole(value,1,G.MaxRaceMillis) end
        return (singles[source]~=nil or active[source]~=nil) and value==1
    end
    function G.read(paid,best,proofs,legacy)
        assert(paid==nil or type(paid)=="table","Invalid reward ledger")
        assert(best==nil or type(best)=="table","Invalid race ledger")
        if legacy==true then assert(proofs==nil,"Unexpected legacy set proof")
        else
            assert(type(paid)=="table" and type(best)=="table" and type(proofs)=="table","Missing V3 reward ledger")
        end
        paid,best,proofs=table.clone(paid or {}),table.clone(best or {}),table.clone(proofs or {})
        for source,n in pairs(paid) do
            if levels[source] then assert(whole(n,G.PerLevel,G.Most) and n%G.PerLevel==0,"Invalid level reward")
            elseif source==race then
                assert((whole(n,G.FirstRace,G.Most) and (n==G.Most or (n-G.FirstRace)%G.FasterRace==0)) and whole(best[source],1,G.MaxRaceMillis),"Invalid race reward")
            elseif singles[source] then
                assert(n==singles[source] and (legacy~=true or legacySingles[source]),"Unknown or invalid discovery reward")
            else
                local version=if legacy==true then 1 else proofs[source]
                assert(whole(version,1,current),"Missing or invalid discovery set version")
                local spec=versions[version][source]
                assert(spec and n==spec.amount,"Unknown or invalid discovery set reward")
                for _,id in ipairs(spec.needs) do assert(paid[id]==singles[id],"Missing discovery set proof") end
                proofs[source]=version
            end
        end
        for source,n in pairs(best) do assert(source==race and paid[source] and whole(n,1,G.MaxRaceMillis),"Invalid best time") end
        for source,version in pairs(proofs) do
            assert(whole(version,1,current) and versions[version][source] and paid[source]==versions[version][source].amount,"Unexpected discovery set proof")
        end
        return paid,best,proofs
    end
    -- A retained successful operation receipt cannot contradict the durable
    -- logical paid ledger. Receipts may be pruned/unsigned in old profiles,
    -- so absence of a signature is not evidence of a missing reward.
    function G.validateReceipts(paid,best,proofs,signatures)
        local oneTime,levelTargets,raceTimes={},{},{}
        for _,signature in pairs(signatures) do
            if string.sub(signature,1,7)~="reward:" then continue end
            local source,digits=signature:match("^reward:(.+):(%d+)$")
            local value=tonumber(digits)
            assert(source and value and tostring(value)==digits and G.valid(source,value),"Invalid reward receipt signature")
            if levels[source] then
                local target=math.min(value*G.PerLevel,G.Most)
                assert((paid[source] or 0)>=target,"Level receipt contradicts reward ledger")
                local seen=levelTargets[source] or {}
                assert(not seen[target],"Duplicate successful level receipt")
                seen[target]=true;levelTargets[source]=seen
            elseif source==race then
                assert((paid[source] or 0)>=G.FirstRace and best[source] and best[source]<=value,"Race receipt contradicts reward ledger")
                table.insert(raceTimes,value)
            else
                local version=proofs[source]
                local spec=version and versions[version][source]
                local expected=singles[source] or (spec and spec.amount)
                assert(expected and paid[source]==expected and not oneTime[source],"Discovery receipt contradicts reward ledger")
                oneTime[source]=true
            end
        end
        if #raceTimes>0 then
            table.sort(raceTimes)
            local maxReceipts=1+math.ceil((G.Most-G.FirstRace)/G.FasterRace)
            assert(#raceTimes<=maxReceipts and paid[race]>=math.min(G.Most,G.FirstRace+(#raceTimes-1)*G.FasterRace),"Race receipts exceed reward ledger")
            for i=2,#raceTimes do assert(raceTimes[i]-raceTimes[i-1]>=G.RaceStep,"Duplicate or contradictory race receipt") end
        end
    end

    function G.award(paid,best,source,value)
        assert(G.valid(source,value),"Invalid earned reward")
        local prior=paid[source] or 0
        if levels[source] then
            local total=math.min(value*G.PerLevel,G.Most)
            return math.max(0,total-prior),nil,nil
        elseif source==race then
            local previous=best[source]
            if prior>=G.Most or previous and value>previous-G.RaceStep then return 0,nil,nil end
            return math.min(G.Most-prior,if previous then G.FasterRace else G.FirstRace),value,nil
        end
        if prior>0 then return 0,nil,nil end
        local spec=active[source]
        if spec then
            for _,id in ipairs(spec.needs) do if paid[id]~=singles[id] then return 0,nil,nil end end
            return spec.amount,nil,current
        end
        return singles[source],nil,nil
    end
    return table.freeze(G)
end
return table.freeze(P)
