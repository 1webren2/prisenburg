"""Draw Prisenburg's design atlas with Pillow. Run from any working directory."""
from pathlib import Path
from math import hypot
import random
from html import escape
from functools import lru_cache
from PIL import Image, ImageDraw, ImageFont, ImageColor

ROOT = Path(__file__).resolve().parent
PLANS = ROOT / "图纸"
PLANS.mkdir(exist_ok=True)
FONT = ROOT.parent.parent / "游戏工程/assets/ui/fonts/NotoSansSC.ttf"
PAPER = "#f4f0e5"
INK = "#263c3a"
MUTED = "#4a605b"
STONE = "#676658"
LINE = "#9c9e89"
TEAL = "#25685f"
RUST = "#984931"
BLUE = "#45637a"
WOOD = "#8d6046"
FLOOR = "#e4d8bc"
BED = "#9aa5a1"
WORK = "#b9b9a0"
ROOM = "#e0d4bc"
W, H = 1500, 980
PAGES = []

@lru_cache(maxsize=80)
def font(size, bold=False):
    f = ImageFont.truetype(str(FONT), size)
    f.set_variation_by_axes([660 if bold else 430])
    return f

def tint(color, f):
    return tuple(max(0, min(255, round(c * f))) for c in ImageColor.getrgb(color))

def box(d, rect, color, stroke=None, width=1):
    x, y, w, h = rect
    d.rectangle((x, y, x+w, y+h), fill=color, outline=stroke, width=width)

def text(d, x, y, msg, size=24, color=INK, anchor="lm", bold=False):
    d.text((x,y), msg, font=font(size,bold), fill=color, anchor=anchor)

def wrap(d, x, y, msg, max_width, size=21, step=34, color=MUTED):
    line=""
    for char in msg:
        if font(size).getlength(line+char)>max_width:
            text(d,x,y,line,size,color)
            y+=step
            line=""
        line+=char
    if line:text(d,x,y,line,size,color)
    return y+step

def page(title, subtitle):
    image=Image.new("RGB",(W,H),PAPER)
    d=ImageDraw.Draw(image)
    box(d,(35,33,W-70,H-66),PAPER,"#b6b7a4",2)
    text(d,70,82,title,45,bold=True)
    text(d,72,135,subtitle,21,MUTED)
    d.line((72,164,1428,164),fill=LINE,width=2)
    d.line((72,914,1428,914),fill=LINE,width=1)
    text(d,72,936,"普里森堡地图图册",17,MUTED)
    text(d,1428,936,"空间设计 · 比例为游戏设计格",17,MUTED,"rm")
    return image,d

def save(image, code, title, group, blurb):
    name=code+"_"+title+".png"
    image.save(PLANS/name,optimize=True)
    PAGES.append((group,title,"图纸/"+name,blurb))

def arrow(d, points, color=TEAL, width=5):
    points=[tuple(p) for p in points]
    d.line(points,fill="#f5eddb",width=width+4,joint="curve")
    d.line(points,fill=color,width=width,joint="curve")
    a,b=points[-2:]
    v=(b[0]-a[0],b[1]-a[1]); mag=hypot(*v)
    if mag==0:return
    ux,uy=v[0]/mag,v[1]/mag
    head=13+width
    d.polygon([b,(b[0]-head*ux+6*uy,b[1]-head*uy-6*ux),(b[0]-head*ux-6*uy,b[1]-head*uy+6*ux)],fill=color)

def note(d, x, y, label, value, max_width=285):
    text(d,x,y,label,22,TEAL,bold=True)
    return wrap(d,x,y+36,value,max_width)+24

def badge(d, x, y, label, color=TEAL):
    d.ellipse((x-15,y-15,x+15,y+15),fill=color,outline=PAPER,width=2)
    text(d,x,y-1,str(label),17,"#fff8e8","mm",True)

def stone_floor(d, rect, base=FLOOR, tile=37):
    x,y,w,h=rect
    box(d,rect,base)
    for row,yy in enumerate(range(int(y+tile),int(y+h),tile)):
        d.line((x,yy,x+w,yy),fill=tint(base,.90))
        for xx in range(int(x+((row%2)*tile)+tile),int(x+w),tile*2):
            d.line((xx,max(y,yy-tile),xx,yy),fill=tint(base,.90))

# Each room uses one rectangular footprint and one room-local furniture list.
# Floor plates and enlarged sheets read the same room records.
def room(key, title, rect, door, windows, items, purpose, view, color=ROOM):
    return dict(key=key,title=title,rect=rect,door=door,windows=windows,items=items,
                purpose=purpose,view=view,color=color)

def obj(label, kind, x,y,w,h, height=None):
    return (label,kind,(x,y,w,h),height)

def residence(key,title,rect,door,items,purpose,view,win=None):
    return room(key,title,rect,door,[win or ("N",rect[2]*.64,1.15)],items,purpose,view)

HALL=room("hall","一楼大厅",(0.35,.35,18.65,13.3),("S",8.65,2.4),
    [("W",3.7,1.6),("W",7.3,1.6)],
    [obj("领主席长桌","table",5.3,.62,6.7,1.15),obj("长桌与长凳","table",3.1,4.1,1.75,5.35),
     obj("长桌与长凳","table",12.3,4.1,1.75,5.35),obj("壁炉","hearth",.2,2.7,1.15,1.25)],
    "中央通道贯通南主门与高台。午间海尔在东长桌南端等候，桌尾保留横向门厅。",
    "北端高台、桌腿和前景门廊形成三层纵深。从侧门进入只先看见门厅，走进中轴才展开高台。")
WASH=room("wash","一楼洗衣房",(19.35,.35,3.8,7.8),("S",1.45,1.22),[("N",1.9,1.12)],
    [obj("共用洗衣桶","tub",1.16,3.05,1.48,1.45),obj("净衣架","shelf",.26,.36,1.42,.55),
     obj("待洗衣筐","crate",2.73,1.05,.72,.72),obj("水桶","tub",2.65,5.15,.66,.66)],
    "两名女仆在桶两侧搓洗和拧水。水桶、待洗衣与净衣各有停放位，搬运路径留在门侧。",
    "从侧廊斜看先见门框和桶边。侧廊门与大厅侧门错开，洗衣对白可传到近侧桌尾。",WORK)
