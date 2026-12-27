"""Original architectural diagrams from shared 3D geometry.
No generated/reference image is modified. These are design diagrams, not pixel-game artwork.
"""
import json, math, argparse
import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
ROOT=Path(__file__).resolve().parent
parser=argparse.ArgumentParser(description="Render architectural design diagrams; no game scene changes.")
parser.add_argument("--revision",type=int,choices=[2,3,4],default=2)
REV=parser.parse_args().revision
SPEC=json.loads((ROOT/("城堡空间参数_v%s.json" % REV)).read_text(encoding="utf-8"))
FACES=[]
INK="#344548"; PAPER="#f1ede3"
FONT="C:/Windows/Fonts/msyh.ttc"

def face(points,color,normal,group):
    FACES.append((points,color,normal,group))
def box(x,z,w,dep,h,color,group="building",bottom=0):
    a,b=x+w,z+dep
    face([(x,h,z),(a,h,z),(a,h,b),(x,h,b)],color,(0,1,0),group)
    face([(x,bottom,b),(a,bottom,b),(a,h,b),(x,h,b)],color,(0,0,1),group)
    face([(a,bottom,z),(a,bottom,b),(a,h,b),(a,h,z)],color,(1,0,0),group)
    face([(x,bottom,z),(a,bottom,z),(a,h,z),(x,h,z)],color,(0,0,-1),group)
    face([(x,bottom,z),(x,bottom,b),(x,h,b),(x,h,z)],color,(-1,0,0),group)
def plane(x,z,w,dep,y,color,group="ground"):
    face([(x,y,z),(x+w,y,z),(x+w,y,z+dep),(x,y,z+dep)],color,(0,1,0),group)
def roof(x,z,w,dep,eaves,ridge,group="building"):
    mid=z+dep/2
    face([(x,eaves,z+dep),(x+w,eaves,z+dep),(x+w,ridge,mid),(x,ridge,mid)],"#596975",(0,dep/2,ridge-eaves),group)
    face([(x,eaves,z),(x+w,eaves,z),(x+w,ridge,mid),(x,ridge,mid)],"#596975",(0,dep/2,eaves-ridge),group)
    face([(x,eaves,z),(x,eaves,z+dep),(x,ridge,mid)],"#9a9d97",(-1,0,0),group)
    face([(x+w,eaves,z),(x+w,eaves,z+dep),(x+w,ridge,mid)],"#9a9d97",(1,0,0),group)
def cylinder(x,z,r,h,color,group="defense",base=0):
    n=12
    top=[]
    for i in range(n):
        a,b=2*math.pi*i/n,2*math.pi*(i+1)/n
        p=(x+r*math.cos(a),h,z+r*math.sin(a))
        q=(x+r*math.cos(b),h,z+r*math.sin(b))
        face([(p[0],base,p[2]),(q[0],base,q[2]),q,p],color,(math.cos((a+b)/2),0,math.sin((a+b)/2)),group)
        top.append(p)
    face(top,color,(0,1,0),group)
def cone(x,z,r,base,peak,color,group="defense"):
    for i in range(12):
        a,b=2*math.pi*i/12,2*math.pi*(i+1)/12
        face([(x+r*math.cos(a),base,z+r*math.sin(a)),(x+r*math.cos(b),base,z+r*math.sin(b)),(x,peak,z)],color,(math.cos((a+b)/2),r/(peak-base),math.sin((a+b)/2)),group)
def window(x,z,y,w=1.35,h=1.85,axis="south",group="building"):
    if axis=="south":
        face([(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)],"#465a61",(0,0,1),group)
        box(x+w*.47,z-.04,.09,.09,y+h,"#c0bba6",group,bottom=y)
        box(x,z-.04,w,.09,y+h*.55,"#b9b6a5",group,bottom=y+h*.51)
    elif axis=="east":
        face([(x,y,z),(x,y,z+w),(x,y+h,z+w),(x,y+h,z)],"#465a61",(1,0,0),group)
    elif axis=="north":
        face([(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)],"#465a61",(0,0,-1),group)
    else:
        face([(x,y,z),(x,y,z+w),(x,y+h,z+w),(x,y+h,z)],"#465a61",(-1,0,0),group)
