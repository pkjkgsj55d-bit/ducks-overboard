"""Test-only terminal Jackal Skill swap. Requires exact reviewed base and candidate bytes.
Usage: python tools/test_jackal_b2_swap.py /path/to/RedlineJackal-B2-60Hz.skill.bin
Never run on production checkout. Check all hashes before writes.
"""
from pathlib import Path
import hashlib,re,base64,sys,subprocess
root=Path(__file__).resolve().parents[1]
data=root/"src"/"client"/"PetData"
branch=subprocess.check_output(["git","branch","--show-current"],cwd=str(root),text=True).strip()
assert branch=="test/dot-jackal-motion-b2","refuse to swap outside isolated A/B branch"
assert len(sys.argv)==2
name="Jackal"; candidate=Path(sys.argv[1]).read_bytes()
sha=lambda v:hashlib.sha256(v).hexdigest()
assert len(candidate)==121*24*16 and sha(candidate)=="e34e80214d71bcf6357f656963dc771609795941b3f2a1a26395ee7a82ebfa75"
manifest=data/(name+".luau")
header=manifest.read_text(encoding="utf8")
assert 'name="RedlineJackal",bones=24,unit=1000,' in header
assert ' Skill={2,49,216399},' in header and 'chunks=2,' in header
chunks=[data/(name+"Data"+str(i)+".luau") for i in (1,2)]
def decode_text(p):
    return ''.join(re.findall(r'^"([A-Za-z0-9+/=]+)",\s*$',p.read_text(encoding="utf8"),re.M))
old=base64.b64decode(''.join(map(decode_text,chunks)),validate=True)
assert len(old)==235215 and sha(old)=="7a39d4e765e614990c4e2e2e6e2c5e1aee32bae0624d32ce17415a5963d68d3f"
offset=216399
assert sha(old[:offset])=="59839978f33b17e3b714ef271ae173a0ce7a94056ccba1240d07a7a4b91a7819"
assert sha(old[offset:])=="28f4a74fd1fa12870a461fda7efaa70656f1f71e6686e7ee6a38b848b6157338"
new=old[:offset]+candidate
assert len(new)==262863 and sha(new)=="9c5aa2431bd0db50d41b077117ad7d22f01790b1815b8467ffddbcb086fdd157"
text=base64.b64encode(new).decode('ascii')
new_chunks=[text[i:i+160000] for i in range(0,len(text),160000)]
assert len(new_chunks)==3 and new_chunks[0]==decode_text(chunks[0])
assert not (data/(name+"Data3.luau")).exists()
def module(blob):
    body="\n".join('"'+blob[j:j+4000]+'",' for j in range(0,len(blob),4000))
    return '--!nocheck\n-- Generated mesh and animation data for Jackal. Do not edit.\nreturn table.concat({\n'+body+'\n})\n'
# Exact first data chunk untouched; only terminal bytes of raw clip are changed.
header=header.replace(' Skill={2,49,216399},',' Skill={2,121,216399},').replace('chunks=2,','chunks=3,')
manifest.write_text(header,encoding="utf8")
paths=[data/(name+"Data"+str(i)+".luau") for i in (1,2,3)]
for i in (1,2): paths[i].write_text(module(new_chunks[i]),encoding="utf8")
actual=base64.b64decode(''.join(map(decode_text,paths)),validate=True)
assert actual==new and actual[:offset]==old[:offset]
print("B2 test-only swap: exact immutable prefix",offset,sha(actual[:offset]),"full",len(actual),sha(actual),"chunks",len(paths))