F2=[
residence("chef","厨师长居室",(18.4,.35,4.75,4.85),("S",1.05,1.05),
    [obj("床","bed",.27,.30,1.18,2.05),obj("账桌","desk",2.33,.27,1.76,.68),obj("立柜","cabinet",3.73,2.98,.75,.7),obj("凳","seat",2.63,1.21,.56,.55)],
    "寝室兼记账。钥匙、用料账和交接单在窗边桌，烹饪在一楼东翼厨房。","从走廊进门先见窄木柜和小桌，纵深尽头用外窗作方向标。"),
residence("pastry","糕点师居室",(13.6,.35,4.8,4.85),("S",1.02,1.05),
    [obj("床","bed",3.36,.32,1.16,2.03),obj("抄册台","desk",.29,.36,1.86,.64),obj("箱","crate",3.39,2.74,1.08,.62),obj("凳","seat",.85,1.23,.54,.54)],
    "窗下桌放配方册和模具样品。床脚箱收个人用品，门前能抱着东西转身。","浅木桌和一排陶模与隔壁区分。灯光集中在桌角。",("N",1.45,1.25)),
residence("apothecary","药师居室",(8.8,.35,4.8,4.85),("S",1.03,1.05),
    [obj("床","bed",.24,.32,1.14,2.03),obj("整理台","desk",1.85,.32,1.55,.68),obj("样品柜","cabinet",3.69,1.03,.68,1.53),obj("凳","seat",2.31,1.29,.52,.52)],
    "居室存个人笔记与少量样品。原文里的药炉设在隔壁藏书室。","门口能辨认有盖器皿和旧木柜。为走廊药味留下空间来源。"),
room("library","二楼藏书室",(.35,.35,8.45,13.3),("E",6.28,1.28),[("W",9.0,1.75),("W",11.45,1.7)],
    [obj("无书药炉角","hearth",.48,.7,1.52,1.53),obj("北侧书架","shelf",3.0,.24,4.8,.72),
     obj("西侧书架","shelf",.27,3.05,.65,4.20),obj("藏书架","shelf",6.98,8.34,.74,3.8),
     obj("阅读桌","table",2.9,9.25,2.24,1.30),obj("西比拉座位","seat",1.34,9.66,.84,.84),
     obj("对坐椅","seat",5.6,9.45,.86,.86)],
    "走廊尽头进门，北西角药炉与纸本分开，南西窗边读书，深处架位可以取书。",
    "药炉附近的暖色和窗边冷光各有来源。书架避开东门一线，入门可找到两条通路。", "#d9cfad"),
room("study","二楼书房",(8.8,8,8.4,5.65),("N",5.40,1.23),[("S",2.64,1.7),("S",6.35,1.3)],
    [obj("奥布里的书桌","desk",1.25,2.09,3.05,1.20),obj("主椅","seat",2.35,3.67,.74,.73),
     obj("书架","shelf",.23,.65,.69,3.8),obj("归还厚本位置","marker",3.55,2.15,.52,.45),obj("扶手椅","seat",6.75,3.65,.85,.86)],
    "访客从北门走到桌前。厚本放在能从桌前接近的一侧，书房与藏书室各有独立入口。",
    "西比拉可从桌前看到奥布里。椅子、桌面与窗下亮处沿同一视线排列。", "#cdd8d9"),
room("brown","二楼布朗居室",(17.2,8,5.95,5.65),("N",3.2,1.15),[("S",3.65,1.64)],
    [obj("床","bed",.35,2.84,1.34,2.43),obj("府务桌","desk",3.0,4.25,2.25,.83),
     obj("靠背椅","seat",3.63,3.27,.8,.72),obj("文柜","cabinet",4.75,.45,.8,1.8),obj("行箱","crate",.33,1.4,1.25,.64)],
    "房门靠近楼梯。府务桌能放钥匙与账本，床区和进出区错开。",
    "桌朝采光面，柜角收住门边视线，房内留工作人员停步交谈的位置。"),
]
F3=[
residence("aubrey","三楼奥布里居室",(.35,.35,8.45,4.85),("S",1.53,1.22),
    [obj("床","bed",.56,.35,1.96,2.35),obj("扶手椅","seat",3.7,1.15,.84,.84),obj("壁炉","hearth",4.15,.15,1.85,.7),
     obj("药杯小桌","desk",3.10,1.00,.54,.71),obj("衣柜","cabinet",7.24,1.88,.82,1.48)],
    "房门在三楼走廊最深处。床、扶手椅和门口之间保留一条宽直路线。",
    "坐位靠热源，桌与拐杖位置可从坐姿够到。光源压在墙边，入口一侧有回转空间。"),
residence("isabelle","三楼伊莎贝尔居室",(8.8,.35,7.2,4.85),("S",2.7,1.15),
    [obj("帷幔床","bed",.38,.38,1.9,2.40),obj("床脚箱","crate",.80,3.06,1.04,.54),
     obj("带镜梳妆桌","desk",4.46,.32,1.90,.70),obj("梳妆凳","seat",5.09,1.25,.65,.64),
     obj("衣柜","cabinet",6.15,2.78,.74,1.45)],
    "床沿到梳妆桌有一条直接路线。西比拉从床侧扶人，梳头时站在坐凳后侧。",
    "梳妆桌靠窗侧，镜面背后是实墙。门、床和梳妆凳之间留一块连续空地。",("N",3.6,1.2)),
residence("sibylla","三楼西比拉居室",(16,.35,7.15,4.85),("S",3.0,1.15),
    [obj("木床","bed",.34,.4,1.48,2.36),obj("床脚箱","crate",.55,3.06,1.09,.55),
     obj("临窗书桌","desk",3.91,.3,2.22,.72),obj("书桌椅","seat",4.6,1.30,.7,.68),obj("衣柜","cabinet",6.10,2.67,.7,1.32),
     obj("壁镜","shelf",2.62,.13,.74,.19),obj("书架","shelf",.17,3.74,1.08,.63)],
    "门内先到床边，落座处避开床脚箱。书桌临窗，放日记、羽毛笔和蜡版。衣柜靠近换装动线。",
    "缩小房间视觉尺度，保持人物脚边通路。坐姿正对书桌，椅后留起身位置。",("N",5.05,1.5)),
room("empty1","三楼空房一",(.35,8,6.25,5.65),("N",3.45,1.10),[("S",3.1,1.3)],[],
     "独立开门到走廊，验收门窗和墙体。用途留空，先保留可清扫的空地。","靠西端，门窗位置从分层图继承。","#e1dfd2"),
room("empty2","三楼空房二",(6.6,8,5.8,5.65),("N",2.20,1.10),[("S",2.9,1.2)],[],
     "独立开门到走廊，保留整片空地。用途待定。","夹在两间空房之间，窗朝外庭院。","#e1dfd2"),
room("empty3","三楼空房三",(12.4,8,4.8,5.65),("N",1.20,1.10),[("S",2.4,1.22)],[],
     "独立开门到走廊，保留整片空地。用途待定。","近教室，门沿共用走廊开。","#e1dfd2"),
room("class","三楼教室",(17.2,8,5.95,5.65),("N",4.02,1.20),[("S",2.38,1.7)],
    [obj("授课木板","shelf",.20,1.15,.21,2.20),obj("讲桌","desk",.62,.48,1.50,.62),
     obj("学生课桌","desk",3.04,2.76,1.08,1.60),obj("学生椅","seat",4.41,3.14,.65,.82),
     obj("书架","shelf",.35,4.64,1.4,.64)],
    "木板在西墙，学生椅在桌的东侧。坐下朝西看老师。讲台前留示范区，东侧门内留站位。",
    "课堂镜头能同时纳入教师、学生和桌面。学生走向门边时走课桌东侧，不绕到板前。","#d2d9c4"),
]
ATTIC=room("attic","阁楼女仆隔间",(.35,.35,22.80,13.3),("E",6.35,1.3),[("S",5,1.5),("S",11.6,1.5),("S",18.5,1.5)],
    [obj("海尔床位","bed",2.0,1.0,1.25,2.35),obj("隔间床","bed",5.8,1.0,1.25,2.35),
     obj("公用床位","bed",10.0,1.0,1.25,2.35),obj("公用床位","bed",14.2,1.0,1.25,2.35),
     obj("公用床位","bed",18.4,1.0,1.25,2.35),obj("换衣长凳","bench",9.2,9.65,5.4,.65),
     obj("公用木箱","crate",17.8,10.02,3.8,.90)],
    "低级女仆睡在共用阁楼的隔间。中央可直立通行，低檐下安排床和箱。海尔归房从东侧梯口进。",
    "床位之间用木隔板挡住视线，隔板开口朝中廊。高处采光用老虎窗表达。","#d8cbb2")
KITCHEN=room("kitchen","东翼厨房",(0,0,10,8.3),("W",5.60,1.50),[("N",6.8,1.7),("E",4.5,1.42)],
    [obj("灶台","hearth",.55,.30,3.28,1.14),obj("备菜台","table",3.4,2.87,2.70,1.08),
     obj("清洗台","desk",7.72,1.12,1.72,1.38),obj("麦芽酒桶","tub",8.08,5.31,1.28,1.28),
     obj("出菜架","shelf",.42,6.65,2.60,.68),obj("烘炉","hearth",7.75,6.89,1.36,1.02)],
    "西门接勤务廊与大厅，麦芽酒桶放在通道尽端一侧。从厨房到猎场，由勤务路经外庭院出门楼。",
    "火光贴灶台，窗边是清洗区。木桶前留两人并肩抬桶、掉头的空地。",WORK)
STORE=room("store","东翼侧库",(0,0,5.8,5.7),("W",2.8,1.23),[("E",1.2,.86)],
    [obj("干货架","shelf",.48,.42,4.65,.70),obj("粮袋","crate",4.1,2.1,1.04,1.1),obj("周转木箱","crate",2.1,4.18,2.74,.92)],
    "库门接勤务廊。货物分干区，留一条直进直出的搬运通道。具体储物由后续剧情决定。",
    "墙角保留暗处和高度较低的通气窗，正面门口能看清货架边线。",WORK)
BARRACKS=room("barracks","佣兵宿舍",(0,0,10.4,12.3),("E",7.2,1.35),[("W",3.1,1.3),("S",5.6,1.45)],
    [obj("通铺","bed",.45,.58,1.34,3.0),obj("通铺","bed",.45,4.2,1.34,3.0),
     obj("通铺","bed",.45,8.0,1.34,3.0),obj("共用桌","table",4.2,3.6,2.66,1.20),
     obj("衣装与箱柜","crate",7.47,1.2,2.15,1.05),obj("长凳","bench",4.47,5.28,2.20,.54),
     obj("壁炉","hearth",8.33,9.72,1.54,1.58)],
    "门朝外庭院主路，访客从门前经过。共用桌靠内，门口具备搬入晨间补给的条件。",
    "门半掩时只见入口、木凳和桌角，床位沿内墙排开。马匹活动在屋外。")
GATE=room("gate","门楼值守室",(0,0,5.8,7.0),("E",4.1,1.22),[("N",4.2,.82)],
    [obj("值守台","desk",1.06,.63,2.06,.78),obj("绞盘","tub",3.64,2.38,1.28,1.28),obj("器具架","shelf",.28,2.08,.63,3.40),obj("窄凳","bench",2.0,5.69,2.10,.62)],
    "值守室在门洞西侧。绞盘靠门洞壁，转动位与门边候人位分开。吊桥展开接干沟外缘。",
    "门洞内外两道明暗交界能交代墙厚。访客从南向北通过，值守房门开向门洞。",WORK)

FLOORS = [[HALL,WASH],F2,F3,[ATTIC]]
TITLES = ["一楼平面","二楼平面","三楼平面","阁楼平面"]
HALL_SIDE = ("E",10.35,1.7)
STAIR = (23.15,.35,4.50,13.30)
FURN = {"table":WOOD,"desk":WOOD,"seat":"#876c54","bench":"#a18362","bed":BED,
        "cabinet":"#755642","hearth":"#8f8170","shelf":"#78634b","tub":"#648887","crate":"#a4855d","marker":"#ab7053"}

