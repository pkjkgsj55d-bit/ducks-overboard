-- Same deterministic source-geometry snapshots from A and B; not Roblox Studio pixels.
VERBOSE=false math.randomseed(SEED)
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do
 local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4]))
 p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=g
end
runScript("Dock",{}) step(1/30)
local p,r=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for _=1,5 do step(1/30) end
local ctx={player=p}
for _,n in {"Lookout","Sky","Cozy","Ambience","Beaches","Wildlife"} do if SRC[n] then runScript(n,ctx) end end
local function update(x,z,steps) for _=1,steps do r.CFrame=CFrame.new(x,9,z) step(1/30) end end
local function dump(tag,roots,x,z,radius)
 local out={}
 for _,root in ipairs(roots) do
  if root then for _,part in ipairs(root:GetDescendants()) do
   if part:IsA("BasePart") and part.Size and part.Transparency<.90 then
    local c,s=part.CFrame,part.Size
    local mesh=part:FindFirstChildOfClass("SpecialMesh")
    local ext=s.Magnitude*.5
    if math.sqrt((c.X-x)^2+(c.Z-z)^2)<radius+ext and s.Magnitude<180 then
     local col=part.Color or Color3.new(.6,.6,.6)
     local shape=if mesh then "Ball" elseif part.ClassName=="WedgePart" then "Wedge" elseif part:IsA("Part") and part.Shape then part.Shape.Name else "Block"
     table.insert(out,string.format('{"p":[%.4f,%.4f,%.4f],"r":[%s],"s":[%.4f,%.4f,%.4f],"c":[%.4f,%.4f,%.4f],"a":%.3f,"m":"%s","h":"%s"}',c.X,c.Y,c.Z,table.concat(c.r,","),s.X,s.Y,s.Z,col.R,col.G,col.B,part.Transparency,(part.Material and part.Material.Name or "Plastic"),shape))
    end
   end
  end end
 end
 print("SNAP\t"..tag.."\t["..table.concat(out,",").."]")
end
update(0,0,60)
local eggs=assert(workspace:FindFirstChild("PetEggs"))
dump("Harbor Egg",{eggs},8,8,4.5)
dump("Rift Egg",{eggs},-8,8,4.5)
-- Actual nearby client art; same position and time in both builds.
update(92,0,180)
local roots={harbor,workspace:FindFirstChild("LocalSurf")}
for _,n in {"CozyHarbor","Beaches","Wildlife"} do local f=workspace:FindFirstChild(n) if f then table.insert(roots,f) end end
dump("Honey Beach",roots,92,0,25)
local C=assert(loadstring(SRC.Config))()
for _=1,180*30 do
 update(0,0,1)
 local d=C.wave(clock-1/30,1)
 if d and d>42 and d<44 then dump("Starter breaker",{workspace.LocalSurf},0,-43,24) print("OK") return end
end
error("wave snapshot timeout")
