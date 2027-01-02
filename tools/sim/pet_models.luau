-- Builds every sculpted pet from its generated data and plays all its clips. Finds broken data, not looks.
SRC.PetProbe=[[
local Meshes=require(script.Parent:WaitForChild("PetMeshes"))
local ids={"sproutling","lantern","comet","gull","leviathan","jackal","moth","hydra"}
for _,id in ids do Meshes.request(id) end
for _=1,20000 do task.wait() local all=true for _,id in ids do all=all and Meshes.get(id)~=nil end if all then break end end
for _,id in ids do
 local kit=assert(Meshes.get(id),id.." never loaded")
 local faces=0 for _,m in kit.pieces do faces+=1 end
 local info={}
 for _,clip in {"Idle","Move","Hatch","Skill"} do
  local pet=Meshes.create(id) pet.model.Parent=workspace
  local low,high=math.huge,-math.huge
  for f=0,1,.05 do
   Meshes.pose(pet,CFrame.new(0,0,0),f,false,{clip,f})
   for _,p in pet.pieces do
    local c=p.part.CFrame assert(c.X==c.X and c.Y==c.Y and c.Z==c.Z,id.." has a broken pose") assert(math.abs(c.X)<9 and math.abs(c.Y)<9 and math.abs(c.Z)<9,id.." flies apart in "..clip)
    local s=p.part.Size
    local half=(math.abs(c.r[4])*s.X+math.abs(c.r[5])*s.Y+math.abs(c.r[6])*s.Z)/2
    if clip=="Idle" or clip=="Move" then low=math.min(low,c.Y-half) high=math.max(high,c.Y+half) end
   end
  end
  if clip=="Idle" or clip=="Move" then table.insert(info,string.format("%s %.2f..%.2f",clip,low,high)) assert(low>-.6,id.." sinks into the ground") end
  pet.model:Destroy()
 end
 if id=="sproutling" or id=="lantern" or id=="comet" or id=="gull" then
  local pet=Meshes.create(id) local shut,open=0,0 local eye
  for _,p in pet.pieces do if p.part.Name=="Eye" then assert(not eye,id.." has split eyes") eye=p end end
  for f=0,30,.05 do Meshes.pose(pet,CFrame.new(0,0,0),f,false) if eye.part.Size.Y<eye.size.Y*.5 then shut+=1 else open+=1 end end
  assert(shut>6 and open>shut*8,id.." does not blink properly")
  table.insert(info,"blinks")
 end
 report(id,faces.." pieces",table.concat(info,"  "))
end
done()
]]
local env=getfenv(0) env.report=print env.done=function() env.finished=true end
-- PetMeshes looks for its data in a folder beside it, so this scene supplies that folder itself.
local parent={} local function item(n) return {__mod=n,Parent=parent} end
local dataFolder={WaitForChild=function(_,n) return item(n) end}
parent.WaitForChild=function(_,n) return if n=="PetData" then dataFolder else item(n) end
local ctx={player=(addPlayer("P",844,390,2))}
local f=assert(loadstring(SRC.PetProbe,"PetProbe")) setfenv(f,envFor(ctx,"PetProbe",{Parent=parent})) resume(coroutine.create(f),ctx)
for _=1,30000 do step(1/30) if env.finished then break end end
if not env.finished then error("SIM FAILED: pets did not finish loading",0) end
assert(live==0,"editable meshes were left behind")
print("All 8 sculpted pets build and animate")
