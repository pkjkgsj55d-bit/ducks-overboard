-- Writes the background islands into Terrain once at startup. Outside the playable area and purely visual.
local L=require(game:GetService("ReplicatedStorage").Shared.Landscape)
local terrain=workspace.Terrain
for name,hex in pairs({Grass="6C8A55",LeafyGrass="56784B",Sand="CDB790",Rock="6B747A",Ground="7D7358"}) do
    terrain:SetMaterialColor(Enum.Material[name],Color3.fromHex(hex))
end
if not terrain:FindFirstChildOfClass("Clouds") then
    local clouds=Instance.new("Clouds")
    clouds.Cover=.63
    clouds.Density=.46
    clouds.Color=Color3.fromHex("FFF3E2")
    clouds.Parent=terrain
end
workspace.GlobalWind=Vector3.new(14,0,7) -- Clouds drift with this.
local air=Enum.Material.Air
-- Work in small slices, so the server keeps a steady rate while the first players join.
local slice=os.clock()
local function breathe()
    if os.clock()-slice>.004 then
        task.wait()
        slice=os.clock()
    end
end
for _,s in ipairs(L.Islands) do
    local x0,y0,z0,nx,ny,nz=L.bounds(s)
    local materials,occupancy=table.create(nx),table.create(nx)
    for i=1,nx do
        breathe()
        materials[i],occupancy[i]=table.create(ny),table.create(ny)
        for j=1,ny do materials[i][j],occupancy[i][j]=table.create(nz,air),table.create(nz,0) end
        for k=1,nz do
            local x,z=x0+(i-.5)*L.Voxel,z0+(k-.5)*L.Voxel
            local h=L.height(x,z)
            if h>L.Floor+1 then
                local material=Enum.Material[L.cover(h,L.slope(x,z))]
                for j=1,ny do
                    local fill=math.clamp((h-(y0+(j-1)*L.Voxel))/L.Voxel,0,1)
                    if fill<=0 then break end
                    materials[i][j][k],occupancy[i][j][k]=material,fill
                end
            end
        end
    end
    local low=Vector3.new(x0,y0,z0)
    terrain:WriteVoxels(Region3.new(low,low+Vector3.new(nx,ny,nz)*L.Voxel),L.Voxel,materials,occupancy)
    breathe()
end
print("[Ducks] Landscape ready",#L.Islands)