def tree(x,z,h=7):
    cylinder(x,z,.34,h*.6,"#6c6553","garden")
    cone(x,z,2.1,h*.28,h*.85,"#74836d","garden")
    cone(x,z,1.55,h*.5,h,"#7a8b71","garden")
def build():
    plane(-7,-7,86,77,0,"#acb59d")
    plane(-7,77,86,21,0,"#acb59d")
    plane(3,3,66,62,.025,"#cec6b0")
    plane(-3,70,78,7,-2,"#706f63")
    face([(-3,-2,70),(75,-2,70),(75,0,70),(-3,0,70)],"#89887b",(0,0,1),"ground")
    face([(-3,-2,77),(75,-2,77),(75,0,77),(-3,0,77)],"#89887b",(0,0,-1),"ground")
    plane(*SPEC["main_path"],.06,"#b4aa8c")
    plane(19,37,39,4,.07,"#b4aa8c")
    plane(20,19,3,8,.07,"#b4aa8c"); plane(21,24,15,3,.07,"#b4aa8c")
    face([(33,.06,80),(39,.06,80),(39,.06,84),(61,.06,95),(59,.06,99),(33,.06,87)],"#b4aa8c",(0,1,0),"ground")
    # Three full storeys; windows and floor bands use exactly the same elevations in every view.
    m=SPEC["manor"]; x,z,w,dep=m["rect"]
    box(x,z,w,dep,m["eaves"],"#aaa99d","manor")
    for level in range(3):
        for wx in [26,30.6,35.2,39.8,44.4,49]:
            window(wx,5.985,1.35+level*4.5,axis="north",group="manor")
        for wx in [26,30.6,35.2,39.8,44.4,49]:
            if level==0 and wx in [35.2,39.8]: continue
            window(wx,20.015,1.35+level*4.5,group="manor")
        for zz in [8.5,12.7,16.8]:
            if level>0: window(52.015,zz,1.35+level*4.5,axis="east",group="manor")
        window(23.985,12.7,1.35+level*4.5,axis="west",group="manor")
    face([(52.02,0,12),(52.02,0,13.4),(52.02,3.2,13.4),(52.02,3.2,12)],"#665a49",(1,0,0),"manor")
    for y in [4.5,9,13.5]:
        box(23.9,5.9,28.2,14.2,y+.14,"#c5c1b2","manor",bottom=y)
    box(33.1,19.9,5.8,.22,3.6,"#665a49","manor")
    for xx in [35.94,36.05]: box(xx,20.12,.05,.06,3.5,"#b6ac8e","manor",bottom=.2)
    roof(23.55,5.55,28.9,14.9,13.65,20,"manor")
    for xx in [27,35.2,43.4]:
        box(xx,17.8,2.6,1.7,17.45,"#a6a697","manor",bottom=15.45)
        roof(xx-.15,17.65,2.9,2,17.45,18.6,"manor")
        window(xx+.75,19.515,15.9,w=1.05,h=1.15,group="manor")
    for xx in [25,49]:
        box(xx,10,1.2,1.2,21.1,"#95978f","manor",bottom=18.4)
    # Low service wing and barracks.
    for k,group in [("service","service"),("barracks","barracks")]:
        a=SPEC[k]; xx,zz,ww,dd=a["rect"]
        box(xx,zz,ww,dd,a["eaves"],"#b0a994",group)
        roof(xx-.3,zz-.3,ww+.6,dd+.6,a["eaves"],a["ridge"],group)
    for wx in [54.3,60.7]: window(wx,22.015,1.25,w=1.3,h=1.4,group="service")
    box(63,10,1.2,1.3,7.3,"#8e8c7c","service",bottom=4.2)
    # Barracks east door is visible from the arrival route.
    face([(20.02,.02,36),(20.02,.02,39),(20.02,2.9,39),(20.02,2.9,36)],"#665a49",(1,0,0),"barracks")
    for zz in [32.3,42.5]: window(20.02,zz,1.4,w=1.4,h=1.2,axis="east",group="barracks")
    # Garden plots and trees use abstract volumes, not final tree sprites.
    plane(*SPEC["garden"],.07,"#a4b18c","garden")
    for xx in [9,14]:
        for zz in [8,15]: box(xx,zz,3.4,3.1,.28,"#928d72","garden")
    for xx,zz in [(8,8),(16.8,9),(9,20),(20.8,10)]: tree(xx,zz,14 if xx==20.8 else 7)
    plane(*SPEC["laundry_yard"],.08,"#c3baa3","service")
    for zz in [28,40]:
        for xx in [55,65.5]: box(xx,zz,.22,.22,2.6,"#8b8065","service")
    box(55,28,10.6,.1,2.45,"#b7b7a4","service",bottom=2.35)
    for xx in [56,59,62]: box(xx,28.04,1.7,.04,2.35,"#dad6c4","service",bottom=.9)
    for xx,zz in [(57,24),(60,24),(11,49),(15,49)]:
        cylinder(xx,zz,.55,1.2,"#938064","props")
    # Continuous enclosure and wall walks.
    for xx,zz,ww,dd in [(0,0,72,3),(0,0,3,68),(69,0,3,68),(0,65,28.6,3),(43.4,65,28.6,3)]:
        box(xx,zz,ww,dd,5.2,"#939991","defense")
    for xx in range(5,69,4):
        for zz in [0,67.2]:
            if zz>0 and 27<xx<45: continue
            box(xx,zz,2,.8,6.4,"#9ea397","defense",bottom=5.2)
    for zz in range(7,64,4):
        for xx in [0,71.2]: box(xx,zz,.8,2,6.4,"#9ea397","defense",bottom=5.2)
    for xx,zz in SPEC["corner_towers"]:
        cylinder(xx,zz,3,8.6,"#9da396")
        cone(xx,zz,3.5,8.6,13,"#5c6f7a")
        box(xx,zz,.12,.12,15,"#857e64","defense",bottom=12.8)
        face([(xx,14.8,zz),(xx+2,14.6,zz),(xx+2,13.7,zz),(xx,13.8,zz)],"#436a89",(0,0,1),"defense")
    for xx,zz in SPEC["gate"]["tower_centers"]:
        cylinder(xx,zz,2.2,8.5,"#9ea293")
        cone(xx,zz,2.6,8.5,12.8,"#5c6f7a")
        window(xx-.5,zz+2.21,5.2,w=1,h=1.4,group="defense")
    box(33,61,6,5,6.65,"#9ea293","defense",bottom=5.4)
    for xx in [33,35.5,38]: box(xx,65.3,1,.7,7.6,"#9ea293","defense",bottom=6.65)
    for xx in [33.4,34.4,35.4,36.4,37.4,38.4]:
        box(xx,61,.14,.2,5.2,"#615e52","defense",bottom=3.4)
    box(33,68,6,12,.2,"#9e805b","defense",bottom=-.1)
    for zz in range(68,80): box(33,zz,6,.05,.22,"#74664e","defense",bottom=.2)
    # Schematic stair up to east wall walk.
    for i in range(16):
        box(66.8,48-i*.45,2,.45,(i+1)*5.2/16,"#a2a494","defense")
