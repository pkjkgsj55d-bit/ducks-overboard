-- One friendly animal to find in each world. What they say is true of the game, or a joke. No rewards.
local function animal(o) o.says=table.freeze(o.says) return table.freeze(o) end
return function(secrets)
local function hint(zone)
    local n=secrets.size(zone)
    local count=if n==1 then "One bottle is" else tostring(n).." bottles are"
    return count.." hidden in "..secrets.Zones[zone]..". "
end
return table.freeze({
    starter=animal({name="Old Barnaby",kind="turtle",x=-14,z=-169,look={x=0,z=-190},says={
        "Watch the wave countdown, and bank your flock before travelling.",
        "Why did the duck cross the pier? To get to the other tide!",
        "Look where the decks end. Someone left notes in bottles out there.",
        "I came here for a short nap. That was nine summers ago.",
    }}),
    outer=animal({name="Pip the Pelican",kind="pelican",x=26,z=452,look={x=0,z=420},says={
        "The really big wave only visits the south bridge. The sign there counts down to it.",
        "I ordered fish for lunch. You should have seen the bill!",
        "I've read a few bottle notes out here. I put them back. Mostly.",
    }}),
    stormglass=animal({name="Professor Hoot",kind="owl",x=1746,z=1180,look={x=1680,z=1200},says={
        hint("stormglass").."Try looking behind the observatory.",
        "I asked the thunder a question once. It was a very short chat.",
        "Who? Who? Oh, you! Bank all nine rescue sites to light the beacons.",
    }}),
    embervault=animal({name="Cinder",kind="salamander",x=4852,z=1180,look={x=4800,z=1200},says={
        "I tried to make ice cream here. I'm a very good soup maker now.",
        hint("embervault").."Try the rim by the Molten Monolith.",
        "Warm stones, warm toes. That's all I know, and it's plenty.",
    }}),
    aurora=animal({name="Waddles",kind="penguin",x=7946,z=1180,look={x=7900,z=1200},says={
        "You came all this way! Stand still a minute and watch the sky.",
        "I slide on my belly. It's faster, and nobody asks me for directions.",
        hint("aurora").."Look along the edge of Glacier Grove.",
    }}),
})

end
