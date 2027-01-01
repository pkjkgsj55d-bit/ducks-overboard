-- Trusted callers supply only achievement evidence, never token amounts.
local Rep=game:GetService("ReplicatedStorage")
local G=require(Rep.Shared.GameRewards)
local Pets=require(script.Parent.PetService)
local R={}
function R.earned(player,source) return Pets.earned(player,source) end
local function award(player,source,value,why)
    if not G.valid(source,value) or R.earned(player,source)==nil then return false end
    return Pets.reward(player,source,value,why)
end
function R.level(player,name,level,why)
    if name~="echo" and name~="glade" then return false end
    return award(player,"game:"..name,level,why)
end
function R.race(player,name,seconds,why)
    if name~="dash" or type(seconds)~="number" or seconds~=seconds or seconds<=0 or seconds>G.MaxRaceMillis/1000 then return false end
    return award(player,"game:dash",math.max(1,math.floor(seconds*1000+.5)),why)
end
function R.discover(player,source,why)
    if type(source)~="string" or (string.sub(source,1,7)~="secret:" and string.sub(source,1,8)~="secrets:") then return false end
    return award(player,source,1,why)
end
return table.freeze(R)
