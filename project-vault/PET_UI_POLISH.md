# Pet cabinet polish · Gameplay UI skill application

Base canonical `2d1574811fb7b6fe3e89460d2c5e63f47c5b8cb5`, isolated branch `feat/dot-pet-ui-polish`. The integration agent supplied the complete skill requirements (saved personal skill package was not visible in this worker). Client UI only, no fake unreleased inventory or economy features, assets, purchases or live place changes.

## Verified reference evidence and application
- [Pet Simulator 99 0:28](https://youtu.be/94i7qahjVBc?t=28), [0:41](https://youtu.be/94i7qahjVBc?t=41): actual frame shows physical iridescent egg staging and oversized foreground pets. Preserve existing HatchCinema and give selected native pet a larger hero preview.
- [Fisch 1:10](https://youtu.be/P72rR1yjGl4?t=70), [2:14](https://youtu.be/P72rR1yjGl4?t=134): compact central list, bottom hotbar and visible world. Keep temporary world-un-dimmed menus and secondary settings.
- [Bubble Gum Simulator Infinity 1:24](https://youtu.be/6eA1gNkqy7g?t=84), [4:16](https://youtu.be/6eA1gNkqy7g?t=256), [8:57](https://youtu.be/6eA1gNkqy7g?t=537), [9:21](https://youtu.be/6eA1gNkqy7g?t=561): graphic shop cards, in-world egg layout, pale burst/right result feed, compact pet grid with selected detail. Apply selected-detail principle, not clutter, paid upsells or scarcity timers.
- [Grow a Garden actual 2026 UI captures](https://allthings.how/how-to-play-grow-a-garden-beginners/): bold outlined labels, material textures, selected purchase rows, quantities and green price. Original forged brass/navy/sea-glass, rivets, bearings, high-contrast tabs and game-like Fredoka headings, no copied art.
- YouTube main playback stalled; these are actual timestamped 240x135 seek-preview gameplay frames, not title thumbnails. No motion/audio claims. Grow a Garden images inspected full-size. Creator Hub [UI/UX](https://create.roblox.com/docs/production/game-design/ui-ux-design), [viewport frames](https://create.roblox.com/docs/ui/viewport-frames), [adaptive design](https://create.roblox.com/docs/production/publishing/adaptive-design), [tweens](https://create.roblox.com/docs/ui/animation).

## Implementation
- Two eggs side-by-side on wide screens with exact base odds, retained guarantee disclosure, real affordability, visible 44px landscape Hatch; portrait uses scroll list.
- Eight compact browse controls, one selected model hero, true rarity/owned count/equipped status/skill; selected owned model animates with Full FX, static grid, cleanup on close. First owned/equipped selected by default; inspect undiscovered silhouettes without fake action. Existing 1.3s guard, first-hatch persistent Equip/Later, controller selection, keyboard, reduced-motion, preview, skill, world hazard and local modal/shift-lock behavior retained. No future 4-slot, fusion or multiplier UI is faked.
- Secondary settings drawer, one dominant hero Equip action, superseded tweens cancelled and LowFX snaps to final properties, no full-screen dimming. WorldEvents suppresses its card with LocalPetPanelOpen. Main HUD not modified.

## Eight-point visual acceptance rubric (0-2 each, target >=14/16 with no 0)
1. Instant legibility — hierarchy, actual rarity/status/skill. Geometry and source checked, real text render pending.
2. Control hierarchy — one dominant equip, inactive nav, secondary controls. Source checked, actual device input pending.
3. Material identity — original forged palette, corners and rarity glyphs; visual render pending.
4. First-minute clarity — rescue/hatch/equip/skill; policy passes, real playtest pending.
5. Rarity payoff — selected large native portrait, preserve existing cinema; actual model/cinematic presentation pending.
6. World visibility — undimmed, local modal/hazard priority; overlapping HUD check pending.
7. Accessibility — eight browse cards/44px actions across screened layouts, keyboard/controller/LowFX source checks; touch and controller runtime pending.
8. Actual performance — only selected owned pet animates, cleanup on menu close; native FPS and memory pending.

No visual score awarded without actual Studio evidence. No Studio window touched.

## Verification
- Original UX03 audit unchanged: 6 geometry cases and first-session/ownership/cooldown/guarantee assertions pass.
- New `luau art/ui/PetPolish_audit.luau`: 750x330, 844x390, 390x844, 360x640, 320x568, 1024x768, 1366x768, 1920x1080; full selected hero, 8 browse targets, 44px primary controls, actual ownership and cooldown guard pass. 750x330 hero 278x152, cards 97x73; 390x844 hero 348x170, cards 82x105; desktop hero 259x269, cards 90x131.
- `py -3 tools/check.py`: 45 existing groups (25 rescue, 10 pet, 4 landscape, 6 stamina/water), 23 constructor aliases, 6 Visuals calls, Rojo/header pass. Two existing stamina style warnings only.
- Final build SHA256 `C38452942B74F44CE13806AC7C2966CAF695CD5ED3BB00EBAE31361E0904DC9D`. Actual device geometry, input, world overlap, visual quality/FPS and camera/emulator remain pending. Verify first equip/Later, subsequent state refresh, undiscovered select, keyboard/controller, portrait/landscape, warning and event conflicts, LowFX/audio, F8 and real mesh loading in disposable Studio preview before publication.