extends RefCounted
# Original scene drawing. No downloaded environment atlas is used here.
const D=preload("res://scripts/world_projection.gd").DEPTH
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const GALLERY_FLOOR=Gallery.FLOOR
const GALLERY_END_WALL=Gallery.END_WALL
const STONE=[Color("596466"),Color("657073"),Color("6c7777"),Color("606d70")]

static func p(x: float,y: float,z=0.0) -> Vector2: return Vector2(x,y-z/D)
static func poly(c: CanvasItem,points: Array,color: Color): c.draw_colored_polygon(PackedVector2Array(points),color)
static func block(c: CanvasItem,x: float,y: float,w: float,h: float,color: String): c.draw_rect(Rect2(x,y,w,h),Color(color))
static func stone(c: CanvasItem,rect: Rect2):
	preload("res://scripts/castle_masonry.gd").draw_wall(c,rect)

static func paving(c: CanvasItem,rect: Rect2,inside=false):
	preload("res://scripts/limestone_paving.gd").draw_floor(c,rect)

static func window(c: CanvasItem,x: float,base: float,z: float):
	var y=base-z/D
	block(c,x-17,y-57/D,34,60/D,"9a9b83")
	block(c,x-13,y-53/D,26,52/D,"263b40")
	block(c,x-11,y-50/D,21,44/D,"485b59")
	block(c,x-1,y-53/D,3,52/D,"8d9077")
	block(c,x-13,y-24/D,26,3/D,"8d9077")
	block(c,x-21,y,42,5/D,"b1ac91")
	for xx in [-7,7]: c.draw_line(Vector2(x+xx,y-46/D),Vector2(x+xx-4,y-34/D),Color("72847c"),1)

static func facade(c: CanvasItem,left: float,right: float,base: float,height: float):
	stone(c,Rect2(left,base-height/D,right-left,height/D))
	block(c,left,base-12/D,right-left,12/D,"414f51")
	block(c,left,base-15/D,right-left,3/D,"929685")
	for x in range(int(left)+14,int(right),140):
		block(c,x,base-height/D,12,height/D,"79817b")
		block(c,x+10,base-height/D,4,height/D,"3e5053")

static func roof(c: CanvasItem,left: float,right: float,base: float,height: float):
	var texture=preload("res://assets/environment/castle_v1/architecture.png")
	var ridge=base-70
	# Roof thickness and its continuous eave shadow remain structural geometry.
	poly(c,[p(left-12,base-140,height),p(right+12,base-140,height),p(right+12,ridge,height+60),p(left-12,ridge,height+60)],Color("424b51"))
	for row in range(5):
		var t0=row/5.0;var t1=(row+1)/5.0
		for x in range(int(left)-12,int(right)+12,80):
			var end=minf(x+80,right+12)
			var a=p(x,lerpf(ridge,base,t0),lerpf(height+60,height,t0))
			var b=p(end,lerpf(ridge,base,t0),lerpf(height+60,height,t0))
			var d=p(x,lerpf(ridge,base,t1),lerpf(height+60,height,t1))
			var e=p(end,lerpf(ridge,base,t1),lerpf(height+60,height,t1))
			var uv=PackedVector2Array([Vector2(130,112),Vector2(130+end-x,112),Vector2(130+end-x,130),Vector2(130,130)])
			for i in range(uv.size()): uv[i]/=texture.get_size()
			c.draw_polygon(PackedVector2Array([a,b,e,d]),PackedColorArray([Color.WHITE]),uv,texture)
	c.draw_line(p(left-14,ridge,height+60),p(right+14,ridge,height+60),Color("aaa58d"),3)
	c.draw_line(p(left-12,base,height),p(right+12,base,height),Color("333a39"),5)
	poly(c,[p(right,base,height),p(right,base-140,height),p(right,ridge,height+60)],Color("454b4a"))

static func shrub(c: CanvasItem,at: Vector2,size=36.0,flower=false):
	var outline=[]
	for i in range(18):
		var a=i*TAU/18
		outline.append(at+Vector2(cos(a)*size*0.57,sin(a)*size*0.40/D))
	poly(c,outline,Color("2e483a"))
	for i in range(38):
		var a=i*2.399
		var radius=sqrt(float(i)/38)*size*0.46
		var xy=at+Vector2(cos(a)*radius,sin(a)*radius*0.72/D)
		var shade=[Color("405d40"),Color("566f47"),Color("6c8052")][i%3]
		if xy.y>at.y+size*0.1: shade=shade.darkened(0.18)
		c.draw_rect(Rect2(xy.snapped(Vector2(2,2)),Vector2(8,6/D)),shade)
		if flower and i%5==0:
			c.draw_rect(Rect2(xy,Vector2(4,3)),Color("bf9b91"))
			c.draw_rect(Rect2(xy+Vector2(1,-1),Vector2(2,2)),Color("e1c5ab"))

static func planter(c: CanvasItem,wide=false):
	var w=62 if wide else 40
	block(c,-w/2,-28/D,w,27/D,"80715b")
	block(c,-w/2+2,-25/D,5,22/D,"ad9572")
	block(c,w/2-5,-26/D,5,25/D,"4e594b")
	block(c,-w/2-3,-31/D,w+6,5/D,"b3a17e")
	block(c,-w/2+1,-31/D,w-2,2/D,"3f4934")
	if wide:
		shrub(c,Vector2(-17,-39/D),25,true);shrub(c,Vector2(16,-40/D),27,true)
	else:
		block(c,-1,-61/D,3,33/D,"665a3e")
		shrub(c,Vector2(-2,-57/D),40)

static func courtyard(c: CanvasItem):
	c.draw_rect(Rect2(-200,-500,1600,1900),Color("394b50"))
	paving(c,Rect2(-180,300,1520,1050))
	# An inhabited continuous range extends OUTSIDE the camera, not a
	# free-standing display wall whose rectangular cut edge is exposed.
	facade(c,-180,1330,390,278)
	for x in [-80,100,300,460,865,1040,1210]: window(c,x,390,126)
	for x in [190,510,805,1135]:
		block(c,x,390-250/D,22,250/D,"74807a")
		block(c,x+18,390-250/D,9,250/D,"3d5053")
	# West domestic range and east bakehouse overlap the rear range by
	# an actual pitched roof volume, instead of a disconnected wall cap.
	facade(c,-180,552,730,162);roof(c,-180,552,730,162)
	for x in [90,440]: window(c,x,730,38)
	facade(c,830,1330,700,175);roof(c,830,1330,700,175)
	for x in [890,1165]: window(c,x,700,46)
	stone(c,Rect2(1090,700-278/D,27,90/D))
	block(c,1086,700-282/D,35,6/D,"a3977f")
	# Wet reception lane, drain, thresholds and working-yard wear share
	# one light direction and a single ground plane.
	for y in range(470,1240,28):
		block(c,782,y,10,18,"4a605e")
		block(c,785,y+2,4,2,"96a79a")
	for at in [Vector2(600,810),Vector2(720,1050),Vector2(920,880)]:
		poly(c,[at+Vector2(-32,0),at+Vector2(8,-9),at+Vector2(46,0),at+Vector2(13,11)],Color(0.50,0.64,0.63,0.22))
	for x in range(-50,520,38):
		if posmod(x,3)==0: shrub(c,Vector2(x,748),19)

static func gallery(c: CanvasItem):
	Gallery.draw_gallery(c)
