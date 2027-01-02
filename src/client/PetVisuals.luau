-- Client-only procedural companions and bounded world-space effects.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local Meshes=require(script.Parent:WaitForChild("PetMeshes"))
local Cinema=require(script.Parent:WaitForChild("HatchCinema"))
local FollowerPolicy=require(script.Parent:WaitForChild("PetFollowerPolicy"))
local Framing=require(script.Parent:WaitForChild("PetPreviewFraming"))
local releaseRibbons=require(script.Parent:WaitForChild("SkillRibbons"))
local sculpt=require(script.Parent:WaitForChild("SkillSculpt"))
local Catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetCatalog"))
local PetNames=Catalog.Pets
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local PI=math.pi
local ball,disc=Enum.PartType.Ball,Enum.PartType.Cylinder
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local ink=hex("10283D")
local commonColors={tidecrab=hex("55C9C1"),ray=hex("C179FF"),nautilus=hex("E6A653"),oracle=hex("DF7DCC"),sproutling=hex("76C979"),lantern=hex("FFD36A"),comet=hex("72ADF7"),gull=hex("E5E9F1")}
commonColors.frostbell=Catalog.Pets.frostbell.color
local palettes={
    Leviathan={hex("17264F"),hex("3F6BCE"),hex("B8F9FF")},
    Jackal={hex("202630"),hex("A1203E"),hex("FF5167")},
    Moth={hex("1F2639"),hex("A659A6"),hex("FFD36A")},
    Hydra={hex("3B535F"),hex("B4CAD6"),hex("A2FFDD")},
    Common={hex("346C92"),hex("6ADACB"),hex("FFF7D9")},
}
local function kind(id)
    local s=string.lower(tostring(id))
    if s:find("gravestar") or s:find("leviathan") then return "Leviathan" end
    if s:find("redline") or s:find("jackal") then return "Jackal" end
    if s:find("cathedral") or s:find("moth") then return "Moth" end
    if s:find("deadchannel") or s:find("dead_channel") or s:find("hydra") then return "Hydra" end
    return "Common"
end
local function part(parent,color,size,cf,shape,material,alpha)
    local p=Instance.new("Part")
    p.Size,p.CFrame,p.Color=size,cf,color
    p.Shape,p.Material=shape or Enum.PartType.Block,material or Enum.Material.SmoothPlastic
    p.Transparency=alpha or 0
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Parent=parent
    return p
end
local function link(p,a,b,color,width,mat)
    local delta=b-a
    local midpoint=(a+b)/2
    local cf=if delta.Magnitude<.01 then CFrame.new(midpoint) else CFrame.lookAt(midpoint,b)
    return part(p,color,V(width,width,math.max(.02,delta.Magnitude)),cf,nil,mat)
end
local function folder(name,parent)
    local f=Instance.new("Folder")
    f.Name=name
    f.Parent=parent
    return f
