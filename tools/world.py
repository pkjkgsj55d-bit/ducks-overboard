"""Build the hand-authored rescue harbor from Roblox primitives. Units are studs."""
from math import cos, sin, pi, sqrt, tau
from random import Random

WHITE = 'FFF4DF'
INK = '163451'
TEAL = '20B5B1'
DEEP = '176B85'
GOLD = 'FFCC55'
RED = 'F56B64'
SAND = 'F2D5A0'
BEAM = '9D6139'
ROUTES = [('Poppy', 'F56D77'), ('Honey', 'FFC743'), ('Lilac', 'AC7CF0'), ('Bluebell', '38A9EC')]
UP = (0, 1, 0)
VERTICAL = (0,-1,0, 1,0,0, 0,0,1)


def color(hex_code):
    return [round(int(hex_code[i:i+2], 16)/255, 6) for i in (0,2,4)]


def pos(a, r, h, side=0):
    """Polar frame. Angle zero points toward north (-Z)."""
    return (sin(a)*r + cos(a)*side, h, -cos(a)*r + sin(a)*side)


def yaw(a):
    return (cos(a),0,-sin(a), 0,1,0, sin(a),0,cos(a))


def add(p, d):
    return tuple(x+y for x,y in zip(p,d))


def cross(u,v):
    a,b,c = u
    x,y,z = v
    return b*z-c*y, c*x-a*z, a*y-b*x


def norm(v):
    length = sqrt(sum(i*i for i in v))
    return tuple(i/length for i in v)


def group(parent, label):
    parent[label] = {'$className': 'Model'}
    return parent[label]


def part(parent, label, p, dims, tint, rot=yaw(0), *, solid=False, shape='Block',
         material='SmoothPlastic', shadow=False, alpha=0, cls='Part'):
    key = f'{label}_{len(parent):03}'
    props = dict(Anchored=True, CanCollide=solid, CanQuery=solid, CanTouch=False,
                 CastShadow=shadow, Transparency=alpha, Color=color(tint),
                 Size=[round(x,5) for x in dims],
                 CFrame=[round(x,6) for x in (*p,*rot)], Material=material,
                 TopSurface='Smooth', BottomSurface='Smooth')
    if cls == 'Part':
        props['Shape'] = shape
    parent[key] = {'$className':cls, '$properties':props}
    return parent[key]


def disc(g, name, p, radius, thickness, tint, **options):
    return part(g, name, p, (thickness,radius*2,radius*2), tint, VERTICAL,
                shape='Cylinder', **options)


def rod(g, name, p, q, width, tint, depth=None, **options):
    """Align local X with endpoints. Thickness follows local Y, depth local Z."""
    delta = tuple(y-x for x,y in zip(p,q))
    x = norm(delta)
    z = norm(cross(x, UP if abs(x[1]) < .999 else (1,0,0)))
    y = cross(z,x)
    rot = tuple(v for row in zip(x,y,z) for v in row)
    size = (sqrt(sum(i*i for i in delta)), width, depth or width)
    part(g,name,tuple((a+b)/2 for a,b in zip(p,q)),size,tint,rot,**options)


def plaque(g, label, p, a, tint, width):
    part(g,'Frame',p,(width+.42,3.3,.56),WHITE,yaw(a))
    sign = part(g,'Enamel',add(p,pos(a,.32,0)),(width,2.88,.25),tint,yaw(a))
    sign['Paint'] = {
        '$className':'SurfaceGui',
        '$properties':{'Face':'Front','CanvasSize':[int(width*60),172],
                       'LightInfluence':0,'MaxDistance':145},
        'Word':{'$className':'TextLabel','$properties':{
            'Size':{'UDim2':[[1,0],[1,0]]},'TextScaled':True,'Font':'GothamBold',
            'Text':label,'TextColor3':color(WHITE),'BackgroundTransparency':1}}}


