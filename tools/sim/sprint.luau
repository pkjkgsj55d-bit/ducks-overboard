VERBOSE=false runScript("Dock",{}) step(1/30)
local UIS=svcget("UserInputService") raw[UIS].p.TouchEnabled=TOUCH==true raw[UIS].p.KeyboardEnabled=not TOUCH raw[UIS].p.MouseBehavior=Enum.MouseBehavior.Default raw[svcget("GuiService")].p.MenuIsOpen=false
local p,r,hu=addPlayer("P",844,332,2) raw[hu].p.MoveDirection=Vector3.zero raw[hu].p.WalkSpeed=20 raw[hu].p.CameraOffset=Vector3.zero Players.PlayerAdded:Fire(p)
local cam=Instance.new("Camera") cam.CFrame=CFrame.lookAt(Vector3.new(0,14,12),Vector3.new(10,9,0)) cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=70 raw[workspace].p.CurrentCamera=cam
for i=1,5 do step(1/30) end local ctx={player=p} runScript("Sprint",ctx) setSize(p.PlayerGui.Sprint,844,332) step(1/30)
local C=loadstring(SRC.Config)() local docks=0
local function go(x,z,limit) local t=0 while t<(limit or 20) do local q=r.Position local dx,dz=x-q.X,z-q.Z local d=math.sqrt(dx*dx+dz*dz) if d<.5 then break end raw[hu].p.MoveDirection=Vector3.new(dx/d,0,dz/d) local s=math.min(d,hu.WalkSpeed/30) local before=r.CFrame r.CFrame=CFrame.new(q.X+dx/d*s,9,q.Z+dz/d*s) local e=r.Position step(1/30) if math.abs(r.Position.X-e.X)+math.abs(r.Position.Z-e.Z)>2 then docks+=1 return t end t+=1/30 end raw[hu].p.MoveDirection=Vector3.zero return t end
local function calm() while true do local d,eta=C.wave(clock,1) if not d and eta>12 then return end step(1/30) end end
calm() local walk=go(0,-90) go(0,0)
assert((p:GetAttribute("Saved") or 0)>0,"first true physical bank missing")
if not TOUCH then
    for i=1,90 do step(1/30) end
    local shown
    for _,v in ipairs(p.PlayerGui.Sprint:GetChildren()) do
        if v:IsA("TextLabel") and v.Text=="Shift to sprint  /  Ctrl for shift lock" and v.Visible then shown=v end
    end
    assert(shown,"first physical bank keyboard reminder not visible with exact readable copy")
    local edge=shown:FindFirstChildOfClass("UIStroke")
    assert(edge and edge.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and shown.TextStrokeTransparency<1,"keyboard reminder distinct card/text outline")
end
calm()
for i=1,60 do step(1/30) end calm()
if TOUCH then for _,b in p.PlayerGui.Sprint:GetChildren() do if b:IsA("TextButton") and b.Text=="RUN" then print("run button visible",b.Visible) b.Activated:Fire() end end else keys.LeftShift=true end
if not TOUCH then calm() end local t=go(0,-90) print(string.format("far island: walk %.1fs, sprint %.1fs, sent back %d times, bar shown %s",walk,t,docks,tostring(p.PlayerGui.Stamina.Enabled)))
print("server stamina",p:GetAttribute("Stamina"),"view",string.format("%.0f",cam.FieldOfView),"ducks",p:GetAttribute("Flock"))
if TOUCH then for _,b in p.PlayerGui.Sprint:GetChildren() do if b:IsA("TextButton") and b.Text=="RUN" then b.Activated:Fire() end end end
local t0=clock while not p:GetAttribute("Winded") and clock-t0<8 do go(0,-88,.4) go(0,-96,.4) end print("winded",p:GetAttribute("Winded"),"speed",hu.WalkSpeed) go(0,-70,1) print("still tired speed",hu.WalkSpeed) keys.LeftShift=false for i=1,60 do step(1/30) end print("rested: winded",p:GetAttribute("Winded"),"speed",hu.WalkSpeed,"docks",docks)
-- shift lock
context=ctx UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.LeftControl},false) context=nil step(1/30) local a=r.CFrame.LookVector local b=cam.CFrame.LookVector
print("locked: mouse",UIS.MouseBehavior.Name,"faces camera",math.abs(a.X*b.Z-a.Z*b.X)<.01 and a.X*b.X+a.Z*b.Z>0,"auto rotate",hu.AutoRotate)
p:SetAttribute("LocalPetPanelOpen",true) step(1/30) print("menu open: mouse",UIS.MouseBehavior.Name,"auto rotate",hu.AutoRotate) p:SetAttribute("LocalPetPanelOpen",false) step(1/30) print("menu closed: mouse",UIS.MouseBehavior.Name)
context=ctx UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.LeftControl},false) context=nil step(1/30) print("unlocked: mouse",UIS.MouseBehavior.Name,"offset",hu.CameraOffset.X)
context=ctx for _,v in {5,"yes",{}} do Rep.Dock.Sprint:FireServer(v) end context=nil step(1/30) print("odd requests ignored")