end
local root=folder("PetPresentation",workspace)
local followers=folder("Followers",root)
local fx=folder("Effects",root)
-- Sculpted mechanical/mythic silhouettes, with rigid segments posed around local joints.
-- Native geometry keeps this build playable offline without published mesh assets.
local function makePet(id,nativeOnly)
    local k=kind(id)
    if not nativeOnly then Meshes.request(id) end
    local sculpted=if nativeOnly then nil else Meshes.create(id)
    if sculpted then return {model=sculpted.model,mesh=sculpted,k=k} end
    local p=palettes[k]
    if k=="Common" and commonColors[id] then p={commonColors[id]:Lerp(ink,.25),commonColors[id],hex("FFF7D9")} end
    local m=Instance.new("Model")
    m.Name=tostring(id)
    m.WorldPivot=CFrame.identity
    local pieces={}
    local joints={}
    local function joint(name,pivot)
        joints[name]=pivot
        return name
    end
    local function add(color,size,cf,shape,mat,tag,alpha)
        local b
        if shape=="wedge" then
            b=Instance.new("WedgePart")
            b.Size,b.CFrame,b.Color=size,cf,color
            b.Material=mat or Enum.Material.SmoothPlastic
            b.Transparency=alpha or 0
            b.Anchored,b.CanCollide,b.CanTouch,b.CanQuery,b.CastShadow=true,false,false,false,true
            b.Parent=m
        else
            b=part(m,color,size,cf,shape,mat,alpha)
            b.CastShadow=(mat~=neon)
        end
        table.insert(pieces,{part=b,cf=cf,tag=tag or "body"})
        return b
    end
    local function orb(color,pos,size,mat,tag)
        return add(color,size,C(pos),ball,mat,tag)
    end
    -- Built-in Sphere SpecialMesh is freely resizable on every axis. A Ball
    -- Part alone may constrain unequal dimensions on native clients. Keep the
    -- full visual dimensions in its noncolliding Block parent for preview fit.
    -- No FileMesh/asset URI or EditableMesh access is needed.
    local function premiumOrb(color,pos,size,mat,tag,rotation)
        if math.abs(size.X-size.Y)<1e-5 and math.abs(size.X-size.Z)<1e-5 then
            return orb(color,pos,size,mat,tag)
        end
        local cf=C(pos)
        local b=add(color,size,if rotation then cf*rotation else cf,Enum.PartType.Block,mat,tag)
        local mesh=Instance.new("SpecialMesh")
        mesh.Name="PremiumSphere"
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Scale=V(1,1,1)
        mesh.Offset=Vector3.zero
        mesh.Parent=b
        return b
    end
    local function wedge(color,pos,size,rotation,mat,tag)
        return add(color,size,C(pos)*rotation,"wedge",mat,tag)
    end
    local function plate(color,pos,size,rotation,tag,mat)
        return add(color,size,C(pos)*rotation,nil,mat or metal,tag)
    end
    local function bar(color,a,b,diameter,tag,mat)
        if (b-a).Magnitude<.01 then return end
        local cf=CFrame.lookAt((a+b)/2,b)*A(0,PI/2,0)
        return add(color,V((b-a).Magnitude,diameter,diameter),cf,disc,mat or metal,tag)
    end
    local black=hex("10131F")
    local silver=hex("B8C1D1")
    local cream=hex("FFF2C6")
    if k=="Leviathan" then
        local count=10
        for i=1,count do
            local a=(i-1)*.37
            local r=1.73
            local pos=V(math.sin(a)*r,1.35+.34*math.sin(a),.70-math.cos(a)*r)
            local d=1.18-(i-1)*.085
            local name=joint("coil"..i,C(pos))
            orb(p[1],pos,V(d,d*.74,d*.94),metal,name)
            -- Navy armor over a slimmer continuous body, bright edges only.
            plate(p[2],pos+V(0,.25*d,0),V(d*.65,d*.20,d*.62),A(0,-a,PI/4),name)
            wedge(black,pos+V(0,.55*d,.03),V(.40*d,.48*d,.62*d),A(0,-a,0),metal,name)
            for _,sign in {-1,1} do
                wedge(p[2],pos+V(sign*.36*d,.14*d,0),V(.32*d,.35*d,.60*d),A(0,-a,sign*PI/2),metal,name)
            end
        end
        local jaw=joint("jaw",C(0,1.31,-1.17))
        orb(black,V(0,1.65,-1.49),V(1.4,.69,1.36),metal)
        plate(p[1],V(0,1.82,-1.49),V(1.1,.38,.88),A(.10,0,0),nil)
        wedge(p[2],V(0,1.91,-1.95),V(.67,.31,.62),A(0,PI,0),metal)
        orb(black,V(0,.95,-1.61),V(1.15,.38,1.23),metal,jaw)
        for _,s in {-1,1} do
            wedge(p[1],V(s*.64,1.83,-1.25),V(.45,.42,.70),A(0,s*.38,s*.44),metal)
            wedge(p[2],V(s*.67,2.05,-.99),V(.24,.82,.51),A(0,s*.15,s*.38),metal)
            plate(p[3],V(s*.48,1.75,-1.98),V(.32,.075,.10),A(0,s*.28,s*.3),nil,neon)
            for i=1,3 do
                wedge(cream,V(s*(.31+i*.045),1.32,-1.64-i*.16),V(.13,.28,.14),A(0,PI,PI),nil)
                wedge(cream,V(s*(.29+i*.04),1.11,-1.58-i*.15),V(.11,.21,.12),A(0,0,0),nil,jaw)
            end
        end
        local star=joint("star",C(0,1.16,-2.18))
        orb(p[3],V(0,1.16,-2.18),V(.42,.42,.42),neon,star)
        plate(p[2],V(0,1.16,-2.18),V(.65,.035,.65),A(0,0,PI/4),star,neon)
        plate(p[3],V(0,1.16,-2.18),V(.035,.68,.60),A(0,PI/4,.4),star,neon)
    elseif k=="Jackal" then
        local body=joint("torso",C(0,1.33,.0))
        orb(black,V(0,1.34,.14),V(.94,.93,1.8),metal,body)
        plate(p[1],V(0,1.50,.05),V(.84,.38,1.31),A(-.15,0,0),body)
        wedge(p[2],V(0,1.74,.40),V(.62,.36,.80),A(0,PI,0),metal,body)
        local skull=joint("skull",C(0,1.73,-.76))
        orb(black,V(0,1.80,-.80),V(.94,.68,.92),metal,skull)
        wedge(p[1],V(0,1.65,-1.33),V(.65,.43,.82),A(0,PI,0),metal,skull)
        plate(black,V(0,1.50,-1.50),V(.44,.20,.5),CFrame.identity,skull)
        for _,s in {-1,1} do
            local ear=joint("ear"..s,C(s*.34,2.03,-.66))
            wedge(black,V(s*.39,2.38,-.61),V(.38,1.05,.40),A(0,-s*.10,-s*.17),metal,ear)
            wedge(p[2],V(s*.39,2.39,-.83),V(.19,.70,.18),A(0,-s*.1,-s*.17),neon,ear)
            plate(p[3],V(s*.35,1.85,-1.18),V(.29,.085,.085),A(0,s*.16,s*.24),skull,neon)
            wedge(silver,V(s*.21,1.43,-1.66),V(.11,.27,.12),A(0,PI,PI),nil,skull)
            for n,z in {-.55,.75} do
                local upper=joint("leg"..s.."_"..n,C(s*.38,1.34,z))
                orb(p[1],V(s*.38,1.33,z),V(.41,.47,.47),metal,upper)
                bar(black,V(s*.38,1.31,z),V(s*.41,.73,z+.12),.24,upper)
                bar(p[2],V(s*.41,.74,z+.12),V(s*.43,.33,z-.11),.19,upper)
                plate(black,V(s*.43,.25,z-.22),V(.36,.23,.60),A(0,s*.05,0),upper)
                plate(p[3],V(s*.43,.26,z-.48),V(.25,.06,.08),CFrame.identity,upper,neon)
            end
        end
        local tail=joint("tail",C(0,1.4,.96))
        bar(black,V(0,1.4,.96),V(.06,1.65,1.63),.24,tail)
        bar(p[1],V(.06,1.65,1.63),V(.15,1.84,2.06),.16,tail)
        wedge(p[3],V(.15,1.84,2.03),V(.17,.22,.46),A(-.35,0,0),neon,tail)
    elseif k=="Moth" then
        orb(black,V(0,1.45,.22),V(.77,1.03,1.65),metal)
        orb(p[1],V(0,1.80,-.61),V(.72,.62,.68),metal)
        plate(p[3],V(0,1.56,-.65),V(.47,.55,.25),A(0,0,PI/4),"star",neon)
        local glass={hex("D9874B"),hex("C14480"),hex("6170C7"),hex("40A8A3")}
        for _,s in {-1,1} do
            local wing=joint("wing"..s,C(s*.34,1.54,.04))
            for row=1,2 do
                local z=if row==1 then -.26 else .73
                for j=1,4 do
                    local x=s*(.64+j*.45)
                    local cf=A(0,s*(.15+j*.05),s*.13)
                    local w=.61
                    local d=if row==1 then 1.47-j*.15 else 1.04-j*.12
                    plate(black,V(x,1.61+j*.045,z),V(w,.15,d),cf,wing)
                    plate(glass[(j+row-2)%4+1],V(x,1.696+j*.045,z),V(w*.78,.055,d*.82),cf,wing,Enum.Material.Glass)
                    plate(p[3],V(x,1.73+j*.045,z+d*.27),V(w*.70,.035,.055),cf,wing,neon)
                end
            end
            wedge(black,V(s*2.80,1.87,-.18),V(.86,.17,.76),A(0,s*.16,s*.35),metal,wing)
            bar(p[3],V(s*.12,1.98,-.78),V(s*.47,2.35,-1.10),.07,nil)
            orb(p[3],V(s*.47,2.35,-1.10),V(.14,.14,.14),neon)
        end
    elseif k=="Hydra" then
        orb(black,V(0,1.15,.30),V(1.62,.91,1.46),metal)
        plate(p[2],V(0,1.42,.30),V(1.31,.31,1.04),A(0,PI/4,0),nil)
        plate(p[3],V(0,1.30,-.45),V(.46,.46,.08),A(0,0,PI/4),"star",neon)
        for i=-1,1 do
            local x=i*.89
            local y=2.12-math.abs(i)*.3
            local name=joint("head"..i,C(x,y,-.84))
            local neckA=V(i*.38,1.55,.1)
            local neckB=V(x*.76,1.77,-.35)
            local neckC=V(x,y,-.63)
            bar(black,neckA,neckB,.19,nil)
            bar(p[2],neckB,neckC,.18,name)
            orb(p[1],neckB,V(.25,.25,.25),metal)
            plate(p[2],V(x,y,-.86),V(.76,.54,.83),A(0,-i*.15,0),name)
            wedge(black,V(x,y+.23,-.85),V(.56,.31,.68),A(0,PI,0),metal,name)
            plate(black,V(x,y,-1.30),V(.57,.30,.11),A(0,-i*.15,0),name)
            plate(p[3],V(x,y+.04,-1.38),V(.42,.075,.055),A(0,-i*.15,0),name,neon)
            for _,s in {-1,1} do
                wedge(p[1],V(x+s*.41,y,-.89),V(.27,.32,.53),A(0,s*.16,s*.4),metal,name)
            end
            plate(p[3],V(x,y-.31,-.97),V(.38,.06,.31),CFrame.identity,name,neon)
        end
        for _,s in {-1,1} do
            wedge(p[2],V(s*.70,1.02,.47),V(.38,.36,.65),A(0,s*.65,s*.22),metal)
        end
    elseif id=="tidecrab" then
        orb(p[1],V(0,.72,.1),V(1.45,.70,1.12))
        orb(p[2],V(0,.96,.08),V(1.30,.49,.98))
        for _,s in {-1,1} do
            local tag=joint("wing"..s,C(s*.60,.70,-.08))
            orb(p[2],V(s*.93,.76,-.39),V(.63,.50,.56),nil,tag)
            wedge(p[3],V(s*1.03,.88,-.64),V(.22,.36,.35),A(0,0,s*.35),nil,tag)
            orb(black,V(s*.31,1.19,-.36),V(.19,.27,.18))
            orb(cream,V(s*.31,1.25,-.44),V(.065,.065,.035))
            for j=1,3 do
                wedge(p[1],V(s*.83,.26,.23+j*.20-.4),V(.60,.28,.26),A(0,s*.35,s*.19),metal)
            end
        end
    elseif id=="ray" then
        orb(p[1],V(0,1.18,0),V(.92,.48,1.4))
        orb(p[2],V(0,1.34,-.28),V(.85,.28,.81))
        for _,s in {-1,1} do
            local tag=joint("wing"..s,C(s*.32,1.2,0))
            wedge(p[2],V(s*.88,1.19,.10),V(1.36,.22,1.25),A(0,s*.65,s*.13),nil,tag)
            wedge(p[3],V(s*1.29,1.20,.29),V(.67,.12,.52),A(0,s*.4,s*.13),neon,tag)
            orb(black,V(s*.24,1.42,-.54),V(.14,.12,.12))
        end
        local tag=joint("tail",C(0,1.18,.63))
        wedge(p[2],V(0,1.14,1.03),V(.19,.18,1.04),A(.12,0,0),nil,tag)
        orb(p[3],V(0,1.14,1.47),V(.20,.16,.22),neon,tag)
    elseif id=="frostbell" then
        -- One native puffin rig for portraits, the plinth, hatches and followers.
        -- Its plumage is independent of the rarity colour and viewport backdrop.
        local navy,down,snow=commonColors.frostbell,hex("FFF1CE"),hex("FFF9F1")
        local berry,ice,gold,amber=hex("C51E42"),hex("8DE7FA"),hex("FFC049"),hex("EA7631")
        local head=joint("puffin",C(0,1.28,-.04))
        premiumOrb(navy,V(0,.812,.04),V(1.092,1.195,.989)).Name="FrostbellCoat"
        premiumOrb(down,V(0,.773,-.297),V(.856,.974,.389)).Name="FrostbellBelly"
        premiumOrb(navy,V(0,.565,.466),V(.52,.258,.58),nil,nil,A(-.24,0,0)).Name="FrostbellTail"
        premiumOrb(navy,V(0,1.638,-.045),V(1.32,1.075,1.176),nil,head).Name="FrostbellHead"
        for _,s in {-1,1} do
            premiumOrb(down,V(s*.235,1.57,-.469),V(.616,.708,.39),nil,head,A(0,-s*.16,-s*.14)).Name="FrostbellFace"
            premiumOrb(black,V(s*.273,1.632,-.65),V(.169,.216,.114),nil,head).Name="FrostbellEye"
            orb(snow,V(s*.273-.02,1.68,-.699),V(.064,.064,.064),neon,head).Name="FrostbellCatchlight"
            premiumOrb(hex("FF9970"),V(s*.399,1.51,-.628),V(.129,.054,.046),nil,head).Name="FrostbellCheek"
            -- The feather tips and their pale edging travel with the shoulder.
            local wing=joint("flipper"..s,C(s*.453,1.079,.015))
            local tilt=A(0,0,-s*.55)
            premiumOrb(navy,V(s*.745,.90,.028),V(.784,.371,.353),nil,wing,tilt).Name="FrostbellWing"
            premiumOrb(hex("365488"),V(s*1.03,.731,.066),V(.464,.221,.275),nil,wing,tilt).Name="FrostbellPrimary"
            premiumOrb(ice,V(s*.858,.806,-.116),V(.328,.075,.062),nil,wing,tilt).Name="FrostbellWingEdge"
            local foot=joint("paddle"..s,C(s*.239,.386,.013))
            premiumOrb(amber,V(s*.248,.249,-.066),V(.316,.25,.37),nil,foot).Name="FrostbellAnkle"
            premiumOrb(gold,V(s*.277,.17,-.211),V(.425,.171,.532),nil,foot,A(0,-s*.14,0)).Name="FrostbellFoot"
        end
        premiumOrb(amber,V(0,1.488,-.713),V(.43,.346,.406),nil,head).Name="FrostbellBillBase"
        premiumOrb(gold,V(0,1.494,-.842),V(.371,.248,.334),nil,head,A(-.16,0,0)).Name="FrostbellBill"
        premiumOrb(hex("A64425"),V(0,1.44,-.979),V(.223,.044,.064),nil,head).Name="FrostbellSmile"
        premiumOrb(berry,V(0,2.114,-.026),V(1.291,.714,1.127),nil,head).Name="FrostbellCap"
        premiumOrb(snow,V(0,1.973,-.037),V(1.412,.245,1.271),nil,head).Name="FrostbellBrim"
        orb(snow,V(.085,2.515,-.018),V(.339,.339,.339),nil,head).Name="FrostbellPom"
        -- Short V-shaped stitches follow the cap's curve.
        for i=-1,1 do
            local a=i*.52
            for _,s in {-1,1} do
                local x,z=.632*math.sin(a)+s*.035*math.cos(a),-.026-.544*math.cos(a)+s*.035*math.sin(a)
                premiumOrb(if i==0 then snow else ice,V(x,2.217,z),V(.044,.161,.052),nil,head,
                    A(0,-a,0)*A(.42,0,-s*.53)).Name="FrostbellStitch"
            end
        end
        premiumOrb(berry,V(0,1.222,-.007),V(1.22,.344,1.13)).Name="FrostbellScarf"
        local scarf=joint("muffler",C(.374,1.212,-.363))
        premiumOrb(berry,V(.426,1.01,-.387),V(.225,.569,.16),nil,scarf,A(0,0,.23)).Name="FrostbellFringe"
        premiumOrb(ice,V(.464,.85,-.408),V(.221,.07,.145),nil,scarf,A(0,0,.23)).Name="FrostbellStripe"
        local bell=joint("chime",C(0,1.233,-.551))
        premiumOrb(hex("C57D29"),V(0,1.171,-.559),V(.102,.169,.099),metal,bell).Name="FrostbellLoop"
        orb(gold,V(0,1.043,-.585),V(.226,.226,.226),metal,bell).Name="FrostbellBell"
        add(hex("FFE491"),V(.037,.239,.239),C(0,1.0175,-.585)*A(0,0,PI/2),disc,metal,bell).Name="FrostbellBand"
        orb(black,V(0,.973,-.672),V(.048,.048,.048),nil,bell).Name="FrostbellClapper"
    elseif id=="nautilus" then
        -- Original sculpt-inspired native tier, no EditableMesh dependency.
        -- Curved spiral ribs use connected finite rods; the six curled arms share
        -- their own joint with their tip and never manufacture Instances per frame.
        local bronze,gold,teal,light=hex("BB762E"),hex("FFE3A0"),hex("28444A"),hex("88F8E9")
        local shell=premiumOrb(bronze,V(0,1.17,.12),V(1.22,1.48,1.42),metal)
        shell.Name="NautilusShell"
        -- Two-sided gold logarithmic spiral. Surface points follow the ellipsoid.
        for _,side in {-1,1} do
            local last
            for j=0,7 do
                local t=j/7; local a=-.6+PI*2*1.10*t
                local r=.08+.83*t^1.30
                local x=side*(.61*math.sqrt(1-r*r)+.028)
                local q=V(x,1.17+.74*r*math.sin(a),.12-.71*r*math.cos(a))
                if last then
                    local d=(q-last).Unit*.022
                    local rod=bar(gold,last-d,q+d,.070,nil,metal)
                    rod.Name="NautilusSpiral"
                end
                if j==0 then premiumOrb(light,q,V(.075,.15,.15),neon).Name="NautilusSpiralCore" end
                last=q
            end
        end
        for _,side in {-1,1} do
            wedge(gold,V(side*.37,1.91,.07),V(.18,.40,.24),A(0,0,-side*.18)*A(0,side*PI/2,0),metal).Name="NautilusCrown"
        end
        wedge(gold,V(0,2.03,.10),V(.19,.50,.25),A(0,PI/2,0),metal).Name="NautilusCrown"
        premiumOrb(cream,V(.105,2.265,.10),V(.12,.12,.12),neon)
        premiumOrb(gold,V(0,.83,-.54),V(1.03,.89,.23),metal).Name="NautilusLip"
        premiumOrb(teal,V(0,.75,-.67),V(.87,.64,.54),metal).Name="NautilusFace"
        for _,side in {-1,1} do
            premiumOrb(light,V(side*.23,.82,-.923),V(.22,.23,.10),neon).Name="NautilusEye"
            premiumOrb(black,V(side*.23,.82,-.97),V(.09,.15,.043)).Name="NautilusPupil"
            for j=1,3 do
                local x=side*(.08+j*.09)
                local tag=joint("tendril"..side.."_"..j,C(x,.60,-.72))
                local a,b,d=V(x,.59,-.76),V(x+side*.058,.32,-.99),V(x+side*.13,.32+j*.032,-1.16)
                local color=if j==2 then gold else teal
                bar(color,a,b,.17,tag,metal).Name="NautilusTendril"
                -- Rounded curved elbow joins the bent second section without a floating bead.
                bar(color,b,d,.13,tag,metal).Name="NautilusTendrilTip"
                if j==2 then premiumOrb(light,d,V(.105,.105,.105),neon,tag).Name="NautilusTendrilGlow" end
            end
        end
    elseif id=="oracle" then
        -- Dark relic, one glowing eye, asymmetric orbit glints and articulated fins.
        local shell,plateColor,brass,pink=hex("382747"),hex("AF458B"),hex("B99268"),hex("FF80DB")
        premiumOrb(shell,V(0,1.31,.04),V(.92,1.55,.70),metal).Name="OracleShell"
        premiumOrb(brass,V(0,1.49,-.28),V(.87,.64,.18),metal).Name="OracleEyeRim"
        premiumOrb(black,V(0,1.49,-.36),V(.77,.50,.14),metal)
        premiumOrb(cream,V(0,1.49,-.44),V(.64,.37,.14),neon).Name="OracleEye"
        premiumOrb(pink,V(0,1.49,-.505),V(.30,.31,.09),neon)
        premiumOrb(black,V(0,1.49,-.555),V(.10,.24,.055)).Name="OraclePupil"
        for _,side in {-1,1} do
            wedge(plateColor,V(side*.27,1.93,.01),V(.18,.52,.30),A(0,0,-side*.22)*A(0,side*PI/2,0),metal).Name="OracleCrest"
            local tag=joint("oracleFin"..side,C(side*.34,1.40,.04))
            wedge(shell,V(side*.67,1.64,.08),V(.27,1.14,.85),A(0,0,-side*.27)*A(0,side*PI/2,0),metal,tag).Name="OracleFin"
            wedge(plateColor,V(side*.72,1.60,-.055),V(.13,.88,.65),A(0,0,-side*.27)*A(0,side*PI/2,0),metal,tag).Name="OracleFinPanel"
            bar(brass,V(side*.43,1.46,-.13),V(side*.91,2.04,-.12),.075,tag,metal).Name="OracleFinEdge"
            wedge(plateColor,V(side*.61,.98,.08),V(.20,.56,.30),A(0,0,side*.32)*A(0,-side*PI/2,0),metal,tag)
        end
        local halo=joint("oracleHalo",C(0,1.38,.32))
        for j=0,7 do
            local a=j*PI/4+.07
            local b=a+PI/4-.14
            local start=V(.95*math.cos(a),1.38+.98*math.sin(a),.32)
            local finish=V(.95*math.cos(b),1.38+.98*math.sin(b),.32)
            bar(brass,start,finish,.060,halo,metal).Name="OracleHaloArc"
        end
        for j=0,3 do
            local a=j*PI/2+PI/4
            local q=V(.99*math.cos(a),1.38+1.01*math.sin(a),.29)
            plate(pink,q,V(.12,.12,.10),A(0,0,a+PI/4),halo,neon).Name="OracleHaloGlint"
        end
        local tail=joint("oracleTail",C(0,.76,.05))
        premiumOrb(shell,V(0,.66,.04),V(.36,.42,.33),metal,tail)
        wedge(plateColor,V(0,.43,.08),V(.27,.45,.22),A(0,PI/4,PI),metal,tail).Name="OraclePendant"
        premiumOrb(pink,V(0,.25,.09),V(.13,.16,.13),neon,tail)
    else
        -- Rounder, friendlier collection silhouettes provide contrast to the mythic rigs.
        orb(p[1],V(0,.80,.12),V(1.38,.98,1.42))
        orb(p[2],V(0,1.62,-.39),V(1.03,.97,.89))
        orb(cream,V(0,1.46,-.83),V(.58,.29,.53))
        for _,s in {-1,1} do
            orb(black,V(s*.26,1.75,-.73),V(.15,.18,.12))
            orb(cream,V(s*.26-.03,1.79,-.79),V(.05,.05,.03))
            local wing=joint("wing"..s,C(s*.44,.92,.06))
            orb(p[2],V(s*.63,.88,.12),V(.36,.54,.93),nil,wing)
        end
        if id=="sproutling" then
            for _,s in {-1,1} do
                wedge(p[2],V(s*.2,2.20,-.39),V(.25,.53,.32),A(0,0,-s*.35),nil)
            end
        elseif id=="lantern" then
            plate(black,V(0,.78,.63),V(.56,.67,.45),CFrame.identity)
            orb(p[3],V(0,.82,.87),V(.42,.49,.32),neon,"star")
        elseif id=="comet" then
            local name=joint("tail",C(0,1.01,.74))
            wedge(p[3],V(0,1.13,1.05),V(.32,.49,.78),A(-.35,0,0),neon,name)
        elseif id=="gull" then
            for _,s in {-1,1} do
                local name="wing"..s
                wedge(p[2],V(s*.83,1.08,.04),V(.93,.19,.74),A(0,0,s*.18),nil,name)
            end
        end
    end
    return {model=m,parts=pieces,joints=joints,k=k,premium=if id=="oracle" or id=="nautilus" or id=="frostbell" then id else nil}