def home(root):
    g = group(root, 'RescueStation')
    disc(g,'Footing',(0,3,0),23,4.6,DEEP)
    disc(g,'Whitewall',(0,5.13,0),24.1,.6,WHITE)
    disc(g,'Apron',(0,5.68,0),24,.64,'E2B67C',solid=True,material='Wood')
    disc(g,'BankLine',(0,6.02,0),18,.045,WHITE)
    disc(g,'Bank',(0,6.055,0),17.35,.035,'20B3B0')
    disc(g,'Lagoon',(0,6.08,0),15.45,.025,'159FBA')
    disc(g,'Inlay',(0,6.1,0),9,.022,'58DACA')
    for i in range(12):
        a = i*tau/12
        part(g,'Band',pos(a,16.38,6.1),(3.35,.04,1.79),WHITE,yaw(a))
    for i in range(4):
        a = i*pi/2
        for side in (-1,1):
            rod(g,'ReturnArrow',pos(a,11,6.13),pos(a,13.5,6.13,side*3.1),.06,WHITE,.98)
    spawn = part(g,'RescueSpawn',(0,5.82,0),(9,.36,9),WHITE,alpha=1,cls='SpawnLocation')
    spawn['$properties'].update(Neutral=True,Duration=0,Enabled=True)

    g = group(root, 'Lighthouse')
    # Keep the whole floor accessible, even at the four diagonal legs.
    for i in range(4):
        a = pi/4 + i*pi/2
        rod(g,'Stilt',pos(a,8.4,6),pos(a,5.45,21),1.2,INK,material='Metal',shadow=True)
        disc(g,'Shoe',pos(a,8.2,6.8),1.14,1.5,WHITE)
        disc(g,'Collar',pos(a,8.05,7.7),.97,.55,RED)
        plaque(g,'DROP OFF',pos(a-pi/4,6.6,18.55),a-pi/4,DEEP,10.6)
    for label,y,r,h,c in [
        ('Base',20.8,8.5,1.5,INK),('Foundation',22,7.15,1.1,WHITE),
        ('Stripe',25.5,6.85,6,RED),('Wall',31,6.4,5.4,WHITE),
        ('Stripe',36.2,6,5.2,RED),('Walk',39,7.3,1,INK),
        ('Rim',39.7,7.4,.48,WHITE),('LampFoot',40.35,4.75,.9,DEEP),
        ('Lantern',43,4.4,4.6,'FFDA67'),('Roof',45.7,5.5,.9,INK),
        ('Cap',46.75,4.95,1.3,RED),('Cap',47.95,3.8,1.1,RED),
        ('Cap',48.92,2.55,.86,RED),('Finial',50,1,1.65,GOLD),
        ('Mast',53.7,.22,7.2,INK)]:
        disc(g,label,(0,y,0),r,h,c,material='Neon' if label=='Lantern' else ('Concrete' if label in ('Wall','Stripe','Foundation') else 'Metal'), shadow=label in ('Base','Foundation','Wall','Stripe','Walk','Roof','Cap'))
    for i in range(8):
        a = i*pi/4
        disc(g,'Pillar',pos(a,4.43,43),.27,5,INK)
        if i%2 == 0:
            rod(g,'PortRim',pos(a,6.1,31),pos(a,6.65,31),3.25,INK,shape='Cylinder')
            rod(g,'Window',pos(a,6.6,31),pos(a,6.78,31),2.36,'75DFFF',shape='Cylinder',material='Glass')
    part(g,'Pennant',(3,55,0),(6,3,.28),RED)
    part(g,'PennantTip',(7.2,54.55,0),(2.5,2.15,.28),GOLD)


def palm(g, base, a, scale=1):
    def p(h,r,s=0):
        return add(base,pos(a,r*scale,h*scale,s*scale))
    for j in range(4):
        w = (1.74-j*.15)*scale
        rod(g,'Bark',p(j*3.2,j*j*.23),p((j+1)*3.2+.3,(j+1)**2*.23),
            w,('A15D3D','BE7443')[j%2],shape='Cylinder',shadow=True)
    crown = p(13,3.65)
    for j in range(7):
        b = a + tau*j/7
        knee = add(crown,pos(b,3.8*scale,(1.3+j%2)*scale))
        tip = add(crown,pos(b,(7.95-j%2)*scale,(-1.7+j%3)*scale))
        tint = ('2CBF83','71D96D','199F74')[j%3]
        rod(g,'Frond',crown,knee,.84*scale,tint,3.1*scale,shadow=True)
        rod(g,'Leaf',knee,tip,.72*scale,tint,2.28*scale,shadow=True)
    for s in (-1,1):
        part(g,'Coconut',p(12.2,4.35,s*.9),(1.75*scale,)*3,'814838',shape='Ball')


