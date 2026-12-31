# Grand Harbor island life and Lantern route clearance (test-only)

Base: exact Grand Harbor Worlds 83915bb4772d2037e8deccf5f2b2a20a3ada9db3.

Imported only exact independently reviewed Claude client module
Beaches.client.luau from ce63ae417c2e9762f5c762f8ca78f8e57e5ecae8 (blob
7342c8b79865419aaf472ac9aa5530c8db7d194a), and OuterLife.client.luau +
outer_life.luau from cff9208a3d08ab62625f709bb4f6f7e7e1b6fb07
(blobs b6303b3c03cc81de297437970943b5324231a44e and
ff0a24a2a77858b50c00611451dea25d43f5e1f4). No broad PR38 merge or authority
import. OuterLife adds bounded local trees, plants and animals on the 17
actual islands; nearest underfoot details are prioritized after arrival,
LowFX retains static trees only. Local visibility and cache counts are not
native device memory, replication or FPS claims.

One coordinate-only shared route correction: Lantern Echo old center
(-12.5,-12.5) was on the actual newly built GameElbowWalkable travel bridge;
actual authored overlays Y6.155+ and rails crossed the Echo tiles, and an
accepted 1.1-second stop could unintentionally begin the game. New center
(+12.5,-12.5) retains unchanged game rules, four tiles, timing and art.
Conservative complete art radius is 5.5 studs; actual 40-part rendered
geometry AABB radius is 5.095. All actual static Harbor/rail/gate/egg/Dash
art bounds clear, allowing only intentional pole feet contact with named
old bank floor inlays at or below Y6.12 (not any higher overlay). All pieces
stay on the original apron and remain noncolliding/nonqueryable/nontouch.

Pure canonical FirstTrail paths from fresh spawn through four actual rescue
directions, bank, both eggs and west portal minimum distance 8.240 from new
center. Original west-bank-to-egg path intersects old art footprint.
Actual combined Dock/DeckWatch/LanternEcho server and real client art test
walks the supported safe spine and egg district, old center remains idle
through 1.2-second pause, new deliberate stop starts Watch, no rescue/XP
grant or peer side effect. Existing LanternEcho long game and PierDash
retained. Actual OuterLife all islands check and fresh 51 cold arrival
scenarios (17x Normal/LowFX/Normal) passed; underfoot trees available within
one simulated second, small details as appropriate, no far-visible art
or solid support change. Actual authored world part counts unchanged.

No canonical merge or current build replacement by this branch. Native
Studio visual/readability/device performance remains open.
