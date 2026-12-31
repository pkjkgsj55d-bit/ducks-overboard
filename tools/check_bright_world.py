"""Bright art pass audit. All original generated transforms and physics must
match baseline exactly; only color properties may differ. Optional source
baseline checks for the expanded geometry and Terrain color-only edit."""
import argparse
from pathlib import Path
import re
import runpy
from world import generate, ROUTES
from check_waterfront import parts, named, solids

def no_colors(value):
    if isinstance(value, dict):
        return {k:no_colors(v) for k,v in value.items() if k not in ("Color","TextColor3")}
    if isinstance(value, list):
        return [no_colors(v) for v in value]
    return value

def without_hex(path):
    return re.sub(r'(?<=["\'])[0-9A-F]{6}(?=["\'])', 'HEXRGB', Path(path).read_text(encoding="utf-8-sig"))

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--world-baseline", required=True)
    ap.add_argument("--expansion-baseline", required=True)
    ap.add_argument("--terrain-baseline", required=True)
    ap.add_argument("--allow-practice-labels", action="store_true", help="verify only two exact display-label corrections; no geometry or authority")
    ap.add_argument("--allow-earned-access-copy", action="store_true", help="verify six exact earned route display label substitutions only")
    ap.add_argument("--transit-baseline", help="exact pre-copy MapTransit source")
    ap.add_argument("--petservice-baseline", help="exact pre-copy PetService source")
    args=ap.parse_args()
    here=Path(__file__).resolve().parents[1]
    before=runpy.run_path(str(args.world_baseline))["generate"]()
    after=generate()
    assert no_colors(before)==no_colors(after), "original Harbor differs beyond color"
    assert len(list(parts(after)))==714 and len(solids(after))==14
    water=named(after["OpenSea"],"Water")[0]["$properties"]["Color"]
    assert water[0]<.15 and water[1]>.65 and water[2]>.8, "cyan water"
    colors=[tint for _,tint in ROUTES]
    assert len(colors)==4 and len(set(colors))==4
    assert colors==["F56D77","FFC743","AC7CF0","38A9EC"]
    for lane,_ in ROUTES:
        for board in named(after[lane],"Board"):
            r,g,b=board["$properties"]["Color"]
            assert r>g>b and r>.78 and g>.55, "warm wood"
    expansion_before=without_hex(args.expansion_baseline)
    if args.allow_practice_labels:
        label_changes=(
            ('sign(boat,x,11,z,"MAIN MAP FERRY","Short transit preview", "HEXRGB",72)',
             'sign(boat,x,11,z,"MAIN1 FERRY",if name=="Starter Outer Harbor Ferry Boat" then "Outer Harbor / bank first" else "Starter Harbor / bank first", "HEXRGB",72)'),
            ('sign(g,gate.x,6+h+3,gate.z,gate.title,',
             'sign(g,gate.x,6+h+3,gate.z,if gate.id=="main2_gate" then "STORMGLASS / LOCKED" else gate.title,'),
        )
        for old,new in label_changes:
            assert expansion_before.count(old)==1, "unexpected display label baseline"
            expansion_before=expansion_before.replace(old,new)
        print("PASS only two explicitly approved ferry/locked title copy corrections")
    if args.allow_earned_access_copy:
        assert args.allow_practice_labels, "earned copy is layered on earlier exact practice labels"
        earned_changes=(
            ('"MAP & WAVE SCALE PREVIEW"', '"BANK RESCUED DUCKS"'),
            ('"Future wave bypass"', '"Coastal landmark"'),
            ('"Route and rest preview"', '"Rescue route / bank your flock"'),
            ('"Outer Harbor / bank first" else "Starter Harbor / bank first"', '"Outer Harbor / free / bank first" else "Starter Harbor / free / bank first"'),
            ('"STORMGLASS / LOCKED"', '"STORMGLASS / EARNED ACCESS"'),
            ('"Earned unlock - preview locked" else "Transit preview - not wired"', '"3 certificates + jump 4 / free gate" else "Free travel / bank first"'),
        )
        for old,new in earned_changes:
            assert expansion_before.count(old)==1, "unexpected earned access display label baseline"
            expansion_before=expansion_before.replace(old,new)
        print("PASS only six exact earned route display copy substitutions")
        assert args.transit_baseline and args.petservice_baseline, "earned route copy requires both exact server copy baselines"
        transit_changes=(
            ('"Stormglass needs the earned Tempest permit and prestige 1."', '"Stormglass needs all 3 earned certificates and prestige 1."'),
            ('"400 rescues / Tempest permit"', '"400 rescues / 3 certificates"'),
            ('"Earned Tempest permit / level 10 / jump 4" else "Bank flock first - travel"', '"3 certificates / level 10 / jump 4 / free" else "Free travel / bank first"'),
            ('"Earned unlock - preview locked"', '"Transit temporarily unavailable"'),
            ('"Transit preview - not wired"', '"Transit temporarily unavailable"'),
        )
        pet_changes=(('"Outer Harbor skills are not available yet"', '"Pet skills are unavailable on this expedition route"'),)
        for baseline,target,changes in ((args.transit_baseline,"MapTransit.server.luau",transit_changes),(args.petservice_baseline,"PetService.luau",pet_changes)):
            expected=Path(baseline).read_text(encoding="utf-8-sig")
            for old,new in changes:
                assert expected.count(old)==1, "unexpected server display copy baseline"
                expected=expected.replace(old,new)
            assert expected==(here/"src/server"/target).read_text(encoding="utf-8-sig"), "server authority changed beyond exact display copy"
        print("PASS exact MapTransit and PetService source apart from approved display wording")

    assert expansion_before==without_hex(here/"src/server/MapExpansion.server.luau"),"expanded builder changed beyond colors and exact opt-in labels"
    assert without_hex(args.terrain_baseline)==without_hex(here/"src/server/Landscape.server.luau"),"Terrain changed beyond colors"
    print("PASS exact all 714 original part transforms/properties (except color), 13 walkables + seabed")
    print("PASS strong cyan water, warm deck, 4 distinct saturated route hues")
    print("PASS exact expanded builder and Terrain source outside RGB literals and opted-in display text")
if __name__=="__main__":
    main()
