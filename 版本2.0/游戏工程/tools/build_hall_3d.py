"""Blender background build. Plan coordinates match hall_floor_plan.gd, 50 units per metre."""
import bpy, bmesh, math, json
from math import sin, cos, pi, tau
from pathlib import Path
from collections import defaultdict
from contextlib import contextmanager

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/hall3d'
SOURCE = ROOT.parent / '美术源文件/大厅三维样板'
for folder in [OUT, SOURCE]:
    folder.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
bpy.context.preferences.filepaths.save_version = 0
materials, sizes = {}, {}
plan = dict(blocks=[], lights=[], shadows=[])
def linear(s):
    return [((n / 255 + .055) / 1.055)**2.4 for n in bytes.fromhex(s)] + [1]

def surface(name, color, texture=None, size=100, rough=.68, metal=0, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = linear(color)
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = linear(color)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if glow:
        p.inputs['Emission Color'].default_value = linear(color)
        p.inputs['Emission Strength'].default_value = glow
    if texture:
        im = m.node_tree.nodes.new('ShaderNodeTexImage')
        im.image = bpy.data.images.load(str(ROOT / 'assets/environment/great_hall' / (texture+'.png')), check_existing=True)
        m.node_tree.links.new(im.outputs['Color'],p.inputs['Base Color'])
    sizes[name] = size
    materials[name] = m

for name,tex,span in [('Floor','flagstone',235),('Wall','ashlar',186),('Limestone','sandstone',92),
                      ('Oak','oak',149),('Velvet','runner',120),('Brocade','damask',65),('Arms','lion_tapestry',1)]:
    surface(name,'ffffff',tex,span)
for name,hue in [('Walnut','482920'),('Ebony','29191b'),('Inset','141521'),('Trim','b09973'),('Leather','692834'),
                 ('Navy','21363c'),('Hemp','c6a574'),('Loaf','b76429'),('Crumb','e6a453'),('Soup','d5934b'),
                 ('Leaf','436247'),('Sage','799066'),('Rose','ac3030'),('Wax','f6d69d'),('Mortar','4d4440')]:
    surface(name,hue)
surface('Brass','daa24c',rough=.32,metal=.62)
surface('Bronze','966435',rough=.42,metal=.5)
surface('Iron','47414a',rough=.49,metal=.55)
surface('Glaze','e9d5ae',rough=.29)
surface('Glass','9dc7db',glow=1.1)
surface('GlassGold','f8d08a',glow=1.15)
surface('Ember','ff6521',glow=2)
surface('Flame','ffbd54',glow=4)

def xyz(x,y,z):
    return (x*.02,-y*.02,z*.02)
def world(x,y,z):
    return xyz(x-640,y-645,z)
cache = {}
def place(name,x,y,z=0,angle=0):
    o=bpy.data.objects.new(name,cache[name])
    scene.collection.objects.link(o)
    o.location=world(x,y,z)
    o.rotation_euler.z=math.radians(-angle)
    if bevels[name]:
        mod=o.modifiers.new('Edge catch','BEVEL')
        mod.width=bevels[name]*.02
        mod.segments=2
        mod.limit_method='ANGLE'
        mod.angle_limit=.65
        mod.harden_normals=True
    return o

bevels={}
@contextmanager
def part(name,x=640,y=645,z=0,bevel=0):
    global vertices, polys, names, coords
    vertices,polys,names,coords=[],[],[],[]
    yield
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],polys)
    slots=list(dict.fromkeys(names))
    for s in slots: mesh.materials.append(materials[s])
    uv=mesh.uv_layers.new()
    for p,mat,tex in zip(mesh.polygons,names,coords):
        p.material_index=slots.index(mat)
        for j,v in zip(p.loop_indices,tex): uv.data[j].uv=v
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    cache[name]=mesh
    bevels[name]=bevel
    place(name,x,y,z)

