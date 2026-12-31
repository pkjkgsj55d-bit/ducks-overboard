-- A slow, calm day: bright afternoon to golden hour to dusk and back, about ten minutes. Local looks only.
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
local looks={
    {at=0,clock=14.2,bright=2.3,ambient=hex("56647A"),outdoor=hex("7D8FA3"),haze=.9,air=hex("C6DDF0"),decay=hex("9CC0D8"),tint=hex("FFFBF3"),glow=.03,exposure=-.10,cloud=hex("FFFFFF")},
    {at=.6,clock=17.1,bright=2.0,ambient=hex("665A66"),outdoor=hex("8F8590"),haze=1.5,air=hex("F2CFA8"),decay=hex("D99A78"),tint=hex("FFF0DC"),glow=.09,exposure=-.02,cloud=hex("FFE3C4")},
    {at=1,clock=17.95,bright=1.35,ambient=hex("5A5072"),outdoor=hex("756C92"),haze=1.9,air=hex("DDA3A6"),decay=hex("7E6BA0"),tint=hex("F9E9F0"),glow=.05,exposure=.12,cloud=hex("F4BFB8")},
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
