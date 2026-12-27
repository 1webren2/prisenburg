extends SceneTree
class ContactSheet extends Node2D:
	var before=preload("res://assets/characters/sibylla/walk_vertical_v13.png")
	var after=preload("res://assets/characters/sibylla/walk_vertical_v14.png")
	func _draw():
		draw_rect(Rect2(0,0,1152,688),Color("26363b"))
		for row in range(4):
			for col in range(6):
				var tex=before if row%2==0 else after
				draw_texture_rect_region(tex,Rect2(col*192,36+row*164,192,144),Rect2(col*64+16,int(row/2)*96+72,32,24))
func _initialize(): run.call_deferred()
func run():
	root.size=Vector2i(1152,688)
	root.content_scale_size=Vector2i(1152,688)
	var page=ContactSheet.new(); page.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(page)
	var font=SystemFont.new(); font.font_names=PackedStringArray(["Microsoft YaHei","sans-serif"])
	for row in range(4):
		var text=Label.new();text.position=Vector2(8,row*164+4);text.text=["旧：前方脚部被压扁并叠加","现：完整原图腿靴","旧：后方脚部被压扁并叠加","现：完整原图腿靴"][row]
		text.add_theme_font_override("font",font);page.add_child(text)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("res://artifacts/stride_joint_inspection.png")
	page.queue_free()
	await process_frame
	quit()
