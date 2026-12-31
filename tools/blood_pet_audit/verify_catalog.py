"""Cross-check the standalone Blood audit with exact catalog and real pure Luau policies."""
import pathlib
import re
import subprocess

root = pathlib.Path(__file__).resolve().parents[2]
here = pathlib.Path(__file__).resolve().parent
catalog = (root / "src/shared/PetCatalog.luau").read_text(encoding="utf-8-sig")
blood = (here / "pet_audit.blood").read_text(encoding="utf-8-sig")

def vector(name):
    fixture = re.search(rf"pub fn {name}\(\) -> Vec<u64> \{{ \[([0-9,]+)\] \}}", blood)
    assert fixture, f"Missing Blood fixture: {name}"
    return list(map(int, fixture.group(1).split(",")))

def scalar(name):
    fixture = re.search(rf"pub fn {name}\(\) -> u64 \{{ (\d+) \}}", blood)
    assert fixture, f"Missing Blood fixture: {name}"
    return int(fixture.group(1))

expected = {
    "harbor": (40, ["sproutling","lantern","comet","gull","tidecrab","ray","nautilus","leviathan","jackal","oracle"], [30,30,20,10,5,4,1]),
    "rift": (90, ["lantern","sproutling","comet","gull","tidecrab","ray","nautilus","moth","hydra","oracle"], [30,30,20,10,5,4,1]),
}
rarities = dict(re.findall(r'(?m)^\s*(\w+)=\{name="[^"]+",rarity="([^"]+)"', catalog))
eggs = re.findall(r'\{id="([^"]+)",name="[^"]+",cost=(\d+),position=Vector3\.new\([^)]*\),pool=\{(.*?)\}\}', catalog)
assert len(eggs) == len(expected), "Unexpected egg count or catalog format"
for egg, cost, body in eggs:
    expected_cost, expected_ids, rates = expected[egg]
    rows = re.findall(r'\{id="([^"]+)",weight=(\d+)\}', body + "}")
    assert rows, "Pool parse failed"
    ids, values = zip(*rows)
    weights = list(map(int, values))
    assert int(cost) == expected_cost and list(ids) == expected_ids, egg
    assert weights == vector(f"{egg}_weights"), egg
    assert [sum(w for id,w in zip(ids,weights) if rarities[id]==r) for r in ("Common","Uncommon","Rare","Epic","Legendary","Mythic","Secret")] == [v*100 for v in rates], egg
    print(f"{egg}: {len(rows)} entries, total {sum(weights)}, cost {cost}, rarity percentages {rates}")
for attr, expected_value in (("StarterTokens",40),("RescueTokens",8)):
    val = re.search(rf"^P\.{attr}=(\d+)$", catalog, re.M)
    assert val and int(val.group(1)) == expected_value, attr

probe = subprocess.run(["luau", str(here / "runtime_probe.luau")], cwd=root, text=True,
                       check=True, capture_output=True)
values = dict(line.split("=", 1) for line in probe.stdout.splitlines() if "=" in line)
for name in ("harbor_luck_weights","rift_luck_weights"):
    assert list(map(int, values[name].split(","))) == vector(name), name
for name in ("harbor","rift"):
    assert list(map(int, values[name+"_base"].split(","))) == vector(name+"_weights"), name
for name in ("event_odds","duck_multiplier","luck_multiplier","max_slots","fusion_cost"):
    assert int(values[name]) == scalar(name), name
assert values["pure_policy_ok"] == "1"
print("Catalog and actual Luau policy agree with independent Blood fixtures.")
