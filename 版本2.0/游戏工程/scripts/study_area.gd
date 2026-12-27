extends Node2D

const Prop = preload("res://scripts/study_prop.gd")
const Floor = preload("res://scripts/study_floor.gd")
const Door = preload("res://scripts/study_door.gd")
@export var area_id = "study"
var props = {}
var walls = []
var door
var doorway: Vector2
var actor_bounds: Rect2

func _ready():
	y_sort_enabled = true
	var floor_art = Floor.new()
	floor_art.area_id = area_id
	floor_art.z_index = -10
	add_child(floor_art)
	if area_id == "study":
		doorway = Vector2(752,660)
		actor_bounds = Rect2(76,204,904,504)
		build_study()
	else:
		doorway = Vector2(752,360)
		actor_bounds = Rect2(76,320,904,376)
		build_corridor()
	door = Door.new()
	door.show_backdrop = area_id == "corridor"
	door.position = doorway
	add_child(door)
	for x in [624,880]: add_prop("pillar%s" % x,"门框","castle",Rect2(224,96,32,96),Vector2(x,doorway.y+10),Vector2(64,24),2)

func wall(rect: Rect2):
	var body = StaticBody2D.new()
	body.position = rect.get_center()
	var shape = CollisionShape2D.new()
	var form = RectangleShape2D.new()
	form.size = rect.size
	shape.shape = form
	body.add_child(shape)
	add_child(body)
	walls.append(body)

func build_study():
	for rect in [Rect2(32,164,16,560),Rect2(1008,164,16,560),Rect2(32,164,992,16),Rect2(48,650,608,20),Rect2(848,650,160,20)]: wall(rect)
	for i in range(3): add_prop("bookshelf%s" % i,"书柜","interior",Rect2(32,192,32,64),Vector2(144+i*100,288),Vector2(88,48),3)
	add_prop("window","窗户","castle",Rect2(128,480,32,64),Vector2(440,180),Vector2.ZERO)
	add_prop("fireplace","壁炉","castle",Rect2(160,240,96,80),Vector2(656,280),Vector2(176,60))
	add_prop("cabinet","木柜","interior",Rect2(0,192,32,64),Vector2(944,288),Vector2(64,48))
	add_prop("clock","座钟","castle",Rect2(32,448,32,96),Vector2(850,272),Vector2(32,24),1.5)
	add_prop("chair","书桌椅","castle",Rect2(40,544,16,40),Vector2(450,338),Vector2(32,24))
	var desk = add_prop("desk","书桌","castle",Rect2(88,560,48,24),Vector2(450,440),Vector2(132,68),3)
	desk.add_detail("interior",Rect2(288,64,32,32),Vector2(6,-69),1)
	desk.add_detail("castle",Rect2(168,544,16,32),Vector2(-48,-94),1)
	add_prop("sofa","长沙发","castle",Rect2(160,416,64,48),Vector2(856,454),Vector2(116,44))
	add_prop("plant","盆栽","castle",Rect2(224,544,32,64),Vector2(930,530),Vector2(36,28),1.5)

func build_corridor():
	# 书房节点不会在走廊地图中加载。
	for rect in [Rect2(32,300,16,436),Rect2(1008,300,16,436),Rect2(32,720,992,16),Rect2(48,350,608,20),Rect2(848,350,160,20)]: wall(rect)

func add_prop(key: String,title: String,sheet: String,rect: Rect2,at: Vector2,size: Vector2,scale_factor = 2.0):
	var prop = Prop.new()
	prop.name = key
	prop.display_name = title
	prop.atlas = sheet
	prop.region = rect
	prop.art_scale = scale_factor
	prop.footprint = size
	prop.position = at
	add_child(prop)
	props[key] = prop
	return prop

func door_rect() -> Rect2:
	return Rect2(doorway-Vector2(96,10),Vector2(192,20))
