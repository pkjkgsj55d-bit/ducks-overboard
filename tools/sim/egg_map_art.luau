-- Exercise the actual server map egg install under the strict Roblox API mock.
VERBOSE=false
runScript("Dock",{}); step(1/30)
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
local pl,root=addPlayer("EggArt",844,390,2); Players.PlayerAdded:Fire(pl)
for _=1,15 do step(1/30) end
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
