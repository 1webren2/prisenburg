extends RefCounted

const D=preload("res://scripts/world_projection.gd").DEPTH
static var View := preload("res://scripts/great_hall_view.gd").new()
const Mat=preload("res://scripts/great_hall_material.gd")
const Dais=preload("res://scripts/opening_hall_dais.gd")
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const AISLE_X=640.0
const SOUTH_Y=1180.0
const DOOR_WIDTH=136.0
const DOOR_HEIGHT=174.0
const DOOR=Vector2(AISLE_X,SOUTH_Y)
const DOOR_APPROACH=Vector2(AISLE_X,1102)
const OUTSIDE_THRESHOLD=Vector2(AISLE_X,SOUTH_Y+15)
const SIDE_OPENING=Vector2(970,1106)
const WASH_DOOR=Rect2(997,972,78,34)
const WASH_SHELL=Rect2(980,577,239,429)
const WASH_ROOM=Rect2(981,608,WASH_SHELL.end.x-18-981,WASH_DOOR.position.y-608)
const WASH_WALL_HEIGHT=129.0
const WASH_FROM_HALL=Rect2(1006,978,60,28)
const WASH_HALL_RETURN=Vector2(1036,1055)
const TABLE_FRONT_Y=957.0
const TABLE_X=[AISLE_X-142.0,AISLE_X+142.0]
const BENCH_OFFSET=69.0
const STAIR_LEFT=WASH_SHELL.end.x
const STAIR_RIGHT=STAIR_LEFT+100.0
const STAIR_TREAD_RIGHT=STAIR_RIGHT-12.0
const STAIR_X=(STAIR_LEFT+STAIR_TREAD_RIGHT)/2.0
const STAIR_ARCH_Y=722.0
const STAIR_RUN=18.0
const STAIR_COUNT=13
const STAIR_END=WASH_DOOR.end.y
const STAIR_START=STAIR_END-STAIR_RUN*STAIR_COUNT
const STAIR_RISE=4.6
const STAIR_TOP=Vector2(STAIR_X,STAIR_ARCH_Y+42.0)
const STAIR_FOOT=Vector2(STAIR_X,STAIR_END+24.0)
const EAST_WALL=Rect2(STAIR_TREAD_RIGHT,STAIR_ARCH_Y-18,STAIR_RIGHT-STAIR_TREAD_RIGHT,SOUTH_Y-STAIR_ARCH_Y+18)
const FLOOR=Rect2(210,535,STAIR_RIGHT-210,690)
const SERVICE_LANDING=Rect2(981,STAIR_END,STAIR_TREAD_RIGHT-981,SOUTH_Y-STAIR_END)
const WASH_JAMBS=[
	Rect2(WASH_SHELL.position.x,WASH_DOOR.position.y,WASH_DOOR.position.x-WASH_SHELL.position.x,WASH_DOOR.size.y),
	Rect2(WASH_DOOR.end.x,WASH_DOOR.position.y,WASH_SHELL.end.x-WASH_DOOR.end.x,WASH_DOOR.size.y),
]

# The stones are continuous across the cutaway. These same spans block feet
# in the playable visit and leave only the three actual openings traversable.
const INNER_WALLS=[
	Rect2(918,535,63,512),Rect2(958,1162,23,18),
	Rect2(210,1180,362,23),Rect2(708,1180,STAIR_RIGHT-708,23),
]
const SOUTH_WALLS_START=2

static func can_see_hall(at: Vector2) -> bool:
	return at.x<=INNER_WALLS[0].end.x

static func frame_player(camera: Camera2D,actor: Node2D,delta: float):
	var viewport_size=camera.get_viewport_rect().size
	var zoom=maxf(1.24,viewport_size.x/970.0)
	camera.zoom=Vector2.ONE*zoom
	var half=viewport_size/(2.0*zoom)
	var stage:=actor.get_parent() as Node2D
	var north:=stage.to_global(Vector2(190,330)).y-200
	var south:=stage.to_global(Vector2(STAIR_RIGHT,1260)).y
	var target:=actor.global_position-Vector2(0,42)
	target.y=clampf(target.y,north+half.y,maxf(north+half.y,south-half.y))
	camera.position=camera.position.lerp(target,1.0-exp(-8.0*delta)) if delta>0 else target
	camera.force_update_scroll()

