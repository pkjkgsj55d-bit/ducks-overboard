-- ReplicatedFirst: mount native shapes immediately, then try the bundled illustration.
local RepFirst=game:GetService("ReplicatedFirst")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Rep=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local ok,Policy=pcall(function() return require(script.Parent:WaitForChild("LoadingPolicy",3)) end)
if not ok or not Policy then return end
local player=Players.LocalPlayer
if not player then return end
local pg=player:WaitForChild("PlayerGui",5)
if not pg then return end
local gui
local connections={}
local finished=false
local restoreSelection
local watchdog
local artwork
local function finish()
 if finished then return end
 finished=true
 if watchdog and task.cancel then pcall(task.cancel,watchdog); watchdog=nil end
 if restoreSelection then pcall(restoreSelection); restoreSelection=nil end
 for _,conn in ipairs(connections) do conn:Disconnect() end
 table.clear(connections)
 if gui then gui:Destroy(); gui=nil end
 if artwork then artwork:Destroy(); artwork=nil end
end
-- Four chunks keep each ModuleScript within the Studio source editor limit.
-- Decode once, after the first readiness check. Failure leaves the relief visible.
local function showHarborArt(art)
 if finished or not art.Visible or player:GetAttribute("LowFX") then return end
 local image
 local ok=pcall(function()
  local encoding=game:GetService("EncodingService")
  local chunks={}
  for i=1,4 do
   local module=script.Parent:FindFirstChild("HarborPlate"..i)
   if not module then return end
   chunks[i]=require(module)
  end
  if finished then return end
  local packed=encoding:Base64Decode(buffer.fromstring(table.concat(chunks)))
  local pixels=encoding:DecompressBuffer(packed,Enum.CompressionAlgorithm.Zstd)
  if buffer.len(pixels)~=512*288*4 then return end
  local size=Vector2.new(512,288)
  image=game:GetService("AssetService"):CreateEditableImage({Size=size})
  if not image then return end
  image:WritePixelsBuffer(Vector2.zero,size,pixels)
  local cover=Instance.new("ImageLabel")
  cover.Name="HarborRescue"
  cover.BackgroundTransparency=1
  cover.Size=UDim2.fromScale(1,1)
  cover.ScaleType=Enum.ScaleType.Crop
  cover.ImageContent=Content.fromObject(image)
  cover.ZIndex=3
  local corners=Instance.new("UICorner")
  corners.CornerRadius=UDim.new(.04,0)
  corners.Parent=cover
  cover.Parent=art
 end)
 if not ok or finished then
  if image then image:Destroy() end
 else
  artwork=image
 end
end
local function listen(signal,callback) table.insert(connections,signal:Connect(callback)) end
local function make(parent,class,props)
 local obj=Instance.new(class)
 for k,v in pairs(props) do obj[k]=v end
 obj.Parent=parent
 return obj
end
local U=UDim2.fromOffset
local S=UDim2.fromScale
local hex=Color3.fromHex
local navy,mid,deep,teal,glass,gold,cream=hex("08162D"),hex("102D49"),hex("10243C"),hex("377E86"),hex("79D3C5"),hex("FFC46B"),hex("FFF4D8")
local function frame(parent,name,color,pos,size,radius,rotation,alpha)
 local f=make(parent,"Frame",{Name=name,Position=pos,Size=size,BackgroundColor3=color,BackgroundTransparency=alpha or 0,BorderSizePixel=0,Rotation=rotation or 0})
 if radius then make(f,"UICorner",{CornerRadius=UDim.new(radius,0)}) end
 return f
end
local function label(parent,name,text,color,size,font)
 return make(parent,"TextLabel",{Name=name,Text=text,TextColor3=color,TextSize=size,Font=font or Enum.Font.Gotham,
  BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextWrapped=true})
end
local function line(parent,name,color,x,y,w,h,rotation)
 return frame(parent,name,color,S(x,y),S(w,h),.5,rotation)
