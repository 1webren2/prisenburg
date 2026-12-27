extends "res://scripts/play/house_area.gd"

const Plan = preload("res://scripts/hall_floor_plan.gd")
static var View := preload("res://scripts/great_hall_view.gd").new()
const Mat = preload("res://scripts/great_hall_material.gd")
const Worker = preload("res://scripts/play/laundry_worker.gd")
const ENTRY = Vector2(Plan.WASH_HALL_RETURN.x, Plan.WASH_ROOM.end.y-50.0)
const EXIT = Rect2(Plan.WASH_FROM_HALL.position.x, Plan.WASH_DOOR.position.y+2.0, Plan.WASH_FROM_HALL.size.x, Plan.WASH_DOOR.size.y-2.0)
const BASIN = Vector2(1055, 738)
const RINSE = Vector2(1143, 725)
const WATER_BARREL = Vector2(1165, 645)
const HAMPER = Vector2(1008, 820)
const FOLDING_TABLE = Rect2(1134, 833, 57, 98)

var laundry_staff: Array[Node2D] = []

func _ready():
	y_sort_enabled = true
	View.configure(self)
	bounds = Rect2(Plan.WASH_ROOM.position, Vector2(Plan.WASH_ROOM.size.x, Plan.WASH_DOOR.end.y - Plan.WASH_ROOM.position.y))
	sibylla = actor("res://assets/characters/sibylla/walk_servant_v7.png", ENTRY)
	haier = actor("res://assets/characters/haier/walk_child_v4.png", ENTRY + Vector2(64, 3), "res://assets/characters/haier/standing_child_v3.png")
	haier.hide()
	place_vessel(BASIN, Vector2(24, 25), 30.0, "wash")
	place_vessel(RINSE, Vector2(22, 24), 29.0, "rinse")
	place_vessel(WATER_BARREL, Vector2(22, 22), 50.0, "barrel")
	place_vessel(Vector2(1040, 648), Vector2(11, 12), 18.0, "pail")
	place_vessel(HAMPER, Vector2(19, 23), 24.0, "hamper")
	var workbench := Node2D.new()
	workbench.position = Vector2(FOLDING_TABLE.get_center().x,FOLDING_TABLE.end.y)
	add_child(workbench)
	workbench.draw.connect(draw_folding_table.bind(workbench))
	for side in [-1, 1]:
		var worker := Worker.new()
		worker.wringing = side > 0
		var station := RINSE if worker.wringing else BASIN
		worker.position = station + View.inverse * Vector2(side * 33, -2)
		add_child(worker)
		View.stand_at_foot(worker)
		laundry_staff.append(worker)

func advance(delta: float):
	for worker in laundry_staff:
		worker.advance(delta)

func frame(camera: Camera2D):
	var viewport_size := camera.get_viewport_rect().size
	var rear := Plan.WASH_SHELL.position
	var front := Plan.WASH_SHELL.end
	var upper := Vector2(to_global(Vector2(rear.x,front.y)).x, to_global(rear).y-Plan.WASH_WALL_HEIGHT)
	var lower := Vector2(to_global(Vector2(front.x,rear.y)).x,to_global(front).y)
	var span := lower-upper
	camera.zoom = Vector2.ONE * minf(viewport_size.x/(span.x+168.0),viewport_size.y/(span.y+92.0))
	camera.position = (upper+lower)/2.0
	camera.force_update_scroll()

func register_furniture(layout):
	layout.bind(self, self, "laundry_worktop", FOLDING_TABLE)
	layout.bind(self, self, "laundry_tub", Rect2(BASIN-Vector2(23,23),Vector2(46,46)))
	layout.bind(self, self, "laundry_rinse", Rect2(RINSE-Vector2(20,22),Vector2(40,44)))
	layout.bind(self, self, "laundry_barrel", Rect2(WATER_BARREL-Vector2(21,21),Vector2(42,42)))
	layout.bind(self, self, "laundry_pail", Rect2(1029,637,22,22))
	layout.bind(self, self, "laundry_hamper", Rect2(HAMPER-Vector2(17,21),Vector2(34,42)))
	for jamb in Plan.WASH_JAMBS:
		layout.bind(self, self, "laundry_wall", jamb)
	for worker in laundry_staff:
		layout.bind(self, self, "laundry_staff", Rect2(worker.position - Vector2(10, 10), Vector2(20, 20)))

