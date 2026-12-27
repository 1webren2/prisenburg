extends RefCounted
const TEXTURE=preload("res://assets/environment/structure_sample_v8/limestone_ground_v9.png")
const SPAN=320.0

static func draw_floor(canvas: CanvasItem,rect: Rect2):
	# World-aligned mirrored repeats, clipped to the floor footprint. All
	# geometry remains on the same ground plane as the scene's collisions.
	for row in range(floori(rect.position.y/SPAN),ceili(rect.end.y/SPAN)):
		for col in range(floori(rect.position.x/SPAN),ceili(rect.end.x/SPAN)):
			var cell=Rect2(col*SPAN,row*SPAN,SPAN,SPAN)
			var clip=cell.intersection(rect)
			var local=Rect2(clip.position-cell.position,clip.size)
			var flip_x=posmod(col,2)==1
			var flip_y=posmod(row,2)==1
			if flip_x: local.position.x=SPAN-local.end.x
			if flip_y: local.position.y=SPAN-local.end.y
			canvas.draw_set_transform(clip.get_center(),0,Vector2(-1 if flip_x else 1,-1 if flip_y else 1))
			canvas.draw_texture_rect_region(TEXTURE,Rect2(-clip.size/2,clip.size),Rect2(local.position/SPAN*TEXTURE.get_size(),local.size/SPAN*TEXTURE.get_size()),Color("b4b7aa"))
	canvas.draw_set_transform(Vector2.ZERO)
