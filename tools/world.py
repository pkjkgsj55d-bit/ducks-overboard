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
            'Size':{'UDim2':[[1,0],[1,0]]},'TextScaled':True,'Font':'FredokaOne',
            'Text':label,'TextColor3':color(WHITE),'BackgroundTransparency':1,
            # CameraReadability dims DROP OFF text but not independent stroke.
            # Its native invisible stroke is deliberately preserved.
            **({} if label=='DROP OFF' else {'TextStrokeColor3':color('291B24'),'TextStrokeTransparency':.12})}}}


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
    if title in ('Lilac','Honey','Bluebell'):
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
    water=part(g,'Water',(0,0,700),(2550,6,2600),'19B7DF')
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
        # Two former north boats are now outside the playable coast; the
        # original models, sails, wake and color remain unchanged.
        if i==0 or i==3:
            side=1 if i==0 else -1
            sailboat(g,side*1.005,355,ROUTES[i][1])
        else:
            sailboat(g,a+.24,130,ROUTES[i][1])
        disc(g,'Buoy',pos(a,65,3.51),2.4,1.9,RED)
        disc(g,'Band',pos(a,65,4.66),2.16,.8,WHITE)
        disc(g,'Cap',pos(a,65,5.47),1.57,.96,RED)
        disc(g,'Pole',pos(a,65,7.02),.25,2.23,INK)
        disc(g,'Light',pos(a,65,8.18),.61,.74,GOLD,material='Neon')