def solid(points,faces,mat,vertical=False):
    start=len(vertices)
    vertices.extend(xyz(*p) for p in points)
    for ids in faces:
        polys.append([start+i for i in ids])
        names.append(mat)
        pts=[points[i] for i in ids]
        axes=sorted(range(3),key=lambda k:max(v[k] for v in pts)-min(v[k] for v in pts),reverse=True)[:2]
        a,b=sorted(axes)
        if vertical: a,b=b,a
        coords.append([(v[a]/sizes[mat],v[b]/sizes[mat]) for v in pts])
        if mat=='Arms' and a==0 and b==2:
            coords[-1]=[((v[0]+40)/80,v[2]/128) for v in pts]

def prism(bottom,top,m,vertical=False):
    n=len(bottom)
    solid(bottom+top,[list(range(n)),list(range(n,2*n))]+
          [[i,(i+1)%n,(i+1)%n+n,i+n] for i in range(n)],m,vertical)

def box(x,y,z,w,d,h,m,angle=0,tilt=0,vertical=False):
    ca,sa=cos(angle),sin(angle)
    ct,st=cos(tilt),sin(tilt)
    def layer(k):
        pts=[]
        for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            u,v=i*w*.5,j*d*.5
            a=ct*u-st*k
            pts.append((x+ca*a-sa*v,y+sa*a+ca*v,z+st*u+ct*k))
        return pts
    prism(layer(0),layer(h),m,vertical)

def turn(x,y,z,profile,m,n=16,ratio=1):
    rings=[[(x+r*cos(i*tau/n),y+r*ratio*sin(i*tau/n),z+h) for i in range(n)] for h,r in profile]
    last=(len(rings)-1)*n
    solid(sum(rings,[]),[list(range(n)),list(range(last,last+n))]+
        [[j+i,j+(i+1)%n,j+(i+1)%n+n,j+i+n] for j in range(0,last,n) for i in range(n)],m)

def arch(x,y,h,r,thick,depth,m,count=15):
    for i in range(count):
        a,b=pi*i/count+.004,pi*(i+1)/count-.004
        t=thick*(1.23 if 2*i+1==count else 1)
        def edge(v):
            return [(x+u*cos(k),v,h+u*sin(k)) for k,u in [(a,r),(a,r+t),(b,r+t),(b,r)]]
        prism(edge(y-depth/2),edge(y+depth/2),m)

def shade(x,y,w,d,z=0,alpha=.62):
    plan['shadows'].append([x,y,z,w,d,alpha])
def block(x,y,w,d,base=0,h=140):
    plan['blocks'].append([x,y,base,w,d,h])
def lamp(x,y,z,power,reach):
    plan['lights'].append([x,y,z,power,reach])

# Cross hall, private supper platform and service passage.
with part('Flagstones',640,645):
    box(-49.5,109,-12,781,852,12,'Floor')
    box(510,448,-12,338,174,12,'Floor')
    box(623,244,-12,90,242,12,'Floor')
    box(0,586,-12,150,112,12,'Floor')
with part('Dais',640,535,0,.6):
    box(-57,-102.5,0,750,205,26,'Walnut')
    box(-57,-102.5,26,750,205,2,'Oak')
    for h in (2,22):box(-57,0,h,750,3,3,'Oak')
    for x in range(-409,311,30):
        box(x,1,6,26,2,14,'Ebony')
        box(x,2,7,24,2,12,'Oak')
    for i in range(4):
        box(0,6+12*i,0,160,12,28-i*7,'Limestone')
        box(0,12+12*i,26-i*7,160,1,2,'Trim')
block(386,535,348,6)
block(817,535,194,6)
shade(640,565,197,55)
with part('Masonry',640,330,0,.7):
    box(-55,-12,0,784,24,307,'Wall')
    box(-55,-10,307,788,28,10,'Limestone')
    for h in (29,58,248,255):
        box(-55,2,h,780,7,5,'Limestone')
    box(-55,1,32,780,3,26,'Oak')
with part('WestCutaway',200,750,0,.6):
    box(-7,0,0,18,858,42,'Wall')
    box(-7,0,42,21,858,4,'Limestone')
