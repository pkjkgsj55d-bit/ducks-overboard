local P=require("../../src/client/PetUiPolicy")
-- Same real layout policy used by PetClient. Validate the entire selected hero and all eight
-- browse controls, not just the first row. Numeric safe-area QA; no emulator claim.
for _,d in ipairs({{750,330},{844,390},{390,844},{360,640},{320,568},{1024,768},{1366,768},{1920,1080}}) do
    local w,h=d[1],d[2]
    local landscape,portrait,pw,ph,scale,cardH=P.measure(w,h)
    local bw=if landscape or portrait then pw-24 else pw-32
    local bh=ph-(if landscape then 162 elseif portrait then 267 elseif h<500 then 218 else 293)
    local layout=P.collectionLayout(bw,bh,portrait)
    assert(layout.heroW<=bw and layout.heroH<=bh)
    assert(layout.gridX+layout.gridW<=bw and layout.gridY+layout.gridH<=bh)
    assert(4*layout.cellW+3*layout.gap<=layout.gridW)
    assert(2*layout.cellH+layout.gap<=layout.gridH)
    assert(layout.cellW*scale>=44 and layout.cellH*scale>=44,"browse control too small")
    assert(44*scale>=44,"hero actions too small")
    if landscape then
        assert(4+cardH-49+44<=bh,"hatch action below fold")
        assert(24+5*13+13<=cardH-49,"base odds overlap hatch")
    end
    print("PASS collection",w,h,"hero",layout.heroW,layout.heroH,"grid",layout.cellW,layout.cellH)
end
local ids={"sproutling","lantern","leviathan"}
assert(P.selectPet(nil,ids,{},nil,true)=="sproutling")
assert(P.selectPet(nil,ids,{lantern=2},"lantern",true)=="lantern")
assert(P.selectPet("leviathan",ids,{lantern=2},"lantern",false)=="leviathan")
assert(P.selectPet("leviathan",ids,{lantern=2},"lantern",true)=="lantern")
assert(P.selectPet("bogus",ids,{leviathan=1},"bogus",false)=="leviathan")
assert(not P.canEquip(0,1.3,"lantern",{lantern=1}))
assert(P.canEquip(1.3,1.3,"lantern",{lantern=1}))
assert(not P.canEquip(99,1.3,"leviathan",{lantern=1}))
print("PASS selected pet, first owned choice, unavailable actions and server-safe hatch guard")
