-- Client-only procedural companions and bounded world-space effects.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local PI=math.pi
local ball,disc=Enum.PartType.Ball,Enum.PartType.Cylinder
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local ink=hex("10283D")
local commonColors={sproutling=hex("76C979"),lantern=hex("FFD36A"),comet=hex("72ADF7"),gull=hex("E5E9F1")}
local palettes={
    Leviathan={hex("17264F"),hex("3F6BCE"),hex("B8F9FF")},
    Jackal={hex("202630"),hex("A1203E"),hex("FF5167")},
    Moth={hex("1F2639"),hex("A659A6"),hex("FFD36A")},
    Hydra={hex("3B535F"),hex("B4CAD6"),hex("A2FFDD")},
    Common={hex("346C92"),hex("6ADACB"),hex("FFF7D9")},
}
local function kind(id)
    local s=string.lower(tostring(id))
    if s:find("gravestar") or s:find("leviathan") then return "Leviathan" end
    if s:find("redline") or s:find("jackal") then return "Jackal" end
    if s:find("cathedral") or s:find("moth") then return "Moth" end
    if s:find("deadchannel") or s:find("dead_channel") or s:find("hydra") then return "Hydra" end
    return "Common"
end
local function part(parent,color,size,cf,shape,material,alpha)
    local p=Instance.new("Part")
    p.Size,p.CFrame,p.Color=size,cf,color
    p.Shape,p.Material=shape or Enum.PartType.Block,material or Enum.Material.SmoothPlastic
    p.Transparency=alpha or 0
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Parent=parent
    return p
end
local function link(p,a,b,color,width,mat)
    local delta=b-a
    return part(p,color,V(width,width,math.max(.02,delta.Magnitude)),C.lookAt((a+b)/2,b),nil,mat)
end
local function folder(name,parent)
    local f=Instance.new("Folder")
    f.Name=name
    f.Parent=parent
    return f
