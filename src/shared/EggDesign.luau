--!nocheck
--!nolint UnknownGlobal
-- Original, additive map-station art. Not a recovery of an unavailable historic model.
-- Identical static geometry for the server stations and client viewport icons.
local Art = {}
local TAU = math.pi * 2
local function point(a, r, rise, tilt)
    -- Tilt around the local X axis, without moving the egg's shell or prompt.
    local x, y, z = math.cos(a)*r, rise, math.sin(a)*r
    return {x, y*math.cos(tilt)-z*math.sin(tilt), y*math.sin(tilt)+z*math.cos(tilt)}
end
local function addArc(items, name, n, r, tilt, sweep, offset, rise, color, width)
    for i=0,n-1 do
        local a=offset+i*sweep/n
        local b=offset+(i+1)*sweep/n
        local p=point(a,r,rise*(i/n-.5),tilt)
        local q=point(b,r,rise*((i+1)/n-.5),tilt)
        table.insert(items,{name=name,kind="segment",a=p,b=q,color=color,width=width})
    end
end
function Art.plan(id: string): {any}
    local items = {}
    if id=="harbor" then
        -- Warm sun-gold arcs; the crest is set just outside the retained marble shell.
        addArc(items,"Sun halo",18,1.58,math.rad(34),TAU,0,0,"FFE680",.075)
        -- Paired stylized feather tips, moving outward/upward in a compact angular silhouette.
        for _,side in ipairs({-1,1}) do
            for i=0,3 do
                table.insert(items,{name="Harbor plume",kind="shard",at={side*(1.25+i*.13),-.37+i*.29,0},angle=side*math.rad(24+i*5),size={.24,.68-i*.06,.20},color=if i%2==0 then "FFC83A" else "FFF0A8"})
            end
        end
    elseif id=="rift" then
        -- Distinct twin orbital spirals; electric blue and hot magenta remain legible in daylight.
        addArc(items,"Rift spiral blue",18,1.67,math.rad(31),TAU*.90,.2,1.3,"42CCFF",.09)
        addArc(items,"Rift spiral orchid",18,1.83,math.rad(-32),TAU*.90,math.pi+.2,-1.3,"E66BFF",.07)
        for i=0,5 do
            local a=i*TAU/6
            table.insert(items,{name="Rift golden shard",kind="shard",at={math.cos(a)*1.66,-.56+((i%2)*.24),math.sin(a)*1.66},angle=(i%2==0 and 1 or -1)*math.rad(23),size={.21,.60,.21},color=if i%2==0 then "FFD86B" else "ABEAFF"})
        end
    end
    return items
end
-- This function has no side effects until an integration explicitly calls it.
-- The existing egg shell remains directly in PetEggs; prompt and hatch distance are untouched.
function Art.decorate(group: Model, shell: BasePart, id: string)
    if group:FindFirstChild("EggMapArt") then return end
    local accents=Instance.new("Folder")
    accents.Name="EggMapArt"
    accents.Parent=group
    local function vec(v) return Vector3.new(v[1],v[2],v[3]) end
    for _,item in ipairs(Art.plan(id)) do
        local p=Instance.new(if item.kind=="segment" then "Part" else "WedgePart")
        p.Name=item.name
        p.Anchored=true
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=false
        p.Color=Color3.fromHex(item.color)
        if item.kind=="segment" then
            local a,b=vec(item.a),vec(item.b)
            p.Size=Vector3.new(item.width,item.width,(a-b).Magnitude+.015)
            p.CFrame=shell.CFrame*CFrame.lookAt((a+b)*.5,b)
            p.Material=Enum.Material.Neon
        else
            p.Size=vec(item.size)
            p.CFrame=shell.CFrame*CFrame.new(vec(item.at))*CFrame.Angles(0,math.rad(45),item.angle)
            p.Material=Enum.Material.Metal
        end
        p.Parent=accents
    end
end
return Art
