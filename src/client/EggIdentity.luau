-- The station and its icon share their sculpt and palette. No image downloads.
local Design=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EggDesign"))
local V,C,A,hex=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local Identity={}
function Identity.colors(egg) return egg.shell,egg.trim end
local function oval(parent,name,size,cf,color,mat)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=false
    p.Size=size
    p.CFrame=cf
    p.Color=color
    p.Material=mat or Enum.Material.SmoothPlastic
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    p.Parent=parent
    return p
end
function Identity.wrap(parent,egg,k)
    if egg.id~="frostbell" then return end
    local red,scarlet,snow,gold=hex("C21135"),hex("F53441"),hex("FFFCF2"),hex("FFBF33")
    local function gem(name,w,h,d,x,y,z,roll,col)
        return oval(parent,name,V(w,h,d)*k,C(x*k,y*k,z*k)*A(0,0,roll),col)
    end
    gem("Velvet sash",2.33,.37,2.33,0,-.23,0,0,red)
    gem("Ribbon",.43,3.13,2.34,0,0,0,0,scarlet)
    for _,s in ipairs({-1,1}) do
        gem("Ribbon tail",.29,.99,.14,s*.32,-.62,.96,s*.51,red)
        gem("Bow loop",.88,.51,.38,s*.43,-.16,1.11,s*.41,scarlet)
        gem("Fold",.47,.19,.16,s*.45,-.18,1.25,s*.39,red)
        gem("Ice pearl",.14,.14,.14,s*.64,.36,.86,0,egg.trim)
    end
    gem("Bell",.45,.45,.37,0,-.23,1.37,0,gold)
    gem("Chime",.09,.09,.05,0,-.32,1.54,0,hex("6B350F"))
    gem("Winter cap",1.65,1.19,1.65,0,1.24,0,-.19,red)
    gem("Folded peak",1.21,.57,.77,.48,1.57,0,-.34,scarlet)
    gem("Snow brim",1.94,.42,1.94,0,1.01,0,-.08,snow)
    gem("Pom",.48,.48,.48,1,1.25,.14,0,snow)
end
function Identity.mount(view,egg)
    view:SetAttribute("EggId",egg.id)
    local world=Instance.new("WorldModel")
    world.Name="EggStudio"
    world.Parent=view
    local shell=oval(world,"Shell",V(2.2,3.1,2.2),C(),egg.shell,if egg.id=="harbor" then Enum.Material.Marble elseif egg.id=="rift" then Enum.Material.Metal else Enum.Material.SmoothPlastic)
    Design.decorate(world,shell,egg.id)
    Identity.wrap(world,egg,1)
    local camera=Instance.new("Camera")
    camera.FieldOfView=31
    local target=V(0,if egg.id=="frostbell" then .16 else 0,0)
    camera.CFrame=CFrame.lookAt(target+V(1.65,1.3,7.4),target)
    camera.Parent=view
    view.CurrentCamera=camera
    view.Ambient=hex("D4D8E1")
    view.LightColor=hex("FFF8ED")
    view.LightDirection=V(.48,-.74,-.61)
    return function()
        if view.CurrentCamera==camera then view.CurrentCamera=nil end
        camera:Destroy()
        world:Destroy()
    end
end
return Identity