end
local root=folder("PetPresentation",workspace)
local followers=folder("Followers",root)
local fx=folder("Effects",root)
local function makePet(id)
    local k=kind(id)
    local p=palettes[k]
    if k=="Common" and commonColors[id] then p={commonColors[id]:Lerp(ink,.25),commonColors[id],hex("FFF7D9")} end
    local m=Instance.new("Model")
    m.Name=tostring(id)
    m.WorldPivot=C.identity
    local anim={}
    local function add(color,size,cf,shape,mat,alpha,tag)
        local b=part(m,color,size,cf,shape,mat,alpha)
        table.insert(anim,{part=b,cf=cf,tag=tag})
        return b
    end
    local function box(color,x,y,z,sx,sy,sz,shape,mat,tag)
        return add(color,V(sx,sy,sz),C(x,y,z),shape,mat,nil,tag)
    end
    if k=="Leviathan" then
        for i=1,9 do
            local a=(i-1)*.46
            local r=1.5
            local x,z=math.sin(a)*r,.8-math.cos(a)*r
            local y=1.2+math.sin(a*.75)*.75
            local d=1-(i-1)*.065
            box(p[1],x,y,z,d,.85*d,d,ball,nil,"coil")
            add(p[2],V(.14,.45*d,.72*d),C(x,y+.43*d,z)*A(0,-a,0),nil,metal,nil,"coil")
        end
        box(p[1],0,1.52,-1.18,1.42,.82,1.18,ball)
        box(p[1],0,.84,-1.42,1.13,.36,1.13,ball)
        box(p[3],0,1.07,-1.78,.46,.46,.46,ball,neon,"star")
        for _,s in {-1,1} do
            box(p[3],s*.52,1.65,-1.63,.16,.15,.14,ball,neon)
            for i=1,3 do
                add(p[3],V(.11,.28,.12),C(s*.37,1.23,-1.34-i*.16)*A(0,0,s*.2),nil,nil)
            end
        end
    elseif k=="Jackal" then
        box(p[1],0,1.32,.38,.86,.86,1.82,ball)
        add(p[1],V(.81,.65,1.04),C(0,1.76,-.66)*A(-.2,0,0),ball)
        box(p[2],0,1.38,-1.28,.55,.39,.82,ball)
        for _,s in {-1,1} do
            add(p[1],V(.28,.94,.4),C(s*.34,2.33,-.58)*A(0,0,-s*.23),nil)
            box(p[3],s*.33,1.79,-1.03,.13,.13,.16,ball,neon)
            for _,z in {-.42,.92} do
                add(p[1],V(.26,.92,.29),C(s*.31,.66,z)*A(.23,0,0),nil,nil,nil,"leg"..s)
                box(p[2],s*.31,.24,z-.09,.32,.21,.49,ball)
            end
            box(p[3],s*.19,1.2,-1.53,.11,.18,.12,nil,neon)
        end
        add(p[1],V(.28,.28,1.34),C(0,1.43,1.74)*A(-.36,0,0),ball,nil,nil,"tail")
        for i=1,3 do
            add(p[3],V(.19,.32,.55),C(0,1.86,.14+(i-1)*.45)*A(-.2,0,0),nil,neon,nil,"tail")
        end
    elseif k=="Moth" then
        box(p[1],0,1.5,0,.8,1.1,1.65,ball)
        box(p[3],0,1.34,-.7,.45,.52,.48,ball,neon,"star")
        box(p[1],0,1.84,-.7,.66,.58,.74,ball)
        local glass={hex("FFAD56"),hex("FF7CC3"),hex("7B9DFF"),hex("6AEDD5")}
        for _,s in {-1,1} do
            for i=1,5 do
                local w=.65+(i==3 and .2 or 0)
                local cf=C(s*(.74+i*.35),1.72+i*.08,-.36+(i-1)*.25)*A(0,s*.32,0)
                add(p[1],V(w,.16,1.38),cf,nil,nil,nil,"wing"..s)
                add(glass[i%4+1],V(w*.73,.18,1.04),cf*C(0,.018,0),nil,neon,.18,"wing"..s)
            end
            add(p[1],V(.08,.08,.73),C(s*.34,2.12,-.98)*A(0,s*.46,-s*.45),nil)
        end
    elseif k=="Hydra" then
        box(p[2],0,1.27,.36,1.35,.89,1.17,ball,metal)
        box(p[1],0,.84,.36,1.08,.26,1.08,ball)
        box(p[3],0,1.17,-.26,.43,.43,.16,ball,neon,"star")
        for i=-1,1 do
            local x=i*.84
            local y=2.18-math.abs(i)*.28
            for j=1,3 do
                local a=j/3
                box(p[1],x*a,1.35+(y-1.35)*a,-.12-.7*a,.19,.28,.26,ball,metal,"neck"..i)
            end
            add(p[2],V(.66,.53,.83),C(x,y,-.95)*A(0,-i*.2,0),nil,metal,nil,"head"..i)
            for _,s in {-1,1} do
                box(p[3],x+s*.19,y+.04,-1.36,.18,.12,.14,nil,neon,"head"..i)
            end
            box(p[1],x,y-.2,-1.16,.45,.16,.42,nil,metal,"head"..i)
        end
    else
        box(p[1],0,.85,0,1.3,.95,1.4,ball)
        box(p[2],0,1.63,-.45,.95,.95,.9,ball)
        box(p[3],0,1.49,-.92,.55,.29,.48,ball)
        for _,s in {-1,1} do
            box(ink,s*.25,1.76,-.83,.13,.16,.12,ball)
            box(p[2],s*.57,.87,.15,.33,.57,.88,ball)
        end
        if id=="sproutling" then
            for _,s in {-1,1} do add(p[2],V(.12,.54,.29),C(s*.15,2.23,-.45)*A(0,0,-s*.52),ball) end
        elseif id=="lantern" then
            box(p[3],0,.78,.46,.56,.6,.52,ball,neon,"star")
        elseif id=="comet" then
            add(p[3],V(.16,.32,1.13),C(0,1.1,.95)*A(-.4,0,0),nil,neon,nil,"tail")
        elseif id=="gull" then
            for _,s in {-1,1} do add(p[2],V(1.04,.18,.61),C(s*.86,1.02,.04)*A(0,0,s*.2),nil,nil,nil,"wing"..s) end
        end
    end
    local r={model=m,parts=anim,k=k}
    return r
