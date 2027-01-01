-- Event-driven local visuals for server-authorized wardrobe slots.
-- No physical collisions, remotes, asset IDs, particles, or per-frame instances.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Rep=game:GetService("ReplicatedStorage")
local W=require(Rep.Shared.ExpeditionWearables)
local me=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local navy,gold,cream,blue,mint=hex("17364D"),hex("F1B35B"),hex("FFF1CF"),hex("5AA9E5"),hex("63E5D1")
local records={}
local compass=nil
local function make(parent,class,props)
 local o=Instance.new(class)
 for k,v in pairs(props) do o[k]=v end
 o.Parent=parent
 return o
end
local function ornament(folder,anchor,name,size,offset,color,kind,shape)
 local p=make(folder,"Part",{Name=name,Size=size,CFrame=anchor.CFrame*offset,Color=color,
  Material=kind or Enum.Material.SmoothPlastic,Shape=shape or Enum.PartType.Block,
  Anchored=false,Massless=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
 make(p,"WeldConstraint",{Part0=anchor,Part1=p})
 return p
end
local function front(anchor,y,z)
 return C(0,y,-anchor.Size.Z*.5-(z or .08))
end
local function build(slot,id,anchor,folder,ours,low,record)
 local metal=Enum.Material.Metal
 if slot=="trail" then
  local hot=id=="solar_trail"
  local tone=if hot then gold else hex("C98050")
  if not low then
   local a=make(anchor,"Attachment",{Name="ExpeditionTrailA",Position=V(-.55,-anchor.Size.Y*.42,anchor.Size.Z*.55)})
   local b=make(anchor,"Attachment",{Name="ExpeditionTrailB",Position=V(.55,-anchor.Size.Y*.42,anchor.Size.Z*.55)})
   table.insert(record.extra,a); table.insert(record.extra,b)
   make(folder,"Trail",{Name="ExpeditionRibbon",Attachment0=a,Attachment1=b,Color=ColorSequence.new(tone,if hot then cream else gold),
    Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(1,1)}),
    Lifetime=if hot then .42 else .3,MinLength=.22,MaxLength=8,LightEmission=if hot then .45 else .12,FaceCamera=true})
  end
  ornament(folder,anchor,"Trail clasp",V(.38,.18,.12),C(0,-anchor.Size.Y*.35,anchor.Size.Z*.5+.07),tone,metal)
 elseif slot=="badge" then
  local at=front(anchor,.26,.11)*C(anchor.Size.X*.26,0,0)
  ornament(folder,anchor,"Cobalt enamel",V(.42,.42,.12),at*A(0,0,math.pi/4),blue,metal)
  ornament(folder,anchor,"Badge center",V(.23,.23,.08),at*C(0,0,-.085)*A(0,0,math.pi/4),cream)
 elseif slot=="charm" then
  local at=front(anchor,-.26,.13)
  ornament(folder,anchor,"Charm base",V(.39,.09,.22),at*C(0,-.19,0),navy,metal)
  ornament(folder,anchor,"Lighthouse charm",V(.18,.33,.18),at,cream,metal)
  ornament(folder,anchor,"Copper stripe",V(.19,.08,.19),at*C(0,-.035,0),gold)
  ornament(folder,anchor,"Lantern bead",V(.24,.12,.24),at*C(0,.21,0),gold,Enum.Material.Neon)
  ornament(folder,anchor,"Charm cap",V(.29,.07,.29),at*C(0,.30,0),navy,metal)
 elseif slot=="crest" then
  local y=anchor.Size.Y*.5
  ornament(folder,anchor,"Crest base",V(.72,.09,.3),C(0,y+.05,0),navy,metal)
  for i=-1,1 do
   local color=if i==0 then mint elseif i<0 then hex("B1A5F0") else gold
   ornament(folder,anchor,"Prism facet",V(.2,if i==0 then .36 else .23,.2),C(i*.26,y+.16,0)*A(0,math.pi/4,if i==0 then 0 else i*.22),color,metal)
  end
 elseif slot=="signal" then
  local at=front(anchor,-.02,.11)*C(-anchor.Size.X*.27,0,0)
  ornament(folder,anchor,"Signal pin",V(.34,.34,.11),at*A(0,0,math.pi/4),gold,metal)
  ornament(folder,anchor,"Signal needle",V(.07,.25,.07),at*C(0,0,-.08)*A(0,0,-.6),navy)
  if ours then
   local gui=make(folder,"BillboardGui",{Name="PersonalHarborCompass",Adornee=anchor,
    Size=UDim2.fromOffset(116,24),StudsOffsetWorldSpace=V(0,3.5,0),MaxDistance=65,AlwaysOnTop=false,Enabled=false})
   local word=make(gui,"TextLabel",{Size=UDim2.fromScale(1,1),Text="",TextColor3=cream,
    TextSize=12,Font=Enum.Font.FredokaOne,TextStrokeColor3=Color3.fromHex("291B24"),TextStrokeTransparency=.12,BackgroundColor3=navy,BackgroundTransparency=.24,BorderSizePixel=0})
   make(word,"UICorner",{CornerRadius=UDim.new(0,6)})
     make(word,"UIStroke",{Name="HarborLabelRim",ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.fromHex("86DFF1"),Thickness=2})
   compass={gui=gui,word=word,anchor=anchor}
  end
 end
