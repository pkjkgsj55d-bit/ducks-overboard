-- Actual PetClient event handlers against actual Dock/PetService. Only rendering is stubbed.
VERBOSE=false
clock=800 -- strict mock UTC clock is 1000 + clock, so starts at 1800
os=table.clone(os) os.clock=function() return clock end
SRC.PetVisuals=[=[
return {mountPreview=function(view,id,animated) return function() end end,follow=function() end,cleanup=function() end,hatch=function() return nil,.75 end,skip=function() end,skill=function() end,cancelSkill=function() end}
]=]
LASTINPUT=Enum.UserInputType.Touch
local rolls={1,2000,1,2000,1,2000,1,2000}
local calls=0
Random.new=function() return {NextInteger=function() calls+=1 return assert(rolls[calls],"unexpected RNG") end} end
local server={}
runScript("Dock",server) step(1/30)
local p,r=addPlayer("UI",750,330,2)
Players.PlayerAdded:Fire(p)
p:SetAttribute("LowFX",true)
local function advance(seconds) for _=1,math.ceil(seconds*30) do step(1/30) end end
advance(.2)
local Pet=assert(server.cache.PetService)
for _=1,3 do Pet.bank(p,6); advance(.1) end
local ctx={player=p}
runScript("PetClient",ctx)
local gui=p.PlayerGui.PetLookout
setSize(gui,750,330)
advance(.3)
local function state() return assert(petState.UI) end
local function byName(n)
 for _,x in ipairs(gui:GetDescendants()) do if x.Name==n then return x end end
end
local function button(t)
 for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextButton") and x.Text==t and x.Visible then return x end end
end
local function click(b)
 assert(b,"button missing")
 b.Activated:Fire() advance(.25)
end
local function launcher()
 for _,x in ipairs(gui:GetChildren()) do if x:IsA("TextButton") and (x.Text:find("TOKENS",1,true) or x.Text=="COMPANIONS") then return x end end
end
local function hatch()
 click(launcher())
 click(button("EGGS"))
 click(button("HATCH  /  40"))
 advance(1.25)