end
local HOLD,WINDUP,STRIKE=.44,.9,1.35
local function pose(pet,cf,t,moving,action,gait,framesOnly)
    if pet.mesh then return Meshes.pose(pet.mesh,cf,t,moving,action,gait,framesOnly~=nil) end
    local k=pet.k
    local amplitude=if k=="Leviathan" then .18 elseif k=="Moth" then .30 elseif k=="Jackal" then .035 else .12
    local base=cf*C(0,amplitude*math.sin(t*(k=="Jackal" and 8 or 2.6)),0)
    -- Procedural companions also anticipate, strike and settle if a sculpt
    -- hasn't loaded. Keep the follower spring and gameplay position intact.
    if action and action[1]=="Skill" and not player:GetAttribute("LowFX") then
        local charge=math.min(1,action[2]/HOLD)
        local release=math.max(0,(action[2]-HOLD)/(1-HOLD))
        local lean=charge*math.max(0,1-release*5)
        local strike=math.sin(PI*release)*(1-release)^2*2.4
        if k=="Jackal" then
            base=base*C(0,-.2*lean+.55*strike,.38*lean-1.9*strike)*A(-.18*lean+.21*strike,0,0)
        elseif k=="Moth" then
            base=base*C(0,.6*lean+1.35*strike,-.6*strike)*A(.23*lean-.38*strike,0,0)
        elseif k=="Hydra" then
            base=base*C(0,.3*lean,-.8*strike)*A(.18*lean-.45*strike,.3*strike*math.sin(release*PI*5),0)
        elseif k=="Leviathan" then
            base=base*C(0,.5*lean+.85*strike,-strike)*A(.16*lean-.34*strike,0,.6*strike)
        else
            base=base*C(0,.7*strike,.18*lean-.75*strike)*A(.24*lean-.42*strike,0,.21*strike)
        end
    end
    if k=="Jackal" and moving then
        base=base*C(0,.06*math.abs(math.sin(t*8)),0)*A(.04*math.cos(t*8),0,0)
    end
    -- Arc-shaped skill/hatch posture with bounded, reversible motion. Idle previews
    -- and remote LOD use the same geometry. No reward/timing authority is changed.
    local burst,hold=0,0
    if pet.premium and action then
        local u=math.clamp(action[2],0,1)
        if action[1]=="Skill" then
            hold=math.clamp(u/.28,0,1)*(1-math.clamp((u-.44)/.12,0,1))
            burst=math.max(0,1-math.abs(u-.61)/.23)
        elseif action[1]=="Hatch" then burst=math.sin(u*PI) end
        base=base*C(0,.10*burst-.035*hold,0)*A(.10*burst-.07*hold,0,0)
    end
    local transforms={}
    for name,pivot in pet.joints do
        local delta=CFrame.identity
        if name=="puffin" then
            delta=A(.046*math.sin(t*3.5)-.14*hold+.15*burst,.15*math.sin(t*1.6)-.10,.095*math.sin(t*2.3))
        elseif name:sub(1,7)=="flipper" then
            local s=tonumber(name:sub(8)) or 1
            local beat=if moving then .69*math.sin(t*12.8) else .163*math.sin(t*3.3)
            local fold=if moving then .37 else -.33
            local lift=fold+beat-.23*hold
            delta=A(0,s*(.13+.08*math.cos(t*3.3)),s*(lift+(1.15-lift)*burst))
        elseif name:sub(1,6)=="paddle" then
            local s=tonumber(name:sub(7)) or 1
            delta=A((if moving then .55 else .086)*s*math.sin(t*8.7)-.44*burst,0,s*.07)
        elseif name=="chime" then
            delta=A(.095*math.sin(t*4.1)+.37*burst,0,.26*math.sin(t*4.8-.5))
        elseif name=="muffler" then
            delta=A(.04*math.sin(t*4.6),0,.12*math.sin(t*3.1)+.38*burst)
        elseif name=="oracleHalo" then
            delta=A(0,0,t*.95+burst*.30)
        elseif name:sub(1,9)=="oracleFin" then
            local side=tonumber(name:sub(10)) or 1
            delta=A(side*.025*math.sin(t*2.5),side*(.12+.15*math.sin(t*2.8)+.25*hold-.37*burst),side*(.09+.22*math.sin(t*2.8-.2)+.17*hold-.20*burst))
        elseif name=="oracleTail" then
            delta=A(.13*math.sin(t*3-.6)+.18*hold-.18*burst,0,.14*math.sin(t*2.5-.7))
        elseif name:sub(1,7)=="tendril" then
            local side,j=name:match("^tendril(-?%d+)_(%d+)$")
            side,j=tonumber(side) or 1,tonumber(j) or 1
            local q=t*(if moving then 5.2 else 2.5)-j*.69+side*.16
            delta=A((if moving then .17 else .10)*math.sin(q)+.23*hold-.20*burst,side*(.08+.10*math.sin(q-.4)-.16*hold+.25*burst),side*.08*math.sin(q+.3))
        elseif name:sub(1,4)=="coil" then
            local i=tonumber(name:sub(5)) or 1
            delta=C(.06*math.sin(t*2.6-i*.49),.12*math.sin(t*2.2-i*.46),.035*math.cos(t*3-i*.5))*A(.04*math.sin(t*2-i),.09*math.sin(t*2-i*.6),.08*math.cos(t*2-i*.4))
        elseif name:sub(1,4)=="wing" then
            local side=tonumber(name:sub(5)) or 1
            delta=A(0,side*.05,side*(.19+.53*math.sin(t*(k=="Moth" and 5.3 or 4))))
        elseif name:sub(1,4)=="head" then
            local i=tonumber(name:sub(5)) or 0
            delta=C(.04*math.sin(t*3-i),.10*math.cos(t*2.7-i),0)*A(.10*math.cos(t*2.8-i),.23*math.sin(t*2-i),.10*math.sin(t*2.2-i))
        elseif name:sub(1,3)=="leg" then
            local s,n=name:match("^leg(-?%d+)_(%d+)$")
            local phase=(tonumber(s) or 1)*(tonumber(n) or 1)*PI/2
            delta=A((moving and .49 or .045)*math.sin(t*9+phase),0,0)
        elseif name=="torso" then
            delta=A(.028*math.sin(t*4),0,0)
        elseif name=="skull" then
            delta=A(.05*math.sin(t*5),.07*math.sin(t*2),0)
        elseif name:sub(1,3)=="ear" then
            delta=A(.07*math.sin(t*3.9),0,.04*math.sin(t*5.6))
        elseif name=="jaw" then
            delta=A(.07+.10*math.sin(t*3),0,0)
        elseif name=="tail" then
            delta=A(.13*math.cos(t*5),.44*math.sin(t*4.5),0)
        elseif name=="star" then
            delta=A(t*.6,t*1.15,t*.51)
        end
        transforms[name]=pivot*delta*pivot:Inverse()
    end
    for i,entry in ipairs(pet.parts) do
        local j=transforms[entry.tag] or CFrame.identity
        local frame=base*j*entry.cf
        if framesOnly then framesOnly[i]=frame else entry.part.CFrame=frame end
    end
    return framesOnly
