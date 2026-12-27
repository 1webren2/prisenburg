extends RefCounted
const Style=preload("res://scripts/arrival_style.gd")
const D=preload("res://scripts/world_projection.gd").DEPTH
const PALACE=preload("res://assets/environment/lpc/castle.png")
const FLOOR=Rect2(410,300,320,1300)

static func draw_gallery(c: CanvasItem):
	c.draw_rect(Rect2(0,0,1152,1700),Color("252f31"))
	# Pleasure planting: winding gravel walk, grouped shrubs and flowering
	# borders. No crop rows, exposed rectangular soil beds or vegetable plots.
	c.draw_rect(Rect2(748,300,360,1300),Color("53624d"))
	var walk=PackedVector2Array()
	for y in range(310,1601,20): walk.append(Vector2(922+sin(y/150.0)*45,y))
	c.draw_polyline(walk,Color("7b7d67"),48)
	c.draw_polyline(walk,Color("aaa58c"),38)
	for i in range(9):
		var y=365+i*144
		var x=812+sin(i*2.3)*17 if i%2==0 else 1038+sin(i*1.4)*15
		c.draw_texture_rect_region(PALACE,Rect2(x-24,y-25,48,50),Rect2(224,544,32,32),Color("93aa7b"))
		for j in range(3):
			var at=Vector2(x-30+j*23,y+24+sin(j+i)*14)
			c.draw_texture_rect_region(PALACE,Rect2(at,Vector2(24,27)),Rect2(162,586,28,18),Color("c0b39b"))
	Style.floor_tiles(c,FLOOR,true)
	# Solid domestic range to the west; open timber/stone bays to the east.
	Style.wall(c,Rect2(350,160,60,1440))
	c.draw_rect(Rect2(402,300,8,1300),Color("9a9983"))
	Style.wall(c,Rect2(410,100,320,200))
	for y in [360,820,1280,1600]:
		# Coping of the low garden parapet, with openings between columns.
		c.draw_rect(Rect2(727,y,18,minf(450,1600-y)),Color("72786a"))
		c.draw_rect(Rect2(726,y,20,5),Color("adb19a"))
		c.draw_texture_rect_region(PALACE,Rect2(730,y-120/D,40,120/D),Rect2(224,96,32,96),Color("a0a68f"))
		# Roof rafter underside follows the ground depth consistently.
		c.draw_rect(Rect2(410,y-120/D,340,7),Color("57493a"))
		c.draw_rect(Rect2(410,y-120/D,340,2),Color("897859"))
	# Entrance and interior remain walkable, no plant beds across the path.
