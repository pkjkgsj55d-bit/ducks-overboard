-- Export exact pure runtime geometry and duck catalog for same-scale topology.
local M=require("../src/shared/MapExpansionPolicy")
local C=require("../src/shared/Config")
local O=require("../src/shared/OuterRescueRoute")
for i,p in ipairs(M.Zones.outer.islands) do print("island",i,p.id,p.title,p.x,p.z,p.r) end
for i,p in ipairs(M.Zones.outer.bridges) do print("bridge",i,p.id,p.x,p.z,p.w,p.d) end
for i,p in ipairs(M.RescueCells.StarterCells) do print("starter",i,p.id,p.title,p.x,p.z,p.w,p.d) end
for i,p in ipairs(C.Spots) do print("duck","starter",i,p.x,p.z) end
for i,p in ipairs(O.Spots) do print("duck","outer",i,p.x,p.z) end