def edge(r, side, at, span):
    x,y,w,h=r
    if side in "NS":
        v=y if side=="N" else y+h
        return ((x+at-span/2,v),(x+at+span/2,v))
    v=x if side=="W" else x+w
    return ((v,y+at-span/2),(v,y+at+span/2))

def gates(r):
    return [r["door"],HALL_SIDE] if r["key"]=="hall" else [r["door"]]

def strokes(d,r,xy,weight=7):
    rect=r["rect"]
    x,y,w,h=rect
    for side, a,b in [("N",(x,y),(x+w,y)),("S",(x,y+h),(x+w,y+h)),
                       ("E",(x+w,y),(x+w,y+h)),("W",(x,y),(x,y+h))]:
        orient=0 if side in "NS" else 1
        points=[(a[orient],b[orient])]
        for gate in gates(r):
            if gate[0]!=side:continue
            p,q=edge(rect,*gate)
            points=[piece for lo,hi in points for piece in [(lo,p[orient]),(q[orient],hi)] if piece[1]>piece[0]]
            d.line((*xy(*p),*xy(*q)),fill="#a59372",width=max(2,weight//2))
        for lo,hi in points:
            p=(lo,a[1]) if orient==0 else (a[0],lo)
            q=(hi,a[1]) if orient==0 else (a[0],hi)
            d.line((*xy(*p),*xy(*q)),fill=STONE,width=weight)
    for window in r["windows"]:
        a,b=edge(rect,*window)
        d.line((*xy(*a),*xy(*b)),fill="#527883",width=max(weight,5))
        d.line((*xy(*a),*xy(*b)),fill="#b4d3cd",width=max(2,weight//2))

def furniture(d, kind, rect):
    x,y,w,h=rect
    c=FURN[kind]
    shadow=(x+3,y+4,w,h)
    if kind=="tub":
        d.ellipse((x+3,y+4,x+w+3,y+h+4),fill="#a69a7e")
        d.ellipse((x,y,x+w,y+h),fill="#8e7353",outline="#534b3a",width=2)
        d.ellipse((x+w*.15,y+h*.15,x+w*.85,y+h*.85),fill=c)
        d.arc((x+w*.23,y+h*.21,x+w*.74,y+h*.73),300,470,fill="#c3d1bd",width=2)
        return
    box(d,shadow,"#b1a58b")
    box(d,rect,c,"#625443",2)
    if kind=="bed":
        box(d,(x+w*.1,y+h*.10,w*.8,h*.21),"#f1e4c6","#7b7863")
        box(d,(x+w*.1,y+h*.34,w*.8,h*.60),tint(c,1.06))
    elif kind in ("desk","table","bench"):
        d.line((x+2,y+h*.81,x+w-2,y+h*.81),fill="#5f493c",width=2)
        if kind=="desk" and w>13 and h>9:box(d,(x+w*.22,y+h*.20,w*.3,h*.38),"#d4c29a")
    elif kind in ("cabinet","shelf","crate"):
        for fraction in (.31,.63):
            d.line((x+w*fraction,y+2,x+w*fraction,y+h-2),fill="#b1906b",width=2)
    elif kind=="hearth":
        box(d,(x+w*.21,y+h*.18,w*.58,h*.60),"#4e473e")
        box(d,(x+w*.35,y+h*.33,w*.29,h*.31),"#a16143")
    elif kind=="seat":
        box(d,(x+w*.15,y+h*.12,w*.7,h*.63),"#bb9b6b")

def local(r, p):
    return (r["rect"][0]+p[0],r["rect"][1]+p[1])

def location(r,p,xy):
    return xy(*local(r,p))

def map_box(xy, r):
    x,y,w,h=r
    a,b=xy(x,y),xy(x+w,y+h)
    return a[0],a[1],b[0]-a[0],b[1]-a[1]

def draw_room(d,r,xy,detail=False):
    rect=map_box(xy,r["rect"])
    stone_floor(d,rect,r["color"],28 if detail else 20)
    if r["key"]=="hall":
        x,y,w,h=r["rect"]
        box(d,map_box(xy,(x+.65,y+.4,w-1.30,2.68)),"#bca27d","#86785c",2)
        for i in range(3):
            box(d,map_box(xy,(x+8.0,y+3.08+i*.16,2.4,.14)),"#a99878")
        box(d,map_box(xy,(x+8.12,y+3.8,1.65,6.03)),"#a77c6f","#68554c",2)
        for x0 in [2.66,5.03,11.85,14.22]:
            furniture(d,"bench",map_box(xy,(x+x0,y+4.5,.28,4.51)))
    if r["key"]=="attic":
        x,y,w,h=r["rect"]
        for x0 in [4.22,8.4,12.62,16.88,21.0]:
            box(d,map_box(xy,(x+x0,y+.35,.13,4.3)),"#958367")
        for y0 in [5,8.9]:
            a,b=xy(x+.25,y+y0),xy(x+w-.25,y+y0)
            d.line((*a,*b),fill="#b3a087",width=2)
    i=0
    for label,kind,p,height in r["items"]:
        i+=1
        rect=map_box(xy,(*local(r,p),p[2],p[3]))
        furniture(d,kind,rect)
        if detail:
            x,y,w,h=rect
            badge(d,x+w/2,y+h/2,i)
    strokes(d,r,xy,8 if detail else 5)

def floor_name(r):
    return r["title"].removeprefix("一楼").removeprefix("二楼").removeprefix("三楼").removeprefix("阁楼")

def plan_stairs(d,xy,arrival):
    rect=map_box(xy,STAIR)
    stone_floor(d,rect,"#c4cbc1",24)
    x,y,w,h=STAIR
    for u in [x+1.49,x+2.94]:
        box(d,map_box(xy,(u,y+2.0,1.16,8.65)),"#b3b3a0","#787e72",2)
        for j in range(10):
            a,b=xy(u,y+2.0+j*.86),xy(u+1.16,y+2.0+j*.86)
            d.line((*a,*b),fill="#767e71",width=2)
    box(d,map_box(xy,(x+2.66,y+2.08,.23,8.55)),"#7d8174")
    box(d,map_box(xy,(x+.35,y+.32,3.75,1.35)),"#d6dbce")
    box(d,map_box(xy,(x+1.49,y+10.65,2.61,1.35)),"#d6dbce")
    text(d,*xy(x+w/2,y+.95),"楼层平台",18,INK,"mm",True)
    text(d,*xy(x+2.8,y+11.25),"回折平台",15,INK,"mm")
    walls=[((x,y),(x+w,y)),((x+w,y+13.3),(x,y+13.3))]
    if arrival>9:
        walls.extend([((x+w,y),(x+w,12.35)),((x+w,13.57),(x+w,y+13.3))])
    else:
        walls.append(((x+w,y),(x+w,y+13.3)))
    for a,b in walls:
        d.line((*xy(*a),*xy(*b)),fill=STONE,width=5)
    for lo,hi in [(.35,arrival-.68),(arrival+.68,13.65)]:
        d.line((*xy(x,lo),*xy(x,hi)),fill=STONE,width=5)

def draw_floors():
    summaries=[
        ("主门至高台", "从外庭院进南主门，穿过门厅和两列长桌。东侧门对着横向侧廊，进门后才见大厅。","勤务转角", "洗衣廊与主楼梯错开。厨房、侧库位于东翼，用短廊接大厅侧廊。"),
        ("从东向西", "厨师长、糕点师、药师、藏书室。书房与布朗居室在南侧，分别开向同一条走廊。","窗与墙", "南窗朝外庭院。藏书室西窗朝山林，东门留空，药炉靠西北角。"),
        ("住户顺序", "奥布里住最深处。伊莎贝尔和西比拉两间相邻。教室靠东梯口。","教室门槛", "三楼为空间连续的直廊，奥布里从西端走来。门外两侧留站位。"),
        ("楼梯接层", "从三楼沿东楼梯继续上行，进入女仆隔间公共过道。","屋架下", "床位靠低侧檐布置，中央通道保留站立净高。南窗照亮换衣和收纳区。"),
    ]
    for index,rooms in enumerate(FLOORS):
        image,d=page(TITLES[index],"上北下南 · 主楼外轮廓为 28 × 14 设计格")
        xy=lambda x,y:(88+x*35,249+y*35)
        stone_floor(d,map_box(xy,(0,0,28,14)),"#c3b59d",35)
        box(d,map_box(xy,(0,0,28,14)),"#e6dec9",STONE,8)
        for r in rooms:draw_room(d,r,xy)
        cross_y=10.7 if index==0 else 6.62
        plan_stairs(d,xy,cross_y)
        for r in rooms:
            x,y,w,h=r["rect"]
            pos=xy(x+w/2,y+h*.53)
            if r["key"]=="hall":pos=xy(10.25,10.25)
            if r["key"]=="wash":pos=xy(x+w/2,y+h*.78)
            if r["key"]=="library":pos=xy(x+w/2,y+7.43)
            color=r["color"]
            label=floor_name(r)
            l=font(19,True).getlength(label)/2+9
            box(d,(pos[0]-l,pos[1]-13,l*2,27),color)
            text(d,*pos,label,19,INK,"mm",True)
        if index==0:
            arrow(d,[xy(9,15.05),xy(9,10.65),xy(9,3.70)],RUST)
            arrow(d,[xy(25.9,1.23),xy(24.05,1.23),xy(24.05,10.7),xy(20.4,10.7),xy(18.9,10.7)],TEAL)
            text(d,*xy(20.65,9.22),"东侧勤务廊",15,TEAL,"mm",True)
            arrow(d,[xy(28.52,12.96),xy(24.01,12.96),xy(24.01,10.24),xy(22.0,10.24),xy(22.0,9.34)],BLUE,4)
            text(d,*xy(25.5,14.55),"东翼厨房与侧库",15,BLUE,"mm",True)
        elif index==3:
            arrow(d,[xy(26,1.48),xy(24.05,1.48),xy(24.05,6.62),xy(13.5,6.62),xy(3,6.62)],TEAL)
            text(d,*xy(8,7.18),"隔间公共过道",18,TEAL,"mm")
        else:
            lp=(8.0 if index==1 else 1.8)
            arrow(d,[xy(26,1.48),xy(24.05,1.48),xy(24.05,6.62),xy(lp,6.62)],TEAL)
            text(d,*xy(15.2,7.18),["","二楼公共走廊","三楼公共走廊"][index],17,TEAL,"mm")
        text(d,88,220,"北 ↑",22,INK,bold=True)
        d.line((88,798,1068,798),fill=MUTED,width=2)
        text(d,578,829,"28 设计格",20,MUTED,"mm")
        y=269
        for tag,msg in zip(summaries[index][::2],summaries[index][1::2]):
            y=note(d,1123,y,tag,msg,285)
        save(image,f"0{index+3}",TITLES[index],"楼层平面","同一外墙、东侧楼梯与房门的配套平面。")

def mode_route(d,r,xy):
    lanes={
        "hall":[[(8.65,13.1),(8.65,10.72),(8.65,3.6)],[(18.45,10.35),(11.75,10.35),(11.75,9.55)]],
        "wash":[[(1.45,7.60),(1.45,5.4),(1.03,4.42)]],
        "class":[[(4.02,.22),(4.74,.88),(4.74,2.80)],[(1.06,1.18),(1.72,2.5)]],
        "isabelle":[[(1.96,2.98),(3.08,2.95),(4.71,1.92)]],
        "sibylla":[[(3.0,4.65),(3.0,2.62),(4.91,2.26)]],
        "study":[[(5.4,.15),(5.4,1.33),(3.72,1.33)]],
        "library":[[(8.25,6.28),(5.3,6.28),(4.10,8.81)]],
    }
    for i,pts in enumerate(lanes.get(r["key"],[])):
        arrow(d,[location(r,p,xy) for p in pts],TEAL if i==0 else RUST,4)

def draw_individual(r,i,group):
    image,d=page(r["title"],"家具与站位从本层平面放大 · 蓝线为窗 · 门洞以浅棕门槛标出")
    x,y,w,h=r["rect"]
    unit=min(910/w,516/h)
    left=92+(910-w*unit)/2
    top=250+(525-h*unit)/2
    xy=lambda u,v:(left+(u-x)*unit,top+(v-y)*unit)
    draw_room(d,r,xy,True)
    mode_route(d,r,xy)
    text(d,95,214,"北 ↑",20,INK,bold=True)
    for side, at, span in gates(r):
        a,b=edge(r["rect"],side,at,span)
        nx,ny={"N":(0,-24),"E":(29,0),"S":(0,24),"W":(-29,0)}[side]
        xx,yy=xy((a[0]+b[0])/2,(a[1]+b[1])/2)
        text(d,xx+nx,yy+ny,"门",17,RUST,"mm",True)
    items=r["items"]
    text(d,1070,220,"家具与站位",25,INK,bold=True)
    for j,(label,*_) in enumerate(items):
        badge(d,1086,263+j*32,j+1)
        text(d,1112,263+j*32,label,19,INK)
    if not items:text(d,1070,267,"当前开放面留空",20,MUTED)
    y=max(311,281+len(items)*32)
    y=note(d,1070,y,"使用",r["purpose"],345)
    note(d,1070,y,"镜头与遮挡",r["view"],345)
    text(d,100,843,"墨绿线标主要动线，棕红线标第二组站位或通路。",19,MUTED)
    save(image,f"{i:02}",r["title"],group,r["purpose"])

MANOR=(24,6,28,14)
SERVICE=(52,6,14,16)
BARRACK=(7,30,13,17)
GARDEN=(7,6,13,16)
DRY_YARD=(55,27,11,15)
COURT_BOUNDS=(0,0,72,68)
MAIN_ROUTE=[(36,70),(36,62),(36,37),(33,31),(33,20)]
SERVICE_ROUTE=[(59,20),(59,39),(55,53),(40,60),(36,62)]
LUNCH_ROUTE=[(33,20),(33,24),(26,26),(22,23)]
LANDMARKS=[
    (33,18,"主楼"),
    (59,12,"厨房与侧库"),
    (13,39,"佣兵宿舍"),
    (36,64,"门楼"),
    (36,73,"吊桥"),
    (13,14,"小花园"),
    (61,32,"晾洗小院"),
    (42,42,"外庭院"),
]
OAKS=[(9,9),(18,9),(8,18),(20,14),(21,22),(11,23),(6,52),(11,56),(18,54),
      (65,48),(62,51),(65,55),(57,21),(66,14),(66,7),(25,4),(46,4),(51,4),(56,4)]

def woods_top(d,xy,corners,seed,amount,limit=lambda x,y:True):
    rng=random.Random(seed)
    x0,y0,x1,y1=corners
    for _ in range(amount):
        x,y=rng.uniform(x0,x1),rng.uniform(y0,y1)
        if not limit(x,y):continue
        cx,cy=xy(x,y)
        r=rng.uniform(5,14)
        c=rng.choice(["#65795d","#748768","#6e805f","#849272","#526b54"])
        d.ellipse((cx-r+2,cy-r+3,cx+r+2,cy+r+3),fill="#535f47")
        d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=c)
        d.arc((cx-r+2,cy-r+2,cx+r-2,cy+r-2),190,280,fill="#91a17c",width=2)

def atlas_finish(image,title,code,group,description):
    save(image,code,title,group,description)

def birds_eye():
    image,d=page("普里森堡 · 城堡鸟瞰","从南偏东俯看 · 入口、围墙、主楼和东翼按城堡地面总图对应")
    box(d,(73,192,1036,702),"#d7d9bf","#b7bda6",2)
    def P(x,y,z=0):
        return 610+(x-36)*7.55-(y-33)*4.19, 525+(x-36)*1.92+(y-33)*4.39-z*7.46
    def poly(points,c,stroke=None):
        d.polygon([P(*p) for p in points],fill=c,outline=stroke)
    def plane(x,y,w,h,c,z=0):
        poly([(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)],c)
    def block(x,y,w,h,z,c,base=0):
        poly([(x,y+h,base),(x+w,y+h,base),(x+w,y+h,z),(x,y+h,z)],tint(c,.84),"#6d6b5c")
        poly([(x+w,y,base),(x+w,y+h,base),(x+w,y+h,z),(x+w,y,z)],tint(c,.72),"#666459")
        plane(x,y,w,h,tint(c,1.10),z)
    def roof(x,y,w,h,e,r,c):
        poly([(x,y,e),(x+w,y,e),(x+w,y+h/2,r),(x,y+h/2,r)],tint(c,1.22),"#435658")
        poly([(x,y+h/2,r),(x+w,y+h/2,r),(x+w,y+h,e),(x,y+h,e)],c,"#435658")
        poly([(x+w,y,e),(x+w,y+h,e),(x+w,y+h/2,r)],tint(c,.76),"#435658")
        for i in range(1,9):
            z=e+(r-e)*(i/9)
            yy=y+h-h/2*(i/9)
            d.line((*P(x,yy,z),*P(x+w,yy,z)),fill=tint(c,1.15),width=1)
    def tree3(x,y,scale=1):
        cx,cy=P(x,y)
        d.ellipse((cx-13*scale,cy-4*scale,cx+12*scale,cy+5*scale),fill="#667554")
        d.line((cx,cy,cx,cy-23*scale),fill="#625f44",width=max(2,int(3*scale)))
        for dx,dy,rad,col in [(-6,20,9,"#5b7253"),(6,19,9,"#637d57"),(0,29,11,"#759167"),(-4,32,7,"#879b72")]:
            px,py=cx+dx*scale,cy-dy*scale
            d.ellipse((px-rad*scale,py-rad*.78*scale,px+rad*scale,py+rad*.78*scale),fill=col)
    def structure(rect,h,ridge,wall_color,cover,storeys=1):
        x,y,w,l=rect
        plane(x+.35,y+.55,w+2.2,l+1.8,"#a9a488")
        block(x,y,w,l,h,wall_color)
        roof(x-.45,y-.45,w+.90,l+.90,h,ridge,cover)
        for n in range(storeys):
            z=.8+3.3*n
            for offset in [w*.13,w*.31,w*.59,w*.79]:
                if n==0 and w>19 and w*.26<offset<w*.70:continue
                poly([(x+offset,y+l+.02,z),(x+offset+.65,y+l+.02,z),(x+offset+.65,y+l+.02,z+1.32),(x+offset,y+l+.02,z+1.32)],"#445e63")
            if n>0:
                d.line((*P(x,y+l+.04,z-.4),*P(x+w,y+l+.04,z-.4)),fill="#b2ac94",width=2)
    plane(-3,-4,77,82,"#a8ac85")
    plane(2,2,68,64,"#c8ba96")
    plane(-3,69,78,7,"#797361")
    plane(-5,77,84,7,"#9da580")
    for route in [MAIN_ROUTE]+[SERVICE_ROUTE]:
        d.line([P(x,y,.15) for x,y in route],fill="#a19270",width=48,joint="curve")
        d.line([P(x,y,.16) for x,y in route],fill="#c7b58a",width=41,joint="curve")
    d.line([P(x,y,.21) for x,y in [(33,24),(26,26),(22,23)]],fill="#aa9d75",width=11,joint="curve")
    plane(*GARDEN,"#94a071")
    plane(*DRY_YARD,"#b5ac8c")
    for a,b in [((28,23.7,0),(28.4,24.12,3.4)),((37,23.7,0),(37.4,24.12,3.4))]:
        block(a[0],a[1],b[0]-a[0],b[1]-a[1],b[2],"#a6a085")
    poly([(27.7,20.04,3.85),(37.7,20.04,3.85),(37.7,24.12,3.4),(27.7,24.12,3.4)],"#75817a","#5a6862")
    for y in (30,34,38):
        d.line((*P(57,y,.12),*P(64,y,.12)),fill="#887c59",width=3)
    block(0,0,72,2.1,4.3,"#a5a28a")
    block(0,0,2.1,68,4.3,"#a5a28a")
    structure(MANOR,10.8,16.4,"#aaa48c","#52696b",3)
    structure(SERVICE,4.4,7.0,"#a29e82","#766858")
    structure(BARRACK,4.1,7.15,"#9e9073","#7f6954")
    poly([(31.9,20.02,0),(34.1,20.02,0),(34.1,20.02,2.65),(31.9,20.02,2.65)],"#4f574a")
    poly([(20.02,36.6,0),(20.02,38.8,0),(20.02,38.8,2.3),(20.02,36.6,2.3)],"#4f574a")
    for ox,oy in OAKS:tree3(ox,oy,.75+(ox%5)*.10)
    block(70,0,2,68,4.3,"#a5a28a")
    block(0,66,31,2.0,4.3,"#a5a28a")
    block(41,66,31,2.0,4.3,"#a5a28a")
    from random import Random
    rng=Random(31)
    for xx,yy in [(2,2),(70,2),(2,66),(70,66),(31,64),(41,64)]:
        block(xx-1.6,yy-1.6,4.0,4.0,6.65,"#aaa78e")
        roof(xx-1.95,yy-1.95,4.75,4.75,6.65,9.78,"#52696b")
    block(33,62.55,6.0,1.65,5.35,"#9c9d86",base=3.1)
    for k in range(15):
        y=67+k*.71
        plane(33.02,y,5.96,.67,rng.choice(["#86664b","#a18258","#977752"]),.15)
    for x in [33.01,38.99]:
        d.line((*P(x,67,.28),*P(x,77.8,.28)),fill="#5a4d39",width=4)
    for k,(x,y,_) in enumerate(LANDMARKS,1):
        off={1:(0,2),2:(1,1),4:(1,-.1)}.get(k,(0,0))
        xx,yy=P(x+off[0],y+off[1],{1:12.2,2:6.1,3:6.2,4:6.6}.get(k,.3))
        badge(d,xx,yy,k,RUST if k in (4,5) else TEAL)
    text(d,1138,224,"建筑与地标",25,INK,bold=True)
    for i,(_,_,name) in enumerate(LANDMARKS,1):
        y=271+(i-1)*48
        badge(d,1154,y,i,RUST if i in (4,5) else TEAL)
        text(d,1180,y,name,21)
    note(d,1138,682,"外观设定","砌石主体、深色屋顶和蓝灰旗帜。外部高差为初稿，对照城堡地面总图定位出入口。",290)
    flags=[(29,65),(39.5,65)]
    for x,y in flags:
        a,b=P(x,y,9.8),P(x,y,12.5)
        d.line((*a,*b),fill="#4d564d",width=2)
        d.polygon([b,(b[0]+18,b[1]+3),(b[0]+1,b[1]+12)],fill=BLUE)
    atlas_finish(image,"城堡鸟瞰","01","城堡与野外","从入口与防御外墙到主楼、勤务翼及庭院的体量关系。")

def castle_ground():
    image,d=page("普里森堡 · 城堡地面总图","上北下南 · 与鸟瞰共用外墙、屋体、门洞和庭院位置")
    xy=lambda x,y:(245+x*9.3,205+y*8.39)
    box(d,(105,192,930,703),"#a6b28d")
    woods_top(d,xy,(-14,-.5,87,78),174,480,lambda x,y:(x<-1 or x>73 or y>69) and not (31<x<41 and y>64) and (y<69 or y>75))
    stone_floor(d,map_box(xy,COURT_BOUNDS),"#e1d4b4",33)
    box(d,map_box(xy,(-2,69,76,7)),"#796f60")
    box(d,map_box(xy,GARDEN),"#a8b78e","#66916c",2)
    box(d,map_box(xy,DRY_YARD),"#d0c4a1","#9b946d",2)
    for y in (30,34,38):
        a,b=xy(57,y),xy(64,y)
        d.line((*a,*b),fill="#8b835f",width=2)
    for rect,name,color in [(MANOR,"主楼","#b6b19a"),(SERVICE,"勤务东翼","#a4aa93"),(BARRACK,"佣兵宿舍","#b7a98c")]:
        x,y,w,h=rect
        box(d,map_box(xy,rect),color,STONE,4)
        text(d,*xy(x+w/2,y+h*.45),name,19,INK,"mm",True)
    box(d,map_box(xy,(33,68,6,10)),"#987553","#584b39",3)
    for i in range(10):
        a,b=xy(33,68+i),xy(39,68+i)
        d.line((*a,*b),fill="#bc9a72",width=2)
    paths=[(MAIN_ROUTE,RUST),(SERVICE_ROUTE,BLUE),(LUNCH_ROUTE,TEAL)]
    for path,col in paths:arrow(d,[xy(*p) for p in path],col,5)
    d.line([xy(20,37.7),xy(26,37.7),xy(36,37.7)],fill="#9e886c",width=6)
    a,b=xy(20,36.3),xy(20,38.5)
    d.line((*a,*b),fill=PAPER,width=6)
    for points in [[(0,68),(0,0),(72,0),(72,68),(41,68)],[(31,68),(0,68)]]:
        d.line([xy(*p) for p in points],fill=STONE,width=13,joint="curve")
        d.line([xy(*p) for p in points],fill="#a49d81",width=5,joint="curve")
    for x,y in [(2,2),(70,2),(2,66),(70,66),(31,64),(41,64)]:
        cx,cy=xy(x,y)
        d.ellipse((cx-19,cy-19,cx+19,cy+19),fill="#928d72",outline="#625f4e",width=4)
    xx,yy=xy(33,20)
    d.line((xx-10,yy,xx+10,yy),fill=PAPER,width=5)
    frame=map_box(xy,(27.7,20.1,10,4.02))
    left,top,width,height=frame
    d.rectangle((left,top,left+width,top+height),outline="#587477",width=2)
    for x,y,val in [(43,45,"外庭院"),(13.5,15.8,"小花园"),(60.5,35.5,"晾洗小院"),(36,65,"门楼"),(44,73,"干沟"),(23,22,"树荫")]:
        text(d,*xy(x,y),val,19,INK,"mm",True)
    xx,yy=xy(22,23)
    d.ellipse((xx-18,yy-11,xx+18,yy+11),fill="#4b7661",outline=PAPER,width=3)
    text(d,122,229,"北 ↑",21,INK,bold=True)
    y=note(d,1066,245,"入堡","林路到吊桥，穿门楼进外庭院。经过佣兵宿舍后向北，经有顶的接待外廊进入主楼南门。",352)
    y=note(d,1066,y,"勤务","东翼厨房、侧库和晾洗院沿东边布置。补给绕院东侧走，搬运途中避开高台和餐桌。",352)
    note(d,1066,y,"院内活动","西侧花园靠主楼，午饭树荫在园边的凹处。树荫和主路之间留一层树冠遮挡。",352)
    atlas_finish(image,"城堡地面总图","02","城堡与野外","核对门楼、外庭院、宿舍、花园、主楼南门和独立勤务路线。")

def corridors():
    specs=[
        ("一楼勤务走廊",[("大厅侧门",0,"W"),("洗衣房",320,"N"),("东楼梯",630,"N"),("厨房与侧库",843,"E")],
         "与大厅侧门错开布置洗衣房门。梯脚过短墙后才会看见门厅。","洗衣桶靠房内，隔墙两侧各留人能站定的空地。出菜和搬桶走同一条东侧勤务动线。"),
        ("二楼走廊",[("藏书室",112,"W"),("药师",246,"N"),("糕点师",416,"N"),("厨师长",582,"N"),("书房",400,"S"),("布朗",642,"S"),("东楼梯",850,"E")],
         "从东侧梯口往西依次经过厨师长、糕点师和药师的门，最深处通藏书室。","南侧书房与布朗房门独立。桌、柜和装饰都退到门套以外，走廊保持直通。"),
        ("三楼走廊",[("奥布里",130,"N"),("伊莎贝尔",415,"N"),("西比拉",644,"N"),("空房一",205,"S"),("空房二",350,"S"),("空房三",545,"S"),("教室",735,"S"),("东楼梯",850,"E")],
         "伊莎贝尔和西比拉相邻，教室靠东梯口，奥布里从西端走到教室。","沿廊门套高度一致。保留树荫遮窗造成的明暗起伏，教室门外留两人交谈、第三人从旁经过的空间。"),
    ]
    for i,(title,doors,sequence,lighting) in enumerate(specs,27):
        image,d=page(title,"上半为近景墙面展开参考 · 下半为通行平面 · 西在左，东在右")
        stone_floor(d,(108,255,904,212),"#c2b99c",32)
        box(d,(108,464,904,38),"#806a56")
        for name,p,side in doors:
            if side!="N":continue
            x=108+p
            box(d,(x-33,324,66,177),"#6d6250","#4b483c",3)
            box(d,(x-27,339,54,161),"#8b664f","#574a3a",2)
            for n in range(-16,23,11):
                d.line((x+n,344,x+n,498),fill="#664f3d",width=2)
            badge(d,x,307,name[0])
        for x in (170,435,755,951):
            d.ellipse((x-11,306,x+11,330),fill="#cfab63")
            d.line((x-20,331,x+18,331),fill="#625137",width=3)
        stone_floor(d,(110,637,901,105),"#e1d5b9",34)
        d.line((111,637,1010,637),fill=STONE,width=8)
        d.line((111,742,1010,742),fill=STONE,width=8)
        for name,p,side in doors:
            x=108+p
            if side in "NS":
                center=637 if side=="N" else 742
                d.line((x-26,center,x+26,center),fill="#b39e7d",width=10)
                text(d,x,center+(-28 if side=="N" else 28),name,18,INK,"mm",True)
            else:
                y=689
                px=950 if side=="E" else 158
                text(d,px,y+91,name,18,INK,"mm",True)
                d.line((1010 if side=="E" else 111,y-23,1010 if side=="E" else 111,y+23),fill="#b39e7d",width=8)
        line=[(984,689),(130,689)]
        if i==27:line=list(reversed(line))
        arrow(d,line,TEAL)
        y=note(d,1080,263,"房门顺序",sequence,320)
        note(d,1080,y,"照明与走位",lighting,320)
        atlas_finish(image,title,f"{i:02}","连接空间",sequence)

def stairs():
    image,d=page("东楼梯 · 平面与剖面","同一竖井从一楼到阁楼 · 每层到达东端公共平台")
    text(d,87,223,"回折梯平面",24,bold=True)
    xy=lambda x,y:(112+x*56,294+y*43)
    stone_floor(d,map_box(xy,(0,0,7.4,11.8)),"#ded3ba",33)
    box(d,map_box(xy,(.3,.3,6.8,1.6)),"#c3ccbf",STONE,2)
    box(d,map_box(xy,(.3,9.23,6.8,2.0)),"#c3ccbf",STONE,2)
    for x in (.75,4.23):
        box(d,map_box(xy,(x,1.90,2.45,7.35)),"#bcb8a1",STONE,3)
        for i in range(11):
            a,b=xy(x,1.9+i*.65),xy(x+2.45,1.9+i*.65)
            d.line((*a,*b),fill="#827e68",width=2)
    box(d,map_box(xy,(3.27,1.95,.8,7.25)),"#757569")
    arrow(d,[xy(1.96,10.3),xy(1.96,1.13),xy(5.45,1.13),xy(5.45,10.3)],TEAL,5)
    text(d,*xy(1.9,10.82),"楼层平台",18,INK,"mm")
    text(d,*xy(5.45,10.82),"上行出梯",18,INK,"mm")
    text(d,108,844,"梯口直视先被回折墙拦住。",19,MUTED)
    text(d,603,223,"分层剖面",24,bold=True)
    for i,title in enumerate(("一楼","二楼","三楼","阁楼")):
        y=789-i*153
        box(d,(621,y,364,15),"#898878")
        box(d,(944,y-21,39,20),"#c5c8ac")
        text(d,627,y-23,title,19,INK,bold=True)
        if i<3:
            points=[(710+28*k,y-14-14*k) for k in range(10)]
            for n,(x,a) in enumerate(points[:-1]):
                q,b=points[n+1]
                d.line((x,a,q,a,q,b),fill="#777e6e",width=4)
            arrow(d,[(712,y-24),(976,y-153)],TEAL,3)
    y=note(d,1070,260,"层间关系","一楼梯脚绕过回折墙进勤务廊。二楼通书房，三楼通教室，阁楼通女仆隔间。",341)
    y=note(d,1070,y,"游戏表现","同层先见踏步、扶手和平台。踏上换层点后交接到对应落脚点。旧动画中的脚底需要随踏步高差校对。",341)
    note(d,1070,y,"净宽","本图是剖面结构示意。角色并肩、门口转身和搬桶宽度留到白盒实测。",341)
    atlas_finish(image,"东楼梯平面与剖面","30","连接空间","主楼同一东楼梯的层间关系、平台、回折墙和游戏换层点。")

def garden():
    image,d=page("外庭院与树荫","上北下南 · 与城堡总图共用主楼南门、花园和午饭树荫")
    d.rectangle((94,208,1004,857),fill="#b5bf99")
    xy=lambda x,y:(120+(x-6)*27,222+(y-14)*23)
    stone_floor(d,map_box(xy,(24,14,14,6)),"#b7b5a0",32)
    d.line([xy(33,20),xy(33,25),xy(36,30),xy(36,40)],fill="#b9a77e",width=68,joint="curve")
    d.line([xy(33,22),xy(29,23),xy(24,25),xy(22,23)],fill="#c8bf99",width=26,joint="curve")
    d.line([xy(22,23),xy(17,23),xy(14,21)],fill="#cac395",width=22,joint="curve")
    woods_top(d,xy,(7,15,22,25),83,140,lambda x,y:y<21 or x<15 or y>23.9)
    for x,y in [(21,21),(20,22.7),(23.7,23),(19,24.5),(17,25.1),(26,26),(26.9,26.35)]:
        cx,cy=xy(x,y);d.ellipse((cx-33,cy-24,cx+33,cy+24),fill="#627a59")
        d.ellipse((cx-31,cy-27,cx+27,cy+17),fill="#738c65")
    px,py=xy(22,23)
    d.ellipse((px-37,py-21,px+40,py+32),fill="#7b906c",outline="#5e775c",width=2)
    badge(d,px-16,py,1,RUST);badge(d,px+17,py+8,2,BLUE)
    text(d,*xy(32,18.2),"主楼南门",20,INK,"mm",True)
    text(d,*xy(13,20),"小花园",21,INK,"mm",True)
    text(d,*xy(33,34.7),"回门楼的院内主路",20,INK,"mm")
    arrow(d,[xy(33,20.7),xy(31,23),xy(24.4,25),xy(23.1,23.7)],TEAL,4)
    text(d,110,831,"① 西比拉  ② 海尔",20,INK,bold=True)
    y=note(d,1050,256,"门内外对位","从一楼大厅南门出来沿石路往西拐，再从树冠缝隙进入草地。原路回到同一扇门。",350)
    y=note(d,1050,y,"树下就坐","草地做低起伏，站位对坐，树影覆盖两个人，坐地后才摆食物。",350)
    note(d,1050,y,"遮挡","从院内主路能辨认小径入口。沿路找过去才可看见树背后的坐处。",350)
    atlas_finish(image,"外庭院与树荫","31","城堡与野外","主楼南门、西侧花园与西比拉和海尔的午饭树荫。")

def woodland():
    image,d=page("堡外林地与猎场","按小说地标组织路线 · 溪流走向、岔路及地形为设计提案")
    XY=lambda x,y:(104+x*9.1,214+y*7.65)
    box(d,(82,190,955,705),"#a7b48f","#849270",2)
    fields=[(56,52,35,18),(27,30,17,12),(64,13,16,10)]
    for x,y,w,h in fields:
        a,b=XY(x,y),XY(x+w,y+h)
        d.ellipse((*a,*b),fill="#c2c787",outline="#b2b879",width=4)
    creek=[(91,0),(86,13),(90,22),(80,29),(84,42),(80,52),(85,64),(95,75),(100,85)]
    travel=[(8,75),(19,68),(41,68),(61,64),(72,61)]
    riding=[(72,61),(61,55),(56,48),(53,42),(62,35),(73,31),(79,25)]
    loop=[(73,31),(62,27),(45,29),(34,35),(35,49),(53,57),(72,61)]
    regions=[((8,74),4.0),((75,61),9.6),((33,36),7.6),((77,22),6)]
    paths=[creek,travel,riding,loop]
    def tree_limit(x,y):
        if any(((x-a)/rs)**2+((y-b)/(rs*.83))**2<1 for (a,b),rs in regions):return False
        for points in paths:
            for a,b in zip(points,points[1:]):
                v=(b[0]-a[0],b[1]-a[1])
                t=max(0,min(1,((x-a[0])*v[0]+(y-a[1])*v[1])/(v[0]**2+v[1]**2)))
                if hypot(x-a[0]-v[0]*t,y-a[1]-v[1]*t)<2.3:return False
        return True
    woods_top(d,XY,(.2,.2,100.1,84.1),1967,2100,tree_limit)
    d.line([XY(*p) for p in creek],fill="#677c72",width=21,joint="curve")
    d.line([XY(*p) for p in creek],fill="#8baeb0",width=13,joint="curve")
    for x,y in [(82,39),(89,20),(85,64)]:
        cx,cy=XY(x,y);d.line((cx-8,cy-3,cx+7,cy+4),fill="#b2d0c6",width=2)
    for path,color,width in [(travel,RUST,5),(riding,TEAL,5),(loop,TEAL,4)]:
        d.line([XY(*p) for p in path],fill="#e2d0a0",width=width+13,joint="curve")
        arrow(d,[XY(*p) for p in path],color,width)
    for x,y in [(74,62),(77,62),(75,65)]:
        cx,cy=XY(x,y);d.polygon([(cx-10,cy+5),(cx,cy-9),(cx+11,cy+5)],fill="#9f7654",outline="#634e3b")
    locations=[(8,75,"出城林口"),(72,61,"林缘营地"),(79,25,"遇鹿溪段"),(34,35,"林中草地"),(53,42,"密林骑行线")]
    for i,(x,y,_) in enumerate(locations,1):badge(d,*XY(x,y),i,RUST if i in (1,2) else TEAL)
    text(d,104,831,"北 ↑",20,"#f4f0dd",bold=True)
    text(d,1070,223,"野外地标",24,INK,bold=True)
    for i,(_,_,name) in enumerate(locations,1):
        badge(d,1088,268+(i-1)*40,i,RUST if i in (1,2) else TEAL)
        text(d,1117,268+(i-1)*40,name,20)
    y=note(d,1070,495,"主路与回路","从南门出城后沿林路到营地。营地附近林路开阔，密林行线接溪边，遇险能沿原路或环线返回。",345)
    note(d,1070,y,"视野与边界","树干、坡脚与溪岸形成边界。骑行主线避开陡岸，宽度留给会车和掉头。溪流流经猎场，与城堡干沟分开。",345)
    atlas_finish(image,"堡外林地与猎场","32","城堡与野外","城堡林口、密林骑行线、溪段、猎场和营地的相互关系。")

def camp():
    image,d=page("林缘营地","营地位于开阔林缘 · 出城补给线与返营马道在空地会合")
    xy=lambda x,y:(102+x*17.1,236+y*13.1)
    box(d,(90,204,963,648),"#aab68a","#929d73",2)
    woods_top(d,xy,(-.2,-.2,53,44),37,650,lambda x,y:y<5 or y>38 or (x<8 and (y<30 or y>35)) or (x>44 and (y<12 or y>17)))
    box(d,map_box(xy,(11,8,32,29)),"#c3c797","#a2ae79",2)
    arrow(d,[xy(1,32),xy(19,31),xy(24,27),xy(37,25)],RUST,5)
    arrow(d,[xy(50.3,14.3),xy(41,14.3),xy(39,21.5),xy(36,26)],TEAL)
    for x,y,label,fill in [(14,10,"补给台","#967350"),(26,10,"宾客休息帐","#a18a69"),(33,29,"休息与照护","#a39072")]:
        a,b=xy(x,y),xy(x+7,y+5)
        d.polygon([a,(b[0],a[1]+8),b,(a[0]+11,b[1]-5)],fill=fill,outline=STONE,width=3)
        d.line((a[0]+4,(a[1]+b[1])/2,b[0]-4,(a[1]+b[1])/2),fill="#715f4a",width=4)
        text(d,(a[0]+b[0])/2,b[1]+18,label,17,INK,"mm",True)
    box(d,map_box(xy,(35.5,16.5,5.35,3.1)),"#a6a480","#746947",2)
    text(d,*xy(38.12,18),"拴马处",16,INK,"mm")
    c=xy(24,21)
    d.ellipse((c[0]-21,c[1]-13,c[0]+21,c[1]+13),fill="#8e795a",outline="#695845",width=2)
    d.ellipse((c[0]-10,c[1]-6,c[0]+10,c[1]+6),fill="#ad6f45")
    y=note(d,1080,253,"从城堡来","补给从西南开口进入，麦芽酒和器具留在补给台一侧。",320)
    y=note(d,1080,y,"从林中返营","返营从东北口进，先遇拴马处。中间留一整块回转地，照护位置靠内侧。",320)
    note(d,1080,y,"地形设计","帐篷数量、拴马处和照护站位都是设计安排。营地与密林之间保留一段开阔过渡。",320)
    atlas_finish(image,"林缘营地","33","城堡与野外","从厨房运送补给到林缘，与狩猎返营和休息路线相接。")

def gatesheet():
    image,d=page("南门楼与吊桥","上半为外侧立面 · 下半为地面平面 · 值守室独立放大见房间图")
    text(d,94,211,"从林路看门楼",22,bold=True)
    stone_floor(d,(195,243,205,249),"#aea78d",28)
    stone_floor(d,(693,243,205,249),"#aea78d",28)
    for lx in (195,693):
        d.polygon([(lx-10,246),(lx+102,194),(lx+215,246)],fill="#627675",outline="#4d5d5a",width=3)
        for x in (lx+42,lx+137):
            box(d,(x,318,20,66),"#4c5650","#88836b",3)
    stone_floor(d,(397,280,298,209),"#a49f89",26)
    d.rounded_rectangle((454,315,635,517),radius=83,fill="#515a4c",outline="#d3c39d",width=8)
    box(d,(454,430,181,80),"#515a4c")
    for x in range(462,634,14):
        d.line((x,397,x,473),fill="#897451",width=4)
    d.polygon([(456,486),(633,486),(679,531),(410,531)],fill="#a98259",outline="#6a5841",width=2)
    text(d,544,555,"桥轴与门洞对齐",18,MUTED,"mm")
    xy=lambda x,y:(132+x*43,612+y*27)
    box(d,map_box(xy,(1,0,18,9)),"#b7b59a")
    box(d,map_box(xy,(1,5,18,2)),"#817b66")
    for x in (5,12):
        box(d,map_box(xy,(x,0,3,4.6)),"#a8a188",STONE,4)
    box(d,map_box(xy,(8,4.5,4,3.3)),"#ba9166","#745b41",3)
    arrow(d,[xy(10,8.5),xy(10,5.1),xy(10,2.35),xy(10,.35)],TEAL)
    text(d,*xy(6.53,2),"值守",18,INK,"mm",True)
    text(d,*xy(13.5,2),"护门",18,INK,"mm",True)
    y=note(d,1070,258,"开合","桥收起时与陷沟形成一道边界。桥放下后，桥面、门槛和门洞的路面接通。人物在桥前留等候位。",335)
    note(d,1070,y,"过门","从林路先能认出两翼塔和门洞。过门后才看见外庭院与主路，值守室独立从门洞西侧进。",335)
    atlas_finish(image,"南门楼与吊桥","34","连接空间","吊桥、干沟、门洞及值守房的立面和平面。")

def fishbone_inset():
    image,d=page("密林骑行线与溪段","树冠、溪岸和地势使道路逐步显露 · 从林缘进入时依次辨认岔路与水边")
    xy=lambda x,y:(95+x*14,207+y*12.8)
    box(d,(94,206,918,656),"#91a580","#849270",2)
    ridge=[(2,10),(13,17),(15,28),(23,38),(21,47)]
    creek=[(59,0),(56,11),(52,16),(51,23),(54,31),(58,39),(61,50)]
    path=[(53,47),(48,43),(47,36),(44,28),(46,21),(47,16)]
    spur=[(44,28),(33,20),(26,19),(24,12),(12,6)]
    for dx in (0,2.2,4.4):
        d.line([xy(x+dx,y) for x,y in ridge],fill=["#78896e","#a4ac85","#a4ac85"][round(dx/2.2)],width=5,joint="curve")
    def margin(x,y):
        if ((x-46.6)/5)**2+((y-18)/5.5)**2<1.0:return False
        for pts in [creek,path,spur]:
            for a,b in zip(pts,pts[1:]):
                v=(b[0]-a[0],b[1]-a[1])
                t=max(0,min(1,((x-a[0])*v[0]+(y-a[1])*v[1])/(v[0]**2+v[1]**2)))
                if hypot(x-a[0]-v[0]*t,y-a[1]-v[1]*t)<2.4:return False
        return True
    woods_top(d,xy,(.5,.6,64.2,50.4),425,1050,margin)
    d.line([xy(*p) for p in creek],fill="#637b73",width=47,joint="curve")
    d.line([xy(*p) for p in creek],fill="#8eb1ac",width=35,joint="curve")
    for run,color in [(path,RUST),(spur,TEAL)]:
        d.line([xy(*p) for p in run],fill="#d5c69c",width=27,joint="curve")
        arrow(d,[xy(*p) for p in run],color,4)
    for i,pt in enumerate([(53,47),(44,28),(47,16)],1):badge(d,*xy(*pt),i)
    pts=[("① 营地方向","坡脚和路面先行引导，溪水声可早于视觉提示。"),
         ("② 树间岔路","树干沿弯路收紧视野。较宽主线回营，另一条林路回到环线。"),
         ("③ 遇鹿溪岸","岸段先有一块可站和转身的干地，再到水边。对岸用树影压明度，让水面成为方向标。")]
    y=255
    for title,msg in pts:y=note(d,1068,y,title,msg,332)
    atlas_finish(image,"密林骑行线与溪段","35","城堡与野外","单独放大树间岔路、溪岸和从营地进入密林的路线。")

def checks():
    rooms=[*HALL_GROUP,*F2,*F3,ATTIC,KITCHEN,STORE,BARRACKS,GATE]
    assert len({r["key"] for r in rooms})==len(rooms)
    for r in rooms:
        _,_,w,h=r["rect"]
        for label,kind,(x,y,dx,dy),_ in r["items"]:
            assert 0<=x<x+dx<=w and 0<=y<y+dy<=h,(r["title"],label)
        for side,at,span in [*gates(r),*r["windows"]]:
            assert span/2<at<(w if side in "NS" else h)-span/2,(r["title"],side,at)
    for group in FLOORS:
        for i,r in enumerate(group):
            x,y,w,h=r["rect"]
            assert x>=0 and y>=0 and x+w<=28 and y+h<=14,r["title"]
            for q in group[:i]:
                a,b,c,e=q["rect"]
                assert min(x+w,a+c)-max(x,a)<1e-7 or min(y+h,b+e)-max(y,b)<1e-7,(r["title"],q["title"])
    assert F3[1]["rect"][0]+F3[1]["rect"][2]==F3[2]["rect"][0]
    north1=[r["rect"][0]+r["door"][1] for r in F2[:3]]
    assert north1==sorted(north1,reverse=True)
    assert MANOR[0]+HALL["rect"][0]+HALL["door"][1]==MAIN_ROUTE[-1][0]
    assert abs((WASH["rect"][0]+WASH["door"][1])-20.8)<1e-7

def gallery():
    image,d=page("南门接待外廊","有顶外廊接主楼南门 · 上方为立面，下方为通行平面")
    stone_floor(d,(118,246,846,220),"#bcb69e",27)
    d.polygon([(103,251),(150,216),(948,216),(984,251)],fill="#637673",outline=STONE,width=2)
    d.rounded_rectangle((514,283,667,466),radius=60,fill="#665442",outline="#d7c39c",width=6)
    box(d,(520,386,141,78),"#665442")
    d.line((590,294,590,467),fill="#4b413a",width=3)
    for x in (155,315,857,938):
        box(d,(x,248,23,223),"#a29980",STONE,2)
        box(d,(x-3,246,29,10),"#c3b696",STONE)
        box(d,(x-4,458,31,13),"#a4997e",STONE)
    stone_floor(d,(118,604,846,137),"#ddd1b7",32)
    for x in (180,335,820,900):
        furniture(d,"tub",(x,710,21,22))
    d.line((117,604,510,604),fill=STONE,width=7)
    d.line((665,604,965,604),fill=STONE,width=7)
    arrow(d,[(588,807),(588,701),(588,615)],TEAL)
    text(d,660,794,"外庭院来路",20,MUTED)
    text(d,588,575,"主楼南门",22,INK,"mm",True)
    y=note(d,1070,252,"室内外对位","门洞从外廊与大厅两张图对应，经同一门槛进出。路过外廊时可以看见院子，进厅后转入室内构图。",330)
    y=note(d,1070,y,"等候与遮雨","有顶廊下两侧留给等候的人和少量盆栽。桌椅、盆栽和廊柱脚都退开门洞中轴。",330)
    note(d,1070,y,"局部遮挡","保留廊柱前后关系。远处院景借廊间开口显露，玩家通过门槛后才展开大厅。",330)
    atlas_finish(image,"南门接待外廊","36","连接空间","外庭院与大厅之间的门槛、遮雨外廊和等候位置。")

def html_index():
    import json
    sections=[]
    groups=["城堡与野外","楼层平面","房间","连接空间"]
    for group in groups:
        cards=[]
        for category,title,path,desc in sorted(PAGES,key=lambda item:item[2]):
            if category!=group or path==PAGES[0][2]:continue
            cards.append(f'<figure><a href="{escape(path)}"><img loading="lazy" src="{escape(path)}" alt="{escape(title)}"></a><figcaption><a href="{escape(path)}">{escape(title)}</a><p>{escape(desc)}</p></figcaption></figure>')
        sections.append(f'<section id="{group}"><h2>{group}</h2><div class="grid">{"".join(cards)}</div></section>')
    hero=PAGES[0][2]
    route_links="".join(f'<a href="#{g}">{g}</a>' for g in groups)
    html=f'''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>普里森堡地图图册</title><style>
:root{{color-scheme:light}}*{{box-sizing:border-box}}
body{{margin:0;background:#f4f0e5;color:#263c3a;font:16px/1.6 system-ui,"Microsoft YaHei",sans-serif}}
main{{max-width:1260px;margin:auto;padding:34px max(18px,3.1vw) 65px}}
h1{{font-size:clamp(32px,5.5vw,58px);line-height:1.15;margin:0 0 12px}}
h2{{font-size:29px;margin:26px 0 12px}}p{{max-width:82ch;margin:0 0 10px}}
a{{color:#25685f}}nav{{display:flex;flex-wrap:wrap;gap:10px 20px;padding:14px 0 20px}}
nav a{{font-weight:700;text-decoration-thickness:1px;text-underline-offset:4px}}
.hero{{display:block;border:1px solid #aaaf9c;border-radius:4px;overflow:hidden}}
img{{width:100%;height:auto;display:block}}.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(260px,100%),1fr));gap:16px}}
figure{{margin:0;border:1px solid #c1bcaa;background:#f8f4e9;border-radius:4px;overflow:hidden}}
figcaption{{padding:10px 13px 12px}}figcaption a{{font-size:18px;font-weight:700}}figcaption p{{color:#52655e;font-size:14px;margin:4px 0 0}}
aside{{background:#e8e4d5;padding:14px 18px;margin-top:26px;border-left:4px solid #7f8c73}}
</style><main><h1>普里森堡地图图册</h1>
<p>从城堡与森林总览进入各层平面。点开任意缩略图可查看原尺寸。</p>
<nav aria-label="图纸分类">{route_links}</nav>
<a class="hero" href="{hero}"><img src="{hero}" alt="从南偏东俯看的普里森堡城堡鸟瞰"></a>
{"".join(sections)}
<aside><h2>图纸依据</h2>
<p>小说第一至三章用于抵达、大厅和日常勤务，第四至九章用于出猎、林地和营地，第十一章用于二楼藏书室。主楼楼层采用已有作者确认稿，其中布朗居室在二楼。</p>
<p>主楼南门在总图上偏西，正对大厅中轴。东翼门、楼梯回折、森林岔路与营地分区属于这一版设计。尺寸以设计格表达，门宽、楼梯净空、角色站位和遮挡需在游戏白盒中验证。</p>
<p>参照带勤务分隔的大厅空间关系。 <a href="https://production.english-heritage.org.uk/members-area/members-magazine/feasts-stokesay/">English Heritage · 斯托克赛城堡大厅</a></p></aside>
</main></html>'''
    (ROOT/"打开地图图册.html").write_text(html,encoding="utf-8")
    (ROOT/"图纸清单.json").write_text(json.dumps(PAGES,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    for _,_,path,_ in PAGES:
        with Image.open(ROOT/path) as image:
            assert image.size==(W,H)
            image.verify()
    print(f"Verified {len(PAGES)} PNG sheets and {len(PAGES)} index links.")

HALL_GROUP=[HALL,WASH]

if __name__=="__main__":
    checks()
    birds_eye()
    castle_ground()
    draw_floors()
    for i,r in enumerate([*HALL_GROUP,KITCHEN,STORE,BARRACKS,GATE,*F2,*F3,ATTIC],7):
        draw_individual(r,i,"房间")
    corridors()
    stairs()
    garden()
    woodland()
    camp()
    gatesheet()
    fishbone_inset()
    gallery()
    html_index()
