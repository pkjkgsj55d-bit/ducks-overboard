-- Real Lookout client in the strict mock; supply only the public native chat
-- configuration geometry, not actual CoreGui or chat message contents.
VERBOSE=false
local window={Enabled=true,AbsolutePosition=Vector2.new(0,90),AbsoluteSize=Vector2.new(818,375)}
local bar={Enabled=true,AbsolutePosition=Vector2.new(0,465),AbsoluteSize=Vector2.new(818,42)}
local available=true
local chat={FindFirstChildOfClass=function(_,class)
    if not available then return nil end
    if class=="ChatWindowConfiguration" then return window end
    if class=="ChatInputBarConfiguration" then return bar end
end}
local getService=game.GetService
game.GetService=function(self,name)
    if name=="TextChatService" then return chat end
    return getService(self,name)
end
runScript("Dock",{}) step(1/30)
local p,r,human=addPlayer("P",1404,918,2)
raw[human].p.MaxHealth=100
Players.PlayerAdded:Fire(p)
for _=1,5 do step(1/30) end
local ctx={player=p}
runScript("Lookout",ctx)
local gui=p.PlayerGui.Lookout
setSize(gui,1404,918)
local book=gui.RescueLog
local function tick()
    for _=1,10 do step(1/30) end
end
local journal,close,page
for _,node in ipairs(gui:GetDescendants()) do
    if node:IsA("TextButton") and node.Name=="RescueJournalButton" then journal=node end
    if node:IsA("TextButton") and node.Text=="CLOSE" then close=node end
    if node:IsA("ScrollingFrame") and node.Parent==book then page=node end
end
assert(journal and close and page,"journal controls missing")
local bs=book:FindFirstChildOfClass("UIScale")
local function clear(w,h,l,t,r,b,expectNotice)
    local aw,ah=book.Size.X.Offset*bs.Scale,book.Size.Y.Offset*bs.Scale
    local cx,cy=book.Position.X.Offset,book.Position.Y.Offset
    local x0,y0,x1,y1=cx-aw/2,cy-ah/2,cx+aw/2,cy+ah/2
    assert(x0>=-1 and y0>=-1 and x1<=w+1 and y1<=h+1,"journal out of bounds")
    assert(x1<=l or x0>=r or y1<=t or y0>=b,"journal overlaps observed chat")
    assert(book.JournalChatHint.Visible==expectNotice and page.Visible~=expectNotice,"wrong chat notice/scroll state")
    assert(close.Visible,"close control lost")
end
journal.Activated:Fire() tick()
assert(book.Visible and p:GetAttribute("LocalRescueJournalOpen")==true,"journal did not open")
clear(1404,918,0,90,818,507,false)
assert(book.Position.X.Offset>818,"actual journal not to right of chat")
-- Simulate chat closing while journal stays open.
window.AbsoluteSize=Vector2.new(0,0) bar.AbsoluteSize=Vector2.new(0,0) tick()
assert(book.Position.X.Offset==702 and book.Position.Y.Offset==459 and page.Visible,"chat close failed to restore normal center")
-- Portrait with full-width chat: take lower half, keeping scroll controls.
window.AbsolutePosition=Vector2.new(0,0) window.AbsoluteSize=Vector2.new(390,340)
bar.AbsolutePosition=Vector2.new(0,340) bar.AbsoluteSize=Vector2.new(390,42)
setSize(gui,390,844) tick()
clear(390,844,0,0,390,382,false)
-- Large landscape chat leaves a narrow clear lane; show an intentional compact fallback.
window.AbsoluteSize=Vector2.new(600,245)
bar.AbsolutePosition=Vector2.new(0,245) bar.AbsoluteSize=Vector2.new(600,44)
setSize(gui,800,300) tick()
clear(800,300,0,0,600,289,true)
assert(book.JournalChatOverride.Visible,"no explicit override on compact chat notice")
book.JournalChatOverride.Activated:Fire() tick()
assert(page.Visible and not book.JournalChatHint.Visible and book.Position.X.Offset==400,"player override did not restore full journal")
assert(window.Enabled and bar.Enabled,"journal changed native chat settings")
close.Activated:Fire() tick() journal.Activated:Fire() tick()
assert(book.JournalChatHint.Visible,"override should last only this open journal")
-- Native geometry unavailable: fallback must still display actual journal, never trap it.
available=false setSize(gui,280,300) tick()
assert(page.Visible and not book.JournalChatHint.Visible,"unavailable chat signal trapped journal")
assert(window.Enabled and bar.Enabled,"native chat settings changed")
print("PASS real Lookout journal chat rectangle avoidance, compact notice/override, portrait, close recovery and fallback")