def main_hub(root):
    """Actual central spawn plaza + two wings + three physical branch bridges.

    Invisible supports use the exact same top=6 as the rescue harbor.
    Colored render layers sit above them without coplanar overlap; all trims,
    lamps, signs and architecture are non-collidable and out of lane centers.
    """
    g = group(root,'MainSpawnHub')
    for label,x,z,r,tint in [('Grand',0,-192,52,'23BDB1'),
                              ('EggMarket',106,-192,29,'E6A940'),
                              ('PortalCourt',-106,-192,29,'8E83E8')]:
        disc(g,label+'Foundation',(x,3.4,z),r,4.6,DEEP)
        disc(g,label+'Waterline',(x,5.15,z),r,.4,WHITE)
        disc(g,label+'Walkable',(x,5.7,z),r,.6,tint,solid=True,alpha=1)
        disc(g,label+'Deck',(x,6.025,z),r,.05,'B5E3D3' if x==0 else 'F3DDB0',material='Marble')
        disc(g,label+'Edge',(x,6.063,z),r-.8,.025,tint)
        disc(g,label+'Inlay',(x,6.086,z),r-2.4,.022,'FFF4DF')
        disc(g,label+'Center',(x,6.11,z),r-4.4,.022,'78C963' if x==0 else 'E7D5B9',material='Grass' if x==0 else 'SmoothPlastic')
        # Small mosaic panels, not extra collision.
        for i in range(12):
            a=i*tau/12
            part(g,label+'Paver',(x+sin(a)*(r-8),6.15,z-cos(a)*(r-8)),(4,.045,1.4),
                 tint,yaw(a),material='Marble')
    spawn=part(g,'GrandSpawn',(0,5.82,-192),(12,.36,12),WHITE,yaw(pi),alpha=1,cls='SpawnLocation')
    spawn['$properties'].update(Neutral=True,Duration=0,Enabled=True)

    # Functional districts have distinctive colors but a single accessible y6 deck.
    for name,x,z,w,d,tint in [('EggBridge',63,-192,34,20,GOLD),
                             ('PortalBridge',-63,-192,34,20,'AC7CF0'),
                             ('GameBridge',-32,-91,20,142,'F56D77'),
                             ('GameElbow',-25,-20,34,20,'F56D77')]:
        part(g,name+'Walkable',(x,5.5,z),(w,1,d),BEAM,solid=True,alpha=1)
        part(g,name+'Underdeck',(x,5.19,z),(w,.60,d),'9B603E',material='Wood')
        # Continuous wood walking surface, above older beach top at the short overlap.
        part(g,name+'Boards',(x,6.20 if name=='GameElbow' else 6.18,z),(w,.09,d),'EAC38D',material='WoodPlanks')
        if w>d:
            for side in (-1,1):
                part(g,name+'Rail',(x,6.30,z+side*(d/2-.65)),(w,.13,1.15),tint)
                for t in (-1,0,1):
                    disc(g,name+'Post',(x+t*(w/2-3),6.85,z+side*(d/2-.9)),.62,1.35,'FFF4DF')
        else:
            for side in (-1,1):
                part(g,name+'Rail',(x+side*(w/2-.65),6.30,z),(1.15,.13,d),tint)
                for t in ((-1,-.5,0,.5) if name=='GameBridge' else (-1,0,1)):
                    disc(g,name+'Post',(x+side*(w/2-.9),6.85,z+t*(d/2-3)),.62,1.35,'FFF4DF')
    # Compass mosaic and welcoming raised landmark behind the spawn. No head-height sign.
    # Compass rose. Keep the entire inlay above the turquoise slab, below
    # FirstTrail and inside the gap between the market and portal boardwalks.
    for r,y,tint in [(9.25,6.14,INK),(9.07,6.166,'FFA42A'),(8.65,6.192,WHITE),(8.36,6.218,'42BCB4')]:
        disc(g,'CompassBezel',(0,y,-192),r,.024,tint)
    for i in range(4):
        a=i*pi/2
        out=(sin(a),0,-cos(a))
        for side in (-1,1):
            # A horizontal wedge pair shares its straight edge on the radius.
            x=(0,side,0)
            z=tuple(-v for v in out)
            y=cross(z,x)
            rot=tuple(v for row in zip(x,y,z) for v in row)
            c=add(pos(a,4.88,6.245),(0,0,-192))
            tint=('F47A43' if i==2 else '176689') if side==1 else WHITE
            part(g,'CompassPoint',add(c,tuple(v*.82 for v in y)),(.023,1.64,6.48),tint,rot,cls='WedgePart')
        disc(g,'CompassStud',add(pos(a+pi/4,6.92,6.245),(0,0,-192)),.34,.023,WHITE)
    for r,y,tint in [(2.45,6.272,INK),(2.21,6.296,'FFB034'),(1.68,6.32,'FFE6A3')]:
        disc(g,'CompassBoss',(0,y,-192),r,.022,tint)
    disc(g,'WelcomePlinth',(0,6.26,-222),8,.46,'148F9F')
    disc(g,'WelcomeRim',(0,6.57,-222),7,.14,GOLD)
    disc(g,'WelcomeColumn',(0,12.5,-222),1.35,11.8,INK,material='Metal')
    disc(g,'WelcomeCrown',(0,19,-222),3.6,1.6,GOLD)
    part(g,'CompassGem',(0,23,-222),(5,5,5),'72FFF4',yaw(pi/4),material='Neon')
    plaque(g,'DUCKS OVERBOARD',(0,17,-221),pi,DEEP,22)
    # Raised route placards at 30 studs from the actual spawn, readable from ordinary camera.
    for title,px,pz,a,tint in [
            ('PET EGG MARKET',31,-192,pi/2,'C68F31'),
            ('MAP PORTALS',-31,-192,-pi/2,'7561C8'),
            ('PIER CHALLENGE',-32,-169,0,'BF665F')]:
        for side in (-1,1):
            post=add((px,10.6,pz),pos(a,0,0,side*11))
            part(g,'WayfindingPost',post,(1.15,9.2,1.15),INK,yaw(a),material='Metal')
            disc(g,'WayfindingLamp',add(post,(0,4.9,0)),.70,.8,'FFF4DF',material='Neon')
        plaque(g,title,(px,17,pz),a,tint,20)
    for label,x,z,a,tint in [
            ('PET EGGS / RESCUE TOKENS',92,-192,pi/2,'C68F31'),
            ('WORLD TRAVEL / BANK FIRST',-92,-192,-pi/2,'7561C8'),
            ('LIGHTHOUSE / WAVE CHALLENGE',-32,-100,pi,'BF665F')]:
        plaque(g,label,(x,17,z),a,tint,23)
    plaque(g,'PLAZA / EGGS / MAPS',(-25,17,-20),pi/2,'BF665F',22)
    # Island-edge garden lamps away from the actual bridge and egg/gate centerlines.
    for x,z in ((-31,-222),(31,-222),(-12,-151),(28,-157),(115,-215),(115,-169),(-115,-215),(-115,-169)):
        disc(g,'Planter',(x,6.55,z),3.0,1.0,'D2AB72')
        disc(g,'PlanterGreen',(x,7.1,z),2.7,.42,'38B77A')
        disc(g,'GardenLamp',(x,9.1,z),.28,4.1,INK)
        disc(g,'GardenLight',(x,11.4,z),.85,1.15,'FFE39B',material='Neon')
    # Claude's garden palette, adapted to the existing compass and boardwalks.
    # One shallow limestone ribbon joins the bridges under the compass bezel,
    # inside the outer mosaic and inside the existing 1450-part budget.
    part(g,'GardenPath',(0,6.125,-192),(86,.004,10),'EBCB94',material='Marble')
    # Wading floor below the new district; invisible and never authorizes deck support.
    part(group(root,'HubShallows'),'HubSeabed',(0,1.1,-210),(300,1,120),SAND,solid=True,alpha=1)


