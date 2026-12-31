-- Calm background music that follows the light: brighter tunes by day, softer ones toward dusk.
-- Tracks come from Roblox's own licensed library, nothing is uploaded. A track that cannot load is skipped,
-- and with none available the sea and wind carry on alone. The journal's audio button mutes it.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local Moods={
    day={9042041852,9042436491,9042432470,1841647093},  -- Calm Space, Parasol, Beyond the Calm, Life in an Elevator
    dusk={9046862941,9042437001,9047963510},            -- Sunset, Reflection, Rejuvenation Flow
}
local Volume,Fade=.2,5
local folder=Instance.new("Folder")
folder.Name="HarborMusic"
folder.Parent=workspace
local function mood() return if (player:GetAttribute("Dusk") or 0)>.62 then "dusk" else "day" end
local function target() return if player:GetAttribute("SoundOff")==true then 0 else Volume end
local broken={}
local function open(id)
    if broken[id] then return nil end
    local s=Instance.new("Sound")
    s.Name="Track"
    s.SoundId="rbxassetid://"..id
    s.Volume=0
    s.Parent=folder
    for _=1,40 do
        if s.IsLoaded and s.TimeLength>10 then return s end
        task.wait(.25)
    end
    broken[id]=true
    s:Destroy()
    print("[Ducks] Music track unavailable, skipped",id)
    return nil
end
local spots={day=0,dusk=0}
local function nextTrack()
    local kind=mood()
    for _=1,#Moods[kind] do
        spots[kind]=spots[kind]%#Moods[kind]+1
        local s=open(Moods[kind][spots[kind]])
        if s then return s,kind end
    end
    return nil,kind
end
task.wait(3)
local misses=0
while misses<3 do
    local s,kind=nextTrack()
    if not s then
        misses+=1
        task.wait(20)
        continue
    end
    misses=0
    s:Play()
    local level,began=0,os.clock()
    while s.IsPlaying do
        local played=os.clock()-began
        -- Change tune when the light changes, but never cut one short.
        local ending=s.TimeLength-s.TimePosition<Fade+.5 or (mood()~=kind and played>60)
        local goal=if ending then 0 else target()
        level+=math.clamp(goal-level,-Volume/Fade*.1,Volume/Fade*.1)
        s.Volume=level
        if ending and level<=0 then break end
        task.wait(.1)
    end
    s:Destroy()
    task.wait(2.5)
end