func _draw():
	var room := Plan.WASH_ROOM
	draw_rect(Rect2(-400, -600, 3000, 2600), Color("181b1e"))
	Mat.cover(self, room, Mat.FLOOR, Vector2(228, 270), Color("bbc0b3"))
	View.block(self, Rect2(Plan.WASH_SHELL.position,Vector2(Plan.WASH_SHELL.size.x,room.position.y-Plan.WASH_SHELL.position.y)), 0, Plan.WASH_WALL_HEIGHT, Mat.ASHLAR, Color("c7c3b1"))
	View.block(self, Rect2(room.position.x-18,room.position.y,18,room.size.y), 0, 53, Mat.ASHLAR, Color("afa992"))
	View.block(self, Rect2(room.end.x,room.position.y,18,bounds.size.y), 0, 32, Mat.ASHLAR, Color("b4a992"))
	for jamb in Plan.WASH_JAMBS:
		View.block(self, jamb, 0, 30, Mat.ASHLAR, Color("b4a992"))
	View.block(self, Plan.WASH_DOOR, 0, 2, Mat.SANDSTONE, Color("cabea5"))
	draw_wet_area()
	draw_wall_rack()

func draw_wet_area():
	Mat.pool(self, Vector2(1089,744), Vector2(103,84), Color(0.08,0.12,0.12,0.38))
	var channel:=Rect2(1005,677,165,9)
	Mat.cover(self,channel.grow_individual(0,3,0,3),Mat.SANDSTONE,Vector2(170,30),Color("8e9186"))
	draw_rect(channel,Color("353932"))
	draw_line(channel.position+Vector2(2,4),Vector2(channel.end.x-3,channel.position.y+4),Color("58625b"),1.3)
	Mat.pool(self, Vector2(1094,688), Vector2(102,155), Color(0.79,0.82,0.73,0.16))

func draw_wall_rack():
	View.block(self,Rect2(1030,604,102,12),79,85,Mat.OAK,Color("ad9877"))
	for x in [1040.0,1117.0]:
		View.block(self,Rect2(x,604,6,12),66,79,Mat.OAK,Color("97836a"))
	var ridge:=View.at_height(Vector2(1053,617),83)
	var hem:=View.at_height(Vector2(1053,617),41)
	var cloth:=PackedVector2Array([ridge,ridge+Vector2(39,0),hem+Vector2(37,1),hem+Vector2(26,-2),hem+Vector2(13,0),hem+Vector2(1,1)])
	draw_colored_polygon(cloth,Color("a39d8c"))
	for x in [6.0,16.0,25.0,34.0]:
		draw_line(ridge+Vector2(x,0),hem+Vector2(x-1,0),Color("77776c"),1.3)
	View.block(self,Rect2(1100,605,12,9),85,91,Mat.SANDSTONE,Color("cbc1a3"))

func draw_folding_table(canvas: Node2D):
	var top:=Rect2(FOLDING_TABLE.position-canvas.position,FOLDING_TABLE.size)
	for x in [top.position.x+6,top.end.x-12]:
		for y in [top.position.y+6,top.end.y-14]:
			View.block(canvas,Rect2(x,y,6,9),0,34,Mat.OAK,Color("a18a70"))
	View.block(canvas,Rect2(top.position.x+5,top.position.y+6,5,top.size.y-12),14,19,Mat.OAK,Color("ac946f"))
	View.block(canvas,top,33,39,Mat.OAK,Color("c5ae8e"))
	for i in range(2):
		var at:=top.position+Vector2(9+i*3,11+i*36)
		draw_fold(canvas,at,39,Color("989686"))
		draw_fold(canvas,at+Vector2(1,2),41,Color("c1b8a1") if i==0 else Color("b9bbb0"))
	var drape:=View.at_height(Vector2(top.end.x,top.end.y-33),39)
	var low:=View.at_height(Vector2(top.end.x,top.end.y-33),25)
	canvas.draw_colored_polygon(PackedVector2Array([drape,drape+Vector2(0,20),low+Vector2(0,18),low+Vector2(0,2)]),Color("a7a48e"))

func draw_fold(canvas: CanvasItem, at: Vector2, height: float, tone: Color):
	var surface:=View.at_height(at,height)
	var outline:=PackedVector2Array([surface+Vector2(1,1),surface+Vector2(30,0),surface+Vector2(33,4),surface+Vector2(32,23),surface+Vector2(26,26),surface+Vector2(3,26),surface+Vector2(0,23)])
	var lip:=View.inverse*Vector2(0,2)
	canvas.draw_colored_polygon(PackedVector2Array([outline[3],outline[4],outline[5],outline[6],outline[6]+lip,outline[5]+lip,outline[4]+lip,outline[3]+lip]),tone.darkened(0.24))
	canvas.draw_colored_polygon(outline,tone)
	for y in [7.0,16.0,22.0]:
		canvas.draw_line(surface+Vector2(3,y+1),surface+Vector2(29,y),tone.darkened(0.12),0.65)

