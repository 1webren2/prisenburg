extends Node2D

const Player = preload("res://scripts/player.gd")
const AREAS = {"study":preload("res://scenes/study_interior.tscn"),"corridor":preload("res://scenes/study_corridor.tscn")}
const DEPTH = preload("res://scripts/world_projection.gd").DEPTH
const COSTUMES = ["everyday","vest","servant"]
var world: Node2D
var area
var location = "corridor"
var player
var sibylla
var actor_locations = ["corridor","study"]
var controlled = 0
var costume = 0
var door_open = false
var transitioning = false
var guides = false
var prompt: Label
var message: Label
var status: Label
var heading: Label
var fade: ColorRect
var font: SystemFont

func _ready():
	get_window().title = "普里森堡 2.0 · 书房与走廊"
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","sans-serif"])
	configure_input()
	world = Node2D.new()
	world.position = Vector2(48,128)
	world.scale = Vector2(1,DEPTH)
	world.y_sort_enabled = true
	add_child(world)
	player = make_actor()
	player.select_model(3)
	sibylla = make_actor()
	set_costume(0)
	build_ui()
	reset_positions()
	var args = OS.get_cmdline_user_args()
	for arg in args:
		if arg == "--location=study" or arg in ["--behind-desk","--front-desk"]:
			actor_locations[0] = "study"
			player.position = Vector2(280,480)
			load_area("study")
			update_actors()
		if arg == "--behind-desk": player.position = Vector2(380,350)
		if arg == "--front-desk": player.position = Vector2(450,480)
		if arg == "--door-open":
			door_open = true
			area.door.set_open(true,false)
		if arg.begins_with("--costume="): set_costume(arg.get_slice("=",1).to_int())
		if arg.begins_with("--capture="): capture.call_deferred(arg.trim_prefix("--capture="))
	queue_redraw()

func configure_input():
	var keys = {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN]}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in keys[action]:
				var event = InputEventKey.new()
				event.physical_keycode = key
				InputMap.action_add_event(action,event)

func make_actor():
	var actor = Player.new()
	world.add_child(actor)
	actor.set_projection(DEPTH,false)
	actor.set_body_footprint(Vector2(56,32),Vector2(0,-6))
	return actor

func area_scenes() -> Dictionary:
	return AREAS

func load_area(value: String):
	if area:
		world.remove_child(area)
		area.queue_free()
	location = value
	area = area_scenes()[value].instantiate()
	world.add_child(area)
	area.door.set_open(door_open,false)
	if heading: heading.text = "普里森堡  /  "+("书房" if value == "study" else "走廊 · 书房门外")

func reset_positions():
	if transitioning: return
	actor_locations = ["corridor","study"]
	player.position = Vector2(752,500)
	sibylla.position = Vector2(540,480)
	door_open = false
	controlled = 0
	load_area("corridor")
	for actor in [player,sibylla]:
		actor.demo_input = Vector2.ZERO
		actor.facing = 0
		actor.frame = actor.idle_frame()
		actor.update_frame()
	update_actors()
	if message: message.text = ""

func update_actors():
	for i in range(2):
		var actor = player if i == 0 else sibylla
		var present = actor_locations[i] == location
		actor.visible = present
		actor.collision_layer = 1 if present else 0
		actor.collision_mask = 1 if present else 0
		actor.control_enabled = present and i == controlled and not transitioning
		actor.set_physics_process(actor.control_enabled)
		actor.movement_bounds = area.actor_bounds
		actor.show_feet = guides
		actor.velocity = Vector2.ZERO
		actor.demo_input = Vector2.ZERO
		actor.frame = actor.idle_frame()
		actor.moving = false
		actor.update_frame()
		actor.queue_redraw()
	for prop in area.props.values():
		prop.show_footprint = guides
		prop.queue_redraw()

func set_controlled(value: int):
	if transitioning or area.door.busy: return
	controlled = value
	if actor_locations[value] != location: load_area(actor_locations[value])
	update_actors()
	message.text = ""

func set_costume(value: int):
	costume = clampi(value,0,2)
	sibylla.select_atlas("res://assets/characters/sibylla/walk_%s_v7.png" % COSTUMES[costume])

func set_door(value: bool,animated = true) -> bool:
	if transitioning or area.door.busy: return false
	if not value and door_open:
		for i in range(2):
			if actor_locations[i] != location: continue
			var actor = player if i == 0 else sibylla
			var occupied = Rect2(actor.position+actor.footprint_offset-actor.footprint_size/2,actor.footprint_size)
			if occupied.intersects(area.door_rect().grow(8)):
				message.text = "门口有人，先离开门槛再关门。"
				return false
	door_open = value
	area.door.set_open(value,animated)
	return true

func nearest_interaction() -> String:
	if transitioning: return ""
	var actor = player if controlled == 0 else sibylla
	var best = 110.0
	var result = ""
	var points = {"door":area.doorway}
	if location == "study":
		for key in ["desk","fireplace","bookshelf0","bookshelf1","bookshelf2"]: points[key] = area.props[key].position
	for key in points:
		var distance = actor.position.distance_to(points[key])
		if distance < best:
			best = distance
			result = key
	return result