end
hatch()
assert(state().inventoryVersion==2 and #state().equippedSlots==0)
local key=next(state().inventory)
assert(key and state().inventory[key].variant~="Normal")
-- Actual persistent first-hatch controls, not a detached numeric mock.
-- ScreenGui sizes are already CoreUISafeInsets coordinates in the client.
local function revealTouch(w,h)
 setSize(gui,w,h);advance(.25)
 local add,later=button("ADD TO TEAM"),button("Later")
 assert(add and later and add.Parent==later.Parent,"persistent reward choices")
 local card=add.Parent
 local scale=assert(card:FindFirstChildOfClass("UIScale")).Scale
 local function effective(b)
  local own=b:FindFirstChildOfClass("UIScale")
  return b.Size.X.Offset*scale*(own and own.Scale or 1),b.Size.Y.Offset*scale*(own and own.Scale or 1)
 end
 local aw,ah=effective(add);local lw,lh=effective(later)
 assert(aw>=44 and ah>=44 and lw>=44 and lh>=44,string.format("reveal touch target %dx%d Add %.1f Later %.1f",w,h,ah,lh))
 assert(card.Size.X.Offset*scale<=w-24+.01 and card.Size.Y.Offset*scale<=h-24+.01,"reward card inside safe area")
 assert(add.Position.X.Offset>=0 and add.Position.X.Offset+add.Size.X.Offset<=card.Size.X.Offset)
 assert(later.Position.X.Offset>=0 and later.Position.X.Offset+later.Size.X.Offset<=card.Size.X.Offset)
 assert(add.Position.Y.Offset+add.Size.Y.Offset<=later.Position.Y.Offset and later.Position.Y.Offset+later.Size.Y.Offset<=card.Size.Y.Offset)
 print(string.format("REVEAL %dx%d Add %.1f Later %.1f",w,h,ah,lh))
end
for _,size in ipairs({{280,500},{296,544},{320,568},{360,640},{390,844},{750,330},{844,390},{1366,768}}) do revealTouch(size[1],size[2]) end
setSize(gui,750,330);advance(.25)
click(button("ADD TO TEAM"))
assert(#state().equippedSlots==1 and state().equippedSlots[1]==key,"first reveal must equip exact awarded stack")
for _=1,3 do hatch() end
assert(state().inventory[key].count==4)
click(launcher())
click(button("PETS"))
for _=1,3 do click(byName("SelectedPetEquip")) end
assert(#state().equippedSlots==4,"four adds from actual selected stack UI")
click(button("TEAM"))
for i=1,4 do assert(byName("TeamSlot"..i),"missing slot "..i) end
local statsShown=false
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find("250x credit",1,true) and x.Text:find("10x earned luck",1,true) and x.Text:find("PRACTICE",1,true) then statsShown=true end end
assert(statsShown,"authoritative team credit/luck/practice banner missing")
for i=4,2,-1 do click(byName("RemoveSlot"..i)) end
assert(#state().equippedSlots==1 and state().duckMultiplier==250 and state().luckMultiplier==10)
click(button("PETS"))
click(byName("SelectedPetStacks"))
click(byName("FuseStack1"))
assert(byName("FusionConfirm").Visible and state().inventory[key].count==4,"confirm before mutation")
click(button("CANCEL"))
assert(state().inventory[key].count==4)
click(byName("FuseStack1"))
click(button("FUSE 3 → 1"))
assert(state().inventory[key].count==1 and #state().equippedSlots==1)
local gold
for k,v in pairs(state().inventory) do if v.tier=="Gold" then gold=v end end
assert(gold and gold.count==1 and gold.variant==state().inventory[key].variant)
click(button("PETS"))
local selectedGold=false
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find("Gold ×1",1,true) then selectedGold=true end end
assert(selectedGold,"fusion output stack not selected")
click(button("EGGS"))
local label,variant=false,false
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") then if x.Text:find("Luck-adjusted odds / active guarantees included",1,true) then label=true end; if x.Text:find("20%",1,true) and x.Text:find("separate earned roll",1,true) then variant=true end end end
assert(label and variant,"actual adjusted odds or separate active 20% variant label missing")
local expected=string.format("%.2f%%",state().eggOdds.harbor[3].weight/100)
local precise=false
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text==expected then precise=true end end
assert(precise,"exact basis-point odds label missing")
local expectedNames={"Tideglass Crab\nUncommon","Aurora Ray\nEpic","Crown Nautilus\nLegendary","Abyss Oracle\nSecret"}
for _,name in ipairs(expectedNames) do
 local seen=false
 for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text==name then seen=true end end
 assert(seen,"expanded drop table missing "..name)
end
local riftCopy=false
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find("ALTERNATE MYTHICS: Moth + Hydra",1,true) and x.Text:find("Same base tier odds",1,true) then riftCopy=true end end
assert(riftCopy,"Rift cost differentiation not disclosed")

local now=workspace:GetServerTimeNow()
local E=assert(server.cache.WorldEvents)
local expiry=E.at(now).endTime
assert(expiry-E.at(now).startTime==480 and now<expiry and E.at(now).event)
clock+=expiry-now; step(.1)
for _,x in ipairs(gui:GetDescendants()) do if x:IsA("TextLabel") then assert(not x.Text:find("separate earned roll",1,true),"expired variant label persisted") end end
setSize(gui,390,844) advance(.25)
click(button("TEAM"))
for i=1,4 do assert(byName("TeamSlot"..i)) end
-- Simulate an older server payload, proving the UI does not expose unimplemented V2 controls.
Rep.Dock.PetState:FireClient(p,{tokens=40,owned={sproutling=1},equipped="",phase="",preview="",cooldownUntil=0,marks={}})
advance(.2)
assert(not button("TEAM") and button("EQUIP"),"legacy fallback did not restore single equip UI")
print("PASS actual PetClient first reveal, four-slot adds/removes, confirm/cancel/fuse and odds at landscape + portrait")