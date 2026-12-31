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
    assert without_hex(args.expansion_baseline)==without_hex(here/"src/server/MapExpansion.server.luau"),"expanded builder changed beyond colors"
    assert without_hex(args.terrain_baseline)==without_hex(here/"src/server/Landscape.server.luau"),"Terrain changed beyond colors"
    print("PASS exact all 714 original part transforms/properties (except color), 13 walkables + seabed")
    print("PASS strong cyan water, warm deck, 4 distinct saturated route hues")
    print("PASS exact expanded builder and Terrain source outside RGB literals")
if __name__=="__main__":
    main()
