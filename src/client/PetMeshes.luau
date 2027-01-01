-- Rebuilds the Blender pets from local data with EditableMesh. No uploaded assets.
-- Everything is optional: if one pet cannot be built, get() stays nil for it and the caller keeps
-- its native model. Published games need Allow Mesh / Image APIs switched on.
local AssetService=game:GetService("AssetService")
local folder=script.Parent:WaitForChild("PetData")
local sources={leviathan="Leviathan",jackal="Jackal",moth="Moth",hydra="Hydra",
    sproutling="Sproutling",lantern="Lantern",comet="Comet",gull="Gull",oracle="Oracle",nautilus="Nautilus"}
-- Followers float 1.45 studs up by default. Walking pets stand on the deck and step at their own pace.
local ground={sproutling=CFrame.new(0,-1.45,0),comet=CFrame.new(0,-1.45,0)}
local cadence={sproutling=2.6,comet=3.2,gull=1.3}
local ready,state={},{}
local queue,working={},false
local looseOwner -- At most one pet may keep full-size editable meshes if compaction is unavailable.
local Meshes={}
local codes={}
for i=1,64 do codes[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",i)]=i-1 end
local function decode(text)
    local tail=if text:sub(-2)=="==" then 2 elseif text:sub(-1)=="=" then 1 else 0
    local size=#text//4*3-tail
    local out=buffer.create(size)
    local at=0
    for i=1,#text,4 do
        local a,b,c,d=string.byte(text,i,i+3)
        local n=codes[a]*262144+codes[b]*4096+(codes[c] or 0)*64+(codes[d] or 0)
        buffer.writeu8(out,at,n//65536)
        if at+1<size then buffer.writeu8(out,at+1,n//256%256) end
        if at+2<size then buffer.writeu8(out,at+2,n%256) end
        at+=3
    end
    return out
end
local function v3(t) return Vector3.new(t[1],t[2],t[3]) end
local slice=0
local function breathe()
    if os.clock()-slice>.003 then
        task.wait()
        slice=os.clock()
    end
end
-- made collects every object, so a failure at any point can release all of them.
local function build(id,made)
    local source=require(folder:WaitForChild(sources[id]))
    local text={}
    for i=1,source.chunks do text[i]=require(folder:WaitForChild(sources[id].."Data"..i)) end
    local data=decode(table.concat(text))
    task.wait()
    local kit={id=id,bones=source.bones,unit=source.unit,data=data,clips=source.clips,pieces={}}
    for _,p in ipairs(source.pieces) do
        local bone,look,center,size,vertices,faces,at=p[1],source.looks[p[2]],v3(p[3]),v3(p[4]),p[5],p[6],p[7]
        local mesh=AssetService:CreateEditableMesh()
        assert(mesh,"editable mesh budget")
        table.insert(made,mesh)
        local ids,normals=table.create(vertices),table.create(vertices)
        for i=0,vertices-1 do
            local o=at+i*6
            ids[i+1]=mesh:AddVertex(Vector3.new(buffer.readi16(data,o),buffer.readi16(data,o+2),buffer.readi16(data,o+4))/source.unit)
            local q=at+vertices*6+i*3
            normals[i+1]=mesh:AddNormal(Vector3.new(buffer.readi8(data,q),buffer.readi8(data,q+1),buffer.readi8(data,q+2)).Unit)
            if i%128==127 then breathe() end
        end
        -- Baked shadow, edge shine and glow spill. Repeated colors share one id.
        local shades,colors=table.create(vertices),{}
        for i=0,vertices-1 do
            local c=buffer.readu16(data,at+vertices*9+i*2)
            if not colors[c] then
                colors[c]=mesh:AddColor(Color3.new((c//1024)/31,(c//32%32)/31,(c%32)/31),1)
            end
            shades[i+1]=colors[c]
            if i%256==255 then breathe() end
        end
        local start=at+vertices*11
        for i=0,faces-1 do
            local o=start+i*6
            local a,b,c=buffer.readu16(data,o)+1,buffer.readu16(data,o+2)+1,buffer.readu16(data,o+4)+1
            local face=mesh:AddTriangle(ids[a],ids[b],ids[c])
            mesh:SetFaceNormals(face,{normals[a],normals[b],normals[c]})
            mesh:SetFaceColors(face,{shades[a],shades[b],shades[c]})
            if i%64==63 then breathe() end
        end
        mesh:RemoveUnused()
        -- Opaque content is far smaller than an editable mesh and every copy of the pet shares it.
        local content=Content.fromObject(mesh)
        local result,small=AssetService:CreateDataModelContentAsync(content)
        local compact=result==Enum.CreateContentResult.Success
        if not compact then
            assert(looseOwner==nil or looseOwner==id,"no memory left for compact meshes")
            looseOwner=id
        end
        local part=AssetService:CreateMeshPartAsync(if compact then small else content,{CollisionFidelity=Enum.CollisionFidelity.Box})
        table.insert(made,part)
        if compact then mesh:Destroy() end
        part.Name=p[2]
        part.Size=size
        part.Color=Color3.fromHex(look.color)
        part.Material=Enum.Material[look.material]
        part.Reflectance=look.reflect
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
        part.CastShadow=look.material~="Neon"
        table.insert(kit.pieces,{part=part,bone=bone,rest=CFrame.new(center),size=size})
        breathe()
    end
    return kit
end
local function work()
    if working then return end
    working=true
    while #queue>0 do
        local id=table.remove(queue,1)
        local made={}
        slice=os.clock()
        local ok,result=pcall(build,id,made)
        if ok then
            ready[id]=result
            state[id]="ready"
        else
            for _,object in ipairs(made) do object:Destroy() end
            if looseOwner==id then looseOwner=nil end
            state[id]="failed" -- Never retried. This pet keeps its native model, others still load.
            warn("[Ducks] Sculpted "..id.." unavailable, using its native model:",result)
        end
    end
    working=false
end
-- Queue a pet. Safe to call every frame. Pets load one at a time to cap memory.
function Meshes.request(id)
    if not sources[id] or state[id] then return end
    state[id]="queued"
    table.insert(queue,id)
    task.spawn(work)
end
function Meshes.get(id) return ready[id] end
function Meshes.create(id)
    local kit=ready[id]
    if not kit then return nil end
    local model=Instance.new("Model")
    model.Name=id
    model.WorldPivot=CFrame.identity
    local pet={model=model,kit=kit,pieces={},moving=0,parts={},frames={},seed=math.random()*20}
    for i,p in ipairs(kit.pieces) do
        local part=p.part:Clone()
        part.Parent=model
        pet.pieces[i]={part=part,bone=p.bone,rest=p.rest,size=p.size,scale=1,
            eye=p.part.Name=="Eye",glint=p.part.Name=="Glint",lid=1}
        pet.parts[i]=part
    end
    return pet
end
local function key(kit,clip,frame,bone)
    local o=clip[3]+(frame*kit.bones+bone-1)*16
    local d,u=kit.data,kit.unit
    return CFrame.new(buffer.readi16(d,o)/u,buffer.readi16(d,o+2)/u,buffer.readi16(d,o+4)/u,
        buffer.readi16(d,o+6)/32767,buffer.readi16(d,o+8)/32767,buffer.readi16(d,o+10)/32767,buffer.readi16(d,o+12)/32767),
        buffer.readi16(d,o+14)/8192
end
local function sample(kit,name,fraction,bone)
    local clip=kit.clips[name]
    local x=math.clamp(fraction,0,1)*(clip[2]-1)
    local f=math.min(math.floor(x),clip[2]-2)
    local a,sa=key(kit,clip,f,bone)
    local b,sb=key(kit,clip,f+1,bone)
    return a:Lerp(b,x-f),sa+(sb-sa)*(x-f)
end
-- Loops Idle and Move, blending between them. action is {clip, fraction} for a one-shot.
-- gait is an optional stride phase from real distance covered, so feet do not slide.
function Meshes.pose(pet,cf,t,moving,action,gait,framesOnly)
    local kit=pet.kit
    if gait then -- only followers have a gait; cards and hatches stay centered
        cf*=ground[kit.id] or CFrame.identity
        gait*=cadence[kit.id] or 1
    end
    local dt=math.clamp(t-(pet.last or t),0,.2)
    pet.last=t
    pet.moving+=((if moving then 1 else 0)-pet.moving)*(1-math.exp(-dt*9))
    local cache={}
    -- Both eyes are one piece, so squeezing its height closes them. Uneven timing, sometimes twice.
    local span=2.9+pet.seed%2
    local u=(t+pet.seed)%span
    local shut=u<.13 or (u>.29 and u<.40 and (t+pet.seed)//span%3==0)
    for i,p in ipairs(pet.pieces) do
        local pose=cache[p.bone]
        if not pose then
            local at,scale
            if action then
                at,scale=sample(kit,action[1],action[2],p.bone)
            else
                at,scale=sample(kit,"Idle",t/kit.clips.Idle[1]%1,p.bone)
                if pet.moving>.02 then
                    local b,sb=sample(kit,"Move",(gait or t/kit.clips.Move[1])%1,p.bone)
                    at,scale=at:Lerp(b,pet.moving),scale+(sb-scale)*pet.moving
                end
            end
            pose={cf*at,scale}
            cache[p.bone]=pose
        end
        local scale=math.max(pose[2],.02)
        if math.abs(scale-p.scale)>.004 then
            p.scale=scale
            p.part.Size=p.size*scale*Vector3.new(1,p.lid,1)
        end
        if p.eye and p.lid~=(if shut then .12 else 1) then
            p.lid=if shut then .12 else 1
            p.part.Size=p.size*p.scale*Vector3.new(1,p.lid,1)
        elseif p.glint then
            p.part.Transparency=if shut then 1 else 0
        end
        pet.frames[i]=pose[1]*(p.rest.Rotation+p.rest.Position*scale)
    end
    -- Gallery fits local pose frames to a bounded plinth before applying them once.
    if framesOnly then return pet.frames end
    -- One engine call for the whole pet. Card previews live outside workspace, so they move part by part.
    if pet.model:IsDescendantOf(workspace) then
        workspace:BulkMoveTo(pet.parts,pet.frames,Enum.BulkMoveMode.FireCFrameChanged)
    else
        for i,part in ipairs(pet.parts) do part.CFrame=pet.frames[i] end
    end
end
return Meshes