end
local function previewCamera(kindName)
    if kindName=="Moth" then return V(5.0,4.5,-7.1),V(0,1.5,0),36 end
    if kindName=="Leviathan" then return V(4.8,3.6,-6),V(.6,1.35,0),34 end
    if kindName=="Jackal" then return V(5.6,3.6,-4.8),V(0,1.3,0),36 end
    if kindName=="Hydra" then return V(4.6,3.8,-6.4),V(0,1.5,0),34 end
    return V(3.5,2.9,-4.4),V(0,1.1,0),35
end

local follow={}
local clearOwner=function(_) end
local visuals={}
local function previewPoints(pet,right,up,back,animated)
    local out={}
    local function collect()
        for _,p in ipairs(pet.model:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.98 then
                local half=p.Size*.5
                for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
                    local v=(p.CFrame*C(half.X*x,half.Y*y,half.Z*z)).Position
                    table.insert(out,V(v:Dot(right),v:Dot(up),v:Dot(back)))
                end end end
            end
        end
    end
    -- Once per mounted model, not per frame. Capture four idle/yaw extremes for
    -- animated hero portraits, and only the actual still pose for browse cards.
    if animated then
        -- Native premium halo/tendril cycles run independently. Capture a
        -- longer set once, with margin; no camera updates in RenderStepped.
        local duration=pet.mesh and pet.mesh.kit and pet.mesh.kit.clips.Idle[1] or (if pet.premium then 8 else 2.4)
        local samples=if pet.premium then 16 else 4
        for i=0,samples-1 do
            pose(pet,A(0,if i%2==0 then -.2 else .2,0),duration*i/samples,false)
            collect()
        end
    end
    pose(pet,CFrame.identity,.4,false)
    collect()
    return out
end
-- Each native/mesh model is an owned clone; never tint a shared mesh cache.
-- Slime preserves dark outlines, bright eyes/highlights, and species silhouette.
local slimeTint=hex("92FF44")
local function coatSlime(model,variant)
    if variant~="slime" then return end
    for _,piece in ipairs(model:GetDescendants()) do
        if not piece:IsA("BasePart") then continue end
        local c=piece.Color
        local value=math.max(c.R,c.G,c.B)
        if value<.19 or math.min(c.R,c.G,c.B)>.92 then continue end
        piece.Color=c:Lerp(Color3.new(slimeTint.R*value,slimeTint.G*value,slimeTint.B*value),.68)
    end
end
function visuals.mountPreview(viewport,id,animated,aspectHint,variant)
    local world=Instance.new("WorldModel")
    world.Name="PetPreviewWorld"
    world.Parent=viewport
    local pet=makePet(id)
    pet.model.Parent=world
    local cam=Instance.new("Camera")
    cam.Name="PetPreviewCamera"
    local eye,target,fov=previewCamera(pet.k)
    local back=(eye-target).Unit
    local right=V(0,1,0):Cross(back).Unit
    local up=back:Cross(right)
    -- Brighter cool ambient exposes dark sculpted faces. Warm near-white key
    -- comes from the viewer's upper-left, not behind the visible face.
    local dark=pet.k=="Leviathan" or pet.k=="Jackal" or pet.k=="Moth"
    viewport.Ambient=if dark then Color3.fromRGB(207,218,231) else Color3.fromRGB(180,195,211)
    viewport.LightColor=Color3.fromRGB(255,241,218)
    viewport.LightDirection=(back*.84+up*.43-right*.32).Unit
    cam.FieldOfView=fov
    cam.Parent=viewport
    viewport.CurrentCamera=cam
    local connection,ancestry,sizeConnection
    local done=false
    local points={}
    local lastAspect=nil
    local function reframe(force)
        if done then return end
        local size=viewport.AbsoluteSize
        local offsets=viewport.Size
        local fallback=if offsets then Framing.aspect(offsets.X.Offset,offsets.Y.Offset,aspectHint) else (aspectHint or 1)
        local aspect=Framing.aspect(size.X,size.Y,fallback)
        if not force and lastAspect and math.abs(aspect-lastAspect)<.015 then return end
        lastAspect=aspect
        if #points==0 then cam.CFrame=CFrame.lookAt(eye,target); return end
        local fit=Framing.fit(points,aspect,fov,if animated then (if pet.premium then .82 else .90) else .94)
        local center=right*fit.x+up*fit.y+back*fit.z
        cam.CFrame=CFrame.lookAt(center+back*fit.distance,center)
    end
    local function prepare()
        coatSlime(pet.model,variant)
        points=previewPoints(pet,right,up,back,animated)
        reframe(true)
    end
    prepare()
    sizeConnection=viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() reframe(false) end)
    local function cleanup()
        if done then return end
        done=true
        if connection then connection:Disconnect() end
        if ancestry then ancestry:Disconnect() end
        if sizeConnection then sizeConnection:Disconnect() end
        if viewport.CurrentCamera==cam then viewport.CurrentCamera=nil end
        world:Destroy(); cam:Destroy()
    end
    -- Cards open with the native model and upgrade when the sculpted one has loaded.
    if not pet.mesh and (pet.k~="Common" or id=="sproutling" or id=="lantern" or id=="comet" or id=="gull" or id=="oracle" or id=="nautilus") then
        task.spawn(function()
            for _=1,80 do
                task.wait(.25)
                if done or pet.mesh then return end
                if Meshes.get(id) then
                    pet.model:Destroy()
                    pet=makePet(id)
                    pet.model.Parent=world
                    prepare()
                    return
                end
            end
        end)
    end
    ancestry=viewport.AncestryChanged:Connect(function(_,parent) if not parent then cleanup() end end)
    if animated then
        local start=os.clock()
        connection=Run.RenderStepped:Connect(function()
            if not viewport.Parent then cleanup(); return end
            local t=os.clock()-start
            pose(pet,A(0,math.sin(t*.8)*.2,0),t,false)
        end)
    end
    return cleanup
end
-- Editions decorate rather than recolor the original pet silhouette. Three facet counts
-- identify tiers even without color vision; split event glints stay distinct from them.
local tierPaint={
    Gold={hex("FFD36A")},
    Diamond={hex("8FF1FF"),hex("C6FAFF")},
    Prismatic={hex("FFC0F1"),hex("88ECCA"),hex("B4B1FF")},
}
local eventPaint={
    crimson=hex("FF768C"),slime=hex("83EDAE"),meteor=hex("FFC889"),
    celestial=hex("B8B8FF"),solar=hex("FFD97D"),eclipse=hex("C6D2FF"),
}
local layoutDirty=true
local function destroySlot(x)
    if x.pet then x.pet.model:Destroy(); x.pet=nil end
    x.last=nil; x.hiddenAt=nil; x.marks=nil; x.badge=nil; x.badgeAnchor=nil