build()

def camera(yaw,elevation):
    a,e=math.radians(yaw),math.radians(elevation)
    return ((math.cos(a),0,-math.sin(a)),
            (math.sin(a)*math.sin(e),-math.cos(e),math.cos(a)*math.sin(e)),
            (math.sin(a)*math.cos(e),math.sin(e),math.cos(a)*math.cos(e)))
def dot(a,b): return sum(x*y for x,y in zip(a,b))
def render(draw,boxarea,yaw,elevation,omit=(),outline=True):
    u,v,toward=camera(yaw,elevation)
    visible=[]
    for pts,color,n,group in FACES:
        if group in omit or dot(n,toward)<.00001: continue
        projected=[(dot(p,u),dot(p,v)) for p in pts]
        depth=sum(dot(p,toward) for p in pts)/len(pts)
        visible.append((depth,pts,projected,color,n,group))
    minx=min(p[0] for f in visible for p in f[2]); maxx=max(p[0] for f in visible for p in f[2])
    miny=min(p[1] for f in visible for p in f[2]); maxy=max(p[1] for f in visible for p in f[2])
    x0,y0,x1,y1=boxarea
    scale=min((x1-x0)/(maxx-minx),(y1-y0)/(maxy-miny))
    ox=x0+(x1-x0-(maxx-minx)*scale)/2-minx*scale
    oy=y0+(y1-y0-(maxy-miny)*scale)/2-miny*scale
    def project(p): return (ox+dot(p,u)*scale,oy+dot(p,v)*scale)
    # Orthographic depth buffer: large ground planes must never paint over buildings.
    image=draw._image
    pixels=np.array(image)
    depth_buffer=np.full((image.height,image.width),-np.inf,dtype=np.float32)
    edges=[]
    for _,pts,pr,color,n,group in visible:
        nn=math.sqrt(dot(n,n)); light=dot(n,(-.35,.85,.38))/nn
        shade=.83+.16*max(-.4,light)
        rgb=tuple(max(0,min(255,round(int(color[i:i+2],16)*shade))) for i in (1,3,5))
        xy=[(ox+x*scale,oy+y*scale) for x,y in pr]
        depths=[dot(p,toward) for p in pts]
        for k in range(1,len(xy)-1):
            ids=[0,k,k+1]
            tri=[xy[j] for j in ids]; zz=[depths[j] for j in ids]
            left=max(0,math.floor(min(p[0] for p in tri)))
            right=min(image.width-1,math.ceil(max(p[0] for p in tri)))
            top=max(0,math.floor(min(p[1] for p in tri)))
            bottom=min(image.height-1,math.ceil(max(p[1] for p in tri)))
            if right<left or bottom<top: continue
            (ax,ay),(bx,by),(cx,cy)=tri
            den=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
            if abs(den)<1e-7: continue
            xx,yy=np.meshgrid(np.arange(left,right+1)+.5,np.arange(top,bottom+1)+.5)
            u0=((by-cy)*(xx-cx)+(cx-bx)*(yy-cy))/den
            u1=((cy-ay)*(xx-cx)+(ax-cx)*(yy-cy))/den
            u2=1-u0-u1
            depth=u0*zz[0]+u1*zz[1]+u2*zz[2]
            region=depth_buffer[top:bottom+1,left:right+1]
            mask=(u0>=-1e-6)&(u1>=-1e-6)&(u2>=-1e-6)&(depth>=region)
            region[mask]=depth[mask]
            pixels[top:bottom+1,left:right+1][mask]=rgb
        if outline:
            for k in range(len(xy)): edges.append((xy[k],xy[(k+1)%len(xy)],depths[k],depths[(k+1)%len(xy)]))
    for a,b,za,zb in edges:
        count=max(2,int(max(abs(b[0]-a[0]),abs(b[1]-a[1])))+1)
        t=np.linspace(0,1,count)
        ex=np.rint(a[0]+t*(b[0]-a[0])).astype(int)
        ey=np.rint(a[1]+t*(b[1]-a[1])).astype(int)
        ez=za+t*(zb-za)
        valid=(ex>=0)&(ex<image.width)&(ey>=0)&(ey<image.height)
        ex,ey,ez=ex[valid],ey[valid],ez[valid]
        valid=ez>=depth_buffer[ey,ex]-.12
        pixels[ey[valid],ex[valid]]=(89,100,95)
    image.paste(Image.fromarray(pixels))
    return project,scale
