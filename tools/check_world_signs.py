import json
import sys
from pathlib import Path
from world import generate,color

after=generate()
def walk(node,path=()):
    if node.get("$className")=="SurfaceGui":
        yield path,node
    for name,child in node.items():
        if not name.startswith("$"):
            yield from walk(child,path+(name,))

signs=list(walk(after))
assert signs
dropoffs=0
for path,sign in signs:
    assert path[-1]=="Paint" and sign["Word"]["$className"]=="TextLabel",path
    p=sign["Word"]["$properties"]
    assert p["Font"]=="FredokaOne" and p["TextScaled"] and p["Text"] and p["BackgroundTransparency"]==1,path
    if p["Text"]=="DROP OFF":
        assert "TextStrokeTransparency" not in p and "TextStrokeColor3" not in p,path
        dropoffs+=1
    else:
        assert p["TextStrokeTransparency"]==.12 and p["TextStrokeColor3"]==color("291B24"),path
assert dropoffs==4
if len(sys.argv)>1:
    # Exact comparison with the generated parent source. Normalize ONLY the
    # intended label style keys; all remaining model/property/node data
    # (including every physical transform, collision, sign text) must match.
    before=json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))["tree"]
    assert len(list(walk(before)))==len(signs)
    for path,sign in signs:
        p=sign["Word"]["$properties"]
        p["Font"]="GothamBold"
        p.pop("TextStrokeColor3",None)
        p.pop("TextStrokeTransparency",None)
    assert after==before,"unexpected generated world delta outside named text style keys"
    print("Exact complete generated tree matches parent after only allowed style normalization")
print(f"PASS {len(signs)} exact original SurfaceGui plaques, {dropoffs} DROP OFF camera-safe")
