-- Bank ducks until the lighthouse is finished. Checks looks per repair, messages and the text on screen.
VERBOSE=false math.randomseed(SEED) runScript("Dock",{}) step(1/30)
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local tower=Instance.new("Model") tower.Name="Lighthouse" tower.Parent=harbor
local tp={} for _,n in {"Lantern","Wall","Window","Roof","Pennant","PennantTip","Stilt"} do local q=Instance.new("Part") q.Name=n.."_001" q.Color=Color3.fromHex("FFDA67") q.Material=Enum.Material.Metal q.Transparency=0 q.Parent=tower tp[n]=q end
local p,r,hu=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end
local ctx={player=p} runScript("Lookout",ctx) setSize(p.PlayerGui.Lookout,844,332) runScript("Beacon",ctx)
local C=loadstring(SRC.Config)()
local function put(z) r.CFrame=CFrame.new(0,9,z) step(1/30) end
local function go(a,b) local n=math.ceil(math.abs(b-a)/.6) for i=1,n do put(a+(b-a)*i/n) end end
local function texts() local o={} for _,x in ipairs(p.PlayerGui.Lookout:GetDescendants()) do if x:IsA("TextLabel") or x:IsA("TextButton") then o[x.Text]=x end end return o end
local function find(s) for t,x in texts() do if t:find(s,1,true) then return t,x end end end
local function calm(sec) while true do local d,eta=C.wave(clock,1) if not d and eta>sec then return end put(0) end end
local function check(ok,why) if not ok then error("SIM FAILED: "..why) end end
check(tp.Pennant.Transparency==1 and tp.Lantern.Material==Enum.Material.Glass,"starts broken") check(find("Save 3 to light"),"first goal shown")
local seen,stage={},0
local function trip() calm(6) go(0,-43) go(-43,0) for i=1,6 do put(0) end end
while p:GetAttribute("Saved")<100 do trip() local need={3,12,30,60,100} local s=0 for i,n in need do if p:GetAttribute("Saved")>=n then s=i end end
 if s~=stage then stage=s print("repair",s,"at",math.floor(clock).."s","saved",p:GetAttribute("Saved"),find("Lighthouse ") or find(" safe ")) check((tp.Lantern.Material==Enum.Material.Neon)==(s>=1),"lamp") check((tp.Window.Material==Enum.Material.Neon)==(s>=3),"windows") check((tp.Pennant.Transparency==0)==(s>=4),"flag") end end
local lights=workspace:FindFirstChild("LocalBeacon"):GetChildren() check(#lights>=2,"beams") check(tp.Stilt.Color.R==1,"stilt untouched")
for _,e in ipairs(events) do if type(e[1])=="string" and (e[1]=="Repair" or e[1]=="Level" or e[1]=="Rank") then table.insert(seen,e[1]..e[2]) end end print("messages",table.concat(seen," ")) print("leaderboard",p.leaderstats.Rescued.Value,p.leaderstats.Level.Value)
print("OK")
