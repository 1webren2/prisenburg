extends Node2D
const Player = preload("res://scripts/arrival_actor.gd")
const Piece = preload("res://scripts/arrival_piece.gd")
const Ground = preload("res://scripts/arrival_ground.gd")
const Bridge = preload("res://scripts/arrival_bridge.gd")
const Door = preload("res://scripts/study_door.gd")
const DEPTH = preload("res://scripts/world_projection.gd").DEPTH
const TEXT_STATUS = "experimental_non_canon"
var world: Node2D
var area: Node2D
var player
var camera: Camera2D
var bridge
var hall_door
var exit_door
var location = "exterior"
var bridge_lowered = false
var hall_open = false
var reached_hall = false
var blockers: Array = []
var props: Array = []
var actors: Array = []
var title: Label
var goal: Label
var hint: Label
var message: Label
var font: SystemFont
var guides = false
var feedback = "实验场景：从林间步行到桥前，按 E 呼叫放桥。非正式剧情演出。"

func _ready():
	get_window().title = "普里森堡 2.0 · 抵达路线实验"
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","sans-serif"])
	for action in [["move_left",[KEY_A,KEY_LEFT]],["move_right",[KEY_D,KEY_RIGHT]],["move_up",[KEY_W,KEY_UP]],["move_down",[KEY_S,KEY_DOWN]]]:
		if not InputMap.has_action(action[0]):
			InputMap.add_action(action[0])
			for code in action[1]:
				var event = InputEventKey.new()
				event.physical_keycode = code
				InputMap.action_add_event(action[0],event)
	world = Node2D.new()
	world.scale = Vector2(1,DEPTH)
	world.y_sort_enabled = true
	add_child(world)
	player = Player.new()
	world.add_child(player)
	player.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
	player.set_body_footprint(Vector2(56,32),Vector2(0,-6))
	player.movement_bounds = Rect2(100,200,1592,2850)
	player.position = Vector2(896,2850)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	build_ui()
	build_exterior()
	update_camera()

func build_ui():
	var ui = CanvasLayer.new()
	add_child(ui)
	var top = ColorRect.new()
	top.color = Color("172127ee")
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 96
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	title = label(ui,"",Vector2(24,12),24)
	goal = label(ui,"",Vector2(26,51),15)
	var bottom = ColorRect.new()
	bottom.color = Color("172127ee")
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -100
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bottom)
	hint = label(ui,"",Vector2(24,627),17)
	message = label(ui,"",Vector2(24,659),14)
	label(ui,"WASD / 方向键移动 · E交互 · F2碰撞显示 · R重置    |    第三方素材署名见地图说明",Vector2(24,692),12)

func label(parent,text,at,size):
	var item = Label.new()
	item.text = text
	item.position = at
	item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",size)
	parent.add_child(item)
	return item

func clear_area():
	if area:
		world.remove_child(area)
		area.queue_free()
	blockers.clear()
	props.clear()
	actors.clear()
	area = Node2D.new()
	area.y_sort_enabled = true
	world.add_child(area)

func solid(rect: Rect2,name_text: String):
	var body = StaticBody2D.new()
	body.name = name_text
	var shape = CollisionShape2D.new()
	var rectangle = RectangleShape2D.new()
	rectangle.size = rect.size
	shape.shape = rectangle
	shape.position = rect.get_center()
	body.add_child(shape)
	area.add_child(body)
	blockers.append(body)
	return body

func piece(kind: String,at: Vector2,width: float,height: float,depth: float,solid_body = true):
	var item = Piece.new()
	item.kind = kind
	item.position = at
	item.width = width
	item.height = height
	item.body_depth = depth
	item.solid = solid_body
	area.add_child(item)
	props.append(item)
	return item

func actor(path: String,at: Vector2,idle_path = ""):
	var item = Player.new()
	area.add_child(item)
	item.select_atlas(path,idle_path)
	item.control_enabled = false
	item.position = at
	item.movement_bounds = Rect2(100,100,1592,2950)
	item.set_body_footprint(Vector2(44,28),Vector2(0,-6))
	actors.append(item)
	return item

