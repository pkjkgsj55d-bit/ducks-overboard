"""UI-only extension of the existing strict Roblox simulator. No edits to its shared
mock or server, and no graphics claim. Stubs only rendering-heavy PetVisuals and
input-service plumbing; all real PetClient handlers and server actions execute."""
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[2]
base=root/'tools/sim/run.py'
source=base.read_text(encoding='utf-8')
source=source.replace('driver=here/(a.scene+".luau")','driver=root/"art/ui/Expedition_ui_sim.luau"')
source=source.replace('need="Part ', 'need="UIGridLayout UIListLayout UIPadding ProximityPrompt ContextActionService Part ')
source=source.replace("out.append(open(here/'mock.luau').read())",'''mock=open(here/'mock.luau',encoding='utf-8').read()
mock=mock.replace('local svc={} for _,n in {"Players"', 'local svc={} for _,n in {"ContextActionService","Players"')
mock=mock.replace('Size=nil,Transparency=0', 'Size=function() return UDim2.fromOffset(100,100) end,Transparency=0')
mock=mock.replace('function methods.FireAllClients(s,...) table.insert(effects,{...}) end', 'function methods.FireAllClients(s,...) table.insert(effects,{...}) local sig=data[s].sig.OnClientEvent if sig then for _,c in ipairs(table.clone(sig.list)) do resume(coroutine.create(c.f),c.ctx,...) end end end')
mock += "\\nfunction methods.BindAction(...) end\\nfunction task.defer(f,...) task.spawn(f,...) end\\n"
out.append(mock)''')
sys.argv=[str(base),'expedition_ui']
exec(compile(source,str(base),'exec'),{'__file__':str(base)})