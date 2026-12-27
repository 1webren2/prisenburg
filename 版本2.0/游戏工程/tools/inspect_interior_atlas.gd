extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var host = Node2D.new()
	root.add_child(host)
	if "--furniture" in OS.get_cmdline_user_args():
		var crop = Sprite2D.new()
		crop.texture = load("res://assets/environment/lpc/castle.png")
		crop.centered = false
		crop.region_enabled = true
		crop.region_rect = Rect2(0,536,192,48)
		crop.position = Vector2(100,100)
		crop.scale = Vector2(4,4)
		crop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		host.add_child(crop)
		for x in range(0,192,16):
			var text = Label.new()
			text.text = str(x)
			text.position = Vector2(100+x*4,75)
			host.add_child(text)
		for i in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/furniture_atlas_grid.png")
		quit()
		return
	for spec in [["castle",Vector2(20,20),1],["interior",Vector2(400,20),1]]:
		var sprite = Sprite2D.new()
		sprite.texture = load("res://assets/environment/lpc/%s.png" % spec[0])
		sprite.centered = false
		sprite.position = spec[1]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		host.add_child(sprite)
		var size = sprite.texture.get_size()
		for x in range(0,int(size.x),32):
			var text = Label.new()
			text.text = str(x)
			text.position = spec[1]+Vector2(x,-18)
			text.add_theme_font_size_override("font_size",10)
			host.add_child(text)
		for y in range(0,int(size.y),32):
			var line = ColorRect.new()
			line.color = Color(1,1,1,0.2)
			line.position = spec[1]+Vector2(0,y)
			line.size = Vector2(size.x,1)
			host.add_child(line)
			var text = Label.new()
			text.text = str(y)
			text.position = spec[1]+Vector2(size.x+2,y)
			text.add_theme_font_size_override("font_size",10)
			host.add_child(text)
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/interior_atlas_grid.png")
	quit()
