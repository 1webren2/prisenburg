extends Node2D

const Player = preload("res://scripts/player.gd")
const Block = preload("res://scripts/block.gd")
const MODES = ["侧视 · 横向对照", "低斜俯视 · 优先验证", "高斜俯视 · 空间对照"]
const DEPTHS = [1.0, 0.65, 0.90]
var mode = 1
var depth = 0.65
var world: Node2D
var player
var blocks: Array = []
var font: SystemFont
var ui: Control
var mode_buttons: Array = []
var guide_button: CheckButton
var zoom_button: Button
var animation_label: Label
var model_label: Label
var automatic = false
var waypoint = 0
var waypoint_tolerance = 5.0
var sprite_scale = 2
var waypoints = [Vector2(570,260), Vector2(570,60), Vector2(150,60), Vector2(150,260)]

func _ready():
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	configure_input()
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	for spec in [[Vector2(375,190), Vector2(140,76), 66.0], [Vector2(110,130), Vector2(38,38), 128.0], [Vector2(630,130), Vector2(38,38), 128.0]]:
		var body = Block.new()
		body.position = spec[0]
		body.footprint = spec[1]
		body.height = spec[2]
		world.add_child(body)
		blocks.append(body)
	player = Player.new()
	player.position = Vector2(375, 260)
	world.add_child(player)
	build_ui()
	var args = OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--mode="):
			mode = clampi(arg.get_slice("=", 1).to_int(), 0, 2)
	set_mode(mode)
	for arg in args:
		if arg == "--model": player.select_model()
		if arg == "--model-v2": player.select_model(2)
		if arg == "--latest" or arg == "--coarse" or arg == "--projection": player.select_latest(true)
		if arg == "--behind": place_player(Vector2(375,95))
		if arg == "--trial":
			place_player(Vector2(150,260))
			automatic = true
	for arg in args:
		if arg.begins_with("--capture="):
			capture.call_deferred(arg.trim_prefix("--capture="))

func configure_input():
	var keys = {"move_left":[KEY_A,KEY_LEFT], "move_right":[KEY_D,KEY_RIGHT], "move_up":[KEY_W,KEY_UP], "move_down":[KEY_S,KEY_DOWN]}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for code in keys[action]:
				var event = InputEventKey.new()
				event.physical_keycode = code
				InputMap.action_add_event(action,event)

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 16
	ui.theme = theme
	layer.add_child(ui)
	for i in range(3):
		var button = make_button(MODES[i], Rect2(34 + i * 264, 117, 254, 38))
		button.toggle_mode = true
		button.pressed.connect(func(): set_mode(i))
		mode_buttons.append(button)
	make_label("操作 / CONTROLS", Vector2(866,196), 18, Color("dfc49b"))
	make_label("WASD / 方向键    移动\n1 / 2 / 3                  切换视角\nR                              回到起点\n空格                         自动走动", Vector2(866,234),16)
	guide_button = CheckButton.new()
	guide_button.text = "显示脚底 / 碰撞框"
	guide_button.position = Vector2(860,350)
	guide_button.size = Vector2(250,38)
	guide_button.focus_mode = Control.FOCUS_NONE
	guide_button.toggled.connect(func(value): player.show_feet = value)
	ui.add_child(guide_button)
	zoom_button = make_button("人物显示：2 倍",Rect2(866,400,236,36))
	zoom_button.pressed.connect(func():
		sprite_scale = 1 if sprite_scale == 2 else 2
		apply_character_scale()
		zoom_button.text = "人物显示：%s 倍" % sprite_scale
	)
	make_button("站到体块后方",Rect2(866,448,113,36)).pressed.connect(func(): place_player(Vector2(375,95)))
	make_button("站到体块前方",Rect2(989,448,113,36)).pressed.connect(func(): place_player(Vector2(375,230)))
	make_button("重置位置",Rect2(866,496,236,36)).pressed.connect(reset_player)
	animation_label = make_label("", Vector2(866,544),12,Color("90a6ad"))
	make_button("静态研究稿 / 行走模型",Rect2(866,624,236,30)).pressed.connect(func(): player.select_latest(not player.use_latest))
	model_label = make_label("",Vector2(866,661),13,Color("9ca5ac"))

func make_label(text: String, at: Vector2, size: int, color = Color("c5ced1")) -> Label:
	var label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	ui.add_child(label)
	return label

func make_button(text: String, rect: Rect2) -> Button:
	var button = Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("263a43") if state == "pressed" else Color("18262f")
		style.border_color = Color("c3a576") if state == "pressed" else Color("35464f")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state,style)
	ui.add_child(button)
	return button

func apply_character_scale():
	player.sprite.scale = Vector2(sprite_scale, float(sprite_scale) / depth)
	player.sprite.position = Vector2(-32 * sprite_scale, -92 * sprite_scale / depth)