end
-- ReplicatedFirst can run before Shared, the character and spatial parts
-- arrive. A model handle alone is not evidence that the player can see/play
-- the local area. This is presentation only: never signal readiness to Dock.
local Map
local function localDeck(char,root)
 if not char or not char:IsDescendantOf(workspace) or not root or not root:IsA("BasePart")
  or root.Parent~=char then return false end
 if not Map then
  local shared=Rep:FindFirstChild("Shared")
  local policy=shared and shared:FindFirstChild("MapExpansionPolicy")
  if not policy or not shared:FindFirstChild("RescueCellLayout") then return false end
  local ok,module=pcall(require,policy)
  if not ok or type(module)~="table" then return false end
  Map=module
 end
 local zone=player:GetAttribute("MapZone") or "starter"
 if zone~="starter" and not Map.Zones[zone] then return false end
 local pos=root.Position
 if not Map.onWalkable(zone,pos.X,pos.Z) then return false end
 local expansion=workspace:FindFirstChild("MapExpansionPreview")
 local model=if zone=="starter" then workspace:FindFirstChild("Harbor") else expansion and expansion:FindFirstChild(zone)
 if not model then return false end
 local linked=if zone=="starter" and expansion then expansion:FindFirstChild("StarterLink") else nil
 -- Include only the current world's authored support roots; unrelated
 -- character limbs, local effects and other worlds must not count.
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances=if linked then {model,linked} else {model}
 params.RespectCanCollide=true
 local hit=workspace:Raycast(pos,Vector3.new(0,-16,0),params)
 local part=hit and hit.Instance
 if not part or not part:IsA("BasePart") or not part.Anchored or not part.CanCollide or not part.CanQuery then return false end
 if not (part:IsDescendantOf(model) or (linked and part:IsDescendantOf(linked))) then return false end
 -- Shallow water beds are real support too, but not the dry arrival deck.
 return math.abs(hit.Position.Y-Map.Floor)<=.15
