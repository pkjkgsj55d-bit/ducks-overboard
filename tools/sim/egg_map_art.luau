-- Exercise the actual server map egg install under the strict Roblox API mock.
VERBOSE=false
-- The harness now runs actual generated map/Dock/Jump/Transit from main_spawn_hub_setup.
local holder=assert(workspace:FindFirstChild("PetEggs"))
local p=loadstring(SRC.PetCatalog)()
assert(#holder:GetChildren()==4,"two models and two direct shell Parts")
local function close(a,b) assert(math.abs(a-b)<.001) end
local fixed={}
for _,egg in ipairs(p.Eggs) do
 local model=assert(holder:FindFirstChild(egg.name.." Reliquary"))
 local shell=assert(holder:FindFirstChild(egg.name))
 local art=assert(model:FindFirstChild("EggMapArt"))
 assert(shell.Parent==holder and shell:IsA("Part") and shell.Shape==Enum.PartType.Ball)
 close(shell.Position.X,egg.position.X);close(shell.Position.Z,egg.position.Z);close(shell.Position.Y,8.68)
 assert(shell.Size==Vector3.new(2.2,3.1,2.2) and shell.Anchored and not shell.CanCollide and not shell.CanTouch and not shell.CanQuery)
 assert(#model:GetChildren()==33,"old 32 geometry parts plus adornment folder")
 assert(model:FindFirstChild("Stone plinth") and model:FindFirstChild("Shell inlay"))
 assert(shell:FindFirstChildOfClass("PointLight") and shell:FindFirstChildOfClass("BillboardGui"))
 local bill=assert(shell:FindFirstChild("Egg plaque"))
 local card=bill:FindFirstChildOfClass("Frame")
 assert(bill.MaxDistance==28 and not bill.AlwaysOnTop and card:FindFirstChildOfClass("UIStroke").Thickness==2,"actual original egg plaque range/rim")
 local words={}
 for _,d in ipairs(card:GetChildren()) do
  if d:IsA("TextLabel") then
   words[d.Text]=d
   assert(d.Font==Enum.Font.FredokaOne and d.TextStrokeTransparency==.12 and d.BackgroundTransparency==1,"actual egg plaque typography")
  end
 end
 assert(words[egg.name:upper()].TextSize==15 and words[egg.cost.." RESCUE TOKENS"].TextSize==12,"actual original egg price/name/size")
 local count,wedges=0,0
 for _,ornament in ipairs(art:GetChildren()) do
  assert(ornament:IsA("BasePart") and ornament.Anchored and not ornament.CanCollide and not ornament.CanTouch and not ornament.CanQuery and not ornament.CastShadow)
  assert((ornament.Position-shell.Position).Magnitude<2.1)
  assert(ornament.Size.X>0 and ornament.Size.Y>0 and ornament.Size.Z>0)
  if ornament:IsA("WedgePart") then wedges+=1;assert(ornament.Material==Enum.Material.Metal) else assert(ornament.Material==Enum.Material.Neon) end
  assert(#ornament:GetChildren()==0,"no light, particle, prompt or loop descendants")
  fixed[ornament]=ornament.Position
  count+=1
 end
 if egg.id=="harbor" then assert(count==26 and wedges==8) else assert(count==42 and wedges==6) end
end
local actor=once("EggArt")
local pl,root=actor.p,actor.r
for _=1,30 do step(1/30) end
local function walk(x,z)
 for _=1,1200 do
   local p=root.Position;local dx,dz=x-p.X,z-p.Z;local d=math.sqrt(dx*dx+dz*dz)
   if d<.05 then for _=1,5 do step(1/30) end;return end
   local g=math.min(d,18/30)
   root.CFrame=CFrame.new(p.X+dx/d*g,9,p.Z+dz/d*g)
   root.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
   step(1/30)
 end
 error("never reached real egg")
end
walk(106,-192);walk(106,-182)
local E=server.cache.AcceptedMovementEvidence
assert(E.read(pl) and E.read(pl).supported,"actual generated egg district accepted")
assert((pl:GetAttribute("Flock") or "")=="")
-- Enter the genuine server-authoritative hatch path with original starter balance.
local ctx={player=pl}
local before=assert(petState.EggArt).tokens
context=ctx;Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
for _=1,80 do step(1/30) end
assert(petState.EggArt.tokens==before-40,"original hatch cost")
for ornament,position in pairs(fixed) do
 assert(ornament.Parent and ornament.Position==position,"fixed altar stays during/after hatch")
end
print("PASS actual server fixed altar composition, 68 bounded ornaments, unchanged shells/proximity/hatch and stable lifetime")
