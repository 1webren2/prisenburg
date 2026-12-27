extends RefCounted

const Mat = preload("res://scripts/great_hall_material.gd")
const Service = preload("res://scripts/hall_service.gd")
static var view := preload("res://scripts/great_hall_view.gd").new()
const FLOOR = Rect2(120,460,920,380)

static func draw(c: CanvasItem, residential: bool):
	c.draw_rect(Rect2(-700,-1400,2600,3700),Color("15191b"))
	Mat.cover(c,FLOOR,Mat.FLOOR,Vector2(225,268),Color("ada99b"))
	if residential:
		Mat.cover(c,FLOOR.grow(-19),Mat.OAK,Vector2(193,165),Color("c7ad90"))
	else:
		for y in [498,790]:
			Mat.cover(c,Rect2(120,y,920,10),Mat.SANDSTONE,Vector2(137,70),Color("b8a98e"))
	Mat.runner(c,Rect2(237,550,676,128))
	for x in [120,1022]:
		view.block(c,Rect2(x,460,18,380),0,42,Mat.ASHLAR,Color("b9ad92"))
		view.block(c,Rect2(x-1,460,20,380),42,46,Mat.SANDSTONE,Color("c1b297"))
	Mat.cover(c,Rect2(120,222,920,238),Mat.ASHLAR,Vector2(252,238),Color("aeaa96"))
	view.block(c,Rect2(118,432,924,30),172,178,Mat.SANDSTONE,Color("b8a687"))
	# Recessed oak dado and a continuous moulded rail.
	Mat.cover(c,Rect2(138,393,884,67),Mat.OAK,Vector2(173,87),Color("977964"))
	for x in range(146,995,44):
		c.draw_rect(Rect2(x,402,37,49),Color("21160e"),false,2)
		c.draw_rect(Rect2(x+2,405,33,44),Color("785438"),false,1)
	for y in [390,452]:
		Mat.cover(c,Rect2(137,y,886,9),Mat.OAK,Vector2(155,20),Color("c5a488"))
		c.draw_line(Vector2(138,y),Vector2(1022,y),Color("937551"),1.4)
	for x in ([160,416,682,980] if residential else [170,385,625,974]):
		pier(c,x)
	for x in ([371,632,750] if residential else [232,715,885]):
		sconce(c,x)
	if residential:
		for x in [210,470,915]:
			window(c,x)
	else:
		for x in [300,505]:
			window(c,x)
		for x in [443,568]:
			banner(c,x)
	view.block(c,Rect2(120,835,920,14),0,15,Mat.SANDSTONE,Color("b19c81"))
	stairs(c,176,not residential)
	if not residential:stairs(c,963,false)

static func pier(c: CanvasItem, x: float):
	Mat.pool(c,Vector2(x,462),Vector2(48,26),Color(0.07,0.04,0.02,0.6))
	for i in range(6):
		view.block(c,Rect2(x-11,451,22,19),i*26,i*26+25.6,Mat.SANDSTONE,Color("ab9b81"))
	for h in [0,9,151,158]:
		var w := 18 if h==0 or h==158 else 14
		view.block(c,Rect2(x-w,450,w*2,24),h,h+8,Mat.SANDSTONE,Color("cfbfa3"))
		c.draw_line(view.at_height(Vector2(x-w,474),h+7),view.at_height(Vector2(x+w,474),h+7),Color("ac9266"),1)

static func sconce(c: CanvasItem, x: float):
	Mat.pool(c,Vector2(x,329),Vector2(64,115),Color(1,0.58,0.18,0.28))
	view.block(c,Rect2(x-10,452,20,18),68,74,Mat.OAK,Color("dfbe87"))
	c.draw_set_transform(view.at_height(Vector2(x,466),74))
	Service.setting(c,"candle",false)
	c.draw_set_transform(Vector2.ZERO)

static func banner(c: CanvasItem,x: float):
	Mat.cover(c,Rect2(x-23,251,46,126),Mat.DAMASK,Vector2(46,126))
	c.draw_rect(Rect2(x-21,254,42,120),Color("947240"),false,1)
	c.draw_line(Vector2(x-29,249),Vector2(x+29,249),Color("b08b4e"),3)
	for i in range(-20,22,4):
		c.draw_line(Vector2(x+i,377),Vector2(x+i,384),Color("ac905a"),1.5)

static func window(c: CanvasItem,x: float):
	var base := Vector2(x,367)
	c.draw_set_transform(base,0,Vector2(1,1/view.GROUND.y.y))
	for r in [25,21,18]:
		var tint := Color("312e26") if r==25 else (Color("aa987e") if r==21 else Color("557780"))
		c.draw_circle(Vector2(0,-65),r,tint)
		c.draw_rect(Rect2(-r,-65,r*2,66),tint)
	for row in range(8):
		for col in range(4):
			var p:=Vector2(-13.5+9*col,-5-10*row)
			if row==7 and absf(p.x)>10:continue
			c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*4,p+Vector2.DOWN*5,p+Vector2.LEFT*4]),Color("b5cfd0") if (row+col)%3 else Color("dfdbc0"))
	c.draw_line(Vector2(0,-83),Vector2.ZERO,Color("473f33"),3)
	c.draw_line(Vector2(-18,-62),Vector2(18,-62),Color("473f33"),3)
	c.draw_set_transform(Vector2.ZERO)
	view.block(c,Rect2(x-28,450,56,19),64,69,Mat.SANDSTONE,Color("ddc9a6"))
	Mat.pool(c,Vector2(x,508),Vector2(85,155),Color(0.75,0.86,1.0,0.2))

static func stairs(c: CanvasItem,x: float,up: bool):
	# The first tread sits directly under the automatic transition zone.
	c.draw_rect(Rect2(x-40,700,80,114),Color("161411"))
	for i in range(8):
		var y:=702+i*14
		var depth:=7-i if up else i
		var tint:=Color("decaac").darkened(depth*0.095)
		Mat.cover(c,Rect2(x-37,y,74,10),Mat.SANDSTONE,Vector2(86,29),tint)
		c.draw_line(Vector2(x-37,y+10),Vector2(x+37,y+10),tint.darkened(0.15),1.3)
		Mat.cover(c,Rect2(x-37,y+11,74,3),Mat.ASHLAR,Vector2(91,21),tint.darkened(0.25))
	for side in [-1,1]:
		var edge:float=x+side*41
		view.block(c,Rect2(edge-4,701,8,115),0,10,Mat.SANDSTONE,Color("c0aa8c"))
		for y in [714,815]:
			view.block(c,Rect2(edge-6,y-10,12,14),0,22,Mat.ASHLAR,Color("b5a78d"))
			view.block(c,Rect2(edge-8,y-12,16,17),22,25,Mat.SANDSTONE,Color("dbc39b"))
