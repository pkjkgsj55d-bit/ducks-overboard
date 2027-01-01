-- Pure Secret Obby course and server-side movement/checkpoint rules.
-- The server supplies positions and confirmed pad contact, never remotes.
local O={}
O.Reward=350
O.Portal=table.freeze({x=13.6,y=8.7,z=13.6,radius=6})
O.Pads=table.freeze({
    table.freeze({x=720,y=80,z=0,w=12,d=12}),
    table.freeze({x=735,y=81,z=0,w=8,d=9}),
    table.freeze({x=747,y=82,z=5,w=8,d=8}),
    table.freeze({x=758,y=81,z=10,w=8,d=8}),
    table.freeze({x=770,y=82,z=10,w=8,d=7}),
    table.freeze({x=782,y=81,z=5,w=8,d=8}),
    table.freeze({x=795,y=80,z=0,w=12,d=12}),
})
O.FallY=69
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<1e9
end
-- Workspace:GetServerTimeNow is absolute Unix seconds, not server uptime.
-- Keep coordinate validation narrow; only time needs the epoch-sized domain.
local function finiteTime(t)
    return type(t)=="number" and t==t and math.abs(t)<1e12
end
local function distance(x,z,a,b)
    return math.sqrt((x-a)^2+(z-b)^2)
end
local function validId(id)
    return type(id)=="string" and #id>=1 and #id<=100 and id:match("^[%w_%-]+$")~=nil
end
function O.canEnter(ready,physicalCarried,x,y,z)
    if ready~=true or physicalCarried~=0 or not (finite(x) and finite(y) and finite(z)) then return false end
    local p=O.Portal
    return ((x-p.x)^2+(y-p.y)^2+(z-p.z)^2)<=p.radius^2+1e-6
end
function O.new(runId,t)
    assert(validId(runId) and finiteTime(t),"invalid run")
    local run={id=runId,checkpoint=1,phase="running"}
    O.reposition(run,t)
    return run
end
-- Only called after a server-directed teleport to current checkpoint.
function O.reposition(run,t)
    assert(finiteTime(t))
    local pad=O.Pads[run.checkpoint]
    run.lastX,run.lastY,run.lastZ=pad.x,pad.y,pad.z
    run.lastTime,run.lastGround,run.stageTime=t,t,t
    run.credit=2
end
local function contact(stage,x,feetY,z)
    if type(stage)~="number" or stage%1~=0 then return false end
    local p=O.Pads[stage]
    return p~=nil and math.abs(x-p.x)<=p.w/2+.5 and math.abs(z-p.z)<=p.d/2+.5
        and feetY>=p.y-.35 and feetY<=p.y+1.25
end
function O.sample(run,t,x,feetY,z,groundedStage)
    if run.phase~="running" then return "done" end
    if not (finiteTime(t) and finite(x) and finite(feetY) and finite(z)) or t<run.lastTime then return "reset" end
    if feetY<O.FallY or feetY>93 or x<710 or x>805 or math.abs(z)>17 then return "reset" end
    local dt=math.min(t-run.lastTime,1)
    -- Bounded burst budget accommodates replicated samples; sustained movement
    -- cannot exceed 25 studs/s. Server resets impossible long jumps/flight.
    local credit=math.min(8,run.credit+25*dt)-distance(x,z,run.lastX,run.lastZ)
    if credit<0 or math.abs(feetY-run.lastY)>5+75*dt then return "reset" end
    run.credit=credit
    run.lastX,run.lastY,run.lastZ,run.lastTime=x,feetY,z,t
    if contact(groundedStage,x,feetY,z) then
        run.lastGround=t
        if groundedStage>run.checkpoint+1 then return "reset" end
        if groundedStage==run.checkpoint+1 then
            -- Physical crossing time, not a reward cooldown.
            local a,b=O.Pads[run.checkpoint],O.Pads[groundedStage]
            local minTime=math.max(.18,(distance(a.x,a.z,b.x,b.z)-(a.w+b.w)/2-1)/25)
            if t-run.stageTime<minTime then return "reset" end
            run.checkpoint=groundedStage
            run.stageTime=t
            if groundedStage==#O.Pads then
                run.phase="complete"
                return "complete"
            end
            return "checkpoint"
        end
    elseif t-run.lastGround>1.25 then
        return "reset"
    end
    return "running"
end
return table.freeze(O)