def beach(g,a,tint,title):
    disc(g,'Shoal',pos(a,94,3.03),20,.09,'79DCBD')
    disc(g,'Foam',pos(a,94,3.11),17.96,.09,WHITE)
    disc(g,'Ochre',pos(a,94,3.7),17.4,1.4,'D5AA75')
    disc(g,'Beach',pos(a,94,5.15),17,1.7,'F0D4A4',solid=True,material='Sand')
    palm(g,pos(a,100,5.8,-11),a-1.27,1.03)
    if title == 'Lilac':
        # Mainland approach is now continuous south of this beach. Keep the
        # full-size plaque ashore, angled toward arriving players, with every
        # visible component outside the 16-stud walking corridor.
        sign_base = pos(a,94,0,-12.65)
        sign_a = a + pi - 50*pi/180
        for s in (-1,1):
            disc(g,'Signpost',add(sign_base,pos(sign_a,0,9.4,s*4)),.45,7.2,BEAM)
            disc(g,'Cap',add(sign_base,pos(sign_a,0,13,s*4)),.57,.8,tint)
        plaque(g,title.upper(),add(sign_base,(0,11,0)),sign_a,INK,10.5)
        part(g,'RouteTrim',add(sign_base,(0,9.15,0)),(10.9,.52,.64),tint,yaw(sign_a))
    else:
        for s in (-1,1):
            disc(g,'Signpost',pos(a,108,9.4,s*4),.45,7.2,BEAM)
            disc(g,'Cap',pos(a,108,13,s*4),.57,.8,tint)
        plaque(g,title.upper(),pos(a,107.45,11),a+pi,INK,10.5)
        part(g,'RouteTrim',pos(a,107.45,9.15),(10.9,.52,.64),tint,yaw(a))
    disc(g,'ParasolPole',pos(a,100,9.3,11),.2,6.8,WHITE)
    for i in range(3):
        disc(g,'Parasol',pos(a,100,12.6+i*.64,11),5-i*1.6,.76,
             WHITE if i==1 else tint,shadow=True)
    for j in range(6):
        part(g,'BeachMat',pos(a,97.5+j,6.09,10),(3.3,.12,1.02),
             WHITE if j%2 else tint,yaw(a))
    for i in range(3):
        b = a+.35+i*.11
        part(g,'Stone',pos(b,110+i%2*3,3.53),(3.2+i*.96,2.1+i,2.8+i*.8),'7E9EA7',yaw(b),shape='Ball',material='Slate')
    for i in range(3):
        b = a-.26-i*.035
        rod(g,'Coral',pos(b,107,2.32),pos(b,108.5,7-i,(-1)**i),1.15,
            ('F86265','FF976D','FF7C75')[i],shape='Cylinder')