CORNERS=[(41,18),(-46,8)] # mirrored in RescueCellLayout.Corners
def near_vista(root):
    """A real 500-wide shoreline promenade only 10 studs from the spawn,
    connecting four genuine pickup banks rather than an empty distant island.
    Iconic art is noncolliding and does not fill the original Poppy channel."""
    g=group(root,'GrandRescueCoast')
    part(g,'VistaWalkable',(0,5.5,-164),(500,1,36),BEAM,solid=True,alpha=1)
    # Inside corners beside the two coasts: people cut across here with ducks in tow.
    for x,w in CORNERS:
        part(g,'CornerWalkable',(x,5.5,-139),(w,1,16),BEAM,solid=True,alpha=1)
        part(g,'CornerFoundation',(x,5.19,-139),(w,.60,16),'9B603E',material='Wood')
        part(g,'CornerDeck',(x,6.231,-139),(w,.07,16),'E8C28A',material='WoodPlanks')
    part(g,'VistaFoundation',(0,5.19,-164),(500,.60,36),'9B603E',material='Wood')
    part(g,'VistaDeck',(0,6.237,-164),(500,.07,36),'E8C28A',material='WoodPlanks')
    # Visually broad cross promenade and forward access from the Grand Plaza.
    part(g,'VistaCrossRibbon',(0,6.285,-164),(496,.025,8),'22AFAE',material='Marble')
    part(g,'VistaForwardRibbon',(0,6.31,-164),(12,.023,36),'FFCC55',material='Marble')
    for side in (-1,1):
        tint='38A9EC' if side<0 else 'FFC743'
        part(g,'CoastRibbon',(side*150,6.312,-164),(198,.022,3),tint,material='Marble')
        for x in (side*65,side*135,side*205):
            # Clear raised lettering facing the actual arrival, not a tiny sign.
            plaque(g,'BLUEBELL RESCUE' if side<0 else 'HONEY RESCUE',(x,19,-157),0,
                   DEEP if side<0 else 'B97D29',26)
        for x in (side*100,side*200):
            # Orange/blue entry bands continue to the genuine local bank.
            part(g,'CoastEntryRibbon',(x,6.31,-151),(12,.025,10),tint,material='Marble')
        # Two low rail segments at the seaward central gap; no obstruction to
        # branch wings or the old safe lighthouse route.
        part(g,'VistaWaterTrim',(side*26,6.38,-146.7),(35,.16,1.1),tint)
    # Iconic original arch rises above the Poppy channel. Towers are in the
    # decorative side-water gap, not on its actual 18-wide rescue pier.
    for side in (-1,1):
        x=side*45
        disc(g,'ArchFoot',(x,3.6,-70),4.1,1.1,DEEP)
        disc(g,'ArchTowerBase',(x,8.7,-70),3.8,8.7,'F7F0D8')
        disc(g,'ArchTower',(x,28,-70),2.85,30,'FFF4DF',material='Concrete')
        for y in (19,31,43):
            disc(g,'ArchStripe',(x,y,-70),3.02,2.8,'21B7B0')
        disc(g,'ArchCrown',(x,46,-70),4.6,3.1,GOLD)
        disc(g,'ArchLantern',(x,49.6,-70),2.7,4,'73FFF3',material='Neon')
        disc(g,'ArchRoof',(x,52,-70),4.1,.8,INK)
    for a,b in (((-45,43,-70),(-27,54,-70)),((-27,54,-70),(0,57,-70)),
                ((0,57,-70),(27,54,-70)),((27,54,-70),(45,43,-70))):
        rod(g,'ArchBeam',a,b,3.8,'148F9F',5.8,material='Metal')
        rod(g,'ArchAccent',add(a,(0,2,0)),add(b,(0,2,0)),.7,GOLD,2.0,material='Neon')
    plaque(g,'GRAND RESCUE COAST',(0,49,-73),0,'176B85',43)
    # Stylized guardian duck: simple sculptural silhouette, bright bill/eyes.
    part(g,'GuardianBody',(0,60,-70),(19,11,15),'FFCC55',shape='Ball')
    part(g,'GuardianWing',(-6.5,60,-69),(9,6,8),'F0A932',yaw(-.3),shape='Ball')
    part(g,'GuardianWing',(6.5,60,-69),(9,6,8),'F0A932',yaw(.3),shape='Ball')
    part(g,'GuardianHead',(0,69,-74),(11.8,11.8,11.8),'FFDB72',shape='Ball')
    part(g,'GuardianBill',(0,66.5,-80),(8,3.4,6.5),'F58B39',shape='Ball')
    for side in (-1,1):
        part(g,'GuardianEye',(side*3.3,70,-79),(1.8,2.1,1.4),INK,shape='Ball')
        part(g,'GuardianGlint',(side*3.3-.3,70.4,-79.6),(.55,.55,.45),WHITE,shape='Ball')
    # Wing-specific beacons read from spawn and from the boardwalk. Their
    # bases stay on pickup-free local cross axes; no collision or fake floor.
    for side in (-1,1):
        tint='31A5DF' if side<0 else 'F9B841'
        for x,z,h in ((side*68,-100,45),(side*210,-100,35)):
            disc(g,'CoastBeaconFoot',(x,6.55,z),3.0,1.05,INK)
            disc(g,'CoastBeaconTower',(x,6+h/2,z),2.15 if side<0 else 2.8,h-5,tint,material='Concrete')
            for y in (13,25):
                disc(g,'CoastBeaconBand',(x,y,z),2.5,1.8,WHITE)
            disc(g,'CoastBeaconCrown',(x,h+3,z),3.5,1.8,GOLD if side>0 else '73FFF3')
            disc(g,'CoastBeaconLight',(x,h+5,z),2.25,2.2,'FFF4DF',material='Neon')
            disc(g,'CoastBeaconRoof',(x,h+7,z),3.25,.75,INK)
            if side<0:
                part(g,'BluebellCrystal',(x,h+11,z),(3.5,5.2,3.5),'66F9FF',yaw(pi/4),material='Neon')
            else:
                for k in range(3):
                    disc(g,'HoneyLanternCrown',(x,h+8+k*1.25,z),3.15-k*.8,1.3,'FFCC55',material='Neon' if k==2 else 'SmoothPlastic')
        # Curved beach planters on the genuinely pickup-free north edge.
        # Small trees use distinct foliage in the two coasts, no path block.
        for x in (side*58,side*240):
            disc(g,'CoastPlanterRim',(x,6.52,-146),3.6,.85,'D9B77C')
            disc(g,'CoastPlanterGreen',(x,7.0,-146),3.2,.3,'3AB77F')
            # Low-piece sculptural palm, deliberately not four full legacy
            # palms so the near vista remains bounded on mobile.
            rod(g,'CoastPalmTrunk',(x,6.8,-146),(x+side*1.6,19,-146),1.15,'A15D3D',material='Wood')
            for j in range(4):
                a=j*pi/2+.35
                rod(g,'CoastPalmFrond',(x+side*1.6,19,-146),
                    (x+side*1.6+sin(a)*6.5,17.6,-146-cos(a)*6.5),.8,'2CBF83',2.7,material='Grass')
        # Coastal cliff silhouettes outside actual land, visibly natural shore
        # edges. They don't become alternative routes or hide pickup sites.
        for i,z in enumerate((-140,-100,-60)):
            x=side*260; h=(25,36,28)[i]
            part(g,'CoastCliff',(x,3+h/2,z),(16,h,22),'789CA4',yaw(side*.13),material='Slate')
            part(g,'CoastCliffCap',(x,3+h,z),(17,4,23),'63C68B',yaw(side*.13),material='Grass')
            part(g,'CoastCliffShoulder',(x+side*7,3+h*.32,z+8),(13,h*.64,15),'A0BFC0',yaw(side*.28),material='Rock')
            disc(g,'CoastTreeTrunk',(x,3+h+5,z),.8,6,'8D613A',material='Wood')
            part(g,'CoastCanopy',(x,3+h+11,z),(10,10,10),'42BD84',shape='Ball',material='Grass')
    # Two layered scenic headlands on each side behind the original
    # lighthouse, far beyond its actual pier/bridge and site clearances.
    # They're clearly rocky, nonwalkable scenery, not fake playable land.
    for side in (-1,1):
        for x,z,h,w in ((side*125,145,34,30),(side*190,175,48,38)):
            part(g,'MidgroundHeadland',(x,3+h/2,z),(w,h,32),'789CA4',yaw(side*.15),material='Slate')
            part(g,'MidgroundHeadlandCap',(x,3+h,z),(w+1,3.2,33),'54BB80',yaw(side*.15),material='Grass')
            part(g,'MidgroundShoulder',(x+side*w*.45,3+h*.29,z-8),(w*.72,h*.58,25),'A5C6C6',yaw(side*.4),material='Rock')
            disc(g,'MidgroundTreeTrunk',(x,3+h+4,z),1.1,5.8,'91603C',material='Wood')
            part(g,'MidgroundCanopy',(x,3+h+10,z),(10,9,10),'3BB47A',shape='Ball',material='Grass')
    # No center sign at head height or sightline: the arch itself carries
    # the title. Real bank directions remain on the broad side approaches.
    for side in (-1,1):
        plaque(g,'LOCAL BANKS / DUCKS',(side*44,19,-154),0,DEEP if side<0 else 'B97D29',20)


