-- Static, low-budget scenic horizon enclosure. No physics/lighting changes.
local Rep=game:GetService("ReplicatedStorage")
local B=require(Rep.Shared.ScenicBoundaryPolicy)
local root=Instance.new("Model")
root.Name="BrightCoastalBoundary"
root.Parent=workspace
local count=0
local function part(parent,class,name,cf,size,color,material,shape)
    count+=1
    if count%42==0 then task.wait() end
    local p=Instance.new(class)
    p.Name=name
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.CFrame=cf
    p.Size=size
    p.Color=Color3.fromHex(color)
    p.Material=material
    if class=="Part" then p.Shape=shape or Enum.PartType.Block end
    p.Parent=parent
    return p
end
local function V(x,y,z) return Vector3.new(x,y,z) end
for _,zone in ipairs(B.Zones) do
    local model=Instance.new("Model")
    model.Name=zone.id
    model.Parent=root
    for i=1,B.Segments do
        local s=B.segment(zone,i)
        local function cf(y,shift)
            local at=V(s.x+s.dx*(shift or 0),y,s.z+s.dz*(shift or 0))
            return CFrame.lookAt(at,at+V(s.dx,0,s.dz))
        end
        local segment=Instance.new("Model")
        segment.Name=("Cliff_%02d"):format(i)
        segment.Parent=model
        -- Thick lower stone shelf removes visible horizon gaps while higher
        -- profiles vary in height/material and use sloped grass cap silhouettes.
        part(segment,"Part","Coastal shelf",cf(6.5,0),V(s.width,7,s.depth),if s.storm then s.base else "B97443",Enum.Material.Slate)
        part(segment,"Part","Weathered cliff",cf(3+s.height/2,0),V(s.width,s.height,s.depth-4),if s.storm then s.rock else "D99062",Enum.Material.SmoothPlastic,if s.storm then Enum.PartType.Block else Enum.PartType.Ball)
        if s.storm then
            part(segment,"WedgePart","Sloped crown",cf(3+s.height+s.capHeight/2,0),V(s.width*.96,s.capHeight,s.depth-5),s.green,Enum.Material.Slate)
        else
            part(segment,"Part","Sloped crown",cf(3+s.height+s.capHeight/2,0),V(s.width*.96,s.capHeight*1.8,s.depth-5),if i%2==0 then "91E64B" else "55C442",Enum.Material.SmoothPlastic,Enum.PartType.Ball)
        end
        if s.foliage then
            local y=3+s.height+s.capHeight*.52
            if s.storm then
                part(segment,"Part","Stormglass pillar",cf(y+4,-2)*CFrame.Angles(.1,.35,-.13),
                    V(2.8,8,2.6),"9E9FF0",Enum.Material.Glass)
                part(segment,"Part","Stormglass tip",cf(y+8.6,-2)*CFrame.Angles(.1,.35,-.13),
                    V(2.5,2.0,2.4),"B7F4FF",Enum.Material.Neon)
            else
                part(segment,"Part","Canopy trunk",cf(y+3,-2),V(1.45,6,1.45),"9D7953",Enum.Material.Wood)
                part(segment,"Part","Low-poly canopy",cf(y+8,-2),V(10,8,9),s.green,Enum.Material.Grass,Enum.PartType.Ball)
            end
        end
    end
end
root:SetAttribute("DecorativeParts",count)
print("[Ducks] Bright coastal boundaries",count,"static decorative parts")
