-- Run explicitly: luau art/ui/UX03_audit.luau.
local P=require("../../src/client/PetUiPolicy")
local function assertFit(w,h)
    local landscape,portrait,pw,ph,scale,ch=P.measure(w,h)
    assert(pw*scale<=w and ph*scale<=h,"panel exceeds safe area")
    if landscape then
        local visible=ph-154
        local buttonEnd=4+ch-43+36
        assert(buttonEnd<=visible,"landscape hatch button below fold")
        assert(4+ch-41+34<=visible,"landscape equip button below fold")
        assert(4*P.gridWidth(pw,4)+30<=pw-24-13-5,"4-column clips")
        assert(2*P.gridWidth(pw,2)+10<=pw-24-13-5,"egg columns clip")
        assert(24+5*13+13<=ch-43,"odds overlap hatch")
    elseif portrait then
        assert(scale>=.9,"portrait unexpectedly shrunk")
        assert(4+188+44<=ph-267,"first egg button below fold")
        assert(4+218+44<=ph-267,"first owned equip button below fold")
    end
    print("PASS",w,h,pw,ph,scale)
end
for _,dims in ipairs({{750,330},{844,390},{1280,720},{390,844},{360,640},{320,568}}) do
    assertFit(dims[1],dims[2])
end
assert(P.firstStep(false,0,"",false)=="rescue")
assert(P.firstStep(true,0,"",false)=="hatch")
assert(P.firstStep(true,1,"",false)=="equip")
assert(P.keepReveal(false,false,""))
assert(not P.keepReveal(true,false,""))
assert(not P.canEquip(101.29,101.3,"sproutling",{sproutling=1}))
assert(not P.canEquip(101.3,101.3,"sproutling",{}))
assert(P.canEquip(101.3,101.3,"sproutling",{sproutling=1}))
assert(P.firstStep(true,1,"sproutling",false)=="skill")
assert(P.firstStep(true,1,"sproutling",true)=="done")
assert(not P.keepReveal(false,true,"sproutling"))
assert(P.remaining(5,0)==5 and P.remaining(5,9)==0 and P.remaining(25,nil)==25)
print("PASS first-session path, hatch cooldown, ownership & countdown")