end
local function addEdition(x,isLocal)
    local model=x.pet.model
    model.Name=string.format("Slot%d_%s_%s_%s",x.index,x.id,x.desc.tier,x.desc.variant)
    local marks={}
    coatSlime(model,x.desc.variant)
    -- Extra geometry for the local owned slime edition only; peers keep low-cost
    -- tint/glints and the existing badge. Static reduced-effects pose.
    if isLocal and x.desc.variant=="slime" then
        local function gel(name,size,offset,color,alpha,drift)
            local drop=part(model,hex(color),V(1,1,1),CFrame.identity,nil,Enum.Material.SmoothPlastic,alpha)
            drop.Name=name
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Scale=size
            mesh.Parent=drop
            table.insert(marks,{part=drop,offset=offset,gel=true,drift=drift})
        end
        gel("JellyCrown",V(1.44,.55,1.19),V(0,2.34,-.03),"89F338",.24)
        for _,side in {-1,1} do
            gel("JellyDrip",V(.24,.55,.26),V(.48*side,2.15,-.37),"78E72C",.16,.09)
            gel("JellyPearl",V(.14,.14,.14),V(.46*side,2.54,-.27),"F3FFC5",.04,.06)
        end
    end
    local shades=tierPaint[x.desc.tier]
    if shades then
        for i,color in ipairs(shades) do
            local shard=part(model,color,V(.24,.28,.24),CFrame.identity,nil,metal)
            shard.Name="TierFacet"
            table.insert(marks,{part=shard,offset=V((i-(#shades+1)/2)*.36,2.7,.68),facet=true})
        end
    end
    local color=eventPaint[x.desc.variant]
    if color then
        for _,sign in ipairs({-1,1}) do
            local glint=part(model,color,V(.24,.24,.24),CFrame.identity,ball,neon)
            glint.Name="EventGlint"
            table.insert(marks,{part=glint,offset=V(sign*.83,2.5,.7)})
        end
    end
    x.marks=marks; x.badge=nil; x.badgeAnchor=nil
    if shades or color then
        local anchor=part(model,ink,V(.05,.05,.05),CFrame.identity,nil,nil,1)
        anchor.Name="EditionBadgeAnchor"
        local badge=Instance.new("BillboardGui")
        badge.Name="CompanionEdition"; badge.Size=UDim2.fromOffset(156,20)
        badge.StudsOffset=V(0,.24,0); badge.MaxDistance=31; badge.AlwaysOnTop=false
        badge.Parent=anchor
        local label=Instance.new("TextLabel")
        label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1
        local tier=if shades then x.desc.tier:upper() else ""
        local variant=if color then x.desc.variant:upper() else ""
        label.Text=tier..(if #tier>0 and #variant>0 then "  /  " else "")..variant
        label.TextSize=12; label.Font=Enum.Font.FredokaOne
        label.TextColor3=color or shades[1]
        label.TextStrokeTransparency=.12; label.TextStrokeColor3=Color3.fromHex("291B24")
        label.Parent=badge
        x.badge=badge; x.badgeAnchor=anchor
    end
end
local function buildSlot(x,allowMesh,isLocal)
    destroySlot(x)
    x.pet=makePet(x.id,not allowMesh)
    addEdition(x,isLocal)
    x.sync=-math.huge
end
local function markPose(x,cf,t,reduced,isLocal,distance)
    for i,mark in ipairs(x.marks or {}) do
        if mark.gel then
            local dy=if reduced then 0 else (mark.drift or 0)*math.sin(t*3.2+i*1.7)
            mark.part.CFrame=cf*C(mark.offset+V(0,dy,0))
            continue
        end
        local float=if reduced then 0 else .07*math.sin(t*1.8+x.index*.9+i)
        mark.part.CFrame=cf*C(mark.offset+V(0,float,0))*A(0,if reduced then PI/4 else t*.65+i*.7,if mark.facet then PI*.25 else 0)
    end
    if x.badgeAnchor then
        x.badgeAnchor.CFrame=cf*C(0,3.01,.7)
        x.badge.Enabled=isLocal or distance<27
    end
end
local function refreshSlots(plr,state)
    local raw=plr:GetAttribute("EquippedPetSlots")
    local slots=FollowerPolicy.decode(raw,state.legacy,PetNames,function(str) return Http:JSONDecode(str) end)
    local old=state.slots
    local changed=not FollowerPolicy.same(old[1] and old[1].desc,slots[1])
    if not old[1] and not slots[1] then changed=false end
    if changed then
        clearOwner(plr)
        for _,x in ipairs(old) do x.action=nil end
    end
    local used,new={},{}
    for i,desc in ipairs(slots) do
        -- Match positions first, then a displaced owned copy; duplicates remain distinct.
        local index
        if old[i] and not used[i] and FollowerPolicy.same(old[i].desc,desc) then index=i
        else
            for j,x in ipairs(old) do
                if not used[j] and FollowerPolicy.same(x.desc,desc) then index=j; break end
            end
        end
        local x
        if index then
            used[index]=true; x=old[index]
            if index~=i then x.action=nil end
        else x={id=desc.species,last=nil,sync=-math.huge} end
        x.index=i; x.desc=desc
        if x.pet then x.pet.model.Name=string.format("Slot%d_%s_%s_%s",i,x.id,desc.tier,desc.variant) end
        new[i]=x
    end
    for i,x in ipairs(old) do if not used[i] then destroySlot(x) end end
    state.slots=new
    layoutDirty=true
end
function visuals.cleanup(plr)
    clearOwner(plr)
    local state=follow[plr]
    if not state then return end
    if state.connection then state.connection:Disconnect() end
    for _,x in ipairs(state.slots) do destroySlot(x) end
    follow[plr]=nil
    layoutDirty=true
end
function visuals.follow(plr,id,reduced)
    -- Keep watching even when there is no primary. Same-species additions/fusions and
    -- clearing secondary slots do not change the legacy EquippedPet attribute.
    local state=follow[plr]
    if not state then
        state={slots={},count=0,meshAllowed={}}
        follow[plr]=state
        state.connection=plr:GetAttributeChangedSignal("EquippedPetSlots"):Connect(function()
            if follow[plr]==state then refreshSlots(plr,state) end
        end)
    end
    state.legacy=id; state.reduced=reduced
    refreshSlots(plr,state)
end
Players.PlayerRemoving:Connect(visuals.cleanup)
-- Gallery reads the same validated replicated loadout as followers, without
-- mutating their LOD, animation or skill state.
function visuals.primary(plr)
    local slots=FollowerPolicy.decode(plr:GetAttribute("EquippedPetSlots"),plr:GetAttribute("EquippedPet"),PetNames,
        function(str) return Http:JSONDecode(str) end)
    return slots[1]
end
function visuals.sculptReady(id) return Meshes.get(id)~=nil end
-- Fit every posed part within one real plinth, with its lowest visible
-- geometry touching the top. Gallery clones never request extra mesh content.
-- Frames are collected in local space, then applied once at their world pose.
function visuals.statue(id,targetScale,home,parent,radius,height)
    assert(PetNames[id] and targetScale>0 and radius>0 and height>0)
    local sculpted=visuals.sculptReady(id) and Meshes.create(id)
    local pet=if sculpted then {model=sculpted.model,mesh=sculpted,k=kind(id)} else makePet(id,true)
    pet.model.Name="Pet statue"
    local list,frames,worldFrames={},{},{}
    if pet.mesh then
        for _,piece in ipairs(pet.mesh.pieces) do table.insert(list,piece.part) end
    else
        for _,entry in ipairs(pet.parts) do table.insert(list,entry.part) end
    end
    for _,part in ipairs(list) do part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false end
    local scale=1
    local function resize(factor)
        if math.abs(factor-scale)<1e-7 then return end
        local ratio=factor/scale
        if pet.mesh then
            for _,piece in ipairs(pet.mesh.pieces) do
                piece.size*=ratio; piece.part.Size*=ratio
            end
        else
            for _,part in ipairs(list) do part.Size*=ratio end
        end
        scale=factor
    end
    local function bounds(localFrames)
        local far,lo,hi=0,math.huge,-math.huge
        for i,part in ipairs(list) do
            if part.Transparency<.98 then
                local cf=localFrames[i]
                local half=part.Size*.5
                local center=cf.Position*scale
                local right,up,back=cf.RightVector,cf:VectorToWorldSpace(V(0,1,0)),cf.LookVector
                local hx=math.abs(right.X)*half.X+math.abs(up.X)*half.Y+math.abs(back.X)*half.Z
                local hy=math.abs(right.Y)*half.X+math.abs(up.Y)*half.Y+math.abs(back.Y)*half.Z
                local hz=math.abs(right.Z)*half.X+math.abs(up.Z)*half.Y+math.abs(back.Z)*half.Z
                -- Conservative enclosing AABB in the local horizontal plane.
                far=math.max(far,(math.abs(center.X)+hx)^2+(math.abs(center.Z)+hz)^2)
                lo,hi=math.min(lo,center.Y-hy),math.max(hi,center.Y+hy)
            end
        end
        return math.sqrt(far),lo,hi
    end
    -- Sample a bounded idle envelope once while hidden, rather than changing
    -- the apparent size every frame. A final per-pose guard catches extremes.
    local far,tall=0,0
    local duration=pet.mesh and pet.mesh.kit.clips.Idle[1] or 8
    for i=0,15 do
        local localFrames=pose(pet,CFrame.identity,duration*i/16,false,nil,nil,frames)
        local r,lo,hi=bounds(localFrames)
        far,tall=math.max(far,r),math.max(tall,hi-lo)
    end
    resize(math.min(targetScale,radius/(math.max(.001,far)*1.08),height/(math.max(.001,tall)*1.08)))
    local dead=false
    local function stand(t)
        if dead then return end
        local localFrames=pose(pet,CFrame.identity,t,false,nil,nil,frames)
        local r,lo,hi=bounds(localFrames)
        if r>radius or hi-lo>height then
            resize(scale*math.min(radius/math.max(.001,r),height/math.max(.001,hi-lo))*.997)
            r,lo,hi=bounds(localFrames)
        end
        for i,part in ipairs(list) do
            local cf=localFrames[i]
            worldFrames[i]=home*C(cf.Position*scale-V(0,lo,0))*cf.Rotation
        end
        if pet.model:IsDescendantOf(workspace) then
            workspace:BulkMoveTo(list,worldFrames,Enum.BulkMoveMode.FireCFrameChanged)
        else
            for i,part in ipairs(list) do part.CFrame=worldFrames[i] end
        end
    end
    stand(.4)
    pet.model.Parent=parent
    return {stand=stand,sculpted=pet.mesh~=nil,parts=#list,destroy=function()
        if not dead then dead=true;pet.model:Destroy() end
    end}
end
-- Manual casts remain primary; verified passive pulses can animate any equipped slot.
local function skillAction(x,t)
    local a=x.action
    if not a then return nil end
    if a.released then
        local u=(t-a.released)/STRIKE
        if u>=1 then x.action=nil return nil end
        return {"Skill",a.from+(1-a.from)*u}
    end
    if t-a.start>12 then x.action=nil return nil end
    return {"Skill",math.min((t-a.start)/WINDUP,1)*HOLD}
end
local function playSkill(owner,mode)
    local state=owner and follow[owner]
    local x=state and state.slots[1]
    if not x then return end
    local t=os.clock()
    if mode=="start" then x.action={start=t}
    elseif mode=="release" then
        local held=x.action and math.min((t-x.action.start)/WINDUP,1)*HOLD or HOLD*.5
        x.action={start=t,released=t,from=held}
    else x.action=nil end
end
local function rootFor(plr)
    local char=plr.Character
    if not char or not char:IsDescendantOf(workspace) then return nil end
    local human=char:FindFirstChildOfClass("Humanoid")
    if not human or human.Health<=0 then return nil end
    local root=char:FindFirstChild("HumanoidRootPart")
    return if root and root:IsA("BasePart") and root:IsDescendantOf(workspace) then root else nil
end
local candidates={}
local function choose(eye)
    table.clear(candidates)
    for plr,state in follow do
        local hrp=rootFor(plr)
        local distance=if hrp and eye then (hrp.Position-eye).Magnitude else math.huge
        state.count,state.distance=0,distance
        table.clear(state.meshAllowed)
        if hrp and plr==player then
            state.count=#state.slots
            for i in ipairs(state.slots) do state.meshAllowed[i]=true end
            state.distance=if eye then distance else 0
        elseif distance<120 and #state.slots>0 then
            table.insert(candidates,{plr=plr,state=state,distance=distance})
        end
    end
    table.sort(candidates,function(a,b)
        if a.distance~=b.distance then return a.distance<b.distance end
        return a.plr.UserId<b.plr.UserId
    end)
    local visible,mesh=FollowerPolicy.RemoteVisibleBudget,FollowerPolicy.RemoteMeshBudget
    for _,candidate in ipairs(candidates) do
        local state=candidate.state
        local n=FollowerPolicy.remoteCount(#state.slots,candidate.distance,visible)
        state.count=n
        visible-=n
        local m=FollowerPolicy.remoteMeshes(n,candidate.distance,mesh)
        for i=1,n do
            if m>0 and kind(state.slots[i].id)~="Common" then
                state.meshAllowed[i]=true; m-=1; mesh-=1
            end
        end
    end
end
local viewTime,selectAt=0,0
Run.RenderStepped:Connect(function(dt)
    viewTime+=math.clamp(dt,0,.25)
    local eye=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
    local t=os.clock()
    if layoutDirty or viewTime>=selectAt then
        choose(eye); layoutDirty=false; selectAt=viewTime+.18
    end
    -- Hide and evict all old out-of-budget visuals before allocating any new ones.
    -- This bounds visible models and mesh clones even when LOD priorities swap.
    local cached=FollowerPolicy.RemoteCacheBudget
    for plr,state in follow do
        local hrp=rootFor(plr)
        local me=plr==player
        for i,x in ipairs(state.slots) do
            if x.pet then
                if x.pet.mesh and (not state.meshAllowed[i] or not hrp or i>state.count) then
                    destroySlot(x)
                elseif not hrp or i>state.count then
                    x.pet.model.Parent=nil; x.last=nil
                    x.hiddenAt=x.hiddenAt or viewTime
                    -- Small bounded grace cache prevents remote LOD threshold thrashing.
                    if me then
                        if viewTime-x.hiddenAt>2 then destroySlot(x) end
                    elseif cached>0 and viewTime-x.hiddenAt<1.5 then
                        cached-=1
                    else destroySlot(x) end
                end
            end
        end
    end
    for plr,state in follow do
        local hrp=rootFor(plr)
        local me=plr==player
        if hrp~=state.root then
            -- A detached character is not a live owner of world-space effects.
            if state.root then clearOwner(plr);if me then visuals.skip() end end
            state.root=hrp
            for _,x in ipairs(state.slots) do x.last=nil; x.action=nil end
            layoutDirty=true
        end
        local reduced=state.reduced or player:GetAttribute("LowFX")==true
        for i,x in ipairs(state.slots) do
            if hrp and i<=state.count then
                local allowMesh=state.meshAllowed[i]==true
                if not x.pet or (allowMesh and not x.pet.mesh and Meshes.get(x.id)) then
                    buildSlot(x,allowMesh,me)
                end
                local sx,sy,sz=FollowerPolicy.offset(i)
                local target=hrp.CFrame*C(sx,sy,sz)
                local reset=not x.last or (x.last.Position-target.Position).Magnitude>18
                if reset then
                    x.last,x.at,x.velocity,x.yaw,x.bank,x.pitch,x.gait=target,target.Position,Vector3.zero,nil,0,0,0
                end
                -- Each lane has its own spring, gait and yaw. Never alias duplicate stacks.
                local h=math.min(dt,.05)
                local heavy=if x.pet.k=="Leviathan" then 9.5 elseif x.pet.k=="Jackal" then 15 else 12
                x.velocity+=((target.Position-x.at)*heavy*heavy-x.velocity*2*heavy)*h
                x.at+=x.velocity*h
                local flat=x.velocity*V(1,0,1)
                local pace=flat.Magnitude
                local look=if pace>3 then flat.Unit else target.LookVector
                local want=math.atan2(-look.X,-look.Z)
                x.yaw=x.yaw or want
                local turn=(want-x.yaw+PI)%(2*PI)-PI
                local delta=turn*(1-math.exp(-h*heavy*.8))
                x.yaw+=delta
                x.bank+=(math.clamp(delta/math.max(h,1e-3)*.09,-.42,.42)-x.bank)*(1-math.exp(-h*8))
                x.pitch+=(math.clamp(-pace*.007,-.18,0)-x.pitch)*(1-math.exp(-h*6))
                x.gait+=pace*h/(if x.pet.k=="Jackal" then 7.5 elseif x.pet.k=="Moth" then 11 else 13)+(if x.pet.k=="Moth" then h*.7 else 0)
                x.last=C(x.at)*A(0,x.yaw,0)*A(x.pitch,0,x.bank)
                local rate=if not me and state.distance>70 then 12 elseif reduced or not me then 24 elseif i>1 then 40 else 60
                if reset or viewTime-x.sync>=1/rate then
                    x.sync=viewTime
                    local ground=if x.pet.mesh and x.pet.k=="Jackal" then C(0,-1.45,0) else CFrame.identity
                    pose(x.pet,x.last*ground,t+i*.13,x.velocity.Magnitude>2.5,skillAction(x,t),x.gait)
                    markPose(x,x.last,t,reduced,me,state.distance)
                end
                if x.pet.model.Parent~=followers then x.pet.model.Parent=followers end
                x.hiddenAt=nil
            end
        end
    end
end)
local active={}
local phaseFX={}
local markFX={}
local phaseData={}
local ownerCancel
local fxCount=0
local function lowFx(reduced) return reduced==true or player:GetAttribute("LowFX")==true end
local function group(name,lifetime,owner)
    if fxCount>=8 then return nil end
    fxCount+=1
    local f=folder(name,fx)
    local live=true
    local deathConn
    local function kill()
        if not live then return end
        live=false
        fxCount-=1
        active[f]=nil
        if deathConn then deathConn:Disconnect() end
        f:Destroy()
    end
    active[f]={kill=kill,owner=owner}
    if owner and owner.Character then
        local humanoid=owner.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then deathConn=humanoid.Died:Connect(kill) end
    end
    task.delay(lifetime,kill)
    return f,kill
end
clearOwner=function(owner)
    local doomed={}
    for _,entry in active do if entry.owner==owner then table.insert(doomed,entry.kill) end end
    for _,kill in doomed do kill() end
    phaseFX[owner]=nil
    markFX[owner]=nil
    phaseData[owner]=nil
end
local function tween(obj,d,props)
    Tween:Create(obj,TweenInfo.new(d,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function snd(f,pos,k,beat)
    if player:GetAttribute("PetMuted") then return end
    local note=({Leviathan={.65,.91},Jackal={1.6,2},Moth={.86,1.15},Hydra={1.15,1.48},Common={1.35,1.55}})[k]
    local s=Instance.new("Sound")
    s.SoundId="rbxasset://sounds/volume_slider.ogg"
    s.PlaybackSpeed=note[beat or 1] or note[1]
    s.Volume=.23
    s.RollOffMaxDistance=65
    local anchor=part(f,ink,V(.1,.1,.1),C(pos),nil,nil,1)
    s.Parent=anchor
    s:Play()
    Debris:AddItem(anchor,1)
end
-- Bezier ring uses four continuous camera-facing arcs rather than chunky segmented boxes.
local function ring(f,origin,r,color,segments,alpha)
    local nodes={}
    for i=0,3 do
        local a=i*PI/2
        local pos=origin+V(math.cos(a)*r,0,math.sin(a)*r)
        local tangent=V(-math.sin(a),0,math.cos(a))
        local anchor=part(f,ink,V(.04,.04,.04),CFrame.fromMatrix(pos,tangent,V(0,1,0)),nil,nil,1)
        local attachment=Instance.new("Attachment")
        attachment.Parent=anchor
        nodes[i+1]=attachment
    end
    for i=1,4 do
        local ray=Instance.new("Beam")
        ray.Attachment0=nodes[i]
        ray.Attachment1=nodes[i%4+1]
        ray.CurveSize0,ray.CurveSize1=r*.55228,r*.55228
        ray.Segments=math.max(4,math.floor(segments/4))
        ray.FaceCamera=true
        ray.Width0,ray.Width1=.09,.09
        ray.Color=ColorSequence.new(color)
        ray.Transparency=NumberSequence.new(alpha or .15)
        ray.LightEmission,ray.LightInfluence=1,0
        ray.Parent=nodes[i]
    end
end
local function burst(f,origin,color,count,range)
    local anchor=part(f,ink,V(.05,.05,.05),C(origin),nil,nil,1)
    local spark=Instance.new("ParticleEmitter")
    spark.Texture="rbxasset://textures/particles/sparkles_main.dds"
    spark.Enabled=false
    spark.Rate=0
    spark.Color=ColorSequence.new(color,color:Lerp(Color3.new(1,1,1),.6))
    spark.LightEmission=.9
    spark.LightInfluence=0
    spark.Lifetime=NumberRange.new(.28,.75)
    spark.Speed=NumberRange.new(range*1.8,range*3.1)
    spark.Drag=3
    spark.Acceleration=V(0,-5,0)
    spark.SpreadAngle=Vector2.new(180,180)
    spark.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.15,.28),NumberSequenceKeypoint.new(1,0)})
    spark.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.10),NumberSequenceKeypoint.new(.45,.1),NumberSequenceKeypoint.new(1,1)})
    spark.Parent=anchor
    spark:Emit(count)
end
local function localGlow(f,pos,color,brightness)
    local anchor=part(f,ink,V(.1,.1,.1),C(pos),nil,nil,1)
    local light=Instance.new("PointLight")
    light.Color=color
    light.Range=16
    light.Brightness=brightness
    light.Shadows=false
    light.Parent=anchor
    return light
end
local function trailing(p,color,width)
    local a,b=Instance.new("Attachment"),Instance.new("Attachment")
    a.Position,b.Position=V(0,-width*.5,0),V(0,width*.5,0)
    a.Parent,b.Parent=p,p
    local trail=Instance.new("Trail")
    trail.Attachment0,trail.Attachment1=a,b
    trail.Color=ColorSequence.new(color)
    trail.LightEmission=1
    trail.Lifetime=.29
    trail.FaceCamera=true
    trail.MinLength=.03
    trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,1)})
    trail.WidthScale=NumberSequence.new(1,0)
    trail.Parent=p
    return trail
