-- Lighthouse repairs and levels, on the real shared modules.
local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local M=require("../src/shared/Mission")
local cases,failures=0,0
local function test(name,run)
    cases+=1
    local ok,err=pcall(run)
    if ok then print("PASS",name) else failures+=1; print("FAIL",name,err) end
end
local function equal(a,b) assert(a==b,"expected "..tostring(b)..", got "..tostring(a)) end

test("repairs rise in order and count down to each need",function()
    equal(M.stage(0),0)
    for i,s in ipairs(M.Stages) do
        equal(M.stage(s.need-1),i-1)
        equal(M.stage(s.need),i)
        local goal,left=M.goal(s.need-1)
        equal(goal,s)
        equal(left,1)
    end
    local _,left,share=M.goal(0)
    equal(left,3)
    equal(share,0)
    equal(M.goal(M.Stages[#M.Stages].need),nil)
end)
test("levels match a plain count for every score, and every title starts a level",function()
    local n=1
    for xp=0,30000 do
        while M.need(n+1)<=xp do n+=1 end
        equal(M.level(xp),n)
    end
    for _,r in ipairs(C.Ranks) do equal(M.need(M.level(r.need)),r.need) end
end)
test("news comes once, titles replace level messages, saved progress stays quiet",function()
    local p=R.new()
    M.start(p)
    p.total,p.points=3,6
    M.advance(p,C); M.advance(p,C)
    equal(#p.news,1)
    equal(p.news[1][1],"Repair")
    table.clear(p.news)
    p.points=15
    M.advance(p,C)                 -- level 2 is Deckhand, announced by Rescue
    equal(#p.news,0)
    p.points=40
    M.advance(p,C)
    equal(p.news[1][1],"Level")
    equal(p.news[1][2],3)
    table.clear(p.news)
    p.points=130                   -- through Lifeguard at level 4 to level 5
    M.advance(p,C)
    equal(#p.news,0)
    equal(p.level,5)
    local old=R.new()
    old.total,old.points=70,500
    M.start(old)
    M.advance(old,C)
    equal(#old.news,0)
end)
print(string.format("%d/%d groups passed",cases-failures,cases))
assert(failures==0,"test failures")
