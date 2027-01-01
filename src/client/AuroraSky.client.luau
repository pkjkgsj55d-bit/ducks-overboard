-- Local prismatic horizon, derived from Claude's visible-panel ribbon instead of distant native Beams.
-- The entire effect is offshore; no lighting, weather, collision or authority changes.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local M=require(Rep.Shared.MapExpansionPolicy)
local center=M.arrival("aurora")
local V=Vector3.new
local sin,cos,pi=math.sin,math.cos,math.pi
local hex=Color3.fromHex
local curtains={
    {from=-.84,to=.25,far=350,low=55,tall=86,count=18,a="44E8AF",b="8778E9"},
    {from=.22,to=1.32,far=390,low=67,tall=101,count=18,a="64DCDB",b="D084ED"},
}
local bands={{.16,.69,0},{.30,.50,.14},{.33,.72,.50},{.21,.89,1}}
local sky=nil
local strips={}
local stopped=false
local function build()
    sky=Instance.new("Folder");sky.Name="Aurora sky"
    for c,k in ipairs(curtains) do
        for i=1,k.count do
            local s={k=k,i=i,phase=c*2.1,panels={}}
            for _,band in ipairs(bands) do
                local p=Instance.new("Part");p.Name="Curtain"
                p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
                p.Material,p.Color,p.Transparency=Enum.Material.Neon,hex(k.a):Lerp(hex(k.b),band[3]),band[2]
                p.Size=V(1,k.tall*band[1],.25);p.Parent=sky
                table.insert(s.panels,p)
            end
            table.insert(strips,s)
        end
    end
end
local function edge(k,i,phase,t)
    local u=i/k.count
    local a=pi*(k.from+(k.to-k.from)*u)
    local far=k.far+14*sin(u*11+t*.11+phase)
    return center.x+sin(a)*far,center.z-cos(a)*far
end
local function drift(t)
    for _,s in ipairs(strips) do
        local k=s.k
        local x0,z0=edge(k,s.i-1,s.phase,t)
        local x1,z1=edge(k,s.i,s.phase,t)
        -- Both neighbors sample the same wave at their common edge.
        -- Sloping centerlines avoid the original staircase of vertical panels.
        local function profile(i)
            local u=i/k.count
            return k.low+18*sin(u*6-t*.09+s.phase),k.tall*(.80+.20*sin(u*9+t*.08+s.phase))
        end
        local y0,h0=profile(s.i-1)
        local y1,h1=profile(s.i)
        local share=0
        for j,p in ipairs(s.panels) do
            local amount=bands[j][1]
            local mid=share+amount*.5
            local a=V(x0,y0+h0*mid,z0)
            local b=V(x1,y1+h1*mid,z1)
            local right=(b-a).Unit
            local up=(V(0,1,0)-right*right.Y).Unit
            p.Size=V((b-a).Magnitude+.22,(h0+h1)*amount*.5+.16,.25)
            p.CFrame=CFrame.fromMatrix((a+b)/2,right,up)
            share+=amount
        end
    end
end
local function clear()
    if sky then sky:Destroy();sky=nil end
    table.clear(strips)
end
local function apply()
    if stopped then return end
    if player:GetAttribute("MapZone")~="aurora" then clear();return end
    if not sky then build() end
    drift(if player:GetAttribute("LowFX")==true then 0 else workspace:GetServerTimeNow())
    sky.Parent=workspace
end
local zone=player:GetAttributeChangedSignal("MapZone"):Connect(apply)
local low=player:GetAttributeChangedSignal("LowFX"):Connect(apply)
apply()
local nextMove=0
local clock=Run.Heartbeat:Connect(function()
    if stopped or not sky or player:GetAttribute("LowFX")==true then return end
    local t=workspace:GetServerTimeNow()
    if t<nextMove and nextMove-t<1 then return end
    nextMove=t+1/12;drift(t)
end)
script.Destroying:Connect(function()
    stopped=true;zone:Disconnect();low:Disconnect();clock:Disconnect();clear()
end)