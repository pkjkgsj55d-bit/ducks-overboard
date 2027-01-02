-- Chooses where a brand-new player's trail leads: the calmest nearby duckling, then home, then the first egg. Pure rules.
local T={}
T.Mouth=22           -- where a pier leaves the round deck
T.Home=14            -- well inside the bank ring
-- Seconds until a wave reaches this point on a pier.
local function calm(C,t,lane,along)
    local dist,eta=C.wave(t,lane)
    if dist and dist+3>along then return (dist-along)/C.WaveSpeed end
    return (eta or 0)+(115-along)/C.WaveSpeed
end
-- Seconds to spare when walking there now. Below 1, a wave would probably get there first.
function T.spare(C,i,t,x,z)
    local lane,out=C.locate(C.Spots[i].x,C.Spots[i].z)
    local _,along=C.locate(x,z)
    local travel=if along<=T.Mouth then out else math.abs(out-along)
    -- A wave that already passed the duckling is still between it and the player.
    local dist=C.wave(t,lane)
    if dist and dist<=out and (along<=T.Mouth or along<dist+4) then return 0 end
    return calm(C,t,lane,out)-travel/20
end
-- taken: one character per spot, "0" when a duckling waits there. From the round deck any pier is fine;
-- out on a pier the trail stays on that pier.
function T.pick(C,taken,t,x,z)
    local lane,along=C.locate(x,z)
    local best,score=nil,-math.huge
    for i,spot in ipairs(C.Spots) do
        local spotLane,out,side=C.locate(spot.x,spot.z)
        if string.sub(taken,i,i)=="0" and side<1 and out<=75 and (along<=T.Mouth or lane==spotLane) then
            local travel=if along<=T.Mouth then out else math.abs(out-along)
            -- Getting there before the next wave matters most, then time to spare, then a short walk.
            local spare=T.spare(C,i,t,x,z)
            local s=(if spare>1 then 100 else 0)+math.min(spare,12)-travel/6
            if s>score then best,score=i,s end
        end
    end
    return best
end
-- Points to walk through, in order, ending at the target.
local function legacyPath(C,x,z,tx,tz)
    local lane,along,side=C.locate(x,z)
    local toLane,toAlong,toSide=C.locate(tx,tz)
    local d,to=C.Lanes[lane],C.Lanes[toLane]
    local points={{x,z}}
    if along>T.Mouth and side>7 then table.insert(points,{d.x*along,d.z*along}) end
    if along>T.Mouth and (lane~=toLane or toAlong<T.Mouth) then table.insert(points,{d.x*T.Mouth,d.z*T.Mouth}) end
    if toAlong>T.Mouth and (along<=T.Mouth or lane~=toLane) then table.insert(points,{to.x*T.Mouth,to.z*T.Mouth}) end
    if toAlong>T.Mouth and toSide>7 then table.insert(points,{to.x*toAlong,to.z*toAlong}) end
    table.insert(points,{tx,tz})
    return points
