# Lilac approach sign clearance (art-only follow-up)

Base: exact Harbor District Polished c78dab22747b0dad1c9be3ccd6c9b104a5f995aa.

The original Lilac beach plaque was decorative/noncollidable but its seven
visible pieces crossed the new walking approach, creating a walk-through
solid-looking object at avatar head height. The full-size original plaque is
now placed on the eastern beach, facing diagonally inward and toward players
approaching from the pier. The board, lettering, colors, caps, post height,
primitive count and all other world data remain intact.

Actual authored world regression:
- Exact baseline: seven sign pieces intersect the approach x[-8,8], z[85,180];
  after: zero. Conservative transformed-corner clearance = 0.902 studs.
- All seven pieces remain inside the beach's conservative radius-17 footprint.
  Tightest corner is 0.128 studs inside; post bases retain 0.2-stud embedment
  below the actual beach surface, and no sign piece overlaps tall authored
  props by AABB.
- The front normal dot toward the arriving center-pier approach is 0.997.
  Face, 10.92-stud frame, 10.5-stud enamel and LILAC label unchanged.
- Full generated world deep-equality after replacing only the seven sign
  CFrames with the exact baseline proves every other field unchanged, including
  all 714 part objects, 13 walkable surfaces and one seabed.
- tools/check_lilac_sign.py is now part of tools/check.py. The --baseline option
  verifies the exact old artifact generator. The historical color-only and
  dock baseline audits are not relaxed: their transform-exact assumptions
  understandably do not apply to this intentional seven-CFrame correction.

No server, client, movement, reward, wave, weather, collection, or saved data
changes. Tests are authored/static source and strict runtime checks, not
Roblox Studio native render/readability/FPS proof; actual native inspection
remains open. No publication, candidate replacement, or canonical merge.
