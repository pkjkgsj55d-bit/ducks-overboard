# Sky lanterns

When the crew meets its shared rescue goal (`Dock` attribute `Bright` gets a new end time), a paper lantern rises for each player who rescued something since the last goal, with their name on it. Your own is gold and says "You". A few plain ones rise between them.

- **Files:** `src/shared/SkyLanterns.luau` (who helped, flight path), `src/client/SkyLanterns.client.luau` (looks), `tests/sky_lanterns.luau`, `tools/sim/sky_lanterns.luau`.
- **Client only.** It reads the public `Saved`, `Bright` and `Epoch` attributes. No remotes, rewards or changes to the goal.
- Each client counts from when it first saw a player, so a late joiner's lanterns can miss names that others see. A goal met before joining is not replayed. Someone who leaves before the goal gets no lantern.
- At most 12 names and 6 plain lanterns, two parts each, gone after 26 seconds. Light effects removes the plain ones.
- Checked in the simulator and a rough render only. Not seen in Roblox Studio.