def route(root, i, title, tint):
    a = i*pi/2
    g = group(root, title)
    # Continuous invisible collision plane, cosmetic boards never trip a player.
    part(g,'Dock',pos(a,56.5,5.5),(18,1,71),BEAM,yaw(a),solid=True,alpha=1)
    part(g,'Pier',pos(a,56.5,5.04),(17.10,1.28,71),'9B603E',yaw(a),material='Wood',shadow=True)
    part(g,'Landing',pos(a,55,5.5),(36,1,20),BEAM,yaw(a),solid=True,alpha=1)
    part(g,'Base',pos(a,55,5.01),(34.9,1.42,19.8),'9B603E',yaw(a),material='Wood',shadow=True)
    for j in range(29):
        r = 22+j*2
        width = 36 if 45 < r < 65 else 18
        part(g,'Board',pos(a,r,5.79 if r <= 24 or r >= 78 else 5.82),(width,.36,1.92),
             ('E2AD70','EDC58C','D19B58','E8B77A','D9A365')[j%5],yaw(a),material='WoodPlanks')
    for s in (-1,1):
        for r,w,length in ((34.5,8.56,20.8),(55,17.56,20),(71.5,8.56,13)):
            part(g,'Paint',pos(a,r,5.91,s*(w+.08)),(.72,.26,length),tint,yaw(a),material='Wood')
        for r in (25,42,46,64,68,77):
            x = s*(17.65 if r in (46,64) else 8.7)
            disc(g,'Post',pos(a,r,4.2,x),.78,5.45,'A96F43',material='Wood')
            disc(g,'Bollard',pos(a,r,6.83,x),.90,.72,'FFF4DA',material='Metal')
            disc(g,'Cap',pos(a,r,7.33,x),.92,.34,tint,material='SmoothPlastic')
        # Visible diagonal bracing connects the wide landing's existing load-bearing posts.
        # Geometry is decorative, above the waterline and outside the walkable deck.
        start,end = (46,64) if s==1 else (64,46)
        rod(g,'LandingBrace',pos(a,start,3.50,s*17.55),pos(a,end,5.00,s*17.55),.44,'805136',.40,material='Wood')
        for r in (32,70):
            rod(g,'LaneMark',pos(a,r,6.05,s*4.4),pos(a,r+2.2,6.05,s*2.1),.055,WHITE,.68)
    beach(g,a,tint,title)


def sailboat(g, a, r, tint):
    # Each boat sits beyond the waves and away from any playable route.
    part(g,'Keel',pos(a,r,3.68),(21,2.55,5.8),INK,yaw(a))
    part(g,'Hull',pos(a,r,5.07),(22.6,1.4,6.5),tint,yaw(a))
    part(g,'Deck',pos(a,r,5.91),(23,.5,6.7),WHITE,yaw(a))
    disc(g,'Spar',pos(a,r,15),.28,19,BEAM)
    for side,height,span,c in ((1,14,9,tint),(-1,16,9.5,WHITE)):
        # A Roblox wedge has its high end facing local +Z.
        part(g,'Sail',pos(a,r,7.2+height/2,side*(span/2+.48)),
             (.42,height,span),c,yaw(a+side*pi/2),cls='WedgePart')
    part(g,'Burgee',pos(a,r,24,2.2),(4.5,1.8,.28),tint,yaw(a))
    part(g,'Wake',pos(a,r,3.1,-16),(11,.14,1.6),'D4FFEF',yaw(a))


def sea(root):
    g = group(root,'OpenSea')
    water=part(g,'Water',(0,0,0),(1800,6,1800),'19B7DF')
    water['$properties']['Reflectance']=.10
    disc(g,'DeepShoal',(0,3.004,0),36,.012,'1DC6D5')
    disc(g,'ShallowShoal',(0,3.013,0),31,.014,'4CDECA')
    disc(g,'Reef',(0,3.01,0),27,.08,'83EAD1')
    rng = Random(1539)
    # Reallocate eight cosmetic ripple parts to the pier braces: total geometry stays 714.
    for i in range(64):
        p = pos(tau*rng.random(),rng.uniform(27,172),3.04)
        part(g,'Ripple',p,(rng.uniform(2,8),.06,rng.uniform(.26,.82)),
             'B4F5EF' if i%4 else 'F5FFF8',yaw(.2),alpha=.35)
    # Islands and hills are Terrain, see src/shared/Landscape.luau.
    for i in range(4):
        a = (i+.5)*pi/2
        sailboat(g,a+.24,130,ROUTES[i][1])
        disc(g,'Buoy',pos(a,65,3.51),2.4,1.9,RED)
        disc(g,'Band',pos(a,65,4.66),2.16,.8,WHITE)
        disc(g,'Cap',pos(a,65,5.47),1.57,.96,RED)
        disc(g,'Pole',pos(a,65,7.02),.25,2.23,INK)
        disc(g,'Light',pos(a,65,8.18),.61,.74,GOLD,material='Neon')


def generate():
    root = {'$className':'Model'}
    sea(root)
    # Hidden floor under the water, so a player who falls in can wade and jump back up.
    part(group(root,'Shallows'),'Seabed',(0,1.1,0),(300,1,300),SAND,solid=True,alpha=1)
    home(root)
    for i,(name,tint) in enumerate(ROUTES):
        route(root,i,name,tint)
    return root