with part('EastCutaway',935,688,0,.6):
    box(0,0,0,44,718,42,'Wall')
    box(0,0,42,46,718,4,'Limestone')
    box(34,0,0,25,718,42,'Wall')
    box(34,0,42,25,718,4,'Limestone')
block(935,688,44,718)
block(969,688,25,718)
with part('SouthParapet',640,1180,0,.5):
    for x,w in [(-255,364),(375,604)]:
        box(x,7,0,w,14,22,'Wall')
        box(x,7,22,w,16,4,'Limestone')
    for x in [-79,79]:
        box(x,5,0,16,24,62,'Wall')
        box(x,5,62,20,28,5,'Limestone')
        turn(x,5,67,[(0,6),(4,8),(12,5),(16,1)],'Bronze')
    box(0,6,0,142,16,1,'Limestone')
block(385,1187,364,14)
block(1015,1187,604,14)

def rug(w,d):
    box(0,0,0,w,d,.48,'Velvet')
    for pad,thickness in [(2,1.2),(6,.5),(10,1.2)]:
        for side in [-1,1]:
            box(0,side*(d/2-pad),.5,w-2*pad,thickness,.18,'Hemp')
            box(side*(w/2-pad),0,.5,thickness,d-2*pad,.18,'Hemp')
    for x in range(-int(w/2)+16,int(w/2)-10,18):
        for side in [-1,1]:
            box(x,(d/2-6)*side,.74,4,4,.12,'Bronze',pi/4)
    for y in range(-int(d/2)+16,int(d/2)-10,18):
        for side in [-1,1]:
            box((w/2-6)*side,y,.74,4,4,.12,'Bronze',pi/4)
with part('Carpet',640,438,28):rug(512,176)
with part('Runner',640,881):rug(105,588)


# Reusable masonry and carved oak furnishings; repeated pieces share mesh data.
with part('Pier',222,343,28,.48):
    for z,r,h in [(0,20,8),(8,17,11),(19,14,4),(23,12,182),(205,14,6),(211,17,9),(220,20,5)]:
        turn(0,0,z,[(0,r),(h,r)],'Limestone',8)
    for z in [21,78,198,215]:
        turn(0,0,z,[(0,13),(1,14),(3,14),(4,13)],'Bronze',8)
for x in [371,524,756,889]:place('Pier',x,343,28)
for x in [222,371,524,756,889]:
    shade(x,356,76,56,28)
    block(x,342,32,35)
with part('LionStandard',446,342,87):
    box(0,0,0,80,2,128,'Arms')
    box(0,0,128,96,4,3,'Brass')
    for x in range(-38,40,4):box(x,0,-6,1.6,1,6,'Hemp')
    for x in [-40,40]:
        box(x,1,0,1,1,128,'Bronze')
        turn(x*1.2,0,126,[(0,1),(4,4),(8,1)],'Brass')
place('LionStandard',819,342,87)
with part('Lancet',640,337,83,.28):
    # Pointed leaded glass with a tracery wheel over the centre bay.
    for x in [-30,0,30]:
        h=113 if x==0 else 94
        box(x,0,0,28,10,h,'Iron')
        box(x,6,0,23,2,h,'Glass')
        for i in range(10):
            a,b=i*pi/10,(i+1)*pi/10
            def tri(y):return [(x,y,h-.2),(x+12*cos(a),y,h+14*sin(a)),(x+12*cos(b),y,h+14*sin(b))]
            prism(tri(5),tri(7),'Glass')
        arch(x,7,h,12,3,5,'Trim',9)
        for off in [-13,13]:box(x+off,8,0,3,5,h,'Limestone')
        box(x,8,0,1,1,h+11,'Bronze')
        for z in range(8,h-6,16):
            for side in [-1,1]:
                box(x+side*5.5,8,z,.95,1,19,'Iron',tilt=side*.6)
                box(x-side*5.5,8,z,.95,1,19,'Iron',tilt=side*.6)
            box(x,8,z,22,.9,1,'Bronze')
            box(x,9,z-3,4,1,4,'GlassGold',tilt=pi/4)
    box(0,4,-6,112,20,7,'Limestone')
    arch(0,3,95,48,6,12,'Limestone',19)
    for x in [-51,51]:box(x,4,0,6,14,95,'Limestone')

