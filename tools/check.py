"""Run the same verification locally on Windows, macOS or Linux."""
from pathlib import Path
from subprocess import run
import os
import sys

root=Path(__file__).resolve().parents[1]
os.chdir(root)
def check(*cmd):
    run(list(map(str,cmd)),check=True)

check('luau-compile','--null',*sorted(Path('src').rglob('*.luau')),*sorted(Path('tests').rglob('*.luau')))
check('luau-analyze',*sorted(Path('src/shared').glob('*.luau')),'tests/run.luau','tests/pets.luau','tests/landscape.luau','tests/stamina.luau','tests/mission.luau','tests/lantern_echo.luau','tests/pier_dash.luau','tests/first_trail.luau')
check('luau','tests/run.luau')
check('luau','tests/starter_wave_geometry.luau')
check('luau','tests/main1_hazard.luau')
check('luau','tests/day_night.luau')
check('luau','tests/weather.luau')
check('luau','tests/pets.luau')
check('luau','tests/expanded_rarity_ui.luau')
check('luau','tests/harbor_rail.luau')
check('luau','tests/carry_capacity.luau')
check('luau','tests/landscape.luau')
check('luau','tests/stamina.luau')
check('luau','tests/mission.luau')
check('luau','tests/lantern_echo.luau')
check('luau','tests/pier_dash.luau')
check('luau','tests/game_rewards.luau')
check('luau','tests/first_trail.luau')
check('luau','tests/main_spawn_hub.luau')
check('luau','tests/map_expansion.luau')
check('luau','tests/scenic_boundary.luau')
check(sys.executable,'tools/check_main_spawn_hub.py')
check(sys.executable,'tools/check_main1_expanse.py')
check('luau','tests/duck_supply.luau')
check('luau','tests/outer_first_rescue.luau')
check('luau','tests/ferry_bypass.luau')
check('luau','tests/pet_gallery.luau')
check(sys.executable,'tools/check_pet_gallery.py')
check('luau','tests/firefly_glade.luau')
check('luau','tests/map_transit.luau')
check('luau','tests/fast_travel.luau')
check(sys.executable,'tools/check_client_api.py')
check(sys.executable,'tools/check_lilac_sign.py')
check(sys.executable,'tools/build.py')
with open('build/DucksOverboard.rbxl','rb') as f:
    assert f.read(8)==b'<roblox!'
print('Place header OK')
