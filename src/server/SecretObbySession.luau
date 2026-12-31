-- Server-only shared session gate between Dock and the additive course.
-- Replicated attributes mirror status for UI/PetService, never authorize entry.
local gate={}
local sessions={}
local harborCheck=nil
function gate.bindHarbor(callback)
    assert(type(callback)=="function","missing harbor readiness callback")
    assert(harborCheck==nil,"harbor already bound")
    harborCheck=callback
end
function gate.shouldSuspendHarbor(player)
    return sessions[player]~=nil
end
function gate.get(player)
    return sessions[player]
end
function gate.canEnter(player)
    return sessions[player]==nil and harborCheck~=nil and harborCheck(player)==true
end
function gate.begin(player,entry)
    if not gate.canEnter(player) then return false end
    sessions[player]=entry
    player:SetAttribute("SecretObbyActive",true)
    return true
end
function gate.clear(player,entry)
    if entry and sessions[player]~=entry then return end
    sessions[player]=nil
    if player.Parent then player:SetAttribute("SecretObbyActive",false) end
end
-- Keep Dock suspended while it clears prior movement history on safe return.
-- This short transition is not a reward or repeat-run cooldown.
function gate.returnGrace(player,entry)
    if sessions[player]~=entry then return end
    entry.returning=true
    task.delay(.45,function() gate.clear(player,entry) end)
end
return gate
