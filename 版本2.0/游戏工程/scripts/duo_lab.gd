extends "res://scripts/view_lab.gd"

var sibylla
var sib_sprite: Sprite2D
var costume = 0
var formation = 0
var status: Label
var original = false
var animated = false
var controlled = 0
var three_pose_comparison = false
var help_label: Label
var version_label: Label
const COSTUMES = ["everyday","vest","servant"]
const NAMES = ["蓝白常服","白衣黑背心","仆人服"]

func _ready():
	super._ready()
	set_mode(1)
	# 先垂直进入下方通道，避免从并排起点斜切过西比拉。
	waypoints = [Vector2(300,295),Vector2(570,295),Vector2(570,60),Vector2(180,60),Vector2(180,295)]
	waypoint_tolerance = 1.0
	player.select_model(3)
	animated = "--animated" in OS.get_cmdline_user_args()
	sibylla = Player.new()
	sibylla.control_enabled = false
	world.add_child(sibylla)
	# 覆盖裙摆/外套下半部占地，防止从原先窄脚框侧边穿过身体。
	# 仍按脚底进行 Y 排序，头发与上半身允许正常前后遮挡。
	player.set_body_footprint(Vector2(56,32),Vector2(0,-6))
	sibylla.set_body_footprint(Vector2(56,32),Vector2(0,-6))
	sib_sprite = sibylla.sprite
	set_costume(0)
	apply_character_scale()
	set_formation(0)
	for arg in OS.get_cmdline_user_args():
		if arg == "--original":
			original = true
			set_costume(costume)
		if arg.begins_with("--costume="): set_costume(arg.get_slice("=",1).to_int())
		if arg.begins_with("--formation="): set_formation(arg.get_slice("=",1).to_int())
		if arg.begins_with("--facing="):
			var direction = clampi(arg.get_slice("=",1).to_int(),0,3)
			player.facing = direction
			sibylla.facing = direction
			player.update_frame()
			sibylla.update_frame()

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 15
	ui.theme = theme
	layer.add_child(ui)
	for i in range(3):
		make_button(NAMES[i],Rect2(34+i*264,117,254,38)).pressed.connect(func(): set_costume(i))
	make_label("双人同屏检查",Vector2(866,196),20,Color("dfc49b"))
	help_label = make_label("WASD / 方向键：移动\nTab：切换操控角色\n1 / 2 / 3：西比拉换装\n空格：绕行 / R：复位\nF7：三姿势 / 五姿势对比",Vector2(866,235),14)
	make_button("并排 / 同脚底",Rect2(866,352,236,36)).pressed.connect(func(): set_formation(0))
	make_button("前后交叠",Rect2(866,399,236,36)).pressed.connect(func(): set_formation(1))
	make_button("交换前后",Rect2(866,446,236,36)).pressed.connect(func(): set_formation(2))
	make_button("一起站到体块后",Rect2(866,493,236,36)).pressed.connect(func(): set_formation(3))
	zoom_button = make_button("显示倍率：2 倍",Rect2(866,540,236,36))
	zoom_button.pressed.connect(func():
		sprite_scale = 1 if sprite_scale == 2 else 2
		apply_character_scale()
		zoom_button.text = "显示倍率：%s 倍" % sprite_scale
	)
	status = make_label("",Vector2(866,582),12)
	make_button("原稿 / 同屏校准稿",Rect2(866,628,236,30)).pressed.connect(func():
		original = not original
		set_costume(costume)
	)
	version_label = make_label("",Vector2(866,662),13,Color("a5adb5"))
	make_label("同场景 / 同倍率 / 同脚底基准 · 服装与视角对照",Vector2(44,218),15)
	var collision_guide = CheckButton.new()
	collision_guide.text = "显示两人碰撞框"
	collision_guide.position = Vector2(866,312)
	collision_guide.focus_mode = Control.FOCUS_NONE
	collision_guide.toggled.connect(func(value):
		player.show_feet = value
		sibylla.show_feet = value
		player.queue_redraw()
		sibylla.queue_redraw()
	)
	ui.add_child(collision_guide)

func apply_character_scale():
	super.apply_character_scale()
	if sib_sprite:
		sib_sprite.scale = player.sprite.scale
		sib_sprite.position = player.sprite.position

func set_costume(value: int):
	costume = clampi(value,0,2)
	if sib_sprite:
		if animated and not original:
			sibylla.select_atlas("res://assets/characters/sibylla/walk_%s_v%s.png" % [COSTUMES[costume],6 if three_pose_comparison else 7])
		else:
			sibylla.use_latest = true
			sib_sprite.texture = load("res://assets/characters/sibylla/idle_%s_v%s.png" % [COSTUMES[costume],1 if original else 3])
			sibylla.update_frame()
		set_controlled(controlled)

func set_controlled(value: int):
	controlled = value if animated and not original else 0
	player.control_enabled = controlled == 0
	player.set_physics_process(controlled == 0)
	if sibylla:
		sibylla.control_enabled = controlled == 1
		sibylla.set_physics_process(controlled == 1)
	for actor in [player,sibylla]:
		if actor and not actor.control_enabled:
			actor.velocity = Vector2.ZERO
			actor.demo_input = Vector2.ZERO
			actor.moving = false
			actor.frame = actor.idle_frame()
			actor.update_frame()
	if controlled == 1:
		automatic = false
		player.demo_input = Vector2.ZERO

func set_formation(value: int):
	formation = clampi(value,0,3)
	if not sibylla: return
	var poses = [[Vector2(300,260),Vector2(450,260)],[Vector2(340,220),Vector2(365,260)],[Vector2(365,260),Vector2(340,220)],[Vector2(330,95),Vector2(420,95)]]
	place_player(poses[formation][0])
	sibylla.position = poses[formation][1]
	sibylla.demo_input = Vector2.ZERO
	sibylla.facing = 0
	sibylla.frame = sibylla.idle_frame()
	sibylla.update_frame()
	player.facing = 0
	player.frame = player.idle_frame()
	player.update_frame()

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_F7:
			three_pose_comparison = not three_pose_comparison
			player.select_model(2 if three_pose_comparison else 3)
			set_costume(costume)
		KEY_TAB: set_controlled(1-controlled)
		KEY_1: set_costume(0)
		KEY_2: set_costume(1)
		KEY_3: set_costume(2)
		KEY_R: set_formation(0)
		KEY_SPACE:
			automatic = not automatic
			if automatic: set_controlled(0)
			waypoint = 0
	if event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: automatic = false

func _physics_process(delta):
	super._physics_process(delta)
	if status:
		status.text = "操控：%s / %s\n固定地面投影0.65 / %s倍" % ["奥布里" if controlled == 0 else "西比拉",NAMES[costume],sprite_scale]
	if version_label:
		version_label.text = "原稿：静态" if original else (("三姿势旧版 · F7 切换" if three_pose_comparison else "五姿势新版 · F7 切换") if animated else "西比拉：正面静态校准稿")