end
function visuals.cancelSkill(owner)
    if not owner then return end
    playSkill(owner,"cancel")
    if phaseFX[owner] then phaseFX[owner]() end
    if markFX[owner] then markFX[owner]() end
    phaseFX[owner]=nil
    markFX[owner]=nil
    phaseData[owner]=nil
end
function visuals.skip()
    if ownerCancel then ownerCancel() end
end
function visuals.hatchRunning() return ownerCancel~=nil end
function visuals.hatch(id,origin,reduced,localOwner,owner,extra)
    Meshes.request(id)
    reduced=lowFx(reduced)
    local k=kind(id)
    local p=palettes[k]
    -- World effects stay brief for other players and FX Light.
    local award=type(extra)=="table" and extra.award
    local variant=type(award)=="table" and award.species==id and award.variant or nil
    local rank=({Epic=1,Legendary=2,Secret=3})[Catalog.Pets[id].rarity]
    local newHigh=rank~=nil and not reduced
    if rank then
        local c=commonColors[id]
        p={c:Lerp(ink,.62),c,c:Lerp(hex("FFF7D9"),.48)}
    end
    if localOwner then visuals.skip() end
    local cam=workspace.CurrentCamera
    if not localOwner and cam and (cam.CFrame.Position-origin).Magnitude>100 then return function() end,0 end
    local rare=k~="Common"
    local cinematic=localOwner and not reduced
    local duration=if cinematic then Cinema.Length or 7 elseif newHigh then 1.22+.16*rank elseif not rare then .90 elseif reduced then 1.3 else 7
    local f,kill=group("Hatch_"..(if rank then id else k),duration+.5,owner or (localOwner and player or nil))
    if not f then return function() end,0 end
    local cancelled=false
    local conn,scene
    local hiddenEgg,oldTransparency,hiddenLabel,hiddenPrompt,oldPrompt,oldLabelEnabled
    local stationName
    local function restoreStation(finishing)
        if hiddenEgg then pcall(function()
            hiddenEgg.LocalTransparencyModifier=oldTransparency
            hiddenEgg:SetAttribute("LocalEggHatching",false)
        end) end
        if hiddenPrompt then pcall(function()
            if hiddenPrompt.Parent and hiddenPrompt:IsA("ProximityPrompt") then
                local saved=player:GetAttribute("Saved")
                hiddenPrompt.Enabled=finishing and oldPrompt==true and
                    ((type(saved)=="number" and saved>0) or player:GetAttribute("HasPet")==true)
            end
        end) end
        if hiddenLabel then pcall(function()
            hiddenLabel:SetAttribute("LocalHatching",false)
            hiddenLabel:SetAttribute("LocalHatchBaselineEnabled",nil)
            hiddenLabel.Enabled=oldLabelEnabled==true and hiddenLabel:GetAttribute("LocalPromptShown")~=true
        end) end
        hiddenEgg,oldTransparency,hiddenLabel,hiddenPrompt,oldPrompt,oldLabelEnabled=nil,nil,nil,nil,nil,nil
    end
    local function matching(candidate)
        return candidate and candidate:IsA("Part") and candidate.Shape==Enum.PartType.Ball
            and (candidate.Position-origin).Magnitude<2.5
    end
    local function refreshStation()
        if not stationName then return end
        local stations=workspace:FindFirstChild("PetEggs")
        local candidate=stations and stations:FindFirstChild(stationName)
        if not matching(candidate) then candidate=nil end
        if candidate==hiddenEgg then return end
        -- Identity can change during streaming. Keep the animation alive at
        -- the same station and release each replaced wrapper's authored pose.
        restoreStation(false)
        if not candidate then return end
        hiddenEgg,oldTransparency=candidate,candidate.LocalTransparencyModifier
        candidate.LocalTransparencyModifier=1
        candidate:SetAttribute("LocalEggHatching",true)
        hiddenLabel=candidate:FindFirstChildOfClass("BillboardGui")
        if hiddenLabel then
            local baseline=hiddenLabel:GetAttribute("LocalPromptBaselineEnabled")
            local suppressed=hiddenLabel:GetAttribute("LocalPromptShown")==true or player:GetAttribute("LocalEggHatchStation")==stationName
            oldLabelEnabled=if suppressed and type(baseline)=="boolean" then baseline else hiddenLabel.Enabled
            hiddenLabel:SetAttribute("LocalHatchBaselineEnabled",oldLabelEnabled)
            hiddenLabel:SetAttribute("LocalHatching",true);hiddenLabel.Enabled=false
        end
        hiddenPrompt=candidate:FindFirstChild("InspectEggClient")
        if hiddenPrompt and hiddenPrompt:IsA("ProximityPrompt") then oldPrompt=hiddenPrompt.Enabled;hiddenPrompt.Enabled=false end
    end
    if localOwner then
        -- Resolve an actual station, not a preview effect elsewhere on the map.
        local stations=workspace:FindFirstChild("PetEggs")
        for _,candidate in ipairs(if stations then stations:GetChildren() else {}) do
            if matching(candidate) then stationName=candidate.Name;break end
        end
        if not stationName then
            -- The station may be absent on the first frame as well.
            for _,egg in ipairs(Catalog.Eggs) do
                if (egg.position-origin).Magnitude<2.5 then stationName=egg.name;break end
            end
        end
        if stationName then
            refreshStation()
            -- Prompt binding checks this local station identity even before
            -- a fresh streamed shell has been seen by the render step.
            player:SetAttribute("LocalEggHatchStation",stationName)
        end
    end
    local function cancel()
        if cancelled then return end
        cancelled=true
        if conn then conn:Disconnect() end
        if scene then pcall(scene.stop); scene=nil end
        restoreStation(true)
        if stationName and player:GetAttribute("LocalEggHatchStation")==stationName then
            player:SetAttribute("LocalEggHatchStation",nil)
        end
        if ownerCancel==cancel then ownerCancel=nil end
        kill()
    end
    if localOwner then ownerCancel=cancel end
    if cinematic then
        local info=PetNames[id]
        local preview=type(extra)=="table" and extra.preview==true
        local eggId=type(extra)=="table" and extra.eggId or nil
        -- Physical stations can be shared by more than one egg. Only the
        -- server payload identifies a real purchase. Lab demos have no cost.
        if not eggId then
            for _,candidate in ipairs(Catalog.Eggs) do
                if (candidate.position-origin).Magnitude<2.5 then
                    for _,row in ipairs(candidate.pool) do if row.id==id then eggId=candidate.id;break end end
                end
                if eggId then break end
            end
            if not eggId then
                for _,candidate in ipairs(Catalog.allEggs()) do
                    for _,row in ipairs(candidate.pool) do if row.id==id then eggId=candidate.id;break end end
                    if eggId then break end
                end
            end
        end
        local ok,result=pcall(Cinema.play,{id=id,name=info.name,rarity=info.rarity,variant=variant,eggId=eggId,
            preview=preview,eggOdds=type(extra)=="table" and extra.eggOdds or nil,
            mountPet=function(viewport,petId,edition) return visuals.mountPreview(viewport,petId,false,1,edition) end,
            mount=function(viewport) return visuals.mountPreview(viewport,id,true,1,variant) end})
        if not ok or not result then
            warn("[Ducks] Hatch scene unavailable:",result)
            cancel()
            return cancel,0
        end
        scene=result
        local start=os.clock()
        conn=Run.RenderStepped:Connect(function()
            if cancelled then return end
            local elapsed=os.clock()-start
            if elapsed>=duration or lowFx(false) or not f.Parent or not rootFor(player) then cancel();return end
            refreshStation()
            local success,problem=pcall(scene.update,elapsed)
            if not success then warn("[Ducks] Hatch scene stopped:",problem);cancel() end
        end)
        task.delay(duration+.1,cancel)
        return cancel,duration
    end
    local eggSource=type(extra)=="table" and Catalog.eggById(extra.eggId) or nil
    local egg=part(f,if eggSource then eggSource.shell else p[1],V(1.4,1.85,1.4),C(origin+V(0,.94,0)),ball,metal)
    if eggSource then egg:SetAttribute("EggId",eggSource.id) end
    local bands={}
    for i=1,3 do
        local band=part(f,if eggSource then eggSource.trim else p[2],V(.035,1.46-i*.14,1.46-i*.14),C(origin+V(0,.38+i*.28,0))*A(0,0,PI*.5),disc,metal)
        table.insert(bands,band)
    end
    ring(f,origin+V(0,.05,0),2.4,p[3],reduced and 8 or 18,.35)
    local start=os.clock()
    local revealAt=if rare and not reduced then 3.2 else duration*(rare and .59 or .50)
    local keyLight=if rare and not reduced then localGlow(f,origin+V(0,2,0),p[3],0) else nil
    local extras={}
    local function item(size,offset,color,shape,mat,alpha)
        local o=part(f,color,size,C(origin+offset),shape,mat,alpha)
        table.insert(extras,{p=o,offset=offset})
        return o
    end
    if rare and not reduced then
        if k=="Leviathan" then
            item(V(.64,.64,.64),V(0,9,0),p[3],ball,neon)
            for i=1,9 do
                local a=i*PI*2/9
                item(V(.25,.32,.52),V(math.cos(a)*2.4,.22,math.sin(a)*2.4),p[2])
            end
        elseif k=="Jackal" then
            for i=1,5 do
                local a=i*2*PI/5
                local cut=item(V(.055,2.9,.15),V(math.cos(a)*2.7,1.6,math.sin(a)*2.7),p[3],nil,neon,1)
                cut.CFrame=cut.CFrame*A(0,0,.36)
            end
        elseif k=="Moth" then
            for _,s in {-1,1} do for i=1,4 do
                item(V(.65,.15,1.8),V(s*i*.65,5.6-i*.33,0),({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i],nil,neon,.35)
            end end
        elseif k=="Hydra" then
            for i=1,3 do
                item(V(1.2,1.5,1.2),V((i-2)*2.1,1.12,-1.4),p[2],ball,neon,.63)
                item(V(.11,1.95,1.65),V((i-2)*2.1,1.12,-1.55),p[3],nil,nil,.6)
            end
            item(V(.35,.65,1.1),V(2.2,1.1,-1.1),p[2],nil,metal)
        end
    end
    snd(f,origin,k,1)
    local pet
    conn=Run.RenderStepped:Connect(function()
        if cancelled or not f.Parent then cancel() return end
        if localOwner and not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then cancel() return end
        if localOwner then refreshStation() end
        local elapsed=os.clock()-start
        if keyLight then keyLight.Brightness=math.min(3.5,math.max(0,elapsed/revealAt)*.70+2.5*math.exp(-((elapsed-revealAt)/.24)^2)) end
        if elapsed>=duration then cancel() return end
        local a=math.clamp(elapsed/revealAt,0,1)
        if not pet then
            if k~="Leviathan" then egg.CFrame=C(origin+V(0,.94,0))*A(0,0,.10*math.sin(elapsed*20)*a) end
            for i,band in bands do
                band.CFrame=egg.CFrame*C(0,-.45+i*.28,0)*A(0,0,PI*.5)
                if a>.55 then band.Material=neon; band.Color=p[3] end
            end
            for i,e in extras do
                if k=="Leviathan" then
                    e.p.Position=origin+(if i==1 then V(0,9-6.5*math.min(a*1.7,1),0) else V(e.offset.X, .25+2*math.sin(a*PI),e.offset.Z))
                elseif k=="Jackal" then
                    e.p.Transparency=if a>i*.12 then .08 else 1
                elseif k=="Moth" then
                    e.p.CFrame=C(origin+V(e.offset.X*(.3+a*.7),e.offset.Y*(1-a)+1.7*a,e.offset.Z))*A(0,0,math.sign(e.offset.X)*a*.35)
                elseif k=="Hydra" then
                    e.p.Transparency=.3+.4*math.abs(math.sin(elapsed*8-i))
                    if i==7 then e.p.Position=origin+e.offset+V(-a*1.3,0,-a*.35) end
                end
            end
            if elapsed>=revealAt then
                egg:Destroy()
                for _,band in bands do band:Destroy() end
                for _,e in extras do e.p:Destroy() end
                if rare and not reduced then
                    if k=="Jackal" then
                        for i=1,5 do
                            local ribbon=part(f,p[2],V(1.22,.32,1.16),C(origin+V(0,.25+i*.27,0))*A(0,i*.2,.07),ball)
                            tween(ribbon,.7,{Position=origin+V((i%2==0 and 1 or -1)*(1.3+i*.24),.18+i*.05,(i-3)*.4),Transparency=1})
                        end
                    elseif k=="Moth" then
                        for i=1,8 do
                            local a=i*PI/4
                            local pane=part(f,({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i%4+1],V(1.1,.04,2.0),C(origin+V(math.cos(a)*2.5,.045,math.sin(a)*2.5))*A(0,-a,0),nil,neon,.55)
                            tween(pane,.9,{Transparency=1})
                        end
                    elseif k=="Leviathan" then
                        ring(f,origin+V(0,.065,0),3.5,p[3],20,.25)
                        ring(f,origin+V(0,.075,0),4.6,p[2],20,.50)
                    end
                end
                pet=makePet(id)
                coatSlime(pet.model,variant)
                pet.model.Parent=f
                if rare and not reduced then
                    local outline=Instance.new("Highlight")
                    outline.Adornee=pet.model
                    outline.DepthMode=Enum.HighlightDepthMode.Occluded
                    outline.FillColor=p[3]
                    outline.FillTransparency=1
                    outline.OutlineColor=p[3]
                    outline.OutlineTransparency=.18
                    outline.Parent=pet.model
                    tween(outline,.48,{FillTransparency=1,OutlineTransparency=.78})
                end
                if newHigh then
                    -- Two thin stationary/short-lived beam rings and one bounded emission.
                    -- No camera cut, postprocessing pulse, or new per-frame allocation.
                    ring(f,origin+V(0,.07,0),2.75+.22*rank,p[2],12,.48)
                    ring(f,origin+V(0,.11,0),1.55+.18*rank,p[3],12,.35)
                end
                burst(f,origin+V(0,1,0),p[3],if reduced then 5 elseif newHigh then 14+rank*3 else 14,3.4)
                snd(f,origin,k,2)
            end
        else
            local rise=math.clamp((elapsed-revealAt)/.36,0,1)
            rise=1-(1-rise)^3
            -- The shell opens during the second half of the authored hatch clip.
            local act=if pet.mesh or pet.premium then {"Hatch",.6+.4*math.clamp((elapsed-revealAt)/math.max(.6,duration-revealAt-.3),0,1)} else nil
            pose(pet,C(origin+V(0,.05+.22*rise,0))*A(0,-.28+.38*rise,0),elapsed,false,act)
        end
    end)
    task.delay(duration+.1,cancel)
    return cancel,duration
end
-- Follow the moving rescuer on the return leg. The pearl is cosmetic and cannot
-- touch the deck, and the owning effect group bounds the trail lifetime.
local function returnPearl(f,owner,slot,target,color,tier)
    local shades=tierPaint[tier]
    local light=if shades then shades[1] else hex("FFF4D7")
    local pearl=part(f,light,V(.44,.44,.44),C(target),ball,neon)
    pearl.Name="RescuePearl"
    local line=trailing(pearl,color,.36)
    line.Color=ColorSequence.new(light,if shades then shades[#shades] else color)
    local index=slot.index
    local elapsed=0
    local connection
    connection=Run.RenderStepped:Connect(function(dt)
        elapsed+=dt
        local state=follow[owner]
        if not f.Parent or not state or state.slots[index]~=slot or not slot.last or lowFx(false)
            or (slot.last.Position-target).Magnitude>40 then
            connection:Disconnect()
            if pearl.Parent then pearl:Destroy() end
            return
        end
        local t=math.min(1,elapsed/.52)
        local pos=target+(slot.last.Position-target)*t+V(0,8*t*(1-t),0)
        pearl.CFrame=C(pos)
        pearl.Transparency=math.clamp((t-.75)*4,0,1)
        if t>=1 then line.Enabled=false; connection:Disconnect() end
    end)
end
function visuals.passive(id,origin,extra,owner)
    if owner~=player or type(extra)~="table" or typeof(extra.aim)~="Vector3" or not PetNames[id]
        or type(extra.slot)~="number" or extra.slot%1~=0 or extra.slot<1 or extra.slot>4 then return end
    local slot=follow[owner] and follow[owner].slots[extra.slot]
    if not slot or slot.id~=id or slot.desc.key~=extra.key or slot.desc.variant~=extra.variant
        or slot.desc.tier~=extra.tier or slot.action then return end
    if slot.last then origin=slot.last.Position end
    local target=V(extra.aim.X,6.25,extra.aim.Z)
    local base=V(origin.X,6.25,origin.Z)
    if (target-base).Magnitude>35 then return end
    local now=os.clock()
    slot.action={start=now,released=now,from=HOLD*.5}
    local f=group("Auto_"..id,if id=="hydra" then 2.3 else 1.15,owner)
    if not f then return end
    local color=eventPaint[extra.variant] or PetNames[id].color
    burst(f,target+V(0,.65,0),color,if lowFx(false) then 3 else 12,1.5)
    if lowFx(false) then return end
    if slot.last then returnPearl(f,owner,slot,target+V(0,.85,0),color,extra.tier) end
    releaseRibbons(f,id,base,target,{target},owner)
    sculpt(f,id,base,target,owner,extra.variant)
end
function visuals.skill(id,phase,origin,aim,points,owner)
    local k=kind(id)
    local p=palettes[k]
    local cam=workspace.CurrentCamera
    if cam and (cam.CFrame.Position-origin).Magnitude>100 then return end
    local reduced=lowFx(false)
    local mode=string.lower(tostring(phase))
    local finish=mode:find("release") or mode:find("commit") or mode:find("end") or mode:find("expire")
    local isStart=mode:find("start")~=nil
    if isStart then playSkill(owner,"start") elseif finish then playSkill(owner,"release") end
    local slot=if isStart then phaseFX else markFX
    local rec=owner and phaseData[owner]
    -- Echo results arrive after Hydra's release. They are not a new cast:
    -- replacing markFX here used to cut off the three replay heads.
    if mode:find("mark") and (not rec or rec.k~=k or not rec.folder.Parent) then return end
    local priorPoints=rec and table.clone(rec.points)
    if owner and mode:find("mark") and rec and rec.k==k and rec.folder.Parent then
        -- Mutate persistent bounded marker geometry rather than spawn a group per sample.
        if k=="Moth" then
            rec.charge=math.min(3,(rec.charge or 0)+1)
            for i,pane in rec.panes do pane.Transparency=if i<=math.ceil(rec.charge*#rec.panes/3) then .32 else .72 end
            snd(rec.folder,origin,k,2)
        elseif k=="Jackal" then
            local revised={}
            for _,q in (points or {}) do
                if typeof(q)=="Vector3" and #revised<5 then table.insert(revised,V(q.X,6.25,q.Z)) end
            end
            for i,q in revised do
                local marker=rec.markParts[i]
                if marker then marker.CFrame=C(q+V(0,1.1,0))*A(0,0,.55)
                else rec.markParts[i]=part(rec.folder,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.12) end
            end
            for i=#rec.markParts,#revised+1,-1 do rec.markParts[i]:Destroy(); table.remove(rec.markParts,i) end
            rec.points=revised
            snd(rec.folder,origin,k,1)
        elseif k=="Hydra" then
            local additions=points or {}
            for _,q in additions do
                if typeof(q)=="Vector3" then
                    q=V(q.X,6.25,q.Z)
                    local last=rec.points[#rec.points]
                    local duplicate=false
                    for _,seen in rec.points do if (q-seen).Magnitude<.35 then duplicate=true break end end
                    if #rec.points<(k=="Jackal" and 5 or (reduced and 12 or 24)) and not duplicate then
                        table.insert(rec.points,q)
                        if k=="Jackal" then
                            part(rec.folder,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.12)
                            snd(rec.folder,q,k,1)
                        elseif last then
                            local cable=link(rec.folder,last+V(0,.32,0),q+V(0,.32,0),p[3],.10,neon)
                            cable.Transparency=.35
                        end
                    end
                end
            end
        end
        return
    end
    if owner and (finish or isStart) then
        phaseData[owner]=nil
        if phaseFX[owner] then phaseFX[owner]() end
        if markFX[owner] then markFX[owner]() end
    elseif owner and markFX[owner] then markFX[owner]() end
    local life=if finish then (k=="Hydra" and 2.3 or 1.15) elseif isStart then ({Leviathan=4,Moth=6,Hydra=5,Jackal=8})[k] or 1.5 else 1.0
    local f,kill=group("Skill_"..k,life,owner)
    if not f then return end
    if owner then slot[owner]=kill end
    if owner and isStart then
        rec={k=k,folder=f,points={},panes={},markParts={},charge=0}
        phaseData[owner]=rec
    else rec=nil end
    local n=reduced and 8 or 20
    -- Server aims at Y=9 so lower presentation to the dock surface.
    origin=V(origin.X,6.25,origin.Z)
    local target=aim and V(aim.X,6.25,aim.Z) or origin+V(0,0,-5)
    if points then
        local projected={}
        for _,q in points do if typeof(q)=="Vector3" then table.insert(projected,V(q.X,6.25,q.Z)) end end
        points=projected
    end
    if (target-origin).Magnitude>45 then target=origin+(target-origin).Unit*45 end
    snd(f,origin,k,finish and 2 or 1)
    if mode=="skillrelease" then
        local route=if k=="Jackal" then priorPoints or {} else points or {}
        releaseRibbons(f,id,origin,target,route,owner)
        local primary=follow[owner] and follow[owner].slots[1]
        if not reduced and owner==player then
            sculpt(f,id,origin,target,owner,primary and primary.id==id and primary.desc.variant or "Normal")
        end
    end
    if k=="Leviathan" then
        ring(f,origin+V(0,.16,0),4.5,p[3],n,.25)
        for i=1,(reduced and 4 or 9) do
            local a=i*2*PI/9
            local pos=origin+V(math.cos(a)*3.8,1.0,math.sin(a)*3.8)
            local stone=part(f,p[2],V(.32,.32,.48),C(pos)*A(i,0,a),nil,metal)
            if not reduced then trailing(stone,p[3],.45) end
            if finish then tween(stone,.5,{Position=(mode:find("expire") and origin or target)+V((i%3-1)*.4,.5+i*.08,0),Transparency=1})
            else
                local began=os.clock()
                local spin
                spin=Run.RenderStepped:Connect(function()
                    if not f.Parent then spin:Disconnect(); return end
                    local elapsed=os.clock()-began
                    local theta=a+elapsed*(1.5+elapsed*.6)
                    stone.CFrame=C(origin+V(math.cos(theta)*3.7,1.1+.35*math.sin(theta*2),math.sin(theta)*3.7))*A(elapsed,theta,theta*.5)
                    stone.Color=if elapsed>=2.15 and elapsed<=3.45 then hex("FFD36A") else p[2]
                end)
            end
        end
    elseif k=="Jackal" then
        local route=if finish and priorPoints and #priorPoints>0 then priorPoints elseif points and #points>0 then points else {target}
        local prev=origin
        for i=1,math.min(#route,5) do
            local q=route[i]
            if typeof(q)=="Vector3" and (q-origin).Magnitude<=45 then
                local cut=part(f,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.1)
                if rec then table.insert(rec.points,q); table.insert(rec.markParts,cut) end
                if finish then
                    local tracer=link(f,prev+V(0,.7,0),q+V(0,.7,0),p[3],.2,neon)
                    tween(tracer,.55,{Transparency=1})
                    if not reduced then
                        local heading=if (q-prev).Magnitude>.1 then CFrame.lookAt(q+V(0,.55,0),q+(q-prev).Unit+V(0,.55,0)) else C(q+V(0,.55,0))
                        local echo=part(f,p[3],V(.65,.75,1.65),heading,ball,neon,.55)
                        local head=part(f,p[3],V(.55,.65,.65),heading*C(0,.45,-.8),nil,neon,.6)
                        tween(echo,.4,{Transparency=1}); tween(head,.4,{Transparency=1})
                    end
                    tween(cut,.8,{Transparency=1})
                end
                prev=q
            end
        end
    elseif k=="Moth" then
        ring(f,origin+V(0,.15,0),5,p[3],n,.32)
        for i=1,(reduced and 6 or 12) do
            local a=i*2*PI/(reduced and 6 or 12)
            local tint=({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i%4+1]
            local q=origin+V(math.cos(a)*4.5,1.45,math.sin(a)*4.5)
            local panel=part(f,tint,V(1.6,2.4,.08),C(q)*A(0,-a+PI*.5,.14),nil,neon,.7)
            if rec then table.insert(rec.panes,panel) end
            if finish then tween(panel,.64,{Position=target+V(math.cos(a)*2,.5+math.abs(math.sin(a))*2,math.sin(a)),Transparency=1}) end
        end
    elseif k=="Hydra" then
        local route=if points and #points>0 then points elseif finish and priorPoints and #priorPoints>0 then priorPoints else {target}
        if rec then table.insert(rec.points,origin) end
        if finish and #route>0 then
            for j=1,3 do
                local offset=V((j-2)*.65,.8+j*.18,0)
                local head=part(f,j==2 and p[3] or p[2],V(.64,.51,.83),C(origin+offset),nil,metal,.4)
                if not reduced then trailing(head,p[3],.4) end
                local started=os.clock()+(j-1)*.36
                local replay
                replay=Run.RenderStepped:Connect(function()
                    if not f.Parent then replay:Disconnect(); return end
                    local elapsed=os.clock()-started
                    if elapsed<0 then head.Transparency=1; return end
                    if elapsed>=1.3 then head.Transparency=1; replay:Disconnect(); return end
                    head.Transparency=.25
                    local at=math.clamp(elapsed/1.3*#route,0,#route-.001)
                    local i=math.floor(at)+1
                    local a=if i==1 then origin else route[i-1]
                    local b=route[i]
                    local atPos=a:Lerp(b,at-math.floor(at))+offset
                    head.CFrame=if (b-a).Magnitude>.1 then CFrame.lookAt(atPos,atPos+(b-a).Unit) else C(atPos)
                end)
            end
        end
        for j=1,3 do
            local prev=origin+V((j-2)*.65,.6+j*.1,0)
            for i=1,math.min(#route,reduced and 5 or 12) do
                local q=route[i]
                if typeof(q)=="Vector3" and (q-origin).Magnitude<=45 then
                    local dest=q+V((j-2)*.65,.6+j*.1,0)
                    local cable=link(f,prev,dest,j==2 and p[3] or p[2],.1,neon)
                    cable.Transparency=.32
                    if finish then tween(cable,.6+j*.12,{Transparency=1}) end
                    prev=dest
                end
            end
        end
    else
        -- Aimed scoops resolve at the aim point. Show the real catch radius
        -- and mark only pickups confirmed in the server's release message.
        local info=PetNames[id]
        local radius=info and info.scoopRadius or 8
        local tint=commonColors[id] or p[3]
        ring(f,target+V(0,.12,0),radius,tint,n,.42)
        burst(f,target+V(0,.6,0),tint,reduced and 4 or 8,2.5)
        if not reduced then
            for i=1,math.min(5,#(points or {})) do
                burst(f,points[i]+V(0,1,0),p[3],5,1.3)
            end
        end
    end
end
-- Paint the hatch art once play has settled, long before a first egg.
task.delay(4,Cinema.prepare)
return visuals
