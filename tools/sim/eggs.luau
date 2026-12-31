SRC.PetCatalog=SRC.PetCatalog:gsub("P.RescueTokens=8","P.RescueTokens=1500") VERBOSE=false math.randomseed(SEED) runScript("Dock",{}) step(1/30)
local p,r=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end
local ctx={player=p} runScript("Lookout",ctx) setSize(p.PlayerGui.Lookout,844,332)
local C=loadstring(SRC.Config)() local s=C.Spots[1]
local function go(z0,z1) local n=math.ceil(math.abs(z1-z0)/.6) for i=1,n do r.CFrame=CFrame.new(0,9,z0+(z1-z0)*i/n) step(1/30) end end
local function hint() for _,x in ipairs(p.PlayerGui.Lookout:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find("Hatch your first") then return true end end return false end
print("pointer before first rescue",hint()) go(0,-29) go(-29,0) for i=1,70 do r.CFrame=CFrame.new(0,9,0) step(1/30) end print("pointer after first bank",hint(),"at",string.format("%.0fs",clock))
local mythic,rare,n=nil,nil,0
while n<30 do while petState.P.tokens<40 do go(0,-29) if #p:GetAttribute("Flock")>0 then end go(-29,0) for i=1,20 do r.CFrame=CFrame.new(0,9,0) step(1/30) end end
 context=ctx Rep.Dock.PetAction:FireServer("Hatch","harbor") context=nil n+=1 for i=1,45 do r.CFrame=CFrame.new(0,9,0) step(1/30) end
 if petState.P.dryRare==0 and not rare then rare=n end if petState.P.dryChase==0 then mythic=n break end end
print("pointer after hatching",hint(),"first rare",rare,"first mythic",mythic,"rescued",p:GetAttribute("Saved"))