with part('Hearth',295,357,28,.7):
    box(0,-13,0,105,46,92,'Mortar')
    box(0,-15,89,75,35,186,'Wall')
    box(0,11,0,80,3,56,'Inset')
    for side in [-1,1]:
        for j in range(3):box(side*44,17,j*15,18,19,14.8,'Limestone')
    arch(0,17,42,35,16,19,'Limestone')
    for h,w in [(88,112),(95,120)]:box(0,0,h,w,60,7,'Oak')
    box(0,18,0,117,54,5,'Limestone')
    for i in [-1,0,1]:
        box(0,20,6+(i+1)*4,57,9,6,'Ebony',angle=i*.24)
    for i in range(-2,3):
        turn(i*10,19,15,[(0,7),(12,5),(21-abs(i)*4,.5)],'Ember',6)
    for i in range(-3,4):box(i*9,32,6,2,2,14,'Iron')
    box(0,32,17,65,2,2,'Iron')
block(295,359,117,78)
lamp(295,400,63,3.5,173)

def turned_leg(x,y,h,r):
    turn(x,y,0,[(0,r),(3,r),(5,r*.72),(h*.54,r*.58),(h*.65,r),(h*.7,r),
          (h*.77,r*.65),(h*.88,r),(h,r)],'Walnut',8)
    turn(x,y,h*.65,[(0,r+.1),(1,r+.1)],'Bronze',8)

def table(w,d,h):
    for side in [-1,1]:
        for a in ([-1,0,1] if w>300 else [-1,1]):
            turned_leg(a*(w/2-10),side*(d/2-9),h-4,5.6)
        box(0,side*(d/2-8),h-16,w-12,5,12,'Walnut')
        box(0,side*(d/2-5),h-9,w-14,1,1.6,'Bronze')
        box(side*(w/2-9),0,8,6,d-15,5,'Oak')
    box(0,0,10,w-17,6,5,'Oak')
    box(0,0,h-6,w,d,6,'Oak')
    for side in [-1,1]:
        box(0,side*(d/2-2),h,w-4,1,.25,'Bronze')
        box(side*(w/2-2),0,h,1,d-4,.25,'Bronze')
    box(0,0,h,w-4,19,.45,'Brocade')
    for side in [-1,1]:box(0,side*9.5,h+.1,w-4,1,.5,'Hemp')
    for x in range(-int(w/2)+12,int(w/2),22):
        box(x,0,h+.6,6,6,.3,'Brass',pi/4)
        box(x,0,h+.9,4,4,.2,'Navy',pi/4)
def dinner(x,y,side=0):
    turn(x,y,0,[(0,9),(1,11),(3,13),(4,13),(4,11),(2,9)],'Glaze')
    for i in range(24):
        a=i*tau/24
        box(x+12*cos(a),y+12*sin(a),4,.8,3.2,.3,'Bronze',a)
    u,v=(x-side*8,y+side*20) if side else (x+19,y)
    turn(u,v,0,[(0,4),(1,4),(2,2),(6,1.5),(7,4),(13,5),(14,5)],'Bronze')
    turn(u,v,14,[(0,5.2),(.8,5.2)],'Brass')
    turn(u,v,14.8,[(0,4.3),(.1,4.3)],'Leather')
    if side:
        box(x,y-side*19,.5,18,1.5,1,'Brass')
        turn(x-side*8,y-side*19,.5,[(0,2),(1,2.5)],'Brass',10,1.4)
    else:
        box(x-19,y,.5,1.4,18,1,'Brass')
        turn(x-19,y-8,.5,[(0,2),(1,2.5)],'Brass',10,1.4)

with part('HighTable',640,432,29,.48):table(354,64,42)
block(640,432,354,64)
shade(640,445,420,132,29)
with part('HighService',640,432,71):
    for x in [-34,34]:dinner(x,-17)