end
-- Project onto the authored narrow ferry centerline, then follow it back
-- to the real bank. A radial legacy turn from this side deck crosses water.
local function ferryHome(cells:any,x:number,z:number): {{number}}
    local way=cells.FerryWaypoints
    local best,bx,bz,dist=1,way[1].x,way[1].z,math.huge
    for i=1,#way-1 do
        local a,b=way[i],way[i+1]
        local dx,dz=b.x-a.x,b.z-a.z
        local t=math.clamp(((x-a.x)*dx+(z-a.z)*dz)/(dx*dx+dz*dz),0,1)
        local px,pz=a.x+dx*t,a.z+dz*t
        local d=(px-x)^2+(pz-z)^2
        if d<dist then best,bx,bz,dist=i,px,pz,d end
    end
    local points={{x,z}}
    local function add(a:number,b:number)
        local last=points[#points]
        if (last[1]-a)^2+(last[2]-b)^2>.0001 then table.insert(points,{a,b}) end
    end
    add(bx,bz)
    for i=best,1,-1 do add(way[i].x,way[i].z) end
    add(0,0)
    return points
end

-- Route through the actual district bridge graph. The long safe rescue
-- bridge has a bank-side bend, not a crossing through live duckling sites.
function T.path(C: any,x: number,z: number,tx: number,tz: number,M: any): {{number}}
    if not M then return legacyPath(C,x,z,tx,tz) end
    -- The egg/portal islands overlap the north edge of the Vista. Prioritize
    -- the true broad east/west bridge between actual island disks, rather than
    -- making a returning ferry player detour around the promenade.
    local hub=M.Hub
    if hub then
        local function disk(p,a,b)
            return (a-p.x)^2+(b-p.z)^2<=p.r*p.r
        end
        local spawnFrom,spawnTo=disk(hub.spawn,x,z),disk(hub.spawn,tx,tz)
        -- Both endpoints are on the actual convex spawn pad. Its southern
        -- Vista overlap must not introduce a detour to the visible ferry.
        if spawnFrom and spawnTo then return {{x,z},{tx,tz}} end
        local wingFrom=disk(hub.eggs,x,z) or disk(hub.portals,x,z)
        local wingTo=disk(hub.eggs,tx,tz) or disk(hub.portals,tx,tz)
        if (spawnFrom and wingTo) or (wingFrom and spawnTo) then
            local points={{x,z}}
            local function add(a,b)
                local q=points[#points]
                if (a-q[1])^2+(b-q[2])^2>.0001 then table.insert(points,{a,b}) end
            end
            add(x,hub.spawn.z);add(tx,hub.spawn.z);add(tx,tz)
            return points
        end
    end
    local cells=M.RescueCells
    if cells and cells.onFerryWalk then
        local fromFerry=x*x+z*z>24^2 and cells.onFerryWalk(x,z)
        local toFerry=tx*tx+tz*tz>24^2 and cells.onFerryWalk(tx,tz)
        if fromFerry and toFerry then
            local a,b=ferryHome(cells,x,z),ferryHome(cells,tx,tz)
            -- Intersect the two projected centerline paths. Following both all
            -- the way to the bank would make arrows point backward mid-route.
            for i,p in ipairs(a) do
                for j,q in ipairs(b) do
                    if (p[1]-q[1])^2+(p[2]-q[2])^2<.0001 then
                        local result={}
                        for k=1,i do table.insert(result,a[k]) end
                        for k=j-1,1,-1 do table.insert(result,b[k]) end
                        -- On the same segment the common older waypoint lies
                        -- behind both projections. Prefer the direct segment.
                        if i<=3 and j<=3 then
                            local direct=true
                            for n=0,12 do
                                local f=n/12
                                if not cells.onFerryWalk(x+(tx-x)*f,z+(tz-z)*f) then direct=false;break end
                            end
                            if direct then return {{x,z},{tx,tz}} end
                        end
                        return result
                    end
                end
            end
        end
        if fromFerry then
            local points=ferryHome(cells,x,z)
            for _,q in ipairs(T.path(C,0,0,tx,tz,M)) do table.insert(points,q) end
            return points
        elseif toFerry then
            local points=T.path(C,x,z,0,0,M)
            local reverse=ferryHome(cells,tx,tz)
            for i=#reverse-1,1,-1 do table.insert(points,reverse[i]) end
            return points
        end
    end
    local cell,goal=M.starterCell(x,z),M.starterCell(tx,tz)
    local fromVista,toVista=M.onVista(x,z),M.onVista(tx,tz)
    local v=M.Vista.z
    -- The north coasts are actual adjacent land. Route through their local
    -- centerlines and the wide pickup-free vista, never the old water gap.
    if cell and goal and cell.id==goal.id and not fromVista and not toVista then
        return {{x,z},{tx,tz}}
    end
    if cell and cell.near and not fromVista then
        local points={{x,z},{cell.x,z},{cell.x,v}}
        for _,p in ipairs(T.path(C,cell.x,v,tx,tz,M)) do table.insert(points,p) end
        return points
    elseif goal and goal.near and not toVista then
        if fromVista then
            -- The actual broad deck is continuous. Once on it, advance toward
            -- the cell's real entry, not back to the earlier centerline.
            return {{x,z},{goal.x,z},{goal.x,tz},{tx,tz}}
        end
        local points=T.path(C,x,z,goal.x,v,M)
        table.insert(points,{goal.x,tz});table.insert(points,{tx,tz})
        return points
    end
    -- The vista is a real wide bridge joining spawn, both coasts and the
    -- original safe lighthouse bridge. All endpoints land on actual deck.
    if fromVista and toVista then return {{x,z},{tx,tz}} end
    if fromVista then
        local h=M.hubDistrict(tx,tz)
        local points={{x,z},{x,v}}
        local ex,ez=0,-192
        if not h or h=="rescue" then ex,ez=-32,-113 end
        table.insert(points,{ex,v});table.insert(points,{ex,ez})
        for _,p in ipairs(T.path(C,ex,ez,tx,tz,M)) do table.insert(points,p) end
        return points
    elseif toVista then
        local h=M.hubDistrict(x,z)
        if h=="spawn" then
            -- Any ordinary spawn-pad point reaches the actual new foreground
            -- directly. Recomputing the animated guide must not pull back to
            -- the spawn center on every step.
            local px=math.clamp(x,-42,42)
            return {{x,z},{px,z},{px,v},{tx,v},{tx,tz}}
        elseif h=="rescue" and x*x+z*z>22^2 then
            if z>=-30 and x>-30 then
                return {{x,z},{x,-20},{-32,-20},{-32,v},{tx,v},{tx,tz}}
            end
            return {{x,z},{-32,z},{-32,v},{tx,v},{tx,tz}}
        end
        local ex,ez=0,-192
        if not h or h=="rescue" then ex,ez=-32,-113 end
        local points=T.path(C,x,z,ex,ez,M)
        table.insert(points,{ex,v});table.insert(points,{tx,v});table.insert(points,{tx,tz})
        return points
    end
    -- The original four southern satellites retain their old trunk access.
    if cell then
        local points={{x,z},{cell.x,z},{cell.x,0}}
        if goal then
            if math.sign(cell.x)~=math.sign(goal.x) then table.insert(points,{0,0}) end
            table.insert(points,{goal.x,0});table.insert(points,{goal.x,tz});table.insert(points,{tx,tz})
        else
            for _,p in ipairs(T.path(C,cell.x,0,tx,tz,M)) do table.insert(points,p) end
        end
        return points
    elseif goal then
        local points=T.path(C,x,z,goal.x,0,M)
        table.insert(points,{goal.x,tz});table.insert(points,{tx,tz})
        return points
    end
    local from,to=M.hubDistrict(x,z),M.hubDistrict(tx,tz)
    if not from and not to then return legacyPath(C,x,z,tx,tz) end
    if from=="rescue" and not to and x*x+z*z<=24^2 then return legacyPath(C,x,z,tx,tz) end
    local H=M.Hub
    local points={{x,z}}
    local function add(a: number,b: number)
        local q=points[#points]
        if (a-q[1])^2+(b-q[2])^2>.0001 then table.insert(points,{a,b}) end
    end
    local function legacy(a: number,b: number,c: number,d: number)
        for _,q in ipairs(legacyPath(C,a,b,c,d)) do add(q[1],q[2]) end
    end
    local function onIsland(p: any,a: number,b: number)
        return (a-p.x)^2+(b-p.z)^2<=p.r*p.r
    end
    local function toPlaza()
        if from=="eggs" or from=="portals" then add(x,H.spawn.z);add(0,H.spawn.z)
        elseif from=="rescue" then
            if z>=-30 and x>-30 then add(x,-20);add(-32,-20) else add(-32,z) end
            add(-32,-162);add(0,H.spawn.z)
        elseif not from then
            if x*x+z*z>24^2 then legacy(x,z,0,0) end;add(-8,-20);add(-32,-20);add(-32,-162);add(0,H.spawn.z)
        end
    end
    local function towardBank()
        if from=="rescue" then
            if z>=-24 then add(x,-20) else add(-32,z);add(-32,-20) end
        elseif from=="spawn" then
            add(-32,-162);add(-32,-20)
        else
            toPlaza();add(-32,-162);add(-32,-20)
        end
        add(-8,-20);add(0,0)
    end
    if not to then
        towardBank();legacy(0,0,tx,tz);return points
    end
    if from==to and from=="spawn" then return {{x,z},{tx,tz}} end
    if from==to and (from=="eggs" or from=="portals") then
        if onIsland(H[from],x,z) and onIsland(H[from],tx,tz) then return {{x,z},{tx,tz}} end
        return {{x,z},{x,H.spawn.z},{tx,H.spawn.z},{tx,tz}}
    end
    if to=="rescue" then
        -- No current first-trail target lies on the bridge, but preserve
        -- arbitrary path requests with real elbow/spine waypoints.
        if from=="rescue" then
            if z>=-30 and x>-30 then add(x,-20);add(-32,-20) else add(-32,z) end
        elseif from=="spawn" then add(-32,-162)
        elseif not from then if x*x+z*z>24^2 then legacy(x,z,0,0) end;add(-8,-20);add(-32,-20)
        else toPlaza();add(-32,-162) end
        if tz>=-30 and tx>-32 then add(-32,-20);add(tx,-20) else add(-32,tz) end
        add(tx,tz);return points
    end
    if from=="spawn" then
        if to=="eggs" then add(math.max(48,x),H.spawn.z)
        elseif to=="portals" then add(math.min(-48,x),H.spawn.z) end
    else toPlaza() end
    if to=="eggs" or to=="portals" then add(tx,H.spawn.z) end
    add(tx,tz);return points
end
-- Closest point on the bank ring, for the way home.
function T.home(C,x,z,M)
    local cell=M and M.starterCell(x,z)
    if cell then return cell.x,cell.z end
    local lane=C.locate(x,z)
    return C.Lanes[lane].x*T.Home,C.Lanes[lane].z*T.Home
end
-- Actual Outer dry walk graph. Direct visibility is sampled before a route is
-- displayed; a coastline bend or gap never gets a misleading water arrow.
local function dry(M,a,b)
    local n=math.max(1,math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)/3))
    for i=0,n do
        local t=i/n
        if not M.onWalkable("outer",a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t) then return false end
    end
    return true
end
local graph,edges
function T.outerPath(M,x,z,tx,tz)
    local a,b={x,z},{tx,tz}
    if dry(M,a,b) then return {a,b} end
    if not M.onWalkable("outer",x,z) or not M.onWalkable("outer",tx,tz) then return nil end
    if not graph then
        graph={{0,150},{0,180}}
        for _,p in ipairs(M.Zones.outer.islands) do table.insert(graph,{p.x,p.z}) end
        for _,p in ipairs(M.Zones.outer.bridges) do table.insert(graph,{p.x,p.z}) end
        edges={}
        for i,p in ipairs(graph) do
            edges[i]={}
            for j,q in ipairs(graph) do
                if i~=j and dry(M,p,q) then edges[i][j]=math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2) end
            end
        end
    end
    local distances,prev,done={}, {}, {}
    for i,p in ipairs(graph) do
        if dry(M,a,p) then distances[i]=math.sqrt((p[1]-x)^2+(p[2]-z)^2) end
    end
    local last,best=nil,math.huge
    for _=1,#graph do
        local nextIndex,d=nil,math.huge
        for i,v in pairs(distances) do if not done[i] and v<d then nextIndex,d=i,v end end
        if not nextIndex or d>=best then break end
        done[nextIndex]=true
        local p=graph[nextIndex]
        local cost=d+math.sqrt((p[1]-tx)^2+(p[2]-tz)^2)
        if cost<best and dry(M,p,b) then best,last=cost,nextIndex end
        for j,weight in pairs(edges[nextIndex]) do
            if d+weight<(distances[j] or math.huge) then distances[j],prev[j]=d+weight,nextIndex end
        end
    end
    if not last then return nil end
    local result={b}
    while last do table.insert(result,1,graph[last]);last=prev[last] end
    table.insert(result,1,a)
    return result
end
-- Evenly spaced marks along the path: {x,z,dx,dz}. offset slides them forward, start keeps them clear of the player's feet.
function T.marks(points,start,gap,offset,most)
    local out={}
    local at=start+offset%gap
    local walked=0
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local long=math.sqrt(dx*dx+dz*dz)
        while long>0 and at<=walked+long and #out<most do
            local s=(at-walked)/long
            table.insert(out,{a[1]+dx*s,a[2]+dz*s,dx/long,dz/long})
            at+=gap
        end
        walked+=long
    end
    return out
end
return table.freeze(T)
