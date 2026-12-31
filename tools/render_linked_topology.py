"""Exact source-policy A/B top-down footprint, not a native screenshot.

Run with git and luau in PATH. The baseline module is read from ef07467
without modifying the original checkout. New geometry is sampled directly at
2-stud resolution using each exact compiled MapExpansionPolicy, not a mockup.
"""
from pathlib import Path
import subprocess
import shutil

root=Path(__file__).resolve().parents[1]
lab=root/'build'/'linked-topology'
lab.mkdir(parents=True,exist_ok=True)
base='ef07467e8db3b868f51fb9d25381cf606ceb91b5'
(lab/'map_a.luau').write_bytes(subprocess.check_output(['git','-C',str(root),'show',base+':src/shared/MapExpansionPolicy.luau']))
shutil.copyfile(root/'src/shared/MapExpansionPolicy.luau',lab/'map_b.luau')
(lab/'grid.luau').write_text('''
local A=require("./map_a")
local B=require("./map_b")
for key,M in ipairs({A,B}) do
    print(if key==1 then "A" else "B")
    for iz=0,799 do
        local z=-130+iz*2+1
        local row={}
        for ix=0,299 do
            local x=-300+ix*2+1
            local inStart=M.onWalkable("starter",x,z)
            local inOuter=M.onWalkable("outer",x,z)
            local link=M.onLink and (M.onLink("starter",x,z) or M.onLink("outer",x,z))
            table.insert(row,if link and (inStart or inOuter) then "3" elseif inStart then "1" elseif inOuter then "2" else "0")
        end
        print(table.concat(row))
    end
end
''',encoding='utf-8')
rows=subprocess.check_output(['luau',str(lab/'grid.luau')],cwd=str(lab),encoding='utf-8').splitlines()
assert len(rows)==1602 and rows[0]=='A' and rows[801]=='B'
grids=[rows[1:801],rows[802:1602]]
assert all(len(row)==300 and set(row)<=set('0123') for grid in grids for row in grid)
# 1 pixel = 2 studs, same scale and origin on both cards.
W,H=1040,1120
colors=['#183B53','#61DBCC','#75A8FF','#FFD46B']
svg=['<svg xmlns="http://www.w3.org/2000/svg" width="1040" height="1120" viewBox="0 0 1040 1120">']
def rect(x,y,w,h,fill,rx=0): svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}"/>')
def line(x1,y1,x2,y2,c,w=1,dash=""):
    svg.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{c}" stroke-width="{w}"'+(f' stroke-dasharray="{dash}"' if dash else '')+'/>')
def txt(x,y,t,size=17,c='#E8F1FF',weight=400):
    svg.append(f'<text x="{x}" y="{y}" fill="{c}" font-family="Segoe UI,Arial,sans-serif" font-size="{size}" font-weight="{weight}">{t}</text>')
rect(0,0,W,H,'#0C2031');txt(45,58,'MAIN MAP: ACTUAL WALKABLE FOOTPRINT',31,'#FFFFFF',700)
txt(45,91,'Same coordinate scale | original starter + Outer Harbor | Map 2 intentionally separate',17,'#A9C7D8')
for i,(grid,x0) in enumerate(zip(grids,(95,610))):
    y0=194
    rect(x0-24,128,348,907,'#122D41',18)
    txt(x0,157,'A  /  PREVIOUS BUILD' if i==0 else 'B  /  LINKED MAIN1',23,'#F6FBFF',700)
    txt(x0,180,'Ferry was mandatory' if i==0 else 'Walkable connection + optional ferry',15,'#B5D2DC')
    rect(x0,y0,300,800,colors[0],7)
    for iy,row in enumerate(grid):
        ix=0
        while ix<len(row):
            v=row[ix];j=ix+1
            while j<len(row) and row[j]==v:j+=1
            if v!='0':rect(x0+ix,y0+iy,j-ix,1,colors[int(v)])
            ix=j
    # exact cardinal centerline, label distances in world studs.
    xp=x0+150
    yp=lambda z:y0+(z+130)/2
    for z in (0,400,800,1200):
        line(x0,yp(z),x0+6,yp(z),'#B9D5DD')
        txt(x0+8,yp(z)-4,str(z),10,'#A8C3D5',500)
    svg.append(f'<circle cx="{xp}" cy="{yp(0)}" r="4" fill="#0C2031" stroke="#FFFFFF" stroke-width="1.5"/>')
    txt(xp+9,yp(0)+4,'Spawn',11,'#FFFFFF',700)
    if i==0:
        line(xp,yp(111),xp,yp(943),'#FFD46B',2,'4 5')
        txt(xp+12,yp(520),'832 studs water gap',13,'#FFD46B',600)
        txt(xp+12,yp(555),'No dry route A',13,'#FFD46B',600)
        txt(xp+10,yp(1200)+5,'Outer hub z=1200',12,'#111F33',700)
    else:
        line(xp,yp(0)+5,xp,yp(420)-5,'#FFE7AA',1.3,'2 3')
        svg.append(f'<circle cx="{xp}" cy="{yp(124)}" r="3.2" fill="#FFFFFF" stroke="#152D42" stroke-width="1"/>')
        line(xp+5,yp(124),xp+42,yp(124),'#FFD46B',1.2)
        txt(xp+44,yp(124)-4,'Grounded seam z=124',11,'#FFE49E',700)
        txt(xp+10,yp(420)+4,'Outer hub z=420',12,'#0D2035',700)
    line(x0+15,1010,x0+65,1010,'#FFFFFF',2)
    txt(x0+74,1014,'100 studs',12,'#D9E9F3')
for x,c,l in ((70,colors[1],'Starter deck'),(335,colors[2],'Outer islands + routes'),(670,colors[3],'New promenade / plaza')):
    rect(x,1060,24,15,c,3);txt(x+33,1073,l,15)
txt(45,1103,'Policy-sampled footprint at 2-stud pixels; actual collision support independently tested, not a rendered Studio image.',12,'#A9C7D8')
svg.append('</svg>')
out=root/'art'/'map_review'/'LINKED_MAIN1_TOPOLOGY.svg'
out.parent.mkdir(parents=True,exist_ok=True)
out.write_text('\n'.join(svg),encoding='utf-8')
print(out)