with part('Chair',640,384,29,.45):
    for side in [-1,1]:
        for y in [-14,14]:turned_leg(side*16,y,24,3)
        turn(side*16,-14,24,[(0,3),(52,3),(54,4),(59,1)],'Walnut',8)
        turn(side*16,-14,82,[(0,1),(3,4),(8,1)],'Brass',8)
    box(0,0,22,38,35,6,'Walnut')
    box(0,0,28,34,32,3,'Leather')
    box(0,-15,24,29,4,55,'Oak')
    box(0,-12,36,24,3,39,'Leather')
    box(0,-9,51,9,2,9,'Brass',tilt=pi/4)
    box(0,-14,77,36,8,4,'Bronze')
block(640,384,38,35)
with part('Refectory',498,837,0,.45):table(240,100,41)
bpy.context.scene.objects['Refectory'].rotation_euler.z=-pi/2
place('Refectory',782,837,angle=90)
with part('Bench',429,770,0,.42):
    for y in [-40,40]:
        for x in [-6,6]:turned_leg(x,y,21,3)
        box(0,y,6,13,3,4,'Oak')
    box(0,0,7,4,86,3,'Walnut')
    box(0,0,20,20,97,4,'Oak',vertical=True)
    for y in [-43,43]:box(0,y,24,20,2,.35,'Bronze')
with part('Supper',498,837,41):
    for a in [-1,1]:
        for b in [-65,39]:dinner(a*30,b,a)
place('Supper',782,837,41)
for x in [498,782]:
    block(x,837,100,240)
    shade(x,845,163,330)
    for bx in [x-69,x+69]:
        for by in [770,890]:
            if (bx,by)!=(429,770):place('Bench',bx,by)
            block(bx,by,20,97)
            shade(bx,by,37,135)

with part('Tray',782,931,42,.18):
    box(0,0,0,56,32,2,'Walnut')
    for i in [-1,1]:
        box(0,i*15,2,56,2,2,'Bronze')
        box(i*27,0,2,2,30,2,'Bronze')
    turn(11,0,2,[(0,6),(5,10),(9,11)],'Glaze')
    turn(11,0,11,[(0,9),(.15,9)],'Soup')
    for i in range(5):box(11+5*cos(i*5),4*sin(i*5),11.2,2,2,.5,'Sage',i)
    turn(-12,0,2,[(0,9),(4,11),(8,8),(10,4)],'Loaf',16,.75)
    for i in [-1,0,1]:box(-12+i*5,0,11-abs(i),1.5,8,1,'Crumb',.4)

with part('Candlestick',506,432,72):
    turn(0,0,0,[(0,8),(2,8),(4,6),(6,3),(15,2),(18,4),(20,2),(26,2),(29,7),(31,7)],'Brass')
    turn(0,0,31,[(0,3.1),(14,3.1)],'Wax')
    turn(0,0,45,[(0,1),(3,2),(9,.1)],'Flame',8)
for x,y,z in [(506,432,72),(774,432,72),(498,742,42),(782,742,42),(255,357,130),(335,357,130)]:
    if x!=506:place('Candlestick',x,y,z)
    lamp(x,y,z+49,1.25,119)


# Service annex and the east stair use the same door head and landing.
with part('Laundry',1099,1006,0,.6):
    box(0,-214.5,0,239,429,129,'Wall')
    box(0,-214.5,129,239,429,7,'Limestone')
    box(0,-214.5,136,230,420,1,'Ebony')
    for i in range(16):
        box(0,-410+i*26,137,227,25,2,'Wall')
    for x in [-106,0,106]:
        box(x,-214,139,7,418,3,'Oak',vertical=True)
    for x in [-112,109]:
        box(x,4,0,14,14,131,'Limestone')
    box(0,6,116,239,14,7,'Oak')
    box(0,3,0,239,7,9,'Limestone')