def rescue_expanse(root):
    """Eight 100x100 real local-bank starter islands, warm docks preserved.
    Match RescueCellLayout.luau exactly; use large continuous floors rather than
    a dense part lattice. No pickups or terrain hidden beneath decoration."""
    g=group(root,'StarterRescueExpanse')
    titles=('Bluebell Cliffs','Bluebell Reach','Bluebell Commons','Bluebell Quay',
            'Honey Commons','Honey Reach','Honey Cliffs','Honey Quay')
    at=((-200,-100),(-300,58),(-100,-100),(-180,58),
        (100,-100),(180,58),(200,-100),(300,58))
    for i,(x,z) in enumerate(at,1):
        if True:  # retain authored body; north pairs now touch seamlessly
            tint='38A9EC' if x<0 else 'FFC743'
            label='RescueCell%d'%i
            part(g,label+'Foundation',(x,3.4,z),(100,4.5,100),'196A82')
            part(g,label+'Walkable',(x,5.5,z),(100,1,100),'E9CA91',solid=True,alpha=1)
            part(g,label+'Sand',(x,6.025,z),(100,.05,100),'F2D5A0',material='Sand')
            part(g,label+'Lawn',(x,6.065,z),(100 if z<0 else 88,.03,88),'85D9A7' if x<0 else 'D5E78A',material='Grass')
            # Crossed routes remain fully visible and free of pickup footprints.
            part(g,label+'CrossX',(x,6.105,z),(100 if z<0 else 96,.045,11),'DCE9B3' if z<0 else 'E8C18A',material='WoodPlanks')
            part(g,label+'CrossZ',(x,6.115,z),(11,.045,100 if z<0 else 96),'E1B777' if z<0 else 'E8C18A',material='WoodPlanks')
            disc(g,label+'BankRim',(x,6.16,z),18,.045,'FFF4DF')
            disc(g,label+'BankGold',(x,6.193,z),17.3,.022,'FFCC55')
            disc(g,label+'BankCore',(x,6.217,z),15.8,.024,'21B7B0')
            for n in range(8):
                a=n*tau/8
                rod(g,label+'BankMark',(x+sin(a)*8,6.25,z-cos(a)*8),
                    (x+sin(a)*12,6.25,z-cos(a)*12),.045,'FFF4DF',.6)
            # Raised landmark title, never a head-height barrier. Side axis is
            # intentionally free of sites (pickup lattice requires both axes >=14).
            az=1 if z<0 else -1
            plaque(g,titles[i-1].upper(),(x,17,z+az*31),0 if z<0 else pi,tint,18)
            plaque(g,'BANK RESCUED DUCKS',(x,15,z+az*31),0 if z<0 else pi,DEEP,18)
            for side in (-1,1):
                sx=x+side*9;sz=z+az*31
                disc(g,label+'Column',(sx,10.25,sz),.72,8.4,INK,material='Metal')
                disc(g,label+'Crown',(sx,14.65,sz),1.02,.6,tint,material='Neon')
            # Small garden lamps off the axis walkway but inside the clear margin.
            for side in (-1,1):
                sx=x+side*8;sz=z-az*36
                disc(g,label+'Planter',(sx,6.45,sz),1.4,.8,'D2AB72')
                disc(g,label+'Leaf',(sx,6.99,sz),1.25,.34,'2CBF83')
                disc(g,label+'LightPost',(sx,8.4,sz),.25,2.6,INK)
                disc(g,label+'Light',(sx,9.95,sz),.54,.65,'FFE39B',material='Neon')
    for side in (-1,1):
        x=side*227
        part(g,'RescueTrunkWalkable',(x,5.5,0),(246,1,24),BEAM,solid=True,alpha=1)
        part(g,'RescueTrunkUnderdeck',(x,5.22,0),(246,.56,24),'9B603E',material='Wood')
        part(g,'RescueTrunkBoards',(x,6.19,0),(246,.07,24),'EAC38D',material='WoodPlanks')
        # Only rails between islands: no rail across an actual turn into a bank.
        for a,b in ((104,128),(232,248)):
            for rail in (-1,1):
                part(g,'TrunkRail',(side*(a+b)/2,6.30,rail*11.4),(b-a,.13,1.0),'38A9EC' if side<0 else 'FFC743')
                for r in (a+2,b-2):
                    disc(g,'TrunkPost',(side*r,6.9,rail*11.4),.62,1.4,'FFF4DF')
        for r in (150,210,270,330):
            plaque(g,'RESCUE BANKS',(side*r,16,0),pi/2 if side>0 else -pi/2,
                   '2290C1' if side<0 else 'BF8A26',20)
    for side in (-1,1):
        x=side*200
        part(g,'CoastLinkWalkable',(x,5.5,-25),(36,1,54),BEAM,solid=True,alpha=1)
        part(g,'CoastLinkBoards',(x,6.21,-25),(36,.07,54),'EAC38D',material='WoodPlanks')
        for rail in (-1,1):
            part(g,'CoastLinkTrim',(x+rail*17.3,6.31,-25),(1,.12,54),'38A9EC' if side<0 else 'FFC743')
    near_vista(root)
    # Invisible real shallow floor for errors/falls, not a fake deck.
    shore=group(root,'ExpanseShallows')
    for side in (-1,1):
        part(shore,'ExpanseSeabed',(side*227,1.1,0),(276,1,240),SAND,solid=True,alpha=1)
        part(shore,'VistaSeabed',(side*150,1.1,-140),(240,1,120),SAND,solid=True,alpha=1)


