-- What the mini games may believe about a player's feet: only movement the harbor has already accepted.
-- Without the harbor's evidence module nothing is reported, so the games simply stay closed.
local hasEvidence,Evidence=pcall(function() return require(script.Parent.AcceptedMovementEvidence) end)
local D={}
D.ready=hasEvidence
D.Patience=1.5       -- seconds without an accepted position before a player counts as gone
-- Optional map tenancy for the Outer Harbor activity; existing starter mini-games unchanged.
function D.new(player,t,zone) return {player=player,character=player.Character,seen=t,zone=zone or "starter"} end
-- "gone": left, died, got a new body, or is somewhere else.
-- "lost": no accepted position right now, so forget any spot they were standing on.
-- nil: the same position as last time. "air": accepted, but not standing on the deck.
-- "step": the first deck position after a break. "deck": two in a row, so the player really is walking there.
function D.look(w,t)
    local player=w.player
    if not hasEvidence or not player.Parent or player.Character~=w.character or player:GetAttribute("SecretObbyActive")==true then return "gone" end
    local s=Evidence.read(player)
    if not s then
        w.last=nil
        return if t-w.seen>D.Patience then "gone" else "lost"
    end
    if s.zone~=w.zone or s.characterIdentity~=w.character then return "gone" end
    w.seen=t
    if w.sequence and s.sequence<=w.sequence then return nil end
    local joined=w.last~=nil and Evidence.continues(w.last,s)
    w.last,w.sequence=s,s.sequence
    if not (s.supported and s.supportKind=="deck") then return "air",s end
    return if joined then "deck" else "step",s
end
return table.freeze(D)
