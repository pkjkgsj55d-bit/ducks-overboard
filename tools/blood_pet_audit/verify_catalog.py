"""Fail if the live Luau catalog diverges from the independent Blood test fixtures."""
import pathlib
import re

root = pathlib.Path(__file__).resolve().parents[2]
catalog = (root / "src/shared/PetCatalog.luau").read_text(encoding="utf-8-sig")
blood = (pathlib.Path(__file__).parent / "pet_audit.blood").read_text(encoding="utf-8-sig")
expected = {
    "harbor": (40, ["sproutling","lantern","comet","gull","leviathan","jackal"]),
    "rift": (90, ["lantern","sproutling","comet","gull","moth","hydra"]),
}
eggs = re.findall(r'\{id="([^"]+)",name="[^"]+",cost=(\d+),position=Vector3\.new\([^)]*\),pool=\{(.*?)\}\}', catalog)
assert len(eggs) == len(expected), "Unexpected egg count or catalog format"
for egg, cost, body in eggs:
    expected_cost, expected_ids = expected[egg]
    rows = re.findall(r'\{id="([^"]+)",weight=(\d+)\}', body + "}")
    assert rows, "Pool parse failed"
    ids, values = zip(*rows)
    assert int(cost) == expected_cost and list(ids) == expected_ids, egg
    fixture = re.search(rf"pub fn {egg}_weights\(\) -> Vec<u64> \{{ \[([0-9,]+)\] \}}", blood)
    assert fixture and list(map(int, fixture.group(1).split(","))) == list(map(int, values)), egg
    print(f"{egg}: {len(rows)} pool entries, total {sum(map(int,values))}, cost {cost}")
for attr, expected_value in (("StarterTokens",40),("RescueTokens",8)):
    val = re.search(rf"^P\.{attr}=(\d+)$", catalog, re.M)
    assert val and int(val.group(1)) == expected_value, attr
print("Live catalog matches independent Blood audit fixtures.")
