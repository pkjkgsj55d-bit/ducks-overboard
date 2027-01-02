-- A seasonal page of the market. Uses the same pet models, price and odds as a hatch.
local Identity=require(script.Parent:WaitForChild("EggIdentity"))
local Inventory=require(script.Parent:WaitForChild("PetUiInventory"))
local Catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetCatalog"))
local hex,U=Color3.fromHex,UDim2.fromOffset
local snow,lemon,berry,lime=hex("FFF8EF"),hex("FFF265"),hex("580D2A"),hex("ADFF38")
return function(ui,state,width,low)
    local egg=Catalog.LimitedEgg
    local pool,live=Inventory.odds(state,egg)
    local total,featured=0,nil
    local visible={}
    for _,e in ipairs(pool) do
        total+=e.weight
        if e.weight>0 then
            table.insert(visible,e)
            if e.id==egg.featured then featured=e end
        end
    end
    local wide=width>=450
    local cols=math.clamp(math.floor((width-12)/112),2,5)
    local pitch=math.floor((width-12)/cols)
    local header=if wide then 111 else 155
    local first=header+(if featured then 119 else 0)
    local top=first+30
    local card=ui.row(top+math.ceil(#visible/cols)*123+10,1)
    card.Name="EggCard_"..egg.id
    local panel=ui.frame(card,0,0,width,header,hex("E90D28"),14)
    ui.gradient(panel,hex("610F24"),hex("EE1D31"),-17)
    panel.ClipsDescendants=true
    local function label(parent,x,y,w,h,str,size,color)
        local t=ui.text(parent,x,y,w,h,str,size,color,false,Enum.Font.FredokaOne)
        t.TextStrokeColor3=hex("320B1D")
        t.TextStrokeTransparency=.08
        return t
    end
    local function view(parent,x,y,w,h)
        return ui.make(parent,"ViewportFrame",{BackgroundTransparency=1,Position=U(x,y),Size=U(w,h)})
    end
    -- Cropped rays and snow glints stay static even when the portrait animates.
    for i=-4,4 do
        local beam=ui.frame(panel,48-width,48,width*2,11,hex("FFAB88"),4)
        beam.BackgroundTransparency=.89
        beam.Rotation=i*19
    end
    for i=1,12 do
        local a=if i%3==0 then 8 else 4
        local glint=ui.frame(panel,(i*71)%(width-10),4+(i*43)%91,a,a,snow,1)
        glint.Rotation=45
        glint.BackgroundTransparency=.35
    end
    local ew=if wide then 112 else 86
    local icon=view(panel,0,0,ew,104)
    icon.Name="EggIcon"
    table.insert(ui.cleanups,Identity.mount(icon,egg))
    local right=if wide then math.min(195,math.floor(width*.34)) else 8
    local w=width-ew-right
    label(panel,ew,5,w,22,"NEW!   LIMITED TIME",if wide then 17 else 13,lemon)
    label(panel,ew,25,w,43,egg.name,math.min(35,math.floor(w/7.7)),snow)
    label(panel,ew,67,w,34,"Dec – Jan UTC\nAt the "..Catalog.eggById(egg.station).name.." stand",12,lemon)
    local x=if wide then width-right else 10
    local bw=if wide then right-10 else width-20
    local y=if wide then 19 else 103
    local b=ui.button(panel,x,y,bw,45,"Hatch  •  "..egg.cost.." tokens",lime)
    b.Name="HatchEgg"
    b.TextSize=if bw<160 then 15 else 18
    ui.edge(b,hex("344610"),.06,2)
    local status=label(if wide then panel else card,x,if wide then 69 else header,bw,22,"",12,snow)
    status.Name="EggStatus"
    b.Activated:Connect(function() ui.request(egg) end)
    if not wide then first+=22;top+=22;header+=22;card.Size=UDim2.new(1,-5,0,card.Size.Y.Offset+22) end
    if featured then
        local pet=Catalog.Pets[featured.id]
        local well=ui.frame(card,5,header+4,width-10,112,berry,12)
        ui.gradient(well,hex("351129"),hex("9F1A37"),10)
        local portraitW=if wide then 124 else 76
        local hero=view(well,0,1,portraitW,96)
        hero.Name="FeaturedPet"
        ui.mount(hero,featured.id,not low,portraitW/96)
        label(well,0,85,portraitW,24,ui.percent(featured.weight,total),19,lemon)
        local tw=width-portraitW-17
        label(well,portraitW,4,tw,22,pet.name,if wide then 21 else 15,snow)
        label(well,portraitW,27,tw,20,pet.rarity.."  •  "..pet.skill,if wide then 15 else 12,lemon)
        local cooldown=state.passiveIntervals and state.passiveIntervals.Normal
        local auto=if cooldown then "Auto rescue  •  "..cooldown.."s cooldown" else "Auto rescue while equipped"
        local tip=ui.text(well,portraitW,47,tw,63,auto.."\nMove within "..pet.scoopRadius.." studs of a duck with room in your flock.",if wide then 15 else 11,snow)
        tip.Name="AutoRescue"
    end
    label(card,6,first,width-12,27,if live then "POSSIBLE PETS   •   LIVE ODDS" else "POSSIBLE PETS   •   BASE ODDS",13,lemon)
    for i,e in ipairs(visible) do
        local pet=Catalog.Pets[e.id]
        local accent=ui.rarity(pet)
        local cw=pitch-6
        local tile=ui.frame(card,8+(i-1)%cols*pitch,top+math.floor((i-1)/cols)*123,cw,117,hex("1B1B39"),10)
        tile.Name="Chance_"..e.id
        ui.gradient(tile,pet.color:Lerp(berry,.54),hex("15182D"),90)
        ui.edge(tile,accent,.26,1)
        local vp=view(tile,1,0,cw-2,67)
        ui.mount(vp,e.id,false,(cw-2)/67)
        label(tile,2,50,cw-4,22,ui.percent(e.weight,total),16,snow)
        label(tile,3,72,cw-6,27,pet.name,12,snow)
        label(tile,3,98,cw-6,16,pet.rarity,11,accent)
    end
    return {button=b,distance=status,egg=egg,accent=lime,adjusted=live}
end
