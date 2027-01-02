-- Historical meadow scene now proves the owner's explicit retirement:
-- no renderer, support or local field decor is allowed at the former eight.
VERBOSE=false
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=g end


local M=require("./MapExpansionPolicy")
assert(not SRC.Meadow,"retired meadow renderer shipped")
assert(not harbor:FindFirstChild("StarterRescueExpanse") and not harbor:FindFirstChild("ExpanseShallows"))
for _,c in ipairs(M.RescueCells.StarterCells) do
    assert(not M.onStarter(c.x,c.z) and not M.starterCell(c.x,c.z) and not M.RescueCells.starterBank(c.x,c.z))
end
print("PASS retired all eight former meadow fields, no geometry or renderer")