static func stair_elevation(y: float) -> float:
	var step=clampf((y-STAIR_START)/STAIR_RUN,0.0,STAIR_COUNT)
	return (STAIR_COUNT-step)*STAIR_RISE

static func relocate_previous_stair_position(point: Vector2) -> Vector2:
	# Existing positions saved on the old east flight fall inside the wider
	# laundry. Move that narrow band onto the corresponding part of the stair.
	if not Rect2(1167,756,113,250).has_point(point):
		return point
	var progress:=clampf(inverse_lerp(801.0,1006.0,point.y),0.0,1.0)
	return Vector2(clampf(point.x+52.0,STAIR_LEFT+16,STAIR_TREAD_RIGHT-16),lerpf(STAIR_TOP.y,STAIR_END,progress))

static func draw_base(canvas: CanvasItem):
	Mat.cover(canvas,Rect2(190,330,790,850),Mat.FLOOR,Vector2(364,391),Color("b9beb0"))
	Mat.cover(canvas,SERVICE_LANDING,Mat.FLOOR,Vector2(257,205),Color("beb8a7"))
	Gallery.material(canvas,Rect2(190,SOUTH_Y+17,STAIR_RIGHT-190,269),3,Vector2(443,500),Color("89927d"))
	Mat.pool(canvas,Vector2(AISLE_X-164,1284),Vector2(122,145),Color(0.07,0.10,0.085,0.39))
	Mat.pool(canvas,Vector2(AISLE_X+195,1289),Vector2(155,157),Color(0.07,0.10,0.085,0.40))
	var apron:=Rect2(AISLE_X-156,SOUTH_Y,312,154)
	Mat.cover(canvas,apron,Mat.FLOOR,Vector2(245,238),Color("c0beb1"))
	View.block(canvas,Rect2(apron.position.x,apron.end.y,apron.size.x,15),-10,1,Mat.SANDSTONE,Color("807964"))
	for side in [apron.position.x+11,apron.end.x-11]:
		View.block(canvas,Rect2(side-10,1270,20,24),0,69,Mat.ASHLAR,Color("bbb19b"))
	for rect in [Rect2(210,535,12,645),Rect2(899,535,12,645),Rect2(222,555,677,12),Rect2(222,1148,677,12)]:
		Mat.cover(canvas,rect,Mat.SANDSTONE,Vector2(145,80),Color("aca391"))
	Mat.runner(canvas,Rect2(AISLE_X-53,575,106,485))
	for x in [285.0,905.0]:
		Mat.pool(canvas,Vector2(x,700),Vector2(128,260),Color(0.94,0.79,0.50,0.18))
	Mat.pool(canvas,Vector2(553,748),Vector2(278,430),Color(0.79,0.82,0.83,0.11))
	Mat.pool(canvas,Vector2(645,1082),Vector2(200,178),Color(0.65,0.77,0.87,0.18))
	Mat.pool(canvas,Vector2(1112,1112),Vector2(144,94),Color(1.0,0.69,0.41,0.20))

static func draw_audience_architecture(canvas: CanvasItem):
	var rear:=Rect2(190,306,791,24)
	View.block(canvas,rear,0,154,Mat.ASHLAR,Color("c7c3b5"))
	for elevation in [52.0,148.0]:
		View.block(canvas,rear.grow_individual(0,3,0,6),elevation-5,elevation,Mat.SANDSTONE,Color("bdb29e"))
	View.block(canvas,Rect2(190,330,20,850),0,64,Mat.ASHLAR,Color("c4bca8"))
	View.block(canvas,Rect2(190,330,20,850).grow(2),61,68,Mat.SANDSTONE,Color("c7baa0"))
	var platform:=Dais.FOOTPRINT
	View.block(canvas,platform,0,Dais.HEIGHT_PX,Mat.OAK,Color("a49987"),Vector2(510,144))
	View.block(canvas,Rect2(platform.position.x,platform.end.y-9,platform.size.x,9),Dais.HEIGHT_PX-4,Dais.HEIGHT_PX+1,Mat.SANDSTONE,Color("ad9b7a"))
	Mat.runner(canvas,Rect2(View.at_height(Vector2(394,344),Dais.HEIGHT_PX),Vector2(492,177)))
	Mat.pool(canvas,View.at_height(Vector2(340,380),Dais.HEIGHT_PX),Vector2(160,110),Color(1.0,0.63,0.33,0.27))
	Mat.pool(canvas,View.at_height(Vector2(680,403),Dais.HEIGHT_PX),Vector2(190,145),Color(1.0,0.80,0.49,0.19))
	for i in range(4):
		var top: float=Dais.HEIGHT_PX-i*7.0
		View.block(canvas,Rect2(560,platform.end.y+i*Dais.STEP_RUN,Dais.STAIR_WIDTH,Dais.STEP_RUN),0,top,Mat.SANDSTONE,Color("b5afa0"))
		var lip:=View.at_height(Vector2(560,platform.end.y+(i+1)*Dais.STEP_RUN),top)
		canvas.draw_line(lip,lip+Vector2(Dais.STAIR_WIDTH,0),Color("c8bfa9"),1.2)

