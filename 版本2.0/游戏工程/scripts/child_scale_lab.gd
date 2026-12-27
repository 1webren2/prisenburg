extends Node2D
const NAMES = ["奥布里 · 成人","西比拉 · 成人","海尔 · 10岁","伊莎贝尔 · 7岁"]
var sprites: Array = []
var world: Node2D
var area
var tags: Array = []
var font: SystemFont
var facing = 0
var automatic = false
var elapsed = 0.0
var guides = false
var display_scale = 2.0
var status: Label
var structure = true
var pixel_mode = true
var artwork_version = 3
var dummies: Array = [null,null,null,null]
func _ready():
	get_window().title = "普里森堡 2.0 · 儿童站立稿 v3（F5对比旧稿）"
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","sans-serif"])
	world = Node2D.new()
	world.position = Vector2(48,128)
	world.scale = Vector2(1,0.65)
	world.y_sort_enabled = true
	add_child(world)
	area = load("res://scenes/study_interior.tscn").instantiate()
	world.add_child(area)
	for i in range(4):
		var body = Node2D.new()
		body.position = Vector2(160+i*220,580)
		world.add_child(body)
		var sprite = Sprite2D.new()
		sprite.centered = false
		sprite.region_enabled = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body.add_child(sprite)
		sprites.append(sprite)
		if i >= 2:
			var dummy = load("res://scripts/child_proportion_dummy.gd").new()
			dummy.body_height = 66 if i == 2 else 58
			dummy.is_haier = i == 2
			body.add_child(dummy)
			dummies[i] = dummy
		var tag = label(world,NAMES[i],body.position+Vector2(-48,14),15)
		tag.scale = Vector2(1,1/0.65)
		tag.z_index = 10
		tags.append(tag)
	var layer = CanvasLayer.new()
	add_child(layer)
	label(layer,"海尔 / 伊莎贝尔 · 儿童四向站立稿",Vector2(30,18),25)
	label(layer,"同脚底、同倍率、同投影 · F5对比v2/v3 · F4查看比例人台",Vector2(32,55),15)
	status = label(layer,"",Vector2(32,636),17)
	label(layer,"1–4朝向 · 空格自动转向 · F5旧/新稿 · F4人台 · C结构 · F2基线 · F3倍率",Vector2(32,675),14)
	label(layer,"本轮是四向静态稿，尚非已完成的行走NPC；地图LPC署名与许可保留。",Vector2(32,704),11)
	set_facing(0)
	# 量度场景不交互门；隐藏剖面前景，避免门框遮住儿童肩头。
	for key in ["pillar624","pillar880"]: area.props[key].hide()
	area.door.hide()
func label(parent,text,at,size):
	var tag = Label.new()
	tag.text = text
	tag.position = at
	tag.add_theme_font_override("font",font)
	tag.add_theme_font_size_override("font_size",size)
	parent.add_child(tag)
	return tag
func set_facing(value):
	facing = value
	for i in range(4):
		var sprite = sprites[i]
		var path = ["res://assets/characters/aubrey/model_v3.png","res://assets/characters/sibylla/walk_everyday_v7.png","res://assets/characters/haier/standing_child_v%s.png" % artwork_version,"res://assets/characters/isabelle/standing_child_v%s.png" % artwork_version][i]
		if i == 1 and facing == 1: path = "res://assets/characters/sibylla/idle_back_everyday_v8.png"
		sprite.texture = load(path)
		sprite.region_rect = Rect2(Vector2(facing*64,0) if i >= 2 else (Vector2.ZERO if i == 1 and facing == 1 else Vector2(128,facing*96)),Vector2(64,96))
		sprite.visible = i < 2 or pixel_mode
		sprite.scale = Vector2(display_scale,display_scale/0.65)
		sprite.position = Vector2(-32*display_scale,-92*display_scale/0.65)
		if i >= 2:
			var dummy = dummies[i]
			dummy.visible = not pixel_mode
			dummy.facing = facing
			dummy.structure = structure
			dummy.scale = sprite.scale
			dummy.position = sprite.position
			dummy.queue_redraw()
	queue_redraw()
func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_1: set_facing(0)
		KEY_2: set_facing(1)
		KEY_3: set_facing(2)
		KEY_4: set_facing(3)
		KEY_SPACE: automatic = not automatic
		KEY_C:
			structure = not structure
			set_facing(facing)
		KEY_F2:
			guides = not guides
			queue_redraw()
		KEY_F3:
			display_scale = 1 if display_scale == 2 else 2
			set_facing(facing)
		KEY_F4:
			pixel_mode = not pixel_mode
			set_facing(facing)
		KEY_F5:
			artwork_version = 2 if artwork_version == 3 else 3
			set_facing(facing)
func _process(delta):
	if automatic:
		elapsed += delta
		if elapsed > 1.2:
			elapsed = 0
			set_facing([2,3,1,0][facing])
	if status: status.text = "海尔66 / 伊莎贝尔58像素 · v%s · %s · 全员%s倍 · %s" % [artwork_version,"像素站立稿" if pixel_mode else "比例人台",display_scale,["正面","背面","右侧","左侧"][facing]]
func _draw():
	if not guides: return
	var y = 128+580*0.65
	draw_line(Vector2(90,y),Vector2(1050,y),Color("dfbd7a"),1)
	for i in range(4):
		var x = 48+160+i*220
		draw_rect(Rect2(x-32*display_scale,y-92*display_scale,64*display_scale,96*display_scale),Color("758795"),false,1)