func build_exterior():
	clear_area()
	location = "exterior"
	var floor_map = Ground.new()
	floor_map.z_index = -10
	area.add_child(floor_map)
	# Both banks span the whole traversable width; only the bridge crosses.
	solid(Rect2(64,1880,736,336),"WestDitch")
	solid(Rect2(992,1880,736,336),"EastDitch")
	solid(Rect2(64,80,64,3020),"WestBoundary")
	solid(Rect2(1664,80,64,3020),"EastBoundary")
	solid(Rect2(64,3040,1664,48),"SouthBoundary")
	for x in [192,1568]:
		solid(Rect2(x,200,32,1660),"CurtainWallFoot")
		for y in range(600,1840,128): piece("wall",Vector2(x+16,y),64,112,64)
	for data in [[192,800],[992,1600]]:
		piece("wall",Vector2((data[0]+data[1])/2.0,1860),data[1]-data[0],144,56)
	piece("tower",Vector2(704,1860),160,288,112)
	piece("tower",Vector2(1088,1860),160,288,112)
	piece("arch",Vector2(896,1860),256,256,0,false)
	bridge = Bridge.new()
	bridge.position = Vector2(896,1860)
	area.add_child(bridge)
	if bridge_lowered: bridge.lower(false)
	bridge.settled.connect(func(): bridge_lowered = true; feedback = "吊桥已落定，可以穿过门楼进入外庭院。")
	for i in range(18):
		var y = 2360+(i/6)*240
		var x = [288,464,608,1200,1376,1536][i%6]
		if y > 2500 and x > 1100 and x < 1480: continue
		var tree = piece("tree",Vector2(x,y+(i*23)%80),160,204,48)
		tree.variant = i%2
	for x in [300,1480]:
		for y in [960,1200,1500]: piece("tree",Vector2(x,y),144,192,48)
	# Dormitory is passed on the courtyard's western side, as described.
	piece("dorm",Vector2(492,1300),416,208,224)
	for p in [Vector2(276,1420),Vector2(350,1460),Vector2(1400,1440)]: piece("crate",p,64,64,48)
	piece("building",Vector2(896,768),960,552,0,false)
	solid(Rect2(416,160,384,608),"MainBuildingWest")
	solid(Rect2(992,160,384,608),"MainBuildingEast")
	solid(Rect2(800,160,192,530),"MainBuildingBack")
	hall_door = Door.new()
	hall_door.position = Vector2(896,768)
	area.add_child(hall_door)
	hall_door.set_open(hall_open,false)
	actor("res://assets/characters/haier/walk_child_v4.png",Vector2(720,2320))
	var brown = actor("res://assets/characters/brown/walk_v2.png",Vector2(1104,2320),"res://assets/characters/brown/idle_v2.png")
	brown.set_body_footprint(Vector2(72,38),Vector2(0,-6))
	actor("res://assets/characters/generic_npcs_style_v2/gate_chain_walk.png",Vector2(1220,1700),"res://assets/characters/generic_npcs_style_v2/gate_chain_idle.png")
	piece("carriage",Vector2(1152,2840),180,160,80)
	piece("horse",Vector2(1344,2840),112,170,80)

func build_hall():
	clear_area()
	location = "hall"
	reached_hall = true
	var floor_map = Ground.new()
	floor_map.interior = true
	floor_map.z_index = -10
	area.add_child(floor_map)
	for rect in [Rect2(320,160,32,960),Rect2(1440,160,32,960),Rect2(352,180,1088,40),Rect2(352,1060,448,32),Rect2(992,1060,448,32)]: solid(rect,"HallWall")
	piece("wall",Vector2(896,220),1088,180,0,false)
	for x in [576,1216]:
		for y in [560,800]: piece("table",Vector2(x,y),192,56,60)
	# Furniture comes from existing interior assets; layout is only a prototype.
	piece("table",Vector2(896,330),320,56,60)
	exit_door = Door.new()
	exit_door.position = Vector2(896,1060)
	exit_door.show_backdrop = false
	exit_door.z_index = -2
	area.add_child(exit_door)
	exit_door.set_open(true,false)
	player.position = Vector2(896,990)
	feedback = "已进入独立大厅场景。此处只验证空间、长桌与通行，不接正式剧情。"