block(1099,792,239,429)
shade(1099,1007,278,55)
with part('ServiceDoor',1036,1011,0,.42):
    box(0,0,0,69,6,93,'Inset')
    for i in range(-4,5):
        box(i*7,3,0,6.85,4,90,'Oak',vertical=True)
    for x in [-36,36]:box(x,2,0,8,13,96,'Limestone')
    box(0,2,96,87,15,9,'Limestone')
    for z in [12,75]:
        box(0,6,z,62,2,4,'Iron')
        for x in [-27,-12,12,27]:box(x,7,z+1,2,2,2,'Bronze')
    box(22,6,36,6,3,12,'Iron')
    turn(22,10,40,[(0,1),(3,3),(6,1)],'Brass')
place('ServiceDoor',1263,722,60)
# Deep reveals and a recessed transom above the stair door.
with part('LandingLantern',1263,723,165,.22):
    arch(0,4,0,31,8,11,'Limestone',15)
    for i in range(-3,4):
        h=math.sqrt(30**2-(i*8)**2)
        box(i*8,2,0,7.8,3,h,'Walnut',vertical=True)
        box(i*8,4,0,1,2,h,'Bronze')
    box(0,10,22,4,24,4,'Iron')
    turn(0,21,13,[(0,1.5),(10,1.5)],'Bronze')
    turn(0,21,-9,[(0,3),(3,8),(5,8),(6,6)],'Brass',8)
    turn(0,21,-3,[(0,5),(11,6)],'GlassGold',8)
    turn(0,21,8,[(0,8),(1,8),(6,2)],'Bronze',8)
    for i in range(4):
        a=i*pi/2+pi/4
        box(5*cos(a),21+5*sin(a),-4,1,1,13,'Iron')
with part('EastStair',1263,1006,0,.32):
    box(0,-264,0,88,60,60,'Limestone')
    box(0,-298,0,88,18,211,'Wall')
    for i in range(13):
        h=4.6*(i+1)
        box(0,-9-i*18,0,88,18,h,'Limestone')
        box(0,-i*18,h-1.5,88,2,1.5,'Trim')
        box(48,-9-i*18,0,10,18,h+22,'Wall')
        box(48,-9-i*18,h+22,12,18,3,'Limestone')
    box(48,-268,0,12,68,90,'Wall')
    for i in [0,6,12]:
        turn(48,-9-i*18,4.6*(i+1),[(0,8),(30,8),(32,10),(36,10)],'Limestone',8)
        turn(48,-9-i*18,4.6*(i+1)+36,[(0,4),(6,6),(12,1)],'Brass')
block(1314,860,11,292)
block(1263,719,90,20)
lamp(1263,756,166,1.65,155)
with part('OakHandrail',1263,1006,0,.18):
    for i in range(1,12):
        if i!=6:
            turn(48,-9-i*18,4.6*(i+1)+24,[(0,3),(2,3),(4,1.6),(9,2),(11,3)],'Bronze',8)
    for x in [48,-42]:
        for z,w,h,m in [(37,6,4,'Walnut'),(41,4,1,'Brass')]:
            def rail_end(i):
                y=-9-i*18
                base=z+4.6*i
                return [(x+u,y,base+v) for u,v in [(-w/2,0),(w/2,0),(w/2,h),(-w/2,h)]]
            prism(rail_end(0),rail_end(12),m)
    for i in [0,3,6,9,12]:
        box(-44,-9-i*18,32+i*4.6,10,4,6,'Bronze')
with part('LinenCabinet',1147,1030,0,.54):
    box(0,0,0,81,31,49,'Oak')
    for x in [-20,20]:
        box(x,16,6,36,3,38,'Walnut')
        box(x,18,9,31,2,32,'Oak',vertical=True)
        box(x,20,30,5,3,3,'Brass')
    box(0,0,49,84,34,4,'Walnut')
    for i in range(3):box(-17,1,53+i*3,30,22,3,'Glaze' if i%2==0 else 'Hemp')