def tx(d,at,s,size=25,color=INK):
    d.text(at,s,font=ImageFont.truetype(FONT,size),fill=color,spacing=12)
def canvas(title,subtitle,size):
    im=Image.new("RGB",size,PAPER); d=ImageDraw.Draw(im)
    d.rectangle((24,24,size[0]-25,size[1]-25),outline="#a3aa9b",width=2)
    tx(d,(58,42),title,40); tx(d,(60,104),subtitle,21)
    return im,d
im,d=canvas("普里森堡 · 详细鸟瞰体块稿 v%s" % REV,"共用空间参数的正交体块投影 / 建筑细部与邻接关系研究，非正式像素素材",(2200,1700))
proj,scale=render(d,(90,160,1780,1525),18,48)
for p,title in [((38,21,13),"三层主楼＋阁楼"),((65,5,19),"勤务侧翼"),((17,4,45),"佣兵宿舍"),((12,.3,18),"花园"),((35,.3,50),"外庭院"),((36,1,80),"吊桥 / 入口干沟")]:
    x,y=proj(p); tx(d,(x+12,y-20),title,22)
d.line((1812,170,1812,1510),fill="#b8bdaf",width=2)
tx(d,(1850,194),"结构细化",28)
for y,s in [(260,"三层窗线 / 阁楼老虎窗"),(310,"石砌烟囱 / 东西向屋脊"),(360,"城墙步道 / 内侧上墙梯"),(410,"门房 / 闸槽 / 桥面木板"),(460,"厨房烟囱 / 晾洗小院"),(510,"宿舍东向门 / 园侧小路")]: tx(d,(1844,y),s,19)
if REV>=3:
    tx(d,(1844,560),"二楼走廊尽头：藏书室",19)
    tx(d,(1844,596),"室内已细化，外轮廓不变",19)