end
local function clearSlot(record,slot)
 local old=record.slots[slot]
 if not old then return end
 if slot=="signal" and record.player==me then compass=nil end
 old.folder:Destroy()
 for _,obj in ipairs(old.extra) do obj:Destroy() end
 record.slots[slot]=nil
end
local function sync(record)
 local char=record.player.Character
 local low=me:GetAttribute("LowFX")==true
 if char~=record.char then
  if record.desc then record.desc:Disconnect(); record.desc=nil end
  for _,slot in ipairs(W.Slots) do clearSlot(record,slot) end
  record.char=char
  if char then
   record.desc=char.DescendantAdded:Connect(function(obj)
    if obj:IsA("BasePart") and (obj.Name=="Head" or obj.Name=="UpperTorso" or obj.Name=="Torso" or obj.Name=="HumanoidRootPart") then sync(record) end
   end)
  end
 end
 for _,slot in ipairs(W.Slots) do
  local id=record.player:GetAttribute("ExpeditionWearable_"..slot)
  local item=if type(id)=="string" then W.Items[id] else nil
  local anchor=char and (if slot=="trail" then char:FindFirstChild("HumanoidRootPart")
   elseif slot=="crest" then char:FindFirstChild("Head")
   else char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"))
  local existing=record.slots[slot]
  local want=item and item.slot==slot and anchor and anchor:IsA("BasePart")
  if existing and (not want or existing.id~=id or existing.anchor~=anchor or (slot=="trail" and existing.low~=low)) then
   clearSlot(record,slot); existing=nil
  end
  if want and not existing then
   local folder=make(char,"Folder",{Name="ExpeditionWearable_"..slot})
   local new={folder=folder,id=id,anchor=anchor,low=low,extra={}}
   record.slots[slot]=new
   build(slot,id,anchor,folder,record.player==me,low,new)
  end
 end
end
local function unwatch(pl)
 local record=records[pl]
 if not record then return end
 records[pl]=nil
 for _,c in ipairs(record.connections) do c:Disconnect() end
 if record.desc then record.desc:Disconnect() end
 for _,slot in ipairs(W.Slots) do clearSlot(record,slot) end
end
local function watch(pl)
 if records[pl] then return end
 local record={player=pl,slots={},connections={}}
 records[pl]=record
 for _,slot in ipairs(W.Slots) do
  table.insert(record.connections,pl:GetAttributeChangedSignal("ExpeditionWearable_"..slot):Connect(function() sync(record) end))
 end
 table.insert(record.connections,pl:GetPropertyChangedSignal("Character"):Connect(function() sync(record) end))
 sync(record)
end
local links={}
table.insert(links,Players.PlayerAdded:Connect(watch))
table.insert(links,Players.PlayerRemoving:Connect(unwatch))
for _,pl in ipairs(Players:GetPlayers()) do watch(pl) end
table.insert(links,me:GetAttributeChangedSignal("LowFX"):Connect(function() for _,rec in pairs(records) do sync(rec) end end))
-- Personal signal pin: directional prompt toward the real bank origin, never
-- replacing the free standard cues. Low FX keeps direction but removes pulse.
local elapsed=0
local arrows={"\u{2191}","\u{2197}","\u{2192}","\u{2198}","\u{2193}","\u{2199}","\u{2190}","\u{2196}"}
table.insert(links,Run.Heartbeat:Connect(function(dt)
 if not compass then return end
 elapsed+=dt; if elapsed<.1 then return end; elapsed%=.1
 local p=compass.anchor.Position
 local camera=workspace.CurrentCamera
 local d=V(-p.X,0,-p.Z)
 local show=camera~=nil and d.Magnitude>13 and d.Magnitude<=125 and me:GetAttribute("SecretObbyActive")~=true
 compass.gui.Enabled=show
 if not show then return end
 local look=camera.CFrame.LookVector
 local f=V(look.X,0,look.Z)
 if f.Magnitude<.05 then f=V(compass.anchor.CFrame.LookVector.X,0,compass.anchor.CFrame.LookVector.Z) end
 if f.Magnitude<.05 then return end
 f=f.Unit
 local right=V(-f.Z,0,f.X)
 local direction=math.atan2(d:Dot(right),d:Dot(f))
 local index=math.floor(direction/(math.pi/4)+.5)%8+1
 compass.word.Text="HARBOR  "..arrows[index]
 compass.word.BackgroundTransparency=if me:GetAttribute("LowFX")==true then .24 else .24+.07*math.sin(workspace:GetServerTimeNow()*3)
end))
script.Destroying:Connect(function()
 for _,c in ipairs(links) do c:Disconnect() end
 for pl in pairs(records) do unwatch(pl) end
end)