static func draw_partitions(canvas: CanvasItem):
	for i in range(INNER_WALLS.size()):
		var base: Rect2=INNER_WALLS[i]
		if i>=SOUTH_WALLS_START:
			draw_cutaway_wall(canvas,base,31)
		elif i<2:
			draw_cutaway_wall(canvas,base,32)
	draw_cutaway_wall(canvas,Rect2(EAST_WALL.position.x,STAIR_END,EAST_WALL.size.x,SOUTH_Y-STAIR_END),33)
	var hall_door=Rect2(INNER_WALLS[0].position.x,INNER_WALLS[0].end.y,INNER_WALLS[0].size.x,INNER_WALLS[1].position.y-INNER_WALLS[0].end.y)
	View.block(canvas,hall_door,0,2,Mat.SANDSTONE,Color("c9bda3"))
	for jamb in [Vector2(969,hall_door.position.y-5),Vector2(969,hall_door.end.y+3)]:
		View.block(canvas,Rect2(jamb-Vector2(9,8),Vector2(18,16)),0,52,Mat.ASHLAR,Color("c3b4a0"))
		View.block(canvas,Rect2(jamb-Vector2(11,9),Vector2(22,18)),48,55,Mat.SANDSTONE,Color("cdb796"))
	var sconce:=Vector2(STAIR_LEFT-18,STAIR_END+3)
	var flame:=View.at_height(sconce,69)
	Mat.pool(canvas,flame,Vector2(31,52),Color(1.0,0.61,0.25,0.40))
	View.block(canvas,Rect2(sconce-Vector2(5,4),Vector2(10,8)),57,63,Mat.OAK,Color("a47c4f"))
	var fire:=PackedVector2Array()
	for point in [Vector2(-3,3),Vector2(-4,-2),Vector2(0,-11),Vector2(4,-1),Vector2(3,3)]:
		fire.append(flame+View.inverse*point)
	canvas.draw_colored_polygon(fire,Color("ffd799"))