tx(d,(1844,650),"阅读方式",26)
tx(d,(1844,704),"北在图上方。\n西为宿舍、花园；\n东为勤务侧翼。\n主楼南门对着外庭院。\n树木为抽象体积占位。",19)
tx(d,(1844,1020),"设计边界",26)
tx(d,(1844,1074),"原文未定水壕，暂按干沟。\n精确尺寸、塔数与屋顶\n均是本稿设计补充。\n这不是可玩场景截图。",19)
tx(d,(65,1585),"门楼 → 外庭院 → 大厅；侧路连接宿舍、花园和勤务区。外墙没有为显示院内而删除。",23)
tx(d,(65,1628),"所有体块、顶视与立面来自同一参数文件；单位为设计格，不作真实城堡测绘使用。",20)
im.save(ROOT/("普里森堡_详细鸟瞰体块稿_v%s.png" % REV))
# Orthographic three-view board, all geometry shared. Omitted foreground defenses are explicit.
im,d=canvas("普里森堡 · 平面与立面三视图 v%s" % REV,"A 顶视总平面 / B 南向正立面 / C 东向侧立面 · 同一建筑参数，各栏独立缩尺",(2400,1700))
d.line((1175,165,1175,1595),fill="#b8bdaf",width=2)
tx(d,(70,176),"A  顶视总平面（屋顶投影）",28)
pt,ps=render(d,(80,230,1100,1510),0,90)
for p,title in [((25,21,7),"06 主楼"),((52,10,20),"07 勤务"),((6,5,37),"05 宿舍"),((5,0,18),"08 花园"),((30,0,47),"04 外庭院"),((26,7,63),"03 门楼"),((40,0,75),"02 吊桥")]:
    x,y=pt(p);tx(d,(x,y),title,20)
tx(d,(90,1540),"围合72×68格 · 主楼28×14格 · 南向门洞6格",22)
tx(d,(1230,176),"B  南向总立面",28)
tx(d,(1230,220),"前景围墙、门楼与树木剖隐，以显示三层窗线；不是游戏透视效果",18)
# Ground omitted in elevations to make baseline and height comparison unambiguous.
pe,se=render(d,(1230,275,2295,775),0,0,omit=("ground","defense","garden","props"))
for y,s in [(0,"地坪"),(4.5,"二楼"),(9,"三楼"),(13.5,"阁楼"),(20,"屋脊")]:
    q=pe((72,y,20)); tx(d,(2300,q[1]-13),s,16)
tx(d,(1240,804),"主楼檐口13.5格 / 屋脊20格；附翼低于主楼，主入口位于地坪层",19)
d.line((1210,860,2335,860),fill="#b8bdaf",width=2)
tx(d,(1230,899),"C  东向总立面",28)
tx(d,(1230,945),"外墙、门楼、树木与东侧勤务附翼剖隐，主楼高低关系来自同一体块",18)
pr,sr=render(d,(1230,1000,2295,1500),90,0,omit=("ground","defense","garden","service","props"))
tx(d,(1230,1540),"南 ← 视图水平方向 → 北；正投影，不用透视缩短掩盖进深差异",19)
tx(d,(60,1625),"全部尺寸是游戏空间设计试值；A为屋顶/占地关系，不等于一楼室内平面。",20)
im.save(ROOT/("普里森堡_平面立面三视图_v%s.png" % REV))
print("RENDERED:",len(FACES),"shared model faces; detailed bird and three-view boards")