end
local function pose(pet,cf,t,moving)
    local k=pet.k
    local float=if k=="Leviathan" then .13 elseif k=="Moth" then .36 else .19
    local base=cf*C(0,float*math.sin(t*(k=="Jackal" and 6 or 2.6)),0)
    for i,entry in pet.parts do
        local b=entry.cf
        local tag=entry.tag or ""
        if tag=="coil" then
            b=C(.13*math.sin(t*2+i*.5),.12*math.cos(t*1.8+i*.38),0)*b
        elseif tag:sub(1,4)=="wing" then
            local s=tonumber(tag:sub(5)) or 1
            b=C(0,1.7,0)*A(0,0,s*(.18+.46*math.sin(t*5)))*C(0,-1.7,0)*b
        elseif tag:sub(1,4)=="head" or tag:sub(1,4)=="neck" then
            local i2=tonumber(tag:sub(5)) or 0
            b=C(.08*math.sin(t*2+i2),.14*math.sin(t*2-i2),0)*b
        elseif tag:sub(1,3)=="leg" then
            local s=tonumber(tag:sub(4)) or 1
            b=b*A((moving and .35 or .06)*math.sin(t*9+s*PI+i),0,0)
        elseif tag=="tail" then
            b=b*A(0,.26*math.sin(t*4),0)
        elseif tag=="star" then
            b=b*A(t*.5,t*.8,0)
        end
        entry.part.CFrame=base*b
    end
end

local follow={}
local clearOwner=function(_) end
local visuals={}
function visuals.cleanup(plr)
    clearOwner(plr)
    local x=follow[plr]
    if x then
        x.pet.model:Destroy()
        follow[plr]=nil
    end
end
function visuals.follow(plr,id,reduced)
    if not id or id=="" then visuals.cleanup(plr) return end
    local old=follow[plr]
    if old and old.id==id then old.reduced=reduced return end
    visuals.cleanup(plr)
    local pet=makePet(id)
    follow[plr]={id=id,pet=pet,reduced=reduced,last=nil,sync=0}
end
Players.PlayerRemoving:Connect(visuals.cleanup)
Run.RenderStepped:Connect(function(dt)
    local eye=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
    local t=os.clock()
    for plr,x in follow do
        local hrp=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local near=hrp and eye and (hrp.Position-eye).Magnitude<120
        if near then
            local target=hrp.CFrame*C(3.6,-1.5,3.5)
            if not x.last or (x.last.Position-target.Position).Magnitude>18 then x.last=target end
            x.last=x.last:Lerp(target,1-math.exp(-math.min(dt,.15)*8))
            if x.pet.model.Parent~=followers then x.pet.model.Parent=followers end
            if not x.reduced or t-x.sync>1/24 then
                x.sync=t
                pose(x.pet,x.last,t,hrp.AssemblyLinearVelocity.Magnitude>2)
            end
        else
            x.pet.model.Parent=nil
            x.last=nil
        end
    end
end)
local active={}
local phaseFX={}
local markFX={}
local phaseData={}
local ownerCancel
local fxCount=0
local function lowFx(reduced) return reduced==true or player:GetAttribute("LowFX")==true end
local function group(name,lifetime,owner)
    if fxCount>=8 then return nil end
    fxCount+=1
    local f=folder(name,fx)
    local live=true
    local deathConn
    local function kill()
        if not live then return end
        live=false
        fxCount-=1
        active[f]=nil
        if deathConn then deathConn:Disconnect() end
        f:Destroy()
    end
    active[f]={kill=kill,owner=owner}
    if owner and owner.Character then
        local humanoid=owner.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then deathConn=humanoid.Died:Connect(kill) end
    end
    task.delay(lifetime,kill)
    return f,kill
end
clearOwner=function(owner)
    local doomed={}
    for _,entry in active do if entry.owner==owner then table.insert(doomed,entry.kill) end end
    for _,kill in doomed do kill() end
    phaseFX[owner]=nil
    markFX[owner]=nil
    phaseData[owner]=nil