func set_mode(value: int):
	mode = value
	depth = DEPTHS[mode]
	world.position = Vector2(64, 195 if mode == 0 else 375)
	world.scale = Vector2(1,depth)
	player.set_projection(depth,mode == 0)
	apply_character_scale()
	for block in blocks:
		block.visible = mode != 0
		block.set_projection(depth,mode == 0)
	for i in range(mode_buttons.size()):
		mode_buttons[i].set_pressed_no_signal(i == mode)
	automatic = false
	player.demo_input = Vector2.ZERO
	if mode != 0:
		player.position = Vector2(375,260)
	queue_redraw()

func reset_player():
	place_player(Vector2(375,420 if mode == 0 else 260))

func place_player(at: Vector2):
	automatic = false
	player.demo_input = Vector2.ZERO
	player.position = Vector2(at.x,420 if mode == 0 else at.y)

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_1: set_mode(0)
		KEY_2: set_mode(1)
		KEY_3: set_mode(2)
		KEY_R: reset_player()
		KEY_SPACE:
			automatic = not automatic
			waypoint = 0
	if event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		automatic = false

func _physics_process(_delta):
	if not player:
		return
	player.demo_input = Vector2.ZERO
	if automatic:
		if mode == 0:
			if player.position.x > 660: waypoint = 1
			if player.position.x < 60: waypoint = 0
			player.demo_input = Vector2.RIGHT if waypoint == 0 else Vector2.LEFT
		else:
			var toward = waypoints[waypoint] - player.position
			if toward.length() < waypoint_tolerance:
				waypoint = (waypoint + 1) % waypoints.size()
			player.demo_input = (waypoints[waypoint] - player.position).normalized()
	if animation_label:
		animation_label.text = "面向：%s    帧：%s\n脚底：%s, %s\n地面纵向比例：%.2f\n自动走动：%s" % [["正面","背面","向右","向左"][player.facing],player.frame,roundi(player.position.x),roundi(player.position.y),depth,"开" if automatic else "关"]
	if model_label:
		model_label.text = "静态研究稿：仅正面" if player.use_latest else ("奥布里模型 v%s · 动画细修稿" % player.model_version if player.use_model else "旧行走试稿 · 非最终素材")

func point(p: Vector2) -> Vector2:
	return world.position + p * Vector2(1,depth)

func _draw():
	if not font or not world:
		return
	draw_rect(Rect2(0,0,1152,720),Color("0b121a"))
	draw_rect(Rect2(24,170,800,526),Color("111e27"))
	draw_rect(Rect2(844,170,284,526),Color("13212a"))
	draw_rect(Rect2(24,170,800,526),Color("31404a"),false,1)
	draw_string(font,Vector2(32,41),"PRISENBURG  /  VIEWPOINT LAB",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("b9a17d"))
	draw_string(font,Vector2(32,80),"先让角色走起来，再决定城堡的视角",HORIZONTAL_ALIGNMENT_LEFT,-1,29,Color("eceddf"))
	draw_string(font,Vector2(34,104),"2.0 · 可操作验证场景     /     地面体块仅用于比较，不是正式地图",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("92a6b0"))
	if mode == 0:
		draw_rect(Rect2(64,260,720,355),Color("1a2b35"))
		for x in range(64,785,32):
			draw_line(Vector2(x,260),Vector2(x,615),Color("263b46"),1)
		draw_rect(Rect2(64,615,720,20),Color("52616a"))
		draw_line(Vector2(64,615),Vector2(784,615),Color("a7b7b9"),2)
	else:
		for x in range(0,720,32):
			for y in range(0,300,32):
				var c = Color("283a43") if (x/32 + y/32) % 2 == 0 else Color("26363f")
				draw_rect(Rect2(point(Vector2(x,y)),Vector2(32,minf(32,300-y)*depth)),c)
		for x in range(0,721,32):
			draw_line(point(Vector2(x,0)),point(Vector2(x,300)),Color(0.5,0.65,0.7,0.12),1)
		for y in range(0,301,32):
			draw_line(point(Vector2(0,y)),point(Vector2(720,y)),Color(0.5,0.65,0.7,0.12),1)
		draw_rect(Rect2(point(Vector2.ZERO),Vector2(720,300*depth)),Color("7e949a"),false,1)
		draw_rect(Rect2(point(Vector2(0,-24)),Vector2(720,24*depth)),Color("52646c"))
		draw_line(point(Vector2.ZERO),point(Vector2(720,0)),Color("b3c0bc"),2)
	var notes = ["侧视：只作横向移动对照；不含跳跃或平台玩法。", "低斜俯视：检查前后通行、脚底碰撞和体块遮挡。", "高斜俯视：只对照地面空间；现有人物画法不等于高俯视定稿。"]
	draw_string(font,Vector2(44,199),MODES[mode],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("d8bc90"))
	draw_string(font,Vector2(44,680),notes[mode],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("a9b9be"))

func capture(output: String):
	if "--trial" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.2).timeout
	for i in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var target = ProjectSettings.globalize_path(output)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var result = get_viewport().get_texture().get_image().save_png(target)
	print("CAPTURE: " + target + " result=" + str(result))
	get_tree().quit(0 if result == OK else 1)