end
local function build()
 gui=make(nil,"ScreenGui",{Name="HarborLoading",ResetOnSpawn=false,DisplayOrder=1000,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
  IgnoreGuiInset=true,ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,ClipToDeviceSafeArea=true})
 local bg=frame(gui,"MidnightSea",navy,S(0,0),S(1,1))
 bg.Active=true
 make(bg,"UIGradient",{Color=ColorSequence.new(navy,mid),Rotation=18})
 -- Original stylized harbor relief: gold sun, pier boards, lighthouse, duck and companion glints.
 local art=frame(bg,"HarborArt",mid,U(0,0),U(0,0),.04)
 art.ClipsDescendants=true
 make(art,"UIGradient",{Color=ColorSequence.new(hex("153D54"),hex("3A707B")),Rotation=78})
 local sun=frame(art,"SunsetDisc",gold,S(.69,.07),S(.24,.24),.5)
 make(sun,"UIGradient",{Color=ColorSequence.new(hex("FFF0AF"),hex("E58B59")),Rotation=90})
 -- Horizon bands and pier are design silhouettes, not a pretend game world.
 frame(art,"Horizon",hex("C58C68"),S(0,.42),S(1,.10),nil,nil,.07)
 frame(art,"Sea",hex("16475D"),S(0,.52),S(1,.48))
 line(art,"WaveA",teal,-.06,.57,1.1,.12,-4)
 line(art,"WaveB",hex("277082"),.13,.68,.92,.08,4)
 line(art,"WaveC",glass,.40,.54,.64,.015,-8)
 line(art,"WaveD",hex("B8D9C8"),-.08,.80,.78,.021,4)
 line(art,"Dock",hex("523D43"),-.1,.88,1.25,.17,-4)
 line(art,"DockEdge",hex("B88A61"),-.12,.855,1.25,.023,-4)
 for i=1,8 do line(art,"Board",hex("9B755A"),i*.13-.12,.885,.015,.15,12) end
 local tower=frame(art,"Lighthouse",hex("F2D4AD"),S(.69,.23),S(.12,.37),.07)
 for i=1,3 do frame(tower,"Stripe",hex("A9515B"),S(0,.12+(i-1)*.32),S(1,.12)) end
 frame(art,"LampDeck",deep,S(.65,.20),S(.20,.04),.12)
 frame(art,"Lantern",gold,S(.70,.12),S(.10,.08),.06)
 frame(art,"Roof",deep,S(.675,.092),S(.15,.04),.4)
 line(art,"Beacon",gold,.29,.147,.40,.009,-10)
 line(art,"SupportL",deep,.685,.56,.025,.15,15)
 line(art,"SupportR",deep,.79,.56,.025,.15,-15)
 -- Duck / glossy companion silhouettes sit in front of the water.
 frame(art,"DuckBody",gold,S(.32,.70),S(.23,.13),.45)
 frame(art,"DuckHead",cream,S(.45,.62),S(.105,.105),.5)
 frame(art,"DuckBeak",hex("E89153"),S(.542,.68),S(.075,.036),.3)
 frame(art,"DuckEye",navy,S(.499,.645),S(.018,.018),.5)
 local pet=frame(art,"SeaGlassCompanion",glass,S(.14,.72),S(.14,.11),.36,12)
 make(pet,"UIGradient",{Color=ColorSequence.new(hex("D0FFF1"),teal),Rotation=80})
 line(art,"PetFin",hex("B8FBE3"),.14,.68,.07,.06,-34)
 local shade=frame(art,"VioletCompanion",hex("9F99EA"),S(.62,.69),S(.13,.13),.18,14)
 make(shade,"UIGradient",{Color=ColorSequence.new(hex("D8C5FF"),hex("7063A1")),Rotation=80})
 line(art,"Glint",cream,.69,.66,.025,.025,45)
 make(art,"UIStroke",{Color=hex("79A8AA"),Thickness=1,Transparency=.35})
 local content=frame(bg,"TitleAndStatus",navy,U(0,0),U(0,0),nil,nil,1)
 local eyebrow=label(content,"Eyebrow","HARBOR RESCUE  /  CREW ADVENTURE",glass,13,Enum.Font.GothamBold)
 local title=label(content,"GameTitle","DUCKS\nOVERBOARD!",cream,50,Enum.Font.GothamBlack)
 local subtitle=label(content,"Subtitle","Save the flock. Bring the light back.",gold,17,Enum.Font.GothamMedium)
 local tip=label(content,"Tip","TIP  •  Bring rescued ducks home to repair the lighthouse.",glass,13)
 local card=frame(content,"StatusCard",deep,U(0,0),U(0,0),.12)
 make(card,"UIStroke",{Color=teal,Transparency=.22,Thickness=1})
 local spin=frame(card,"CompassSpinner",teal,U(14,12),U(24,24),.5)
 frame(spin,"Needle",gold,S(.43,.04),S(.14,.45),.5)
 local status=label(card,"Status","Connecting to the harbor…",cream,15,Enum.Font.GothamBold)
 local detail=label(card,"Detail","Joining the experience",glass,12,Enum.Font.Gotham)
 local markers={}
 for i=1,3 do markers[i]=frame(card,"Stage"..i,teal,U(0,0),U(8,8),.5,nil,.60) end
 local skip=make(content,"TextButton",{Name="SkipLoading",Text="SHOW GAME WHILE LOADING",Font=Enum.Font.GothamBold,TextSize=13,TextColor3=cream,
  BackgroundColor3=mid,BorderSizePixel=0,AutoButtonColor=true,Visible=false,Selectable=true})
 make(skip,"UICorner",{CornerRadius=UDim.new(0,10)})
 make(skip,"UIStroke",{Color=glass,Thickness=1,Transparency=.38})
 local function layout()
  if finished then return end
  local v=gui.AbsoluteSize
  if v.X<40 or v.Y<40 then
   local cam=workspace.CurrentCamera
   v=if cam then cam.ViewportSize else Vector2.new(1024,720)
  end
  if v.X<100 or v.Y<150 then return end
  local l=Policy.layout(v.X,v.Y)
  art.Visible=l.artW>0
  local artHeight=math.min(l.artH,math.floor(l.artW*.74))
  art.Position=U(l.artX,l.artY+math.floor((l.artH-artHeight)*.5))
  art.Size=U(l.artW,artHeight)
  content.Position,content.Size=U(l.x,l.y),U(l.w,l.h)
  eyebrow.Visible=l.eyebrow
  eyebrow.Position,eyebrow.Size=U(0,0),U(l.w,19)
  title.Visible=l.titleVisible
  title.Position,title.Size,title.TextSize=U(0,l.titleY),U(l.w,l.titleH),l.titleSize
  subtitle.Visible=l.subtitle; subtitle.Position,subtitle.Size=U(0,l.subtitleY),U(l.w,30)
  tip.Visible=l.tip; tip.Position,tip.Size=U(0,l.tipY),U(l.w,32)
  card.Position,card.Size=U(0,l.statusY),U(l.w,54)
  status.Position,status.Size=U(47,5),U(l.w-57,22)
  detail.Position,detail.Size=U(47,27),U(l.w-84,19)
  for i,m in ipairs(markers) do m.Position=U(l.w-12-i*11,36) end
  skip.Position,skip.Size=U(0,l.skipY),U(l.w,44)
 end
 local started=os.clock()
 local skipRequested=false
 local nextCheck=0
 local selected=false
 local oldSelection
 local function reduced()
  local good,value=pcall(function() return GuiService.ReducedMotionEnabled end)
  return (good and value==true) or player:GetAttribute("LowFX")==true
 end
 local function tick(force)
  if finished then return end
  local elapsed=math.max(0,os.clock()-started)
  if not force and elapsed<nextCheck then return end
  nextCheck=elapsed+.1
  local engine=game:IsLoaded()
  local world=Rep:FindFirstChild("Dock")~=nil and workspace:FindFirstChild("Harbor")~=nil
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local harbor=engine and world and localDeck(char,root)
  local crew=root~=nil and type(player:GetAttribute("Saved"))=="number"
  local state=Policy.evaluate(elapsed,engine,harbor,crew,skipRequested)
  if state.reason then
   finish(); return
  end
  if state.phase=="ENGINE" then status.Text="Connecting to the harbor…"; detail.Text="Waiting for Roblox"
  elseif state.phase=="HARBOR" then status.Text="Charting the harbor…"; detail.Text=if world then "Waiting for local deck" else "Waiting for the world"
  else status.Text="Finding your crew…"; detail.Text="Waiting for rescue profile" end
  if state.canSkip then detail.Text="Taking longer than usual" end
  local completed={state.engine,state.harbor,state.crew}
  for i,m in ipairs(markers) do m.BackgroundTransparency=if completed[i] then 0 else .60 end
  skip.Visible=state.canSkip
  if state.canSkip and Input.GamepadEnabled and not selected then
   selected=true; oldSelection=GuiService.SelectedObject
   restoreSelection=function() if GuiService.SelectedObject==skip then GuiService.SelectedObject=oldSelection end end
   pcall(function() GuiService.SelectedObject=skip end)
  end
 end
 listen(skip.Activated,function() if skip.Visible then skipRequested=true; tick(true) end end)
 listen(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
 gui.Parent=pg
 layout()
 -- GUI is mounted before Roblox's default is removed. No minimum display duration.
 RepFirst:RemoveDefaultLoadingScreen()
 listen(Run.RenderStepped,function(dt)
  if finished then return end
  local good=pcall(function()
   if reduced() then spin.Rotation=0 else spin.Rotation=(spin.Rotation+math.clamp(dt,0,.1)*115)%360 end
   tick(false)
  end)
  if not good then finish() end
 end)
 -- Watchdog covers missing signals or stalled rendering. No claim of successful readiness.
 watchdog=task.delay(Policy.Timeout+1,function() watchdog=nil; if not finished then finish() end end)
 tick(true)
 if not finished then task.delay(.12,function() showHarborArt(art) end) end
end
listen(script.Destroying,finish)
local good,err=pcall(build)
if not good then warn("[Ducks] Custom loading unavailable",err); finish() end
