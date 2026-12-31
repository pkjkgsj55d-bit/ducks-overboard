-- The point of the game: rescued ducks repair the lighthouse. Pure rules, no Roblox objects.
-- Repairs come only from a player's own rescued total, so solo play works and old profiles need no new fields.
local M = {}
M.Stages = {
    {need=3,name="First light",next="to light the lamp",done="The lamp is lit!"},
    {need=12,name="Fresh paint",next="for fresh paint",done="Fresh paint on the walls!"},
    {need=30,name="Warm windows",next="to light the windows",done="The windows are glowing!"},
    {need=60,name="New roof",next="to fix the roof",done="New roof, and the flag is up!"},
    {need=100,name="Great light",next="for the great light",done="The great light is shining!"},
}
-- Number of finished repairs.
function M.stage(total)
    local n=0
    for i,s in ipairs(M.Stages) do if total>=s.need then n=i end end
    return n
end
-- Next repair, ducks still needed, and how far along it is from 0 to 1. Nil when everything is done.
function M.goal(total)
    local n=M.stage(total)
    local s=M.Stages[n+1]
    if not s then return nil end
    local from=if n>0 then M.Stages[n].need else 0
    return s,s.need-total,(total-from)/(s.need-from)
end
-- XP is the old star score under a clearer name. Levels are never spent or lost.
function M.need(level)
    return 5*(level*level-1)
end
function M.level(xp)
    local n=math.max(1,math.floor(math.sqrt(xp/5+1)))
    while M.need(n+1)<=xp do n+=1 end
    while n>1 and M.need(n)>xp do n-=1 end
    return n
end
-- Call after a profile loads, so saved progress is not announced again.
function M.start(p)
    p.level,p.stage=M.level(p.points),M.stage(p.total)
end
-- Announce new repairs and levels once. A level that brings a new title is announced as the title instead.
function M.advance(p,c)
    local stage=M.stage(p.total)
    if stage>p.stage then
        p.stage=stage
        table.insert(p.news,{"Repair",stage})
    end
    local level=M.level(p.points)
    if level>p.level then
        local titled=c.rank(p.points)>c.rank(M.need(p.level+1)-1)
        p.level=level
        if not titled then table.insert(p.news,{"Level",level}) end
    end
end
return M
