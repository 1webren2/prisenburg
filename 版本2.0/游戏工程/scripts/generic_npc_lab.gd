extends Node2D
const Player = preload("res://scripts/player.gd")
const MANIFEST = preload("res://assets/characters/generic_npcs/manifest.json")
const REVISED = preload("res://assets/characters/generic_npcs_style_v2/manifest.json")
@export var style_comparison = false
var use_revised = true
var actors: Array = []
var specs: Array = []
var tags: Array = []
var world: Node2D
var area
var index = 0
var controlled = 2
var font: SystemFont
var status: Label
var automatic = false
var elapsed = 0.0
func _ready():
	get_window().title = "普里森堡 · 通用NPC现成素材筛选"
	refresh_specs()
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
	area.door.hide()
	for key in ["pillar624","pillar880"]: area.props[key].hide()
	for i in range(4):
		var actor = Player.new()
		world.add_child(actor)
		actor.set_projection(0.65,false)
		actor.movement_bounds = Rect2(80,310,900,330)
		actor.set_body_footprint(Vector2(48,30) if i >= 2 else Vector2(56,32),Vector2(0,-6))
		if i == 0: actor.select_model(3)
		elif i == 1: actor.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
		actors.append(actor)
		var tag = label(world,"",Vector2.ZERO,15)
		tag.scale = Vector2(1,1/0.65)
		tag.z_index = 10
		tags.append(tag)
	var ui = CanvasLayer.new()
	add_child(ui)
	label(ui,"通用NPC · 画风修订与原版对照" if style_comparison else "通用NPC资源筛选 · 原生四向八帧",Vector2(30,18),24)
	label(ui,"八类NPC · F5原版/修订 · N/P换类型 · 同倍率、同脚底、同视角对照" if style_comparison else "LPC现成组件组装 · 与主角同倍率对照 · 候选库，不冒充统一画风定稿",Vector2(32,55),15)
	status = label(ui,"",Vector2(32,625),16)
	label(ui,"N/P切换类型 · Tab切换操控 · WASD移动 · 1–4朝向 · 空格自动步行 · F2碰撞 · R复位",Vector2(32,674),13)
	label(ui,"第三方人物：Wulax / Redshrike / Nila122 / Makrohn等；CC BY-SA 3.0，完整署名随素材保存。",Vector2(32,704),11)
	set_candidate(0)
func refresh_specs():
	if not style_comparison:
		specs = MANIFEST.data
	elif use_revised:
		specs = REVISED.data
	else:
		specs = []
		for revised in REVISED.data:
			for data in MANIFEST.data:
				if data.id == revised.id: specs.append(data)
func label(parent,text,at,size):
	var tag = Label.new()
	tag.text = text
	tag.position = at
	tag.add_theme_font_override("font",font)
	tag.add_theme_font_size_override("font_size",size)
	parent.add_child(tag)
	return tag
func reset():
	for i in range(4):
		actors[i].position = Vector2(160+i*220,580)
		actors[i].demo_input = Vector2.ZERO
		actors[i].facing = 0
		actors[i].moving = false
		actors[i].update_frame()
	elapsed = 0
	select_actor(controlled)
func set_candidate(value):
	index = posmod(value,specs.size())
	for i in [2,3]:
		var data = specs[(index+i-2)%specs.size()]
		actors[i].select_atlas(data.walk,data.idle)
		actors[i].animation_order_override = [0,1,2,3,4,5,6,7] if data.columns == 8 else []
	reset()
func select_actor(value):
	controlled = value
	for i in range(4):
		actors[i].control_enabled = i == value
		actors[i].demo_input = Vector2.ZERO
		actors[i].moving = false
		actors[i].set_physics_process(i == value)
		actors[i].update_frame()
func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_F5:
			if style_comparison:
				var places=[]
				var directions=[]
				for actor in actors:
					places.append(actor.position)
					directions.append(actor.facing)
				automatic=false
				use_revised=not use_revised
				refresh_specs()
				set_candidate(index)
				for i in range(4):
					actors[i].position=places[i]
					actors[i].facing=directions[i]
					actors[i].update_frame()
		KEY_N: set_candidate(index+1)
		KEY_P: set_candidate(index-1)
		KEY_TAB: select_actor((controlled+1)%4)
		KEY_R: reset()
		KEY_SPACE:
			automatic = not automatic
			for actor in actors: actor.demo_input = Vector2.ZERO
		KEY_1,KEY_2,KEY_3,KEY_4:
			automatic = false
			for actor in actors:
				actor.demo_input = Vector2.ZERO
				actor.facing = event.physical_keycode-KEY_1
				actor.moving = false
				actor.update_frame()
		KEY_F2:
			for actor in actors:
				actor.show_feet = not actor.show_feet
				actor.queue_redraw()
func _process(delta):
	if actors.is_empty(): return
	if automatic:
		elapsed += delta
		actors[controlled].demo_input = [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN][int(elapsed/1.5)%4]
	var names = ["奥布里","西比拉",specs[index].name,specs[(index+1)%specs.size()].name]
	for i in range(4):
		tags[i].text = names[i]
		tags[i].position = actors[i].position+Vector2(-50,12)
	status.text = ("%s / %s · 操控：%s\n" % [index+1,specs.size(),names[controlled]])+("当前：%s · F5切换原版/修订；本入口不写存档。"%("风格修订v2·五姿势" if use_revised else "原版LPC·八帧") if style_comparison else "当前素材头身偏修长；先审阅再决定哪些用于背景NPC、哪些需要重绘。")
