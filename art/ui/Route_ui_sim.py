"""Actual GUI/server route transaction slice using existing strict UI mock adapter."""
from pathlib import Path
base=Path(__file__).with_name("Shop_ui_sim.py")
s=base.read_text(encoding="utf-8").replace("Shop_ui_sim.luau","Route_ui_sim.luau").replace("'shop_ui'","'route_ui'")
exec(compile(s,str(base),"exec"),{"__file__":str(base)})