func interact():
	var key = nearest_interaction()
	if key == "door":
		if set_door(not door_open): message.text = "门正在打开。" if door_open else "门正在关闭。"
	elif not key.is_empty(): message.text = area.props[key].display_name+" · 交互测试，尚未接入正式剧情。"

func _physics_process(_delta):
	if transitioning or not door_open or area.door.busy: return
	var actor = player if controlled == 0 else sibylla
	if actor.position.x < 690 or actor.position.x > 814: return
	if location == "corridor" and actor.position.y < 348: travel_to("study")
	elif location == "study" and actor.position.y > 674: travel_to("corridor")

func arrival_position(destination: String) -> Vector2:
	var base = Vector2(752,600) if destination == "study" else Vector2(752,430)
	var other_index = 1-controlled
	var other = player if other_index == 0 else sibylla
	for offset in [0,-96,96,-192,192]:
		var candidate = base+Vector2(offset,0)
		if actor_locations[other_index] != destination or absf(other.position.x-candidate.x) > 60 or absf(other.position.y-candidate.y) > 36:
			return candidate
	return base+Vector2(0,64 if destination == "corridor" else -64)

func travel_to(destination: String):
	if transitioning: return
	transitioning = true
	update_actors()
	var tween = create_tween()
	tween.tween_property(fade,"modulate:a",1.0,0.12)
	await tween.finished
	var actor = player if controlled == 0 else sibylla
	var arrival = arrival_position(destination)
	actor_locations[controlled] = destination
	load_area(destination)
	actor.position = arrival
	actor.facing = 1 if destination == "study" else 0
	message.text = "进入书房。" if destination == "study" else "回到走廊。"
	update_actors()
	tween = create_tween()
	tween.tween_property(fade,"modulate:a",0.0,0.16)
	await tween.finished
	transitioning = false
	update_actors()

func _unhandled_key_input(event):
	if transitioning or not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_TAB: set_controlled(1-controlled)
		KEY_1: set_costume(0)
		KEY_2: set_costume(1)
		KEY_3: set_costume(2)
		KEY_E: interact()
		KEY_R: reset_positions()
		KEY_F2:
			guides = not guides
			update_actors()

func _process(_delta):
	if not prompt: return
	# 室内面向玩家的门框属于剖面前景：遮住人物时半透明，而非隐藏门扇。
	var cutaway = false
	if location == "study":
		for actor in [player,sibylla]:
			if actor.visible and absf(actor.position.x-area.doorway.x) < 190 and actor.position.y < area.doorway.y and actor.position.y > area.doorway.y-350:
				cutaway = true
	var alpha = 0.35 if cutaway else 1.0
	area.door.modulate.a = alpha
	for key in ["pillar624","pillar880"]: area.props[key].modulate.a = alpha
	var key = nearest_interaction()
	prompt.text = ""
	if area.door.busy: prompt.text = "开关门中…"
	elif key == "door": prompt.text = "E · 关门   走进门口进入"+("书房" if location == "corridor" else "走廊") if door_open else "E · 打开书房门"
	elif area.props.has(key): prompt.text = "E · 查看"+area.props[key].display_name
	status.text = "操控：%s  /  %s" % ["奥布里" if controlled == 0 else "西比拉","书房" if location == "study" else "走廊"]

func label(parent: Node,text: String,at: Vector2,size: int,color = Color("ece4d3")) -> Label:
	var item = Label.new()
	item.text = text
	item.position = at
	item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	parent.add_child(item)
	return item

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	heading = label(layer,"",Vector2(32,18),25)
	label(layer,"城堡内景 · 低斜俯视",Vector2(34,55),14,Color("b5a68f"))
	status = label(layer,"",Vector2(830,24),15)
	label(layer,"WASD 移动   Tab 切角色   1/2/3 换装   E 开关门 / 交互   F2 碰撞框   R 复位",Vector2(34,674),15)
	prompt = label(layer,"",Vector2(34,638),18,Color("ebcd8b"))
	message = label(layer,"",Vector2(600,642),14)
	label(layer,"场景美术：Lanea Zimmerman / Tuomo Untinen 等 · LPC · 署名及许可随工程保留",Vector2(34,704),10,Color("8e9295"))
	var overlay = CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)
	fade = ColorRect.new()
	fade.size = Vector2(1152,720)
	fade.color = Color.BLACK
	fade.modulate.a = 0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fade)

func _draw():
	draw_rect(Rect2(0,89,1152,1),Color("514331"))
	draw_rect(Rect2(0,632,1152,1),Color("514331"))

func capture(path: String):
	for i in range(5): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var result = get_viewport().get_texture().get_image().save_png(path)
	print("STUDY CAPTURE: ",path," result=",result)
	get_tree().quit(0 if result == OK else 1)
