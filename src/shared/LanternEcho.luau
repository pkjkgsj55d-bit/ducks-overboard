-- Lantern Echo: lanterns light up in a pattern, the player walks it back, and the pattern grows by one.
-- Pure rules. Positions come from the server, never from a client.
local E={}
-- Preserve the safe bank-to-grand-hub travel spine on the west side.
E.Center=table.freeze({x=12.5,z=-12.5})
E.Reach=2.9          -- middle to each tile
E.Tile=1.1           -- how close counts as standing on a tile
E.Middle=.95
E.Leave=8            -- walking this far away ends the game
E.Patience=8         -- seconds allowed for each step
E.Pads={}
for i=1,4 do
    local a=(i-1)*math.pi/2+math.pi/4
    E.Pads[i]=table.freeze({x=E.Center.x+E.Reach*math.cos(a),z=E.Center.z+E.Reach*math.sin(a)})
end
table.freeze(E.Pads)
local function near(x,z,p,r) return (x-p.x)^2+(z-p.z)^2<=r*r end
function E.padAt(x,z)
    for i,p in ipairs(E.Pads) do if near(x,z,p,E.Tile) then return i end end
    return nil
end
function E.inMiddle(x,z) return near(x,z,E.Center,E.Middle) end
function E.away(x,z) return not near(x,z,E.Center,E.Leave) end
-- A little quicker each round, but always slow enough to follow.
function E.beat(length) return math.max(.38,.72-.03*length) end
function E.new() return {pattern={},at=1} end
-- roll is 1 to 3: it skips the last lantern, so no step ever asks for the same tile twice running.
function E.grow(run,roll)
    local last=run.pattern[#run.pattern]
    local pick=if last then (last-1+roll)%4+1 else roll
    table.insert(run.pattern,pick)
    run.at=1
    return pick
end
function E.press(run,pad)
    if run.pattern[run.at]~=pad then return "wrong" end
    run.at+=1
    return if run.at>#run.pattern then "round" else "right"
end
function E.score(run) return math.max(0,#run.pattern-1) end
return table.freeze(E)