static func draw_laundry_exterior(canvas: CanvasItem, door_fraction: float):
	var left:=WASH_SHELL.position.x
	var front:=WASH_SHELL.end.y
	var right:=WASH_SHELL.end.x
	var rear:=WASH_SHELL.position.y
	var lintel:=94.0
	# The long wall shares its footprint with the boundary of the stair.
	for wall in [Rect2(right-18,rear,18,front-rear),Rect2(left,rear,18,front-rear)]+WASH_JAMBS:
		View.block(canvas,wall,0,WASH_WALL_HEIGHT,Mat.ASHLAR,Color("c8bfab"))
	View.block(canvas,WASH_DOOR,lintel,WASH_WALL_HEIGHT,Mat.ASHLAR,Color("c8bfab"))
	View.block(canvas,WASH_DOOR,0,2,Mat.SANDSTONE,Color("d4c6ab"))
	var a:=Vector2(WASH_DOOR.position.x+2,front-9)
	var closed_tip:=Vector2(WASH_DOOR.end.x-2,a.y)
	var b:=a+(closed_tip-a).rotated(-door_fraction*1.48)
	canvas.draw_colored_polygon(PackedVector2Array([View.at_height(a,lintel-4),View.at_height(closed_tip,lintel-4),closed_tip,a]),Color("342d24"))
	View.face(canvas,PackedVector2Array([View.at_height(a,lintel-4),View.at_height(b,lintel-4),b,a]),Mat.OAK,Color("928578"))
	for elevation in [23.0,65.0]:
		canvas.draw_line(View.at_height(a,elevation),View.at_height(b,elevation),Color("484441"),3.0)
	canvas.draw_circle(View.at_height(a.lerp(b,0.82),46),3.0,Color("bd9d6e"),false,1.5)
	for x in [WASH_DOOR.position.x-7,WASH_DOOR.end.x]:
		View.block(canvas,Rect2(x,front-7,7,9),0,lintel,Mat.SANDSTONE,Color("cabc9e"))
	View.block(canvas,Rect2(WASH_DOOR.position.x-8,front-7,WASH_DOOR.size.x+16,9),lintel-3,lintel+5,Mat.SANDSTONE,Color("cabc9e"))
	View.block(canvas,WASH_SHELL.grow(4),WASH_WALL_HEIGHT-5,WASH_WALL_HEIGHT,Mat.SANDSTONE,Color("aba28e"),Vector2(175,165))
	# Closed roof and the hall side of the shared wall use distinct materials.
	var roof:=Rect2(View.at_height(WASH_SHELL.position,WASH_WALL_HEIGHT),WASH_SHELL.size)
	Mat.cover(canvas,roof,Mat.OAK,Vector2(235,220),Color("625b4e"))
	for i in range(5):
		View.block(canvas,Rect2(left,rear+9+99*i,right-left,9),WASH_WALL_HEIGHT,WASH_WALL_HEIGHT+3,Mat.OAK,Color("92816a"))

static func draw_cutaway_wall(canvas: CanvasItem,base: Rect2,rise: float):
	canvas.draw_rect(base.grow(5),Color(0.07,0.06,0.045,0.30))
	View.block(canvas,base,0,rise,Mat.ASHLAR,Color("aba89a"))
	View.block(canvas,base.grow(2),rise-4,rise,Mat.SANDSTONE,Color("c5b69e"))

static func draw_stair(canvas: CanvasItem):
	var width:=STAIR_TREAD_RIGHT-STAIR_LEFT
	var landing_height:=STAIR_COUNT*STAIR_RISE
	View.block(canvas,Rect2(STAIR_LEFT,STAIR_ARCH_Y-12,width,STAIR_START-STAIR_ARCH_Y+12),0,landing_height,Mat.SANDSTONE,Color("979990"))
	for row in range(STAIR_COUNT):
		var ground_y=STAIR_START+row*STAIR_RUN
		var elevation:=stair_elevation(ground_y)
		var tread:=Rect2(STAIR_LEFT,ground_y,width,STAIR_RUN)
		View.block(canvas,tread,maxf(0,elevation-STAIR_RISE),elevation,Mat.SANDSTONE,Color("a6a094").lightened(row*0.017))
		var edge:=View.at_height(Vector2(tread.position.x+2,tread.end.y),elevation)
		canvas.draw_line(edge,edge+Vector2(width-3,0),Color("b7aa91"),1.15)
	draw_wall_stair_rail(canvas)
	draw_stair_parapet(canvas,landing_height)
	draw_stair_arch(canvas,landing_height)

static func draw_stair_parapet(canvas: CanvasItem, landing_height: float):
	var inside:=STAIR_TREAD_RIGHT
	var outside:=STAIR_RIGHT
	var rear:=STAIR_ARCH_Y
	var rear_height:=landing_height+33.0
	View.block(canvas,Rect2(inside,rear,outside-inside,STAIR_START-rear),0,rear_height,Mat.ASHLAR,Color("b0a893"))
	var top:=View.at_height(Vector2(outside,STAIR_START),rear_height)
	var foot:=View.at_height(Vector2(outside,STAIR_END),33.0)
	View.face(canvas,PackedVector2Array([top,foot,Vector2(outside,STAIR_END),Vector2(outside,STAIR_START)]),Mat.ASHLAR,Color("9b9280"))
	View.face(canvas,PackedVector2Array([top-Vector2(outside-inside,0),top,foot,foot-Vector2(outside-inside,0)]),Mat.SANDSTONE,Color("b8a98e"))
	for y in [STAIR_START,STAIR_END]:
		var height:=stair_elevation(y)+33.0
		View.block(canvas,Rect2(inside,y-6,outside-inside,12),height-5,height+4,Mat.SANDSTONE,Color("b8ad95"))