def ferry_bypass(root):
    """Actual dry pickup-free side boardwalk. Preserve every old rescue dock."""
    g=group(root,'FerryBypass')
    # Exact same rectangles as RescueCellLayout.FerryWalks. Warm boards
    # contrast against teal directional strips. Only the six floors collide.
    runs=((-24,9,24,8),(-32,27,8,44),(-38,45,20,8),
          (-43,80,8,78),(-24,116,46,8),(-5,108.5,8,15))
    for i,(x,z,w,d) in enumerate(runs,1):
        part(g,'FerryWalkable',(x,5.5,z),(w,1,d),BEAM,solid=True,alpha=1)
        part(g,'FerryBoard',(x,6.12,z),(w,.07,d),'CFAF7C',material='WoodPlanks')
        part(g,'FerryDirection',(x,6.18,z),(max(.5,w-7),.04,max(.5,d-7)),'1CC7C1',material='Neon')
    # Overhead wayfinding, clear of head height and all old pickup footprints.
    for x,z,angle,label in ((-18,9,-pi/2,'FERRY / BANK FIRST'),(-32,31,pi,'FERRY'),(-43,79,pi,'FERRY'),(-24,116,pi/2,'FERRY GATE')):
        plaque(g,label,(x,16,z),angle,DEEP,15)
    # Low border pips make the route read from feet without tall collisions.
    for z in (20,36,58,76,94,112):
        x=-32 if z<41 else -43
        for side in (-1,1):
            disc(g,'FerryEdgeLight',(x+side*3.5,6.27,z),.35,.09,'FFDF78',material='Neon')


