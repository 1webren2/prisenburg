extends Node2D
const Player = preload("res://scripts/player.gd")
const NAMES = ["奥布里","西比拉","海尔","伊莎贝尔","布朗"]
@export var include_brown = false
var actors: Array = []
var controlled = 0
var world: Node2D
var area
var status: Label
var nametags: Array = []
var font: SystemFont
var guides = false
func _ready():
	get_window().title = "普里森堡 2.0 · 海尔与伊莎贝尔模型试验"
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","sans-serif"])
	for spec in [["move_left",[KEY_A,KEY_LEFT]],["move_right",[KEY_D,KEY_RIGHT]],["move_up",[KEY_W,KEY_UP]],["move_down",[KEY_S,KEY_DOWN]]]:
		if not InputMap.has_action(spec[0]):
			InputMap.add_action(spec[0])
			for code in spec[1]:
				var event = InputEventKey.new()
				event.physical_keycode = code
				InputMap.action_add_event(spec[0],event)
	world = Node2D.new()
	world.position = Vector2(48,128)
	world.scale = Vector2(1,0.65)
	world.y_sort_enabled = true
	add_child(world)
	area = load("res://scenes/study_interior.tscn").instantiate()
	world.add_child(area)
	# 独立模型对照不使用门；避开前景门框把儿童轮廓染淡。
	area.door.hide()
	for key in ["pillar624","pillar880"]: area.props[key].hide()
	for i in range(5 if include_brown else 4):
		var actor = Player.new()
		world.add_child(actor)
		actor.set_projection(0.65,false)
		actor.set_body_footprint([Vector2(56,32),Vector2(56,32),Vector2(48,28),Vector2(40,24),Vector2(64,36)][i],Vector2(0,-6))
		actor.movement_bounds = Rect2(80,310,900,330)
		if i == 0: actor.select_model(3)
		elif i == 1: actor.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
		elif i == 4:
			actor.select_atlas("res://assets/characters/brown/walk_v1.png","res://assets/characters/brown/idle_v1.png")
		else:
			var key = "haier" if i == 2 else "isabelle"
			actor.select_atlas("res://assets/characters/%s/walk_child_v4.png" % key,"res://assets/characters/%s/standing_child_v3.png" % key)
		actors.append(actor)
		var tag = label(world,NAMES[i],Vector2.ZERO,15)
		tag.scale = Vector2(1,1/0.65)
		tag.z_index = 9
		nametags.append(tag)
	var layer = CanvasLayer.new()
	add_child(layer)
	label(layer,"布朗 · 五人同屏与行动对照" if include_brown else "海尔 / 伊莎贝尔 · 四方向五姿势试验",Vector2(30,18),24)
	if include_brown: get_window().title = "普里森堡 2.0 · 布朗像素模型"
	label(layer,"布朗80 / 海尔66 / 伊莎贝尔58像素 · 同脚底同倍率 · 独立停步" if include_brown else "儿童行动 v4 · 海尔66 / 伊莎贝尔58像素 · 同脚底同倍率 · 独立站立姿势",Vector2(32,55),14)
	status = label(layer,"",Vector2(32,637),18)
	label(layer,"Tab 切换人物 · WASD移动 · Q/E转向 · 1/2/3/4统一朝向 · F2碰撞框 · R复位",Vector2(32,674),15)
	label(layer,"地图沿用LPC素材，署名许可随工程保留；新人物为试验稿，不写入任务或存档。",Vector2(32,704),11)
	reset()
func label(parent,text,at,size) -> Label:
	var tag = Label.new()
	tag.text = text
	tag.position = at
	tag.add_theme_font_override("font",font)
	tag.add_theme_font_size_override("font_size",size)
	parent.add_child(tag)
	return tag
func reset():
	for i in range(actors.size()):
		actors[i].position = Vector2(120+i*190,580) if include_brown else Vector2(160+i*220,580)
		actors[i].facing = 0
	select_actor(4 if include_brown else 0)
func select_actor(index):
	controlled = index
	for i in range(actors.size()):
		var actor = actors[i]
		actor.control_enabled = i == controlled
		actor.demo_input = Vector2.ZERO
		actor.velocity = Vector2.ZERO
		actor.moving = false
		actor.frame = actor.idle_frame()
		actor.set_physics_process(i == controlled)
		actor.update_frame()
func face_all(value):
	for actor in actors:
		actor.facing = value
		actor.moving = false
		actor.frame = actor.idle_frame()
		actor.update_frame()
func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_TAB: select_actor((controlled+1)%actors.size())
		KEY_R: reset()
		KEY_1: face_all(0)
		KEY_2: face_all(1)
		KEY_3: face_all(2)
		KEY_4: face_all(3)
		KEY_Q: face_all((actors[controlled].facing+3)%4)
		KEY_E: face_all((actors[controlled].facing+1)%4)
		KEY_F2:
			guides = not guides
			for actor in actors:
				actor.show_feet = guides
				actor.queue_redraw()
func _process(_delta):
	if not status: return
	status.text = "操控："+NAMES[controlled]+(" · 布朗80像素，宽体型；四向行走与独立停步。" if include_brown else " · 海尔/伊莎贝尔均为五姿势模型，可切到背面检查站立。")
	for i in range(actors.size()): nametags[i].position = actors[i].position+Vector2(-25,12)
	area.door.modulate.a = 0.28
	for key in ["pillar624","pillar880"]: area.props[key].modulate.a = 0.28