func nearest_interaction() -> String:
	if location == "hall": return "exit" if player.position.distance_to(Vector2(896,1030)) < 160 else ""
	if player.position.distance_to(Vector2(896,2280)) < 160 and not bridge_lowered: return "bridge"
	if player.position.distance_to(Vector2(896,824)) < 160: return "hall"
	return ""

func interact():
	match nearest_interaction():
		"bridge":
			if not bridge.busy:
				bridge.lower()
				feedback = "守备响应：吊桥正在下降，落定前仍禁止踏入。［实验反馈，非正式台词］"
		"hall":
			if not hall_open:
				hall_open = true
				hall_door.set_open(true)
				feedback = "门扇正在开启；穿过门槛后进入大厅。"
		"exit":
			build_exterior()
			player.position = Vector2(896,860)
			feedback = "回到外庭院，吊桥和大门状态保持。"

func _unhandled_key_input(event):
	if not event.is_pressed() or event.is_echo(): return
	match event.physical_keycode:
		KEY_E: interact()
		KEY_F2:
			guides = not guides
			player.show_feet = guides
			for npc in actors: npc.show_feet = guides
			queue_redraw()
		KEY_R:
			bridge_lowered = false
			hall_open = false
			reached_hall = false
			build_exterior()
			player.position = Vector2(896,2850)
			feedback = "路线已复位；不会读取或写入现有存档。"

func _physics_process(_delta):
	if location == "exterior" and hall_open and not hall_door.busy and player.position.y < 748 and absf(player.position.x-896)<64:
		build_hall()
	elif location == "hall" and player.position.y > 1090 and absf(player.position.x-896)<64:
		build_exterior()
		player.position = Vector2(896,860)
	for item in props:
		if item.kind in ["tree","wall","tower","arch"]:
			var behind = player.position.y < item.position.y and player.position.y > item.position.y-item.height/DEPTH and absf(player.position.x-item.position.x)<item.width/2+16
			item.modulate.a = 0.42 if behind else 1.0
	update_camera()
	var zone = "大厅" if location == "hall" else ("林间来路" if player.position.y > 2460 else ("桥前与门楼" if player.position.y > 1800 else "外庭院"))
	title.text = "普里森堡  /  "+zone+" · 双脚交替修正 v17"
	goal.text = "空间实验 · 林路 → 吊桥门楼 → 经过宿舍的外庭院 → 大厅；上层房间尚未开放"
	var target = nearest_interaction()
	hint.text = {"bridge":"E · 呼叫放桥 / 等待吊桥落定","hall":"E · 打开大厅门；向上穿过门槛","exit":"E · 返回外庭院","":"沿路前行，靠近可交互入口时显示提示"}[target]
	message.text = feedback
	queue_redraw()

func update_camera():
	camera.position = world.to_global(player.position)+Vector2(0,-70)
	camera.position.x = clampf(camera.position.x,576,1216)
	camera.position.y = maxf(300,camera.position.y)
	if location == "hall": camera.position.y = clampf(camera.position.y,300,430)
	camera.position = camera.position.round()

func _draw():
	if not guides: return
	for body in blockers:
		draw_footprint(body,body.get_child(0))
	for prop in props:
		if prop.collider: draw_footprint(prop,prop.collider)
	if location == "exterior":
		draw_footprint(bridge,bridge.collider)
		draw_footprint(hall_door,hall_door.collider)

func draw_footprint(body,shape):
	if shape.disabled: return
	var rect = Rect2(body.position+shape.position-shape.shape.size/2,shape.shape.size)
	draw_rect(Rect2(world.to_global(rect.position),rect.size*Vector2(1,DEPTH)),Color(0.2,1,0.8,0.5),false,2)
