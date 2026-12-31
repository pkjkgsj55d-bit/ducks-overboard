-- Original vector motifs: no image IDs, uploads, or external UI assets.
local Art={}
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
    local f=make(parent,"Frame",{Position=U(x,y),Size=U(d,d),BackgroundTransparency=1})
    circle(f,1,1,d-2,c,.36)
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
return Art
