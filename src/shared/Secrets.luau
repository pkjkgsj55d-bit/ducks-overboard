-- The Captain's Secrets: message bottles hidden off the beaten track in every world. Each note hints at the next one.
-- Pure rules. The positions sit on real walkable deck; the unit test checks every one.
local S={}
S.Reach=6            -- how close the server lets you pick one up
S.Each=5             -- pet tokens for one bottle
S.WorldBonus=15      -- for finding every bottle in a world with more than one
S.AllBonus=40        -- for finding them all
local function b(zone,x,z,hint,note) return table.freeze({zone=zone,x=x,z=z,hint=hint,note=note}) end
S.List=table.freeze({
    b("starter",38,-222,"Behind the plaza where you arrive, where nobody looks back.","The lamp went out the night the ducks drifted off. I hid my notes so a friend would find them."),
    b("starter",126,-207,"Past the eggs, right at the railing.","Every egg here was found floating. We kept them warm until someone kind came along."),
    b("starter",-127,-177,"Behind the world portals, by the water.","The portals hum louder after a big rescue. I think they are listening."),
    b("starter",-144,-177,"The far left end of the harbor promenade.","Bluebell ducks sing at low tide. Stand still and you may hear them."),
    b("starter",144,-151,"The far right end of the harbor promenade.","Honey ducks always race the last wave home. They mostly win."),
    b("starter",-94,13,"The west beach on the Bluebell side, near the water.","I counted one hundred ducks from here. Then they moved and I had to start again."),
    b("starter",94,13,"The east beach on the Honey side, near the water.","If you came this far, the lighthouse can surely see you too."),
    b("outer",38,447,"At the edge of Harbor Exchange, away from the paths.","The fireflies came the summer we planted the glade. They never left."),
    b("outer",-68,217,"Coral Watch, on the side facing away from the bridge.","Big waves sound like drums from here. Count three, then jump."),
    b("outer",-242,450,"Moon Bay, where the island ends.","On calm nights the moon has a twin in this bay."),
    b("outer",-600,1662,"The last island on the left, as far as you can go.","Nobody believed the harbor went on this long. Now you know."),
    b("outer",600,1662,"The last island on the right, as far as you can go.","I buried my best compass here. I still get lost on purpose."),
    b("stormglass",1680,965,"Behind the Thunder Observatory.","Lightning made the glass, and the glass kept the light."),
    b("embervault",4548,1190,"The outer rim of the Molten Monolith side.","Warm stones, warm ducks. They nap here when no one is watching."),
    b("aurora",8174,1210,"The quiet edge of the Glacier Grove side.","You found my last note. The harbor is yours to look after now, Captain."),
})
S.Zones=table.freeze({starter="the Harbor",outer="the Outer Harbor",stormglass="Stormglass",embervault="Embervault",aurora="Aurora"})
function S.size(zone)
    local n=0
    for _,p in ipairs(S.List) do if p.zone==zone then n+=1 end end
    return n
end
function S.new() return {found={},count=0} end
-- Which bottle, if any, can be reached from an accepted spot on deck.
function S.at(s,zone,x,z)
    for i,p in ipairs(S.List) do
        if not s.found[i] and p.zone==zone and (p.x-x)^2+(p.z-z)^2<=S.Reach^2 then return i end
    end
    return nil
end
function S.source(i) return "secret:"..i end
function S.take(s,i)
    if not S.List[i] or s.found[i] then return false end
    s.found[i]=true
    s.count+=1
    return true
end
function S.sets(s)
    local out={}
    for zone,name in pairs(S.Zones) do
        local whole=S.size(zone)>1
        for i,p in ipairs(S.List) do if p.zone==zone and not s.found[i] then whole=false end end
        if whole then table.insert(out,{source="secrets:"..zone,why="all secrets in "..name}) end
    end
    if s.count==#S.List then table.insert(out,{source="secrets:all",why="every secret found!"}) end
    return out
end
function S.pack(s)
    local t={}
    for i=1,#S.List do t[i]=if s.found[i] then "1" else "0" end
    return table.concat(t)
end
-- The clue to follow next: the first bottle not found yet.
function S.next(mask)
    for i=1,#S.List do if mask:sub(i,i)~="1" then return i end end
    return nil
end
return table.freeze(S)