static func draw_wall_stair_rail(canvas: CanvasItem):
	# The west edge sits directly against the laundry masonry. Only the iron
	# brackets project from the wall, so the tread edge stays continuous.
	var end_y:=WASH_SHELL.end.y-3.0
	var rear:=View.at_height(Vector2(STAIR_LEFT,STAIR_START),stair_elevation(STAIR_START)+23)
	var front:=View.at_height(Vector2(STAIR_LEFT,end_y),stair_elevation(end_y)+23)
	View.face(canvas,PackedVector2Array([rear,front,front+View.inverse*Vector2(0,7),rear+View.inverse*Vector2(0,7)]),Mat.OAK,Color("bdb39d"))
	for y in [STAIR_START+18.0,STAIR_START+90.0,STAIR_END-38.0]:
		var hook:=View.at_height(Vector2(STAIR_LEFT,y),stair_elevation(y)+17)
		canvas.draw_line(hook,hook+View.inverse*Vector2(3,-5),Color("60574a"),2.5)

static func draw_stair_arch(canvas: CanvasItem, landing_height: float):
	# Both jambs start on the same upper landing. The left one is bonded into
	# the side wall, and the whole arch is drawn in front of the wall surface.
	var y:=STAIR_ARCH_Y
	var left:=STAIR_LEFT+8.0
	var right:=STAIR_TREAD_RIGHT
	var spring:=landing_height+55.0
	var opening:=PackedVector2Array()
	var rim:=PackedVector2Array()
	for i in range(9):
		var angle:=PI-i*PI/8.0
		var x: float=lerpf(left,right,0.5)
		var radius: float=(right-left)/2.0
		opening.append(View.at_height(Vector2(x+cos(angle)*radius,y),spring+sin(angle)*27.0))
		rim.append(View.at_height(Vector2(x+cos(angle)*(radius+8.0),y),spring+sin(angle)*35.0))
	var recess:=opening.duplicate()
	recess.append(View.at_height(Vector2(right,y),landing_height))
	recess.append(View.at_height(Vector2(left,y),landing_height))
	var uv:=PackedVector2Array()
	for point in recess:
		var projected:=View.GROUND*point
		var corner:=View.GROUND*recess[0]
		uv.append(Vector2(0.03,0.10)+(projected-corner)/Vector2(205,210))
	View.face(canvas,recess,Mat.ASHLAR,Color("4e4941"),uv)
	# Show the next rise through the portal with textured treads and risers.
	for step in range(5):
		var depth:=float(step)*13.0
		var height:=landing_height+float(step)*7.0
		var tread:=PackedVector2Array([
			View.at_height(Vector2(left,y-depth-13.0),height),
			View.at_height(Vector2(right,y-depth-13.0),height),
			View.at_height(Vector2(right,y-depth),height),
			View.at_height(Vector2(left,y-depth),height),
		])
		for face in Geometry2D.intersect_polygons(recess,tread):
			var tread_uv:=PackedVector2Array()
			for point in face:
				tread_uv.append(Vector2(0.1,0.1)+(point-tread[0])/Vector2(120,41))
			View.face(canvas,face,Mat.SANDSTONE,Color("a09580").darkened(0.16+step*0.105),tread_uv)
	for i in range(opening.size()-1):
		View.face(canvas,PackedVector2Array([rim[i],rim[i+1],opening[i+1],opening[i]]),Mat.SANDSTONE,Color("b6a98f") if i in [3,4] else Color("a39781"))
		canvas.draw_line(rim[i],opening[i],Color("514b40"),1.0)
	for x in [STAIR_LEFT,right]:
		View.block(canvas,Rect2(x,y-18,9,18),landing_height,spring,Mat.ASHLAR,Color("b1a68f"))
	View.block(canvas,Rect2(left,y,right-left,8),landing_height,landing_height+1.8,Mat.SANDSTONE,Color("b7ae9c"))

