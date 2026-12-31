"""Static regression check for Roblox constructor aliases indexed as type tables.

Luau's standalone compiler cannot know Roblox globals. A line such as
local C=CFrame.new followed by C.lookAt(...) compiles but fails at runtime.
This lexical guard is intentionally narrow, not a Roblox API type checker.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
# Strip comments and quoted text without changing line offsets.
NONCODE = re.compile(r"--\[\[.*?\]\]|--[^\n]*|\[\[.*?\]\]|\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'", re.S)
DECL = re.compile(r"^local\s+([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*=\s*(.+)$", re.M)
FUNCTION = re.compile(r"(?:CFrame|Vector2|Vector3|Color3|UDim2?|TweenInfo|NumberSequence(?:Keypoint)?|ColorSequence(?:Keypoint)?|NumberRange|Instance)\.(?:new|from\w+|lookAt|lookAlong|Angles|fromEulerAngles\w*)")

def erase(match):
    return "".join("\n" if char == "\n" else " " for char in match.group())

def inspect(source):
    code = NONCODE.sub(erase, source)
    aliases = {}
    for match in DECL.finditer(code):
        names = [name.strip() for name in match[1].split(",")]
        exprs = [expr.strip() for expr in match[2].split(",")]
        if len(names) != len(exprs):
            continue
        for name, expr in zip(names, exprs):
            if FUNCTION.fullmatch(expr):
                aliases[name] = expr
    problems = []
    for alias, constructor in aliases.items():
        pattern = re.compile(r"(?<![\w.])" + re.escape(alias) + r"\s*[.:]\s*([A-Za-z_]\w*)")
        for match in pattern.finditer(code):
            line = code.count("\n", 0, match.start()) + 1
            problems.append((line, alias, match[1], constructor))
    return len(aliases), sorted(problems)

def main():
    # Prove the exact bug is recognized; normal calls and comments are clean.
    _, bad = inspect("local V,C,A=Vector3.new,CFrame.new,CFrame.Angles\nC.identity\nC.lookAt(a,b)\n")
    assert len(bad) == 2, bad
    _, good = inspect("local C=CFrame.new\nC(0,0,0)\n-- C.identity\nlocal x='C.lookAt'\nCFrame.lookAt(a,b)")
    assert not good, good
    aliases = 0
    problems = []
    for path in sorted((ROOT / "src" / "client").glob("*.luau")):
        count, bad = inspect(path.read_text(encoding="utf-8-sig"))
        aliases += count
        for line, alias, member, ctor in bad:
            problems.append(f"{path.relative_to(ROOT)}:{line}: {alias}.{member} indexes function alias {ctor}")
    assert aliases > 0, "Static scan found no known constructor aliases"
    if problems:
        print("\n".join(problems))
        raise SystemExit(1)
    # A rewrite once dropped a method that the client still called in live play.
    # Verify every direct Visuals.method call is actually exported by the module.
    client = NONCODE.sub(erase, (ROOT / "src/client/PetClient.client.luau").read_text(encoding="utf-8-sig"))
    module = NONCODE.sub(erase, (ROOT / "src/client/PetVisuals.luau").read_text(encoding="utf-8-sig"))
    calls = set(re.findall(r"\bVisuals\.([A-Za-z_]\w*)\s*\(", client))
    exports = set(re.findall(r"\bfunction\s+visuals\.([A-Za-z_]\w*)\s*\(", module))
    assert "cancelSkill" in calls and calls <= exports, f"Missing Visuals API: {sorted(calls - exports)}"
    print(f"Client constructor alias regression OK ({aliases} aliases); Visuals API {len(calls)} calls exported.")

if __name__ == "__main__":
    main()
