-- Pure deterministic pet checks. Roblox network and persistence adapter require Studio/live tests.
local Rules=require("../src/shared/PetRules")
local cases,failures=0,0
local function test(name,run)
    cases+=1
    local ok,err=pcall(run)
    if ok then print("PASS",name) else failures+=1; print("FAIL",name,err) end
end
local function eq(actual,expected)
    assert(actual==expected,"expected "..tostring(expected)..", got "..tostring(actual))
end
local function op(id,kind,fields)
    local data={id=id,kind=kind,time=1}
    for k,v in pairs(fields) do data[k]=v end
    return data
end
test("exact weighted roll boundaries for both eggs",function()
    for _,pool in ipairs({
        {{id="sproutling",weight=5200},{id="lantern",weight=3500},{id="comet",weight=800},{id="gull",weight=450},{id="leviathan",weight=25},{id="jackal",weight=25}},
        {{id="lantern",weight=4300},{id="sproutling",weight=3900},{id="comet",weight=1000},{id="gull",weight=700},{id="moth",weight=50},{id="hydra",weight=50}},
    }) do
        local counts={}
        for n=1,10000 do
            local id=Rules.roll(pool,n)
            counts[id]=(counts[id] or 0)+1
        end
        for _,entry in ipairs(pool) do eq(counts[entry.id],entry.weight) end
        for _,bad in ipairs({0,10001,1.5,math.huge,0/0}) do eq(pcall(Rules.roll,pool,bad),false) end
    end
end)
test("first hatch affordable, spends exactly once, duplicate award idempotent",function()
    local hatch=op("h1","hatch",{cost=40,pet="leviathan"})
    local d=Rules.apply(nil,40,hatch)
    eq(d.tokens,0); eq(d.owned.leviathan,1); assert(d.receipts.h1)
    d=Rules.apply(d,40,hatch)
    eq(d.tokens,0); eq(d.owned.leviathan,1)
    d=Rules.apply(d,40,op("h2","hatch",{cost=40,pet="jackal"}))
    eq(d.tokens,0); eq(d.owned.jackal,nil); eq(d.receipts.h2,nil)
end)
test("earnings and equip operations are idempotent, ownership enforced",function()
    local d=Rules.read(nil,40)
    local earn=op("bank","earn",{amount=48})
    d=Rules.apply(d,40,earn)
    d=Rules.apply(d,40,earn)
    eq(d.tokens,88)
    d=Rules.apply(d,40,op("h1","hatch",{cost=40,pet="jackal"}))
    d=Rules.apply(d,40,op("e1","equip",{pet="leviathan"}))
    eq(d.equipped,""); eq(d.receipts.e1,nil)
    d=Rules.apply(d,40,op("e2","equip",{pet="jackal"}))
    eq(d.equipped,"jackal")
    d=Rules.apply(d,40,op("e3","equip",{pet=""}))
    eq(d.equipped,"")
    eq(d.tokens,48)
end)
test("bad persisted shapes fail closed",function()
    for _,bad in ipairs({false,{},1,"wrong"}) do eq(pcall(Rules.read,bad,40),false) end
    for _,bad in ipairs({-1,1.5,math.huge,0/0,"40"}) do
        local d=Rules.read(nil,40); d.tokens=bad
        eq(pcall(Rules.read,d,40),false)
    end
    for _,bad in ipairs({-1,0,1.5,math.huge,0/0,"2"}) do
        local d=Rules.read(nil,40); d.owned.jackal=bad
        eq(pcall(Rules.read,d,40),false)
    end
    for _,bad in ipairs({-1,0/0,math.huge,"wrong"}) do
        local d=Rules.read(nil,40); d.receipts.bad=bad
        eq(pcall(Rules.read,d,40),false)
    end
    local d=Rules.read(nil,40); d.equipped="unowned"
    eq(pcall(Rules.read,d,40),false)
end)
test("bad operation cannot mint currency or mark a receipt",function()
    for _,bad in ipairs({-1,0,1.5,math.huge,0/0}) do
        local d=Rules.read(nil,40)
        eq(pcall(Rules.apply,d,40,op("bad","hatch",{cost=bad,pet="jackal"})),false)
        eq(d.tokens,40); eq(d.owned.jackal,nil); eq(d.receipts.bad,nil)
        eq(pcall(Rules.apply,d,40,op("bad","earn",{amount=bad})),false)
        eq(d.tokens,40); eq(d.receipts.bad,nil)
    end
    local d=Rules.read(nil,40)
    eq(pcall(Rules.apply,d,40,op("","earn",{amount=8})),false)
    eq(d.tokens,40)
end)
print(string.format("Pet checks: %d/%d passed",cases-failures,cases))
assert(failures==0,"pet test failures")