func place_vessel(at: Vector2, radius: Vector2, height: float, kind: String):
	var vessel := Node2D.new()
	vessel.position = at+Vector2(0,radius.y*0.64)
	add_child(vessel)
	vessel.draw.connect(draw_vessel.bind(vessel,radius,height,kind))

func vessel_point(center: Vector2, radius: Vector2, angle: float, height: float) -> Vector2:
	return View.at_height(center+Vector2(cos(angle),sin(angle))*radius,height)

func vessel_ring(center: Vector2, radius: Vector2, height: float) -> PackedVector2Array:
	var ring:=PackedVector2Array()
	for i in range(24):
		ring.append(vessel_point(center,radius,i*TAU/24.0,height))
	return ring

func draw_vessel(canvas: Node2D, radius: Vector2, height: float, kind: String):
	var center:=Vector2(0,-radius.y*0.64)
	var hamper:=kind=="hamper"
	var base_scale:=0.81 if kind!="barrel" else 0.94
	Mat.pool(canvas,center+Vector2(3,6),radius+Vector2(9,8),Color(0.06,0.055,0.046,0.44))
	for i in range(-1,11):
		var a:=i*TAU/24.0
		var b:=(i+1)*TAU/24.0
		var top_a:=vessel_point(center,radius,a,height)
		var top_b:=vessel_point(center,radius,b,height)
		var foot_a:=vessel_point(center,radius*base_scale,a,0)
		var foot_b:=vessel_point(center,radius*base_scale,b,0)
		var tint:=Color("b3a081").darkened(0.07*posmod(i*3,5)+0.09*sin(a))
		View.face(canvas,PackedVector2Array([top_a,top_b,foot_b,foot_a]),Mat.OAK,tint)
		canvas.draw_line(top_a,foot_a,Color("49392c"),0.7)
		if hamper:
			for row in range(1,9):
				var level:=float(row)/9.0
				var offset:=(0.13 if posmod(row+i,2)==0 else 0.45)
				var start:=foot_a.lerp(top_a,level)
				var end:=foot_b.lerp(top_b,level)
				canvas.draw_line(start.lerp(end,offset),end,Color("9d8159") if row%2==0 else Color("69543c"),1.1)
		else:
			for level in [0.19,0.76]:
				var start:=foot_a.lerp(top_a,level)
				var end:=foot_b.lerp(top_b,level)
				canvas.draw_line(start,end,Color("484d49"),2.7)
				canvas.draw_line(start+View.inverse*Vector2(0,-1),end+View.inverse*Vector2(0,-1),Color("818479"),0.65)
	var rim:=vessel_ring(center,radius,height)
	canvas.draw_colored_polygon(rim,Color("9f8c67") if hamper else Color("947f61"))
	canvas.draw_colored_polygon(vessel_ring(center,radius-Vector2(3,3),height-0.5),Color("44382b"))
	if kind=="barrel":
		canvas.draw_colored_polygon(vessel_ring(center,radius-Vector2(4,4),height-1.0),Color("73614c"))
		canvas.draw_line(View.at_height(center+Vector2(-12,-3),height+1),View.at_height(center+Vector2(12,3),height+1),Color("ab9473"),2.5)
	elif hamper:
		var cloth:=View.at_height(center,height-1)
		canvas.draw_colored_polygon(PackedVector2Array([cloth+Vector2(-11,-14),cloth+Vector2(6,-14),cloth+Vector2(13,-4),cloth+Vector2(9,11),cloth+Vector2(-4,8),cloth+Vector2(-12,12)]),Color("a8a293"))
		canvas.draw_line(cloth+Vector2(-3,-12),cloth+Vector2(-1,7),Color("767568"),1.2)
	else:
		var water:=vessel_ring(center,radius-Vector2(5,6),height-3.5)
		canvas.draw_colored_polygon(water,Color("555e58") if kind=="wash" else Color("637069"))
		for offset in [Vector2(-6,-3),Vector2(4,3)]:
			var glint:=View.at_height(center+offset,height-3.5)
			canvas.draw_line(glint-Vector2(radius.x*0.25,0),glint+Vector2(radius.x*0.26,0),Color(0.77,0.8,0.69,0.52),0.75)
		if kind=="wash":
			var rag:=View.at_height(center+Vector2(-5,3),height-2.8)
			canvas.draw_colored_polygon(PackedVector2Array([rag+Vector2(-11,-4),rag+Vector2(1,-7),rag+Vector2(7,-3),rag+Vector2(5,5),rag+Vector2(-6,6)]),Color("a6a391"))
		if kind=="pail":
			var handle:=PackedVector2Array()
			for i in range(9):
				var angle:=i*PI/8.0
				handle.append(View.at_height(center+Vector2(cos(angle)*10,0),height+sin(angle)*13))
			canvas.draw_polyline(handle,Color("8b8980"),1.1)