def sunny_toy_skin(root):
    """Figma Sunny Toy Harbor, visual layer only.
    Preserve every physical/support property and every authored name/count.
    Stones and roof/cap silhouettes use rounded primitives, not flat recolor.
    More scalloped shoreline forms stream locally in SunnyHarborShapes.client.
    """
    swatches = {
        '19B7DF':'38C9EC','20B5B1':'38C9EC','176B85':'178EC8','196A82':'D99062',
        '163451':'173754','FFCC55':'FFD847','F56B64':'FF7D65','F56D77':'FF7D65',
        'AC7CF0':'A075F5','F2D5A0':'FFE5A7','F0D4A4':'FFE5A7','F3DDB0':'FFE5A7',
        'F2D5A0':'FFE5A7','FFF4DF':'FFFDF1','FFF4DA':'FFFDF1','FFF4DF':'FFFDF1',
        'E2B67C':'D99B55','EAC38D':'D99B55','E8C28A':'D99B55','E8C18A':'D99B55',
        'CFAF7C':'D99B55','E2AD70':'D99B55','EDC58C':'FFE5A7','D19B58':'CF8748',
        'E8B77A':'E6AC66','D9A365':'D99B55','9B603E':'B97443',
        '85D9A7':'91E64B','D5E78A':'91E64B','78C963':'91E64B','54BB80':'55C442',
        '63C68B':'91E64B','42BD84':'91E64B','3BB47A':'55C442','2CBF83':'55C442',
        '38B77A':'55C442','3AB77F':'91E64B','789CA4':'D99062','A0BFC0':'E8AA78',
        'A5C6C6':'E8AA78','79DCBD':'BDF5F1','83EAD1':'BDF5F1','4CDECA':'73DFF0',
        '23BDB1':'38C9EC','8E83E8':'A075F5','E6A940':'FFD847','E7D5B9':'FFE5A7',
        'B5E3D3':'91E64B','9D6139':'B97443','D2AB72':'D99B55'
    }
    colors={tuple(color(old)):color(new) for old,new in swatches.items()}
    rounded=('CoastCliff','CoastCliffCap','CoastCliffShoulder','MidgroundHeadland',
             'MidgroundHeadlandCap','MidgroundShoulder','CompassGem','GardenLight',
             'WayfindingLamp','CoastBeaconCrown','CoastBeaconRoof','CoastPalmFrond','Frond','Leaf')
    def apply(node,groupname=''):
        for key,item in node.items():
            if not isinstance(item,dict) or key.startswith('$'): continue
            prop=item.get('$properties')
            if prop and item.get('$className') in ('Part','WedgePart','SpawnLocation'):
                if tuple(prop['Color']) in colors:
                    prop['Color']=colors[tuple(prop['Color'])]
                name=key.rsplit('_',1)[0]
                if not prop['CanCollide'] and item['$className']=='Part':
                    # Existing authored positions and bounds; rounded caps and
                    # headlands remain visibly scenery, with no new support.
                    if name in rounded or (groupname=='Lighthouse' and name in ('Cap','Finial')):
                        prop['Shape']='Ball'
                        prop['Material']='SmoothPlastic'
                    elif name in ('CoastTreeTrunk','MidgroundTreeTrunk','WelcomeColumn'):
                        prop['Material']='SmoothPlastic'
            elif item.get('$className')=='Model':
                apply(item,key)
    apply(root)


def generate():
    root = {'$className':'Model'}
    sea(root)
    # Hidden floor under the water, so a player who falls in can wade and jump back up.
    part(group(root,'Shallows'),'Seabed',(0,1.1,0),(300,1,300),SAND,solid=True,alpha=1)
    home(root)
    main_hub(root)
    rescue_expanse(root)
    for i,(name,tint) in enumerate(ROUTES):
        route(root,i,name,tint)
    ferry_bypass(root)
    sunny_toy_skin(root)
    return root