end
local function tween(obj,d,props)
    Tween:Create(obj,TweenInfo.new(d,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function snd(f,pos,k,beat)
    if player:GetAttribute("PetMuted") then return end
    local note=({Leviathan={.65,.91},Jackal={1.6,2},Moth={.86,1.15},Hydra={1.15,1.48},Common={1.35,1.55}})[k]
    local s=Instance.new("Sound")
    s.SoundId="rbxasset://sounds/volume_slider.ogg"
    s.PlaybackSpeed=note[beat or 1] or note[1]
    s.Volume=.23
    s.RollOffMaxDistance=65
    local anchor=part(f,ink,V(.1,.1,.1),C(pos),nil,nil,1)
    s.Parent=anchor
    s:Play()
    Debris:AddItem(anchor,1)
end
local function ring(f,origin,r,color,segments,alpha)
    for i=1,segments do
        local a,b=i/segments*2*PI,(i+1)/segments*2*PI
        local p1=origin+V(math.cos(a)*r,0,math.sin(a)*r)
        local p2=origin+V(math.cos(b)*r,0,math.sin(b)*r)
        local p=link(f,p1,p2,color,.12,neon)
        p.Transparency=alpha or .25
    end
end
local function burst(f,origin,color,count,range)
    for i=1,count do
        local a=i*2.39996
        local p=part(f,color,V(.15,.15,.72),C(origin)*A(0,a,.2),nil,neon)
        tween(p,.55,{Position=origin+V(math.cos(a)*range,1.5+(i%3)*.3,math.sin(a)*range),Transparency=1})
    end
end
function visuals.cancelSkill(owner)
    if not owner then return end
    clearOwner(owner)
end
function visuals.skip()
    if ownerCancel then ownerCancel() end
end
function visuals.hatch(id,origin,reduced,localOwner,owner)
    reduced=lowFx(reduced)
    local k=kind(id)
    local p=palettes[k]
    if localOwner then visuals.skip() end
    local cam=workspace.CurrentCamera
    if not localOwner and cam and (cam.CFrame.Position-origin).Magnitude>100 then return function() end,0 end
    local rare=k~="Common"
    local duration=if not rare then .75 elseif reduced then 1.15 else 3.6
    local f,kill=group("Hatch_"..k,duration+.5,owner or (localOwner and player or nil))
    if not f then return function() end,0 end
    local cancelled=false
    local conn
    local oldType,oldCF
    if localOwner and not reduced and rare and cam then
        oldType,oldCF=cam.CameraType,cam.CFrame
        cam.CameraType=Enum.CameraType.Scriptable
        cam.CFrame=C.lookAt(origin+V(8,5.2,10),origin+V(0,1.6,0))
    end
    local function cancel()
        if cancelled then return end
        cancelled=true
        if conn then conn:Disconnect() end
        if oldType and cam==workspace.CurrentCamera and cam.CameraType==Enum.CameraType.Scriptable then
            cam.CameraType=oldType
            if oldType==Enum.CameraType.Scriptable then cam.CFrame=oldCF end
        end
        if ownerCancel==cancel then ownerCancel=nil end
        kill()
    end
    if localOwner then ownerCancel=cancel end
    local egg=part(f,p[2],V(1.4,1.85,1.4),C(origin+V(0,.94,0)),ball)
    ring(f,origin+V(0,.05,0),2.4,p[3],reduced and 8 or 18,.35)
    local start=os.clock()
    local revealAt=duration*.66
    local extras={}
    local function item(size,offset,color,shape,mat,alpha)
        local o=part(f,color,size,C(origin+offset),shape,mat,alpha)
        table.insert(extras,{p=o,offset=offset})
        return o
    end
    if rare and not reduced then
        if k=="Leviathan" then
            item(V(.64,.64,.64),V(0,9,0),p[3],ball,neon)
            for i=1,9 do
                local a=i*PI*2/9
                item(V(.25,.32,.52),V(math.cos(a)*2.4,.22,math.sin(a)*2.4),p[2])
            end
        elseif k=="Jackal" then
            for i=1,5 do
                local a=i*2*PI/5
                local cut=item(V(.055,2.9,.15),V(math.cos(a)*2.7,1.6,math.sin(a)*2.7),p[3],nil,neon,1)
                cut.CFrame=cut.CFrame*A(0,0,.36)
            end
        elseif k=="Moth" then
            for _,s in {-1,1} do for i=1,4 do
                item(V(.65,.15,1.8),V(s*i*.65,5.6-i*.33,0),({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i],nil,neon,.35)
            end end
        elseif k=="Hydra" then
            for i=1,3 do
                item(V(1.2,1.5,1.2),V((i-2)*2.1,1.12,-1.4),p[2],ball,neon,.63)
                item(V(.11,1.95,1.65),V((i-2)*2.1,1.12,-1.55),p[3],nil,nil,.6)
            end
            item(V(.35,.65,1.1),V(2.2,1.1,-1.1),p[2],nil,metal)
        end
    end
    snd(f,origin,k,1)
    local pet
    conn=Run.RenderStepped:Connect(function()
        if cancelled or not f.Parent then cancel() return end
        if localOwner and not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then cancel() return end
        local elapsed=os.clock()-start
        if elapsed>=duration then cancel() return end
        local a=math.clamp(elapsed/revealAt,0,1)
        if not pet then
            if k~="Leviathan" then egg.CFrame=C(origin+V(0,.94,0))*A(0,0,.10*math.sin(elapsed*20)*a) end
            for i,e in extras do
                if k=="Leviathan" then
                    e.p.Position=origin+(if i==1 then V(0,9-6.5*math.min(a*1.7,1),0) else V(e.offset.X, .25+2*math.sin(a*PI),e.offset.Z))
                elseif k=="Jackal" then
                    e.p.Transparency=if a>i*.12 then .08 else 1
                elseif k=="Moth" then
                    e.p.CFrame=C(origin+V(e.offset.X*(.3+a*.7),e.offset.Y*(1-a)+1.7*a,e.offset.Z))*A(0,0,math.sign(e.offset.X)*a*.35)
                elseif k=="Hydra" then
                    e.p.Transparency=.3+.4*math.abs(math.sin(elapsed*8-i))
                    if i==7 then e.p.Position=origin+e.offset+V(-a*1.3,0,-a*.35) end
                end
            end
            if elapsed>=revealAt then
                egg:Destroy()
                for _,e in extras do e.p:Destroy() end
                if rare and not reduced then
                    if k=="Jackal" then
                        for i=1,5 do
                            local ribbon=part(f,p[2],V(1.22,.32,1.16),C(origin+V(0,.25+i*.27,0))*A(0,i*.2,.07),ball)
                            tween(ribbon,.7,{Position=origin+V((i%2==0 and 1 or -1)*(1.3+i*.24),.18+i*.05,(i-3)*.4),Transparency=1})
                        end
                    elseif k=="Moth" then
                        for i=1,8 do
                            local a=i*PI/4
                            local pane=part(f,({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i%4+1],V(1.1,.04,2.0),C(origin+V(math.cos(a)*2.5,.045,math.sin(a)*2.5))*A(0,-a,0),nil,neon,.55)
                            tween(pane,.9,{Transparency=1})
                        end
                    elseif k=="Leviathan" then
                        ring(f,origin+V(0,.065,0),3.5,p[3],20,.25)
                    end
                end
                pet=makePet(id)
                pet.model.Parent=f
                burst(f,origin+V(0,1,0),p[3],reduced and 5 or 14,3.4)
                snd(f,origin,k,2)
            end
        else
            pose(pet,C(origin+V(0,.16,0))*A(0,-.22+math.sin(elapsed)*.24,0),elapsed,false)
        end
    end)
    task.delay(duration+.1,cancel)
    return cancel,duration
end
function visuals.skill(id,phase,origin,aim,points,owner)
    local k=kind(id)
    local p=palettes[k]
    local cam=workspace.CurrentCamera
    if cam and (cam.CFrame.Position-origin).Magnitude>100 then return end
    local reduced=lowFx(false)
    local mode=string.lower(tostring(phase))
    local finish=mode:find("release") or mode:find("commit") or mode:find("end") or mode:find("expire")
    local isStart=mode:find("start")~=nil
    local slot=if isStart then phaseFX else markFX
    local rec=owner and phaseData[owner]
    local priorPoints=rec and table.clone(rec.points)
    if owner and mode:find("mark") and rec and rec.k==k and rec.folder.Parent then
        -- Mutate persistent bounded marker geometry rather than spawn a group per sample.
        if k=="Moth" then
            rec.charge=math.min(3,(rec.charge or 0)+1)
            for i,pane in rec.panes do pane.Transparency=if i<=math.ceil(rec.charge*#rec.panes/3) then .32 else .72 end
            snd(rec.folder,origin,k,2)
        elseif k=="Jackal" then
            local revised={}
            for _,q in (points or {}) do
                if typeof(q)=="Vector3" and #revised<5 then table.insert(revised,V(q.X,6.25,q.Z)) end
            end
            for i,q in revised do
                local marker=rec.markParts[i]
                if marker then marker.CFrame=C(q+V(0,1.1,0))*A(0,0,.55)
                else rec.markParts[i]=part(rec.folder,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.12) end
            end
            for i=#rec.markParts,#revised+1,-1 do rec.markParts[i]:Destroy(); table.remove(rec.markParts,i) end
            rec.points=revised
            snd(rec.folder,origin,k,1)
        elseif k=="Hydra" then
            local additions=points or {}
            for _,q in additions do
                if typeof(q)=="Vector3" then
                    q=V(q.X,6.25,q.Z)
                    local last=rec.points[#rec.points]
                    local duplicate=false
                    for _,seen in rec.points do if (q-seen).Magnitude<.35 then duplicate=true break end end
                    if #rec.points<(k=="Jackal" and 5 or (reduced and 12 or 24)) and not duplicate then
                        table.insert(rec.points,q)
                        if k=="Jackal" then
                            part(rec.folder,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.12)
                            snd(rec.folder,q,k,1)
                        elseif last then
                            local cable=link(rec.folder,last+V(0,.32,0),q+V(0,.32,0),p[3],.10,neon)
                            cable.Transparency=.35
                        end
                    end
                end
            end
        end
        return
    end
    if owner and (finish or isStart) then
        phaseData[owner]=nil
        if phaseFX[owner] then phaseFX[owner]() end
        if markFX[owner] then markFX[owner]() end
    elseif owner and markFX[owner] then markFX[owner]() end
    local life=if finish then (k=="Hydra" and 2.3 or 1.15) elseif isStart then ({Leviathan=4,Moth=6,Hydra=5,Jackal=8})[k] or 1.5 else 1.0
    local f,kill=group("Skill_"..k,life,owner)
    if not f then return end
    if owner then slot[owner]=kill end
    if owner and isStart then
        rec={k=k,folder=f,points={},panes={},markParts={},charge=0}
        phaseData[owner]=rec
    else rec=nil end
    local n=reduced and 8 or 20
    -- Server aims at Y=9 so lower presentation to the dock surface.
    origin=V(origin.X,6.25,origin.Z)
    local target=aim and V(aim.X,6.25,aim.Z) or origin+V(0,0,-5)
    if points then
        local projected={}
        for _,q in points do if typeof(q)=="Vector3" then table.insert(projected,V(q.X,6.25,q.Z)) end end
        points=projected
    end
    if (target-origin).Magnitude>45 then target=origin+(target-origin).Unit*45 end
    snd(f,origin,k,finish and 2 or 1)
    if k=="Leviathan" then
        ring(f,origin+V(0,.16,0),4.5,p[3],n,.25)
        for i=1,(reduced and 4 or 9) do
            local a=i*2*PI/9
            local pos=origin+V(math.cos(a)*3.8,1.0,math.sin(a)*3.8)
            local stone=part(f,p[2],V(.32,.32,.48),C(pos)*A(i,0,a),nil,metal)
            if finish then tween(stone,.5,{Position=(mode:find("expire") and origin or target)+V((i%3-1)*.4,.5+i*.08,0),Transparency=1})
            else
                local began=os.clock()
                local spin
                spin=Run.RenderStepped:Connect(function()
                    if not f.Parent then spin:Disconnect(); return end
                    local elapsed=os.clock()-began
                    local theta=a+elapsed*(1.5+elapsed*.6)
                    stone.CFrame=C(origin+V(math.cos(theta)*3.7,1.1+.35*math.sin(theta*2),math.sin(theta)*3.7))*A(elapsed,theta,theta*.5)
                    stone.Color=if elapsed>=2.15 and elapsed<=3.45 then hex("FFD36A") else p[2]
                end)
            end
        end
    elseif k=="Jackal" then
        local route=if finish and priorPoints and #priorPoints>0 then priorPoints elseif points and #points>0 then points else {target}
        local prev=origin
        for i=1,math.min(#route,5) do
            local q=route[i]
            if typeof(q)=="Vector3" and (q-origin).Magnitude<=45 then
                local cut=part(f,p[3],V(.13,2.15,.42),C(q+V(0,1.1,0))*A(0,0,.55),nil,neon,.1)
                if rec then table.insert(rec.points,q); table.insert(rec.markParts,cut) end
                if finish then
                    local tracer=link(f,prev+V(0,.7,0),q+V(0,.7,0),p[3],.2,neon)
                    tween(tracer,.55,{Transparency=1})
                    if not reduced then
                        local heading=if (q-prev).Magnitude>.1 then C.lookAt(q+V(0,.55,0),q+(q-prev).Unit+V(0,.55,0)) else C(q+V(0,.55,0))
                        local echo=part(f,p[3],V(.65,.75,1.65),heading,ball,neon,.55)
                        local head=part(f,p[3],V(.55,.65,.65),heading*C(0,.45,-.8),nil,neon,.6)
                        tween(echo,.4,{Transparency=1}); tween(head,.4,{Transparency=1})
                    end
                    tween(cut,.8,{Transparency=1})
                end
                prev=q
            end
        end
    elseif k=="Moth" then
        ring(f,origin+V(0,.15,0),5,p[3],n,.32)
        for i=1,(reduced and 6 or 12) do
            local a=i*2*PI/(reduced and 6 or 12)
            local tint=({p[3],hex("FF83C8"),hex("78B5FF"),hex("77F3D0")})[i%4+1]
            local q=origin+V(math.cos(a)*4.5,1.45,math.sin(a)*4.5)
            local panel=part(f,tint,V(1.6,2.4,.08),C(q)*A(0,-a+PI*.5,.14),nil,neon,.7)
            if rec then table.insert(rec.panes,panel) end
            if finish then tween(panel,.64,{Position=target+V(math.cos(a)*2,.5+math.abs(math.sin(a))*2,math.sin(a)),Transparency=1}) end
        end
    elseif k=="Hydra" then
        local route=if points and #points>0 then points elseif finish and priorPoints and #priorPoints>0 then priorPoints else {target}
        if rec then table.insert(rec.points,origin) end
        if finish and #route>0 then
            for j=1,3 do
                local offset=V((j-2)*.65,.8+j*.18,0)
                local head=part(f,j==2 and p[3] or p[2],V(.64,.51,.83),C(origin+offset),nil,metal,.4)
                local started=os.clock()+(j-1)*.36
                local replay
                replay=Run.RenderStepped:Connect(function()
                    if not f.Parent then replay:Disconnect(); return end
                    local elapsed=os.clock()-started
                    if elapsed<0 then head.Transparency=1; return end
                    if elapsed>=1.3 then head.Transparency=1; replay:Disconnect(); return end
                    head.Transparency=.25
                    local at=math.clamp(elapsed/1.3*#route,0,#route-.001)
                    local i=math.floor(at)+1
                    local a=if i==1 then origin else route[i-1]
                    local b=route[i]
                    local atPos=a:Lerp(b,at-math.floor(at))+offset
                    head.CFrame=if (b-a).Magnitude>.1 then C.lookAt(atPos,atPos+(b-a).Unit) else C(atPos)
                end)
            end
        end
        for j=1,3 do
            local prev=origin+V((j-2)*.65,.6+j*.1,0)
            for i=1,math.min(#route,reduced and 5 or 12) do
                local q=route[i]
                if typeof(q)=="Vector3" and (q-origin).Magnitude<=45 then
                    local dest=q+V((j-2)*.65,.6+j*.1,0)
                    local cable=link(f,prev,dest,j==2 and p[3] or p[2],.1,neon)
                    cable.Transparency=.32
                    if finish then tween(cable,.6+j*.12,{Transparency=1}) end
                    prev=dest
                end
            end
        end
    else
        ring(f,origin+V(0,.12,0),3,p[3],n,.45)
        burst(f,origin+V(0,.6,0),p[3],reduced and 4 or 8,2.5)
    end
end
return visuals
