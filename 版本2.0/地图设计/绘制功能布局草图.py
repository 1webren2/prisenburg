"""Draw an original functional zoning diagram, not pixel environment artwork."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "普里森堡_功能布局草图_v1.png"
im = Image.new("RGB", (1600, 1200), "#eee9de")
d = ImageDraw.Draw(im)
font_path = "C:/Windows/Fonts/msyh.ttc"
def font(size): return ImageFont.truetype(font_path, size)
def text(at, s, size=22, fill="#283638"):
    d.text(at, s, font=font(size), fill=fill, spacing=9)
def center(box, lines, size=21):
    x1,y1,x2,y2=box
    rows=lines.split("\n")
    top=(y1+y2-len(rows)*(size+9))/2
    for k,line in enumerate(rows):
        length=d.textlength(line,font=font(size))
        text(((x1+x2-length)/2,top+k*(size+9)),line,size)
O=(120,165)
S=10
def xy(x,y): return (O[0]+x*S,O[1]+y*S)
def rect(x,y,w,h,fill,outline=None,width=2):
    box=(*xy(x,y),*xy(x+w,y+h))
    d.rectangle(box,fill=fill,outline=outline,width=width)
    return box
def path(points,fill="#c7b790",width=28):
    d.line([xy(*p) for p in points],fill=fill,width=width,joint="curve")
def arrow(points,fill="#306779",width=4):
    pts=[xy(*p) for p in points]
    d.line(pts,fill=fill,width=width)
    import math
    a,b=pts[-2:]
    ang=math.atan2(b[1]-a[1],b[0]-a[0])
    d.polygon([b,(b[0]-13*math.cos(ang-.5),b[1]-13*math.sin(ang-.5)),(b[0]-13*math.cos(ang+.5),b[1]-13*math.sin(ang+.5))],fill=fill)

d.rectangle((26,26,1573,1173),outline="#8e968c",width=2)
text((55,48),"普里森堡  /  功能布局草图",39)
text((57,105),"v1 · 设计补充与原文依据分开记录 · 俯视关系图，不是游戏像素成图",21)
# Map ground and schematic grid.
rect(-3,-3,78,73,"#c7cbb9")
rect(3,3,66,62,"#ded4b8")
for x in range(4,69,4): d.line([xy(x,4),xy(x,65)],fill="#d6cdb5")
for y in range(4,66,4): d.line([xy(4,y),xy(68,y)],fill="#d6cdb5")
# Main and service routes, deliberately clear through courtyard.
path([(36,67),(36,20)],width=60)
path([(18,39),(36,39),(58,39)],width=38)
path([(20,18),(22,18),(22,25),(36,25)],width=30)
# Buildings.
center(rect(24,6,28,14,"#85939b","#364c56",3),"06 三层主楼＋阁楼\n南向入口 / 一楼大厅",21)
center(rect(7,6,13,16,"#a7b39a","#61765e",2),"08 小花园\n遮窗树木",19)
center(rect(52,6,14,16,"#b3a68e","#6e6251",2),"07 勤务侧翼\n厨房 / 库房",19)
center(rect(55,27,11,15,"#c5bbaa","#8d7c68",2),"晾洗小院",18)
center(rect(7,30,13,17,"#b3a68e","#6e6251",2),"05 佣兵宿舍\n门朝庭院",18)
rect(33,18,6,2,"#3b5a61")
rect(19,36,1,6,"#3b5a61")
text(xy(25,43),"04 外庭院",23)
text(xy(24,47),"通行 / 搬运 / 相遇",16)
# Curtain wall enclosure and front gate.
for x,y,w,h in [(0,0,72,3),(0,0,3,68),(69,0,3,68),(0,65,30,3),(42,65,30,3)]:
    rect(x,y,w,h,"#6b7270","#4d5555")
for cx,cy in [(3,3),(69,3),(3,65),(69,65)]:
    a=xy(cx-3,cy-3); b=xy(cx+3,cy+3)
    d.ellipse((*a,*b),fill="#7c8583",outline="#3d4a4c",width=3)
rect(30,59,12,9,"#7d898c","#3d4a4c",3)
rect(33,59,6,9,"#b9ac8e")
text(xy(20,61),"03 门楼",20)
# Entrance ditch and working wooden bridge.
rect(-3,70,78,7,"#848477","#5d665f")
text(xy(1,71),"入口段防御沟（暂按干沟）",17,"#ffffff")
rect(33,68,6,12,"#aa845b","#5b4b38",2)
for y in range(68,80): d.line([xy(33,y),xy(39,y)],fill="#7f5f41",width=2)
text(xy(41,76),"02 吊桥",20)
path([(36,80),(36,85),(47,91),(60,94)],fill="#bca782",width=60)
text(xy(45,86),"01 林间来路",21)
arrow([(60,94),(47,91),(36,85),(36,80)],width=4)
arrow([(36,66),(36,54),(36,27),(36,21)],width=4)
# Two operational branches with understated arrows.
arrow([(36,39),(23,39),(21,39)],fill="#7b7862",width=3)
arrow([(40,39),(51,39),(54,39)],fill="#7b7862",width=3)
text((75,1100),"方位、围合形状、塔楼数量、占地与附属翼均为设计补充。",20)
text((75,1133),"32px工作网格；围合约72×68格为白盒试值，非历史测绘或最终地图尺寸。",17)
# North marker and right hand information column.
d.line((912,230,912,178),fill="#324954",width=4)
d.polygon([(912,166),(902,186),(922,186)],fill="#324954")
text((900,134),"N",22)
d.line((983,155,983,1110),fill="#b2b4a7",width=2)
text((1025,177),"主楼楼层关系",28)
floors=[
("阁楼","女仆公共隔间","#d4c6af"),
("三楼","奥布里 / 布朗 / 两位小姐居室\n教室，与居住走廊相邻","#c4cdd0"),
("二楼","书房 / 专门仆役居住区\n药师卧室不等于药房","#b7c7ca"),
("一楼","大厅 / 长桌 / 高台\n洗衣房与相接勤务空间","#b4c3b6")]
yy=233
for title,body,color in floors:
    d.rounded_rectangle((1025,yy,1520,yy+123),radius=8,fill=color,outline="#89958e",width=1)
    text((1046,yy+15),title,24)
    text((1130,yy+18),body,19)
    yy+=138
text((1025,816),"先制作的可玩链条",25)
for y,s in [(865,"林路 → 吊桥 / 门楼 → 外庭院"),(902,"→ 大厅 / 楼梯 → 书房 / 教室")]: text((1025,y),s,20)
text((1025,968),"读图边界",24)
text((1025,1010),"俯视图只说明邻接，不是屋顶图。\n原文未定水壕，暂画干沟。\n马棚、厨房翼位置为设计预留。",18)
im.save(OUT)
print(OUT)

