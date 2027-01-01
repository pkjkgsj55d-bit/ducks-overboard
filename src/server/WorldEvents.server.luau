-- Server's UTC clock is the only source of event authority. Cosmetic state
-- travels one way via attributes; no RemoteEvent and no client event requests.
local Rep=game:GetService("ReplicatedStorage")
local E=require(Rep:WaitForChild("Shared"):WaitForChild("WorldEvents"))
local C=require(Rep.Shared.Config)
local Run=game:GetService("RunService")
-- Mirror the actual PetService practice/live-block guard; not an ambient payout.
local earnedWired=not (C.SaveEnabled and game.GameId~=0 and not Run:IsStudio())
local state=Instance.new("Folder")
state.Name="WorldEventState"
state:SetAttribute("SchemaVersion",1)
state:SetAttribute("RewardsWired",false)
state:SetAttribute("VariantsWired",earnedWired)
state:SetAttribute("VariantStatsWired",earnedWired)

local published,publishedCycle=nil,nil
local function update()
    local s=E.at(workspace:GetServerTimeNow())
    local active=if s.event then s.cycle else -1
    if published==active and publishedCycle==s.cycle then return end
    local event=s.event
    state:SetAttribute("EventId",if event then event.id else "")
    state:SetAttribute("EventName",if event then event.name else "")
    state:SetAttribute("StartsAt",s.startTime)
    state:SetAttribute("EndsAt",s.endTime)
    state:SetAttribute("NextStartAt",s.nextStart)
    state:SetAttribute("EarnedMultiplierBps",if event then event.multiplierBps else 10000)
    state:SetAttribute("VariantId",if event then event.variant else "")
    state:SetAttribute("VariantOddsBps",if event then event.variantBps else 0)
    state:SetAttribute("VariantDuckMultiplier",if event then event.duckMultiplier else 1)
    state:SetAttribute("VariantLuckMultiplier",if event then event.luckMultiplier else 1)
    -- Single commit marker. Readers must derive metadata from the shared
    -- schedule/time, not assume multiple replicated attributes are atomic.
    state:SetAttribute("ActiveCycle",active)
    published,publishedCycle=active,s.cycle
end
update()
state.Parent=Rep:WaitForChild("Dock")
while script.Parent do
    task.wait(.5)
    update()
end
state:Destroy()
