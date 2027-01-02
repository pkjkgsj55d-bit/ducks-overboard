-- A read-only clock for each equipped copy. Only a server pickup can light a chip.
local Hud={}
Hud.__index=Hud
local U=UDim2.fromOffset
local hex=Color3.fromHex
local ink,muted,mint,gold=hex("091722"),hex("B1C7C9"),hex("8CE8DA"),hex("FFD36A")
local accent={Normal=mint,Gold=gold,Diamond=hex("8FF1FF"),Prismatic=hex("FFC0F1")}
local function occupied(player)
    local limit=player:GetAttribute("CarryLimit")
    local flock=player:GetAttribute("Flock") or ""
    if not limit or flock=="" then return false end
    local _,commas=flock:gsub(",","")
    return commas+1>=limit
end

function Hud.new(parent,player,pets,frame,text)
    local strip=frame(parent,0,0,1,1,ink,0)
    strip.Name="AutoRescue"
    strip.Visible=false
    strip.BackgroundTransparency=1
    -- Small duck profile next to the instruction. No image downloads.
    frame(strip,2,7,14,7,gold,5)
    frame(strip,10,2,8,8,gold,5)
    frame(strip,15,4,2,2,ink,1)
    frame(strip,17,7,4,2,hex("FF9951"),1)
    frame(strip,4,8,7,3,hex("FFF4D7"),2)
    local hint=text(strip,26,0,165,17,"",12,mint,true)
    hint.Name="Hint"
    hint.TextWrapped=false
    local chips={}
    for i=1,4 do
        local cell=frame(strip,0,0,1,20,ink,6)
        cell.Name="AutoSlot"..i
        local index=text(cell,1,0,11,18,tostring(i),11,mint,false)
        index.Name="Rescuer"
        index.TextWrapped=false
        local label=text(cell,12,0,32,18,"",10,muted,false)
        label.Name="Status"
        label.TextWrapped=false
        local fill=frame(cell,4,18,1,2,mint,1)
        fill.Name="Charge"
        chips[i]={cell=cell,index=index,label=label,fill=fill}
    end
    return setmetatable({strip=strip,player=player,pets=pets,hint=hint,chips=chips,hits={},nextDraw=0},Hud)
end

function Hud:sync(snapshot)
    if type(snapshot)~="table" or type(snapshot.slots)~="table" then snapshot=nil end
    if not snapshot or not self.clock or snapshot.character~=self.clock.character or snapshot.zone~=self.clock.zone then table.clear(self.hits) end
    self.clock=snapshot
    self.nextDraw=0
end

local function onDeck(clock,player)
    return type(clock)=="table" and clock.enabled and clock.character~=nil and clock.character==player.Character
        and clock.zone==(player:GetAttribute("MapZone") or "starter")
end

function Hud:pulse(state,id,extra)
    if type(extra)~="table" or typeof(extra.aim)~="Vector3" then return false end
    local i=extra.slot
    local key=type(state.equippedSlots)=="table" and state.equippedSlots[i]
    local pet=key and type(state.inventory)=="table" and state.inventory[key]
    local clock=extra.passiveClock
    local row=type(clock)=="table" and type(clock.slots)=="table" and clock.slots[i]
    if not self.chips[i] or not pet or pet.species~=id or pet.variant~=extra.variant or pet.tier~=extra.tier
        or extra.key~=key or type(row)~="table" or row.key~=key or not onDeck(clock,self.player)
        or type(row.readyAt)~="number" or row.readyAt~=row.readyAt then return false end
    local previous=self.clock and self.clock.slots[i]
    if previous and previous.key==key and onDeck(self.clock,self.player) and type(previous.readyAt)=="number"
        and (previous.readyAt>row.readyAt or self.hits[i]==row.readyAt) then return false end
    self:sync(clock)
    self.hits[i]=row.readyAt
    return true
end

function Hud:layout(width,count)
    local w=width-16
    self.strip.Position=U(8,5)
    self.strip.Size=U(w,38)
    self.hint.Size=U(w-26,17)
    self.hint.TextSize=if w<200 then 11 else 12
    local gap=4
    local cw=math.floor((w+gap)/count)-gap
    local labelX=if count==1 then cw-54 elseif cw>=90 then 30 else 12
    for i,c in ipairs(self.chips) do
        c.cell.Visible=i<=count
        c.cell.Position=U((i-1)*(cw+gap),18)
        c.cell.Size=U(cw,20)
        c.index.Size=U(labelX-1,18)
        c.label.Position=U(labelX,0)
        c.label.Size=U(cw-labelX-1,18)
        c.label.TextSize=if cw<53 then 10 else 12
    end
end

function Hud:render(state,server,visible,width)
    local clock=self.clock
    local count=state.equippedSlots and #state.equippedSlots or 0
    local show=visible and count>0 and count<=4 and state.inventoryVersion==2 and clock~=nil
        and type(state.inventory)=="table" and type(state.passiveIntervals)=="table" and (state.preview or "")=="" and not self.player:GetAttribute("SecretObbyActive")
    local note=show and self.player.PlayerGui:FindFirstChild("SecretNote")
    if note and note.Enabled then show=false end
    self.strip.Visible=show
    if not show then self.count=0; return 0 end
    if self.count~=count or self.width~=width then
        self.count,self.width=count,width
        self:layout(width,count)
        self.nextDraw=0
    end
    if server<self.nextDraw then return 42 end
    self.nextDraw=server+.1
    local active=onDeck(clock,self.player)
    local full=occupied(self.player)
    local caught,rescuer=0,nil
    for i,key in ipairs(state.equippedSlots) do
        local c=self.chips[i]
        local pet=state.inventory[key]
        local species=pet and self.pets[pet.species]
        local row=clock.slots[i]
        local interval=pet and state.passiveIntervals[pet.tier]
        local armed=active and type(interval)=="number" and interval>0 and type(row)=="table" and row.key==key and type(row.readyAt)=="number" and row.readyAt==row.readyAt
        local left=if armed then math.max(0,row.readyAt-server) else 0
        local hit=armed and self.hits[i]==row.readyAt and left>interval-1.1
        local color=if hit then gold else (pet and accent[pet.tier]) or muted
        local lit=hit or (armed and left==0 and not full)
        c.cell.BackgroundColor3=if lit then color else ink
        c.index.Text=if count==1 and species then species.name else tostring(i)
        c.index.TextColor3=if lit then ink else color
        c.label.TextColor3=if lit then ink else muted
        c.label.Text=if hit then "+1" elseif not armed then "–" elseif left>0 then math.ceil(left).."s"
            elseif full then "Full" else "Ready"
        c.fill.Visible=armed and left>0 and not hit or false
        if c.fill.Visible then
            c.fill.BackgroundColor3=color
            c.fill.Size=U(math.floor((c.cell.Size.X.Offset-8)*math.clamp(1-left/interval,0,1)),2)
        end
        if hit then caught+=1;rescuer=species end
    end
    self.hint.TextColor3=if full or caught>0 then gold else mint
    self.hint.Text=if not clock.enabled then "Auto rescue unavailable" elseif full then "Full • Bank your flock"
        elseif not active then "Auto • Enter a rescue lane"
        elseif caught==1 and rescuer then rescuer.name.."  +1 duck"
        elseif caught>1 then "Auto • "..caught.." ducks joined"
        elseif clock.zone~="starter" then "Auto only • Move near ducks"
        else "Auto • Move near ducks"
    return 42
end

return Hud
