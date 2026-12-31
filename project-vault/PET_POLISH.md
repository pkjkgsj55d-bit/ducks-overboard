# Cinematic pet polish handoff (V3)

Branch `feature/collectible-chase-pets-polish`, based on verified public feature commit f763554. Existing published feature branch and main/develop were not changed. Owner's current Studio place stays untouched. No external assets, paid credits, teammate account use, invites or Roblox release.

## Confirmed prior defect and design
- Previous Studio playtest log contained repeated PetVisuals function-index error in the ring/skill path. In V3, constructor function alias indexing is corrected, and zero-length link geometry uses a nondegenerate CFrame fallback. The new client API regression check catches constructor-member misuse.
- Rebuilt four chase pets into articulated, original rigid rigs with distinctive silhouette/material/palette; replaced prior flat placeholder effects with native beams, trails, particles, animated reveals, camera pacing and restrained local post-processing. Models and geometry are original procedural artwork. Equipped follower and local owner's hatch controls remain intact.
- Premium compact pet UI/card hierarchy, iconography, 3D ViewportFrame thumbnails, responsive layout, explicit odds, readable skill timing, controller/touch and F8 Studio preview. E or controller R3 inspects nearby egg via local ProximityPrompt; existing P/LB and touch controls also open the collection.
- Harbor world polish: late-afternoon coastal atmosphere, warm grade, realistic lighting, controlled bloom/sun rays, wood-plank piers, landmark material/shadows, two shoal bands; two sculpted metal/stone noncolliding reliquaries with segmented shell inlays and restrained lights. Shell names and egg positions remain unchanged.
- Exact compare to f763554: all 13 collidable geometry entries (shape/size/transform) identical; Rescue, Config, PetCatalog, PetRules and Dock source hashes unchanged. New altar objects are decorative (no collision/touch/query), no movement/economy change.

## Source references consulted
- Roblox Creator Hub: [global lighting](https://create.roblox.com/docs/environment/lighting), [atmosphere](https://create.roblox.com/docs/environment/atmosphere), [post-processing](https://create.roblox.com/docs/environment/post-processing-effects), [performance](https://create.roblox.com/docs/performance-optimization/improve), [Studio MCP](https://create.roblox.com/docs/studio/mcp), [Studio CLI](https://create.roblox.com/docs/studio/cli). These support deliberate hue/light balance, short localized effects, selective shadows, and controlled multi-client tests.
- Official local Studio MCP bridge exists and initializes, but returned zero tools twice. Windows Studio CLI does not support non-focus-stealing background launch. Existing user Studio and Roblox Player sessions were left untouched; no screenshot or visual comparison was fabricated.

## QA gate
Run `python tools/check.py` with portable Luau and Rojo available. See final test output and local build receipt. Verify actual four hatches and each skill in Studio (F8), skip/death/unequip, inspect E prompt, viewport card art, low FX, small screens/controller, two client skill visibility and frame pacing before accepting visuals or enabling live saves. If willing to connect official Studio MCP, enable Assistant > Manage MCP Servers > Enable Studio as MCP server and retest a disposable copy only. This branch is kept local pending owner visual approval.

Final integrated check: Luau compile and shared analysis; 17/17 original + 7/7 pet groups; client constructor alias regression (11 aliases); Harbor 889 parts, 13 walkable; Rojo binary build and place header. All passed, exit 0. Final local preview: DucksOverboard-Pets-Cinematic-v3.rbxl (89761 bytes; SHA256 B071B67B90770ED2B592DDC3371D6DB393ACA57514D6B64A872CAA717AC7E5ED).