# Interior plans are additional design proposals, all constrained to the same 28x14 manor footprint.
im,d=canvas("普里森堡 · 主楼三层平面研究 v%s" % REV,"统一28×14格外轮廓 / 同一楼梯位置 / 上北下南 · 房间隔断与家具为设计补充",(2320,1140))
for col,fl in enumerate(SPEC["floors"]):
    ox,oy=62+col*760,275
    s=24
    def p(x,y): return (ox+x*s,oy+y*s)
    def r(x,y,w,h,fill,outline=INK,width=3):
        bb=(*p(x,y),*p(x+w,y+h))
        d.rectangle(bb,fill=fill,outline=outline,width=width);return bb
    def ct(x,y,label,size=20):
        length=d.textlength(label,font=ImageFont.truetype(FONT,size))
        xx,yy=p(x,y);tx(d,(xx-length/2,yy-size/2),label,size)
    tx(d,(ox,184),fl["title"],28)
    tx(d,(ox,232),"N ↑  /  南侧朝向外庭院",18)
    r(0,0,28,14,"#9c9e92",width=4)
    r(.8,.8,26.4,12.4,"#e8dfc8",width=1)
    if fl["level"]==1:
        r(18.8,5.2,4.8,2.8,"#e8dfc8",outline=None)
    else:
        r(*fl.get("corridor",[.8,5.2,22.8,2.8]),"#e8dfc8",outline=None)
    for rm in fl["rooms"]:
        x,y,w,h=rm["rect"]
        r(x,y,w,h,rm["color"])
        size=17 if w<5 else 20
        if rm.get("id")!="library":
            ct(x+w/2,y+1 if rm.get("id") in ["chef","pastry","apothecary","study","classroom"] else y+h/2,rm["name"],size)
    # Aligned dogleg stairwell, schematic steps and intermediate landing.
    r(23.6,.8,3.6,12.4,"#b7c6c6")
    for k in range(10):
        y=1+k*.45
        d.line([p(23.8,y),p(25.1,y)],fill="#708187",width=1)
        d.line([p(25.6,8+k*.45),p(27,y+7)],fill="#708187",width=1)
    r(23.8,5.65,3.2,2.1,"#c9d2ce",outline=None)
    ct(25.35,6.7,"楼梯",16)
    # Room door openings with leaf/arc symbols, no false walls blocking corridors.
    for door in fl["doors"]:
        x,y,axis=door["x"],door["y"],door["axis"]
        if axis=="h":
            d.line([p(x,y),p(x+1.3,y)],fill="#e8dfc8",width=6)
            south=door.get("opens_south",False)
            d.line([p(x,y),p(x,y+1.3 if south else y-1.3)],fill="#6c7e80",width=2)
            d.arc((*p(x-1.3,y-1.3),*p(x+1.3,y+1.3)),0 if south else 270,90 if south else 360,fill="#6c7e80",width=1)
        else:
            d.line([p(x,y),p(x,y+1.3)],fill="#e8dfc8",width=6)
            d.line([p(x,y),p(x+1.3,y)],fill="#6c7e80",width=2)
            d.arc((*p(x-1.3,y-1.3),*p(x+1.3,y+1.3)),0,90,fill="#6c7e80",width=1)
    d.line([p(23.6,6),p(23.6,7.4)],fill="#e8dfc8",width=7)
    if fl["level"]==1:
        # South entrance aligned with exterior double door; eastern service connection at stair landing.
        d.line([p(9.1,14),p(14.9,14)],fill="#e8dfc8",width=7)
        d.line([p(28,6),p(28,7.4)],fill="#e8dfc8",width=7)
        ct(12,14.9,"↑ 主入口",18)
        r(7,1,7,1.8,"#b69f7a")
        ct(10.5,1.9,"高台 / 主座",16)
        r(3.5,5.1,2,6,"#b6a181"); r(15.3,5.1,2,6,"#b6a181")
        ct(11,4,"中央通道",17)
    elif fl["level"]==2:
        study=next((rm for rm in fl["rooms"] if rm.get("id")=="study"),None)
        sx=study["rect"][0]+1.7 if study else 2.5
        r(sx,10,4,1.3,"#ac9b82");ct(sx+2,10.65,"书桌",16)
        r(study["rect"][0]+.3 if study else 1.1,8.5,.7,4,"#8b8070")
        lib=fl.get("library_details")
        if lib:
            r(*lib["book_free_corner"],"#c3c9c6",outline=None)
            r(*lib["stove"],"#585a54")
            for shelf in lib["shelves"]: r(*shelf,"#8b8070",width=1)
            r(*lib["table"],"#ac9b82",width=1)
            r(*lib["reading_seat"],"#aaa18b",width=1)
            r(*lib["opposite_seat"],"#aaa18b",width=1)
            ct(3.7,6.5,"藏书室",20)
            ct(2.5,1.6,"无书药炉角",12)
        pts=[p(*pt) for pt in fl.get("route_points",[])]
        if pts:
            d.line(pts,fill="#416e80",width=3,joint="curve")
            end=pts[-1];d.polygon([end,(end[0]+11,end[1]-5),(end[0]+11,end[1]+5)],fill="#416e80")
    else:
        classroom=next((rm for rm in fl["rooms"] if rm.get("id")=="classroom"),None)
        if classroom:
            cx,cy,cw,ch=classroom["rect"]
            r(cx+.6,cy+2.7,2.2,1.1,"#ac9b82")
            r(cx+cw-2.1,cy+2.7,1.5,1.1,"#ac9b82")
        else:
            r(12.6,10.1,3.2,1.2,"#ac9b82");r(19,9.8,2,1.2,"#ac9b82")
    # North/south window markers follow the exterior's six window bays.
    for wx in [2,6.6,11.2,15.8,20.4,25]:
        d.line([p(wx,0),p(wx+1.35,0)],fill="#40697a",width=5)
        if fl["level"]!=1 or wx not in [11.2,15.8]:
            d.line([p(wx,14),p(wx+1.35,14)],fill="#40697a",width=5)
    if fl["level"]>1:ct(15.5 if fl.get("library_details") else 12,6.6,"走廊" if fl.get("library_details") else "连通走廊",19)
    for wy in [2.5,6.7,10.8]:
        if fl["level"]>1: d.line([p(28,wy),p(28,wy+1.35)],fill="#40697a",width=5)
    d.line([p(0,6.7),p(0,8.05)],fill="#40697a",width=5)
    ybase=oy+14*s+66
    d.line((ox,ybase,ox+28*s,ybase),fill="#657477",width=2)
    for x in [0,28]: d.line((ox+x*s,ybase-7,ox+x*s,ybase+7),fill="#657477",width=2)
    tx(d,(ox+245,ybase+12),"28 设计格",19)
    notes={
      1:["大厅中央通道直达高台，长桌分置两侧。","侧廊接洗衣房、楼梯及东侧勤务附翼。","高台/家具位置是设计安排，不补写正文。"],
      2:["书房南窗朝庭院，和居住区以走廊分隔。","厨师长、糕点师、药师居室位于同层。","“事务空间”为设计预留，不是已确认药房。"],
      3:["四位主要住户与教室均在本层。","教室靠近伊莎贝尔居室，门各自开向走廊。","阁楼女仆隔间经同一楼梯向上，暂不细分。"]
    }[fl["level"]]
    notes=fl.get("notes",notes)
    for k,line in enumerate(notes): tx(d,(ox,ybase+77+k*38),line,20)
tx(d,(62,1012),"读图：这是初步可讨论的房间分配，不是可玩碰撞图。门宽、家具间距与楼梯须在角色白盒中复核。",23)
tx(d,(62,1057),"原著只确定部分楼层与房间；具体窗向、隔断、门扇开启方向和尺寸都属于本轮设计补充。",21)
im.save(ROOT/("普里森堡_主楼三层平面_v%s.png" % REV))
print("RENDERED: three manor floor plans from shared footprint and room data")


