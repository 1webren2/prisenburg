extends SceneTree

# 使用正式运行图集绘制审阅板，不另造一套美术数据。
func _initialize(): run.call_deferred()
func run():
	var canvas = Node2D.new()
	root.add_child(canvas)
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","sans-serif"])
	var background = ColorRect.new()
	background.size = Vector2(1152,720)
	background.color = Color("101d27")
	canvas.add_child(background)
	label(canvas,font,"西比拉 v5 · 同图集四方向服装核对 / 2 倍最近邻显示",Vector2(24,12),21)
	var titles = ["正面","背面","向右","向左"]
	for col in range(4): label(canvas,font,titles[col],Vector2(255+col*240,47),17)
	var keys = ["everyday","vest","servant"]
	var names = ["蓝白常服","白衣黑背心","仆人服"]
	for row in range(3):
		var baseline = 267+row*207
		label(canvas,font,names[row],Vector2(22,baseline-110),18)
		var line = ColorRect.new()
		line.color = Color("455964")
		line.position = Vector2(174,baseline)
		line.size = Vector2(954,1)
		canvas.add_child(line)
		for col in range(4):
			var sprite = Sprite2D.new()
			sprite.texture = load("res://assets/characters/sibylla/walk_%s_v5.png" % keys[row])
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.centered = false
			sprite.region_enabled = true
			sprite.region_rect = Rect2(64,col*96,64,96)
			sprite.scale = Vector2(2,2)
			sprite.position = Vector2(280+col*240-64,baseline-184)
			canvas.add_child(sprite)
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var output = "res://artifacts/sibylla_turnaround_v5.png"
	var result = root.get_texture().get_image().save_png(output)
	print("TURNAROUND REVIEW: ",result)
	quit(0 if result == OK else 1)
func label(parent: Node,font: Font,value: String,at: Vector2,size: int):
	var item = Label.new()
	item.text = value
	item.position = at
	item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",size)
	parent.add_child(item)
