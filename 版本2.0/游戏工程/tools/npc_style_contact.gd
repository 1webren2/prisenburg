extends SceneTree
func _initialize(): capture.call_deferred()
func capture():
	root.size=Vector2i(1440,900)
	root.content_scale_size=Vector2i(1440,900)
	var sheet=Node2D.new()
	root.add_child(sheet)
	var bg=ColorRect.new()
	bg.color=Color("151b22")
	bg.size=Vector2(1440,900)
	sheet.add_child(bg)
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei","sans-serif"])
	var specs=load("res://assets/characters/generic_npcs_style_v2/manifest.json").data
	var all=[{"name":"奥布里","idle":"res://assets/characters/aubrey/model_v3.png"},{"name":"西比拉","idle":"res://assets/characters/sibylla/walk_everyday_v7.png"}]+specs
	for col in range(all.size()):
		var label=Label.new()
		label.text=all[col].name
		label.position=Vector2(col*143+10,20)
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",16)
		sheet.add_child(label)
		for row in range(4):
			var sprite=Sprite2D.new()
			sprite.centered=false
			sprite.region_enabled=true
			sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			var is_back=col==1 and row==1
			sprite.texture=load("res://assets/characters/sibylla/idle_back_everyday_v8.png" if is_back else all[col].idle)
			sprite.region_rect=Rect2(Vector2.ZERO if is_back else (Vector2(128,row*96) if col<2 else Vector2(row*64,0)),Vector2(64,96))
			sprite.scale=Vector2(2,2)
			sprite.position=Vector2(col*143+8,70+row*200)
			sheet.add_child(sprite)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var err=root.get_texture().get_image().save_png("res://artifacts/npc_style_all_directions.png")
	print("NPC STYLE CONTACT: ",err)
	quit(0 if err==OK else 1)
