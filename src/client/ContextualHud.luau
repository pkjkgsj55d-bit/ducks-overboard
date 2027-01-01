-- Original harbor activity cards and shared responsive secondary slot.
-- No gameplay state or authority; the existing replicated UI owns every value.
local R=require(script.Parent:WaitForChild("HarborRail"))
local H=require(script.Parent:WaitForChild("HudLayout"))
local Input=game:GetService("UserInputService")
local C={}
local function hex(s) return Color3.fromHex(s) end
function C.card(o,accent)
    o.BackgroundColor3=hex("FFFFFF")
    o.BackgroundTransparency=0
    o.BorderSizePixel=0
    for _,v in ipairs(o:GetChildren()) do
        if v:IsA("UICorner") then v:Destroy() end
    end
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,11);c.Parent=o
    -- A gradient directly on a TextLabel/TextButton can tint its glyphs.
    if o:IsA("TextLabel") or o:IsA("TextButton") then o.BackgroundColor3=hex("203F56")
    else R.gradient(o,"30566C","152B43",90) end
    local edge=R.rim(o,R.Palette.ink,3)
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local lip=R.shape(o,.035,.04,.93,.075,accent or R.Palette.spray,.5)
    lip.Name="ActivityHighlight"
    return edge
end
function C.label(o,bold)
    o.Font=if bold then Enum.Font.FredokaOne else Enum.Font.GothamBold
    o.TextStrokeColor3=hex(R.Palette.ink)
    o.TextStrokeTransparency=if bold then .12 else .55
end
function C.layout(w,h,touch,width,height,note)
    if w<300 or h<320 then return {visible=false,x=0,y=0,w=width,h=height} end
    local rail=R.layout(w,h,touch)
    local bottom=0
    for _,q in pairs(rail.nav) do bottom=math.max(bottom,q.y+q.h) end
    local top=H.top(w,h,6)
    local left=math.floor((w-top.width*top.scale)/2)
    local x,y
    if w>=940 and h>=410 then
        x=w-width-12;y=8
        if rail.wallet.x+rail.wallet.w>x-4 and rail.wallet.x<x+width+4 and rail.wallet.y<y+height+4 then y=rail.wallet.y+rail.wallet.h+8 end
        if note then y=math.max(y+79,math.ceil(top.toastY+40)) end
    elseif w>=h and h<410 then
        y=math.max(bottom+8,math.ceil(top.toastY+40))
        x=8
        if note then
            x=math.max(238+20,math.floor((w-width)/2))
            width=math.min(width,w-x-172)
        else width=math.min(width,math.max(170,left+40)) end
    elseif w>=h and w<940 and h<550 and left>=135 then
        -- Mid-landscape rail reflows below the objective; the vacant top
        -- side strips remain safe for secondary cards, unlike the wallet row.
        width=math.min(width,left-16)
        x=if note then w-width-8 else 8
        y=8
    elseif w<h and h>=740 and w>=372 then
        x=math.max(100,w-width-10);y=math.ceil(top.toastY+40)
        width=math.min(width,w-x-8)
        if note then y=math.max(y+79,math.ceil(top.toastY+40)) end
    else
        x=math.max(8,math.floor((w-width)/2))
        y=math.max(bottom,rail.wallet.y+rail.wallet.h)+8
        width=math.min(width,w-x-8)
    end
    if note then
        height=math.min(height,math.max(76,h-y-104))
        if touch and w>=940 and h>=410 then
            -- Wide touch windows retain actual Sprint controls. Keep a
            -- readable transient note to their left instead of clipping it
            -- over RUN/LOCK (short landscape vs tablet in Sprint.layout).
            local right,bottom=if math.min(w,h)>500 then 190 else 106,if math.min(w,h)>500 then 100 else 22
            local lockX,lockY=w-right-16-50,h-bottom-76-50
            local runX,runY=w-right-66,h-bottom-66
            if (x<lockX+50 and x+width>lockX and y<lockY+50 and y+height>lockY)
                or (x<runX+66 and x+width>runX and y<runY+66 and y+height>runY) then
                x=math.max(8,math.min(x,math.min(lockX,runX)-8-width))
            end
        end
        if touch and w<h and h<740 then
            local room=h-y-210
            if room>=76 then height=math.min(height,room) else x=8;width=math.min(width,w-166) end
        end
    end
    return {visible=y+height<=h-96,x=x,y=y,w=width,h=height}
end
function C.place(gui,o,width,height,note)
    local v=gui.AbsoluteSize
    if v.X<100 or v.Y<100 then return {visible=true} end
    local q=C.layout(v.X,v.Y,Input.TouchEnabled==true,width,height,note)
    o.AnchorPoint=Vector2.zero
    o.Position=UDim2.fromOffset(q.x,q.y)
    o.Size=UDim2.fromOffset(q.w,q.h)
    return q
end
function C.blocked(player,gui,allowObby)
    for _,a in ipairs({"LocalPetPanelOpen","LocalRescueJournalOpen","LocalUpgradeOpen","LocalFastTravelOpen","MapTransitActive"}) do
        if player:GetAttribute(a)==true then return true end
    end
    if not allowObby and player:GetAttribute("SecretObbyActive")==true then return true end
    local pg=gui.Parent; if not pg then return true end
    local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
    if not char or not char:IsDescendantOf(workspace) or not root or root.Parent~=char then return true end
    local lookout=pg:FindFirstChild("Lookout")
    if lookout and lookout:IsA("ScreenGui") and lookout.DisplayOrder>=5 then return true end
    local t=player:GetAttribute("PortalTransition")
    return (type(t)=="string" and t:find("|loading|",1,true)~=nil)
        or pg:FindFirstChild("HatchCinema")~=nil or pg:FindFirstChild("HarborLoading")~=nil or pg:FindFirstChild("PortalTravel")~=nil
end
function C.activity(gui,excludeNote)
    local pg=gui.Parent
    if not pg then return false end
    for _,name in ipairs({"PierDash","FireflyGlade","SecretNote"}) do
        local g=pg:FindFirstChild(name)
        if g and g~=gui and g.Enabled and (name~="SecretNote" or not excludeNote) then return true end
    end
    local obby=pg:FindFirstChild("SecretObbyStatus")
    local card=obby and obby:FindFirstChildOfClass("Frame")
    return obby~=gui and card~=nil and card.Visible
end
return table.freeze(C)
