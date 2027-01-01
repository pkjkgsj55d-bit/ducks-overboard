-- Original vector motifs: no image IDs, uploads, or external UI assets.
local Art={}
local Rail=require(script.Parent:WaitForChild("HarborRail"))
local U=UDim2.fromOffset
local function make(parent,kind,props)
    local item=Instance.new(kind)
    for k,v in pairs(props) do item[k]=v end
    item.Parent=parent
    return item
end
local function stroke(frame,c,alpha,width)
    return make(frame,"UIStroke",{Color=c,Thickness=width or 1,Transparency=alpha,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function circle(parent,x,y,d,c,alpha)
    local f=make(parent,"Frame",{Position=U(x,y),Size=U(d,d),BackgroundTransparency=1,BorderSizePixel=0})
    make(f,"UICorner",{CornerRadius=UDim.new(1,0)})
    return stroke(f,c,alpha)
end
local function line(parent,x,y,w,h,c,alpha,angle)
    return make(parent,"Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=c,BackgroundTransparency=alpha,BorderSizePixel=0,Rotation=angle or 0})
end
function Art.medal(parent,x,y,d,c,rarity)
    local f=make(parent,"Frame",{Position=U(x,y),Size=U(d,d),BackgroundColor3=Color3.fromHex("294963"),BackgroundTransparency=0,Active=false,Selectable=false,BorderSizePixel=0})
    make(f,"UICorner",{CornerRadius=UDim.new(.5,0)})
    Rail.rim(f,Rail.Palette.ink,1.25)
    circle(f,1,1,d-2,c,.12)
    local s=d*.42
    if rarity=="Common" then
        circle(f,d*.26,d*.26,d*.48,c,.15)
    elseif rarity=="Mythic" then
        circle(f,3,3,d-6,c,.56)
        for i=0,3 do line(f,d*.46,d*.16,d*.08,d*.68,c,.05,45*i) end
    else
        local diamond=line(f,(d-s)/2,(d-s)/2,s,s,c,.12,45)
        stroke(diamond,c,.42)
    end
    return f
end
function Art.corner(parent,x,y,c,mirror)
    line(parent,x,y,18,1,c,.18)
    line(parent,if mirror then x+17 else x,y,1,18,c,.18)
end
function Art.portrait(parent,w,h,c,mythic)
    parent.ClipsDescendants=true
    local cx,cy=w/2,h/2+7
    local ring=math.min(w,h)*.79
    circle(parent,cx-ring/2,cy-ring/2,ring,c,.71)
    circle(parent,cx-ring*.39,cy-ring*.39,ring*.78,c,.86)
    for n=1,if mythic then 14 else 6 do
        local a=n*2.399963
        local x=cx+math.cos(a)*(w*.39)
        local y=cy+math.sin(a)*(h*.32)
        local d=if n%4==0 then 3 else 1
        line(parent,x,y,d,d,c,if n%4==0 then .28 else .58,45)
    end
    Art.corner(parent,6,6,c,false)
    Art.corner(parent,w-24,6,c,true)
end
-- Neutral marine portrait wells, not black-on-black. A white base prevents
-- UIGradient from multiplying dark RGB values by another dark frame color.
function Art.tintPortrait(parent,petColor,rarity,unknown)
    parent.BackgroundColor3=Color3.new(1,1,1)
    local gradient=parent:FindFirstChild("PetWellGradient")
    if not gradient then gradient=make(parent,"UIGradient",{Name="PetWellGradient",Rotation=112}) end
    local lum=.2126*petColor.R+.7152*petColor.G+.0722*petColor.B
    local dark=lum<.46
    local high=if dark or unknown then Color3.fromHex("81CDE2") else Color3.fromHex("4A7D9D")
    local low=if dark or unknown then Color3.fromHex("3E789D") else Color3.fromHex("1C4B67")
    if rarity=="Mythic" then high=high:Lerp(Color3.fromHex("8C8293"),.12) end
    gradient.Color=ColorSequence.new(high,low)
end
function Art.petPortrait(parent,w,h,c,petColor,rarity,unknown)
    parent.ClipsDescendants=true
    Art.tintPortrait(parent,petColor,rarity,unknown)
    local outline=Rail.rim(parent,Rail.Palette.ink,2);outline.Name="HarborPortraitRim"
    -- No tiny spark clutter. Decorative halo is behind the native viewport,
    -- not an extra 3D effect or a light. Small cells keep only one rim.
    local d=math.min(w,h)
    if d>=54 then
        local ring=d*.87
        circle(parent,(w-ring)/2,(h-ring)/2,ring,c,.76)
        if d>=120 then
            circle(parent,(w-ring*.81)/2,(h-ring*.81)/2,ring*.81,c,.89)
            Art.corner(parent,6,6,c,false)
            Art.corner(parent,w-24,6,c,true)
        end
    end
end
-- Forged edge: subtle rivets and inner top/bottom seams, independent of panel width.
function Art.forge(parent,c)
    local low=Color3.fromHex("09151E")
    local rim=make(parent,"Frame",{Name="ForgedRim",Size=UDim2.new(1,-10,1,-10),Position=U(5,5),BackgroundTransparency=1,BorderSizePixel=0,Active=false})
    make(rim,"UICorner",{CornerRadius=UDim.new(0,10)})
    stroke(rim,c,.40,1.3)
    local header=Rail.shape(parent,.025,.018,.95,.105,"FFFFFF",.22);header.Name="HarborHeaderBand"
    Rail.gradient(header,"FF947B","CD3B50",90);Rail.rim(header,Rail.Palette.ink,1.5)
    local coral=Rail.shape(parent,.025,.006,.95,.024,Rail.Palette.coral,.45);coral.Name="HarborCoralRim"
    local foam=Rail.shape(parent,.035,.007,.93,.012,Rail.Palette.foam,.5);foam.Name="HarborFoamCap"
    Rail.rim(foam,Rail.Palette.spray,1)
    for _,p in ipairs({{0,0,7,7},{1,0,-7,7},{0,1,7,-7},{1,1,-7,-7}}) do
        local dot=make(parent,"Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(p[1],p[3],p[2],p[4]),Size=U(5,5),BackgroundColor3=c,BorderSizePixel=0,Active=false})
        make(dot,"UICorner",{CornerRadius=UDim.new(1,0)})
        stroke(dot,low,.2)
    end
end
function Art.bearing(parent,x,y,d,c)
    local f=make(parent,"Frame",{Position=U(x,y),Size=U(d,d),BackgroundTransparency=1,Active=false})
    circle(f,1,1,d-2,c,.33)
    circle(f,4,4,d-8,c,.73)
    for i=0,3 do
        local a=i*math.pi/2
        line(f,d*.5+math.cos(a)*(d*.35)-1,d*.5+math.sin(a)*(d*.35)-3,2,6,c,.12,i*90)
    end
    return f
end
return Art