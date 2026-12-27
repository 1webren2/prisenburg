extends Node2D
const D=0.65
const ADJUSTED_DEPTH=0.50
const GROUND_PIVOT=575.0
const Prop=preload("res://scripts/structure_sample_prop.gd")
var world: Node2D
var actor
var props=[]
var material_study: ShaderMaterial
var gray=false
var description: Label
var ground: Node2D
var depth=ADJUSTED_DEPTH

func object(at: Vector2,region: Rect2,scale_px: float,body: Vector2):
	var item=Prop.new();item.position=at;item.source=region;item.pixel_scale=scale_px
	item.footprint=body;item.study_material=material_study;world.add_child(item);props.append(item);return item

func _ready():
	# This scene can launch directly, without the main game's input setup.
	for action in {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN]}:
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		var keys={"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN]}[action]
		for code in keys:
			var event=InputEventKey.new();event.physical_keycode=code
			InputMap.action_add_event(action,event)
	get_window().title="普里森堡 · 结构与材质样板 v8"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ground=preload("res://scripts/structure_sample_ground.gd").new();add_child(ground)
	material_study=ShaderMaterial.new();material_study.shader=preload("res://assets/environment/structure_sample_v8/cutout.gdshader")
	world=Node2D.new();world.scale.y=D;world.y_sort_enabled=true;add_child(world)
	# Atlas cells are cropped to opaque artwork bounds; each object has its
	# own ground anchor and sorting root, rather than a flattened scene plate.
	object(Vector2(335,575),Rect2(29,12,451,484),0.62,Vector2.ZERO)
	# Architecture solid jambs and return wall; the recessed doorway remains open.
	for rect in [Rect2(195,535,48,40),Rect2(333,535,133,40)]: obstacle(rect)
	object(Vector2(570,575),Rect2(549,45,437,420),0.52,Vector2.ZERO)
	for rect in [Rect2(457,548,35,27),Rect2(649,548,35,27)]: obstacle(rect)
	object(Vector2(650,825),Rect2(1090,35,420,454),0.36,Vector2(132,62))
	object(Vector2(425,790),Rect2(67,541,371,458),0.14,Vector2(44,25))
	object(Vector2(910,790),Rect2(565,515,385,486),0.22,Vector2(66,30))
	actor=preload("res://scripts/arrival_actor.gd").new();world.add_child(actor)
	actor.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
	actor.movement_bounds=Rect2(150,430,870,540);actor.speed=100;actor.position=Vector2(545,900)
	set_depth(ADJUSTED_DEPTH)
	var ui=CanvasLayer.new();add_child(ui)
	var panel=ColorRect.new();panel.color=Color(0.04,0.06,0.07,0.85);panel.position=Vector2(20,15);panel.size=Vector2(1112,56);ui.add_child(panel)
	var title=Label.new();title.text="结构与材质样板  /  建筑转角 · 梁柱 · 水井 · 木桶 · 观赏盆栽";title.position=Vector2(35,26);title.add_theme_font_size_override("font_size",20);ui.add_child(title)
	description=Label.new();description.position=Vector2(30,650);description.add_theme_font_size_override("font_size",17);ui.add_child(description)
	update_description()
	queue_redraw()

func obstacle(rect: Rect2):
	var body=StaticBody2D.new();body.position=rect.get_center();world.add_child(body)
	var collider=CollisionShape2D.new();var shape=RectangleShape2D.new();shape.size=rect.size;collider.shape=shape;body.add_child(collider)

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.physical_keycode:
		KEY_G: set_gray(not gray)
		KEY_V: set_depth(D if is_equal_approx(depth,ADJUSTED_DEPTH) else ADJUSTED_DEPTH)
		KEY_R: actor.position=Vector2(545,900)
		KEY_ESCAPE: get_tree().quit()

func set_gray(value: bool):
	gray=value;material_study.set_shader_parameter("gray",gray);ground.set_gray(gray);queue_redraw()

func set_depth(value: float):
	depth=value
	# Keep the building's ground anchor fixed while changing floor depth.
	# Counterprojection preserves every upright sprite's screen proportions.
	var offset=GROUND_PIVOT*(D-depth)
	world.scale.y=depth;world.position.y=offset
	for item in props: item.set_projection(depth)
	actor.set_projection(depth,false)
	ground.set_projection(depth,offset)
	update_description()

func update_description():
	if not is_instance_valid(description): return
	description.text="WASD / 方向键行走    V 新旧地面角度对比    G 灰度检查    R 复位    Esc 退出\n地面纵深：%.2f（%s） · 人物和建筑保持原比例；位图本身的观察角度未重绘。" % [depth,"调整后" if is_equal_approx(depth,ADJUSTED_DEPTH) else "原版"]

func _draw():
	# Architecture and props supply individual contacts; no generic flat
	# rectangle or painted shadow slab is substituted for their actual bases.
	pass