block(1147,1030,82,34)
place('Candlestick',1170,1030,53)
lamp(1170,1030,102,2.2,174)
with part('Sideboard',247,837,0,.5):
    box(0,0,0,49,161,52,'Walnut')
    box(0,0,52,55,168,5,'Oak',vertical=True)
    for i in [-1,0,1]:
        box(25,i*51,5,3,47,42,'Oak')
        box(27,i*51,10,2,38,31,'Ebony')
        box(29,i*51,12,2,34,27,'Walnut')
        turn(-6,i*43,57,[(0,7),(7,12),(18,10),(22,5),(27,5),(29,7)],'Bronze')
        turn(-6,i*43,86,[(0,5),(.3,5)],'Inset')
        for j in range(4):
            turn(14,i*43,57+j*1.6,[(0,7),(1.2,9),(1.6,9)],'Glaze')
block(247,837,55,168)
shade(253,837,103,225)
with part('Roses',413,494,29):
    turn(0,0,0,[(0,10),(3,13),(6,8),(18,16),(24,14),(28,16)],'Bronze')
    turn(0,0,28,[(0,14),(1,14)],'Ebony')
    for i in range(24):
        a=i*2.4
        x,y=13*cos(a),13*sin(a)
        turn(x,y,25+i%4,[(0,1),(6,7),(13,1)],'Sage' if i%3==0 else 'Leaf',5)
        if i%2:turn(x*.83,y*.83,33+i%7,[(0,1),(4,5),(7,3)],'Rose',7)
place('Roses',867,494,29)
for x in [413,867]:
    block(x,494,31,31)
    shade(x,494,55,50,29)

# Side elevation. Keep each bay a separate object for the cutaway camera.
with part('WestGallery',193,321,46,.38):
    bottom=0
    for centre in (126,363,618):
        edge=centre-56
        box(0,(bottom+edge)/2,0,18,edge-bottom,253,'Wall')
        box(0,centre,0,18,112,36,'Wall')
        box(0,centre,180,18,112,73,'Wall')
        box(1,centre,32,23,122,5,'Limestone')
        box(1,centre,179,23,122,6,'Limestone')
        bottom=centre+56
    box(0,(bottom+858)/2,0,18,858-bottom,253,'Wall')
    for z,w,h in [(203,22,5),(246,22,7),(253,26,8)]:
        box(0,429,z,w,858,h,'Limestone')
    for y in [18,244,491,766,844]:
        box(8,y,0,20,24,252,'Wall')
        for z in [0,38,194,242]:
            box(8,y,z,24,30,9,'Limestone')
with part('WestLight',193,447,83,.2):
    for y in [-27,27]:
        box(0,y,0,3,52,143,'Glass')
        for z in [40,103]:
            box(2,y,z,6,53,4,'Bronze')
        for k in [-1,1]:
            box(2,y+k*10,0,3,1.2,143,'Iron')
    for y in [-53,0,53]:
        box(2,y,0,17,6,143,'Limestone')
    for z in [0,138]:
        box(2,0,z,18,110,5,'Trim')
for y in (684,939):place('WestLight',193,y,83)

with part('EastWainscot',935,688,46,.34):
    box(12,0,0,68,718,3,'Oak',vertical=True)
    for x in [-19,43]:
        box(x,0,3,3,718,1,'Bronze')
    for i in range(9):
        y=-352+i*88
        box(12,y,3,69,4,2,'Walnut')
        for x in [-15,39]:
            turn(x,y,5,[(0,1.7),(1,1)],'Brass',8)
    for y in [-335,-131,73,277]:
        turn(10,y,3,[(0,13),(4,13),(7,9),(38,9),(41,12),(47,12)],'Limestone',8)
        turn(10,y,50,[(0,6),(4,8),(11,5),(16,1)],'Bronze',8)

# Save a self-contained editable file, plus the game mesh and its contact data.
for img in bpy.data.images:
    if img.source=='FILE':img.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/'CastleHall.blend'))
bpy.ops.export_scene.gltf(filepath=str(OUT/'CastleHall.glb'),export_format='GLB',
                         export_apply=True,export_yup=True,export_animations=False)
(OUT/'plan.json').write_text(json.dumps(plan,indent=1),encoding='utf-8')
print('BUILT CASTLE HALL',len(scene.objects),'objects',len(cache),'mesh designs')

