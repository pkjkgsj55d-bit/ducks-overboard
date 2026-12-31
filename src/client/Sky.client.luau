-- A slow, calm day: bright day to a warm golden hour and back, about ten minutes. Local looks only.
-- Everyone shares the clock, so friends see the same sky. Other scripts read the "Dusk" attribute, 0 to 1.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local player=Players.LocalPlayer
local Net=Rep:WaitForChild("Dock")
while not Net:GetAttribute("Epoch") do task.wait(.1) end
local epoch=Net:GetAttribute("Epoch")
local hex=Color3.fromHex
local air=Lighting:WaitForChild("CoastalAtmosphere")
local grade=Lighting:WaitForChild("IslandGrade")
local rays=Lighting:WaitForChild("LateSun")
local Cycle=600
-- Always bright and colorful. The late light is warm, never dark, so paths, ducks and waves stay easy to read.
local looks={
    {at=0,clock=13.6,bright=2.7,ambient=hex("6B7C96"),outdoor=hex("93A6BC"),haze=.4,air=hex("BFE2FF"),decay=hex("8FCBEF"),tint=hex("FFFDF8"),glow=.03,exposure=0,cloud=hex("FFFFFF")},
    {at=.6,clock=15.9,bright=2.6,ambient=hex("77768A"),outdoor=hex("A09DAA"),haze=.8,air=hex("FFE0B0"),decay=hex("F2B58A"),tint=hex("FFF6E6"),glow=.07,exposure=.03,cloud=hex("FFF0D6")},
    {at=1,clock=16.9,bright=2.35,ambient=hex("807590"),outdoor=hex("A797AE"),haze=1.0,air=hex("FFC9A0"),decay=hex("EE9C96"),tint=hex("FFF1E2"),glow=.09,exposure=.08,cloud=hex("FFD6BE")},
}
local function blend(u)
    local a,b=looks[1],looks[2]
    if u>looks[2].at then a,b=looks[2],looks[3] end
    local k=(u-a.at)/(b.at-a.at)
    local function n(key) return a[key]+(b[key]-a[key])*k end
    local function c(key) return a[key]:Lerp(b[key],k) end
    Lighting.ClockTime=n("clock")
    Lighting.Brightness=n("bright")
    Lighting.ExposureCompensation=n("exposure")
    Lighting.Ambient,Lighting.OutdoorAmbient=c("ambient"),c("outdoor")
    air.Haze,air.Color,air.Decay=n("haze"),c("air"),c("decay")
    grade.TintColor=c("tint")
    rays.Intensity=n("glow")
    local clouds=workspace.Terrain:FindFirstChildOfClass("Clouds")
    if clouds then clouds.Color=c("cloud") end
end
while true do
    -- Joins in late afternoon, so the first impression is warm light.
    local t=workspace:GetServerTimeNow()-epoch
    local u=.5-.5*math.cos(2*math.pi*(t/Cycle+.16))
    blend(u)
    player:SetAttribute("Dusk",math.floor(u*100+.5)/100)
    task.wait(1)
end
