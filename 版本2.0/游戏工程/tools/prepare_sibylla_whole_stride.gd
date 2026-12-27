extends SceneTree
func _initialize():
	var source:Image=load("res://assets/characters/sibylla/walk_everyday_v7.png").get_image()
	var back:Image=load("res://assets/characters/sibylla/idle_back_everyday_v8.png").get_image()
	var result=Image.create_empty(384,192,false,Image.FORMAT_RGBA8)
	var keys=[0,0,2,4,4,2]
	var offsets=[]
	for row in range(2):
		var idle=source.get_region(Rect2i(128,0,64,96)) if row==0 else back
		var reference=idle.get_region(Rect2i(0,0,64,36)).get_used_rect()
		for column in range(6):
			var frame=source.get_region(Rect2i(keys[column]*64,row*96,64,96))
			var head=frame.get_region(Rect2i(0,0,64,36)).get_used_rect()
			var offset=Vector2i(roundi(reference.get_center().x-head.get_center().x),reference.position.y-head.position.y)
			var pose=Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
			# One complete original pose. No seam, shoe overlay, or foot resize.
			pose.blit_rect(frame,Rect2i(0,0,64,96),offset)
			pose.blit_rect(idle,Rect2i(0,0,64,40),Vector2i.ZERO)
			result.blit_rect(pose,Rect2i(0,0,64,96),Vector2i(column*64,row*96))
			offsets.append([offset.x,offset.y])
	result.save_png("res://assets/characters/sibylla/walk_vertical_v14.png")
	var file=FileAccess.open("res://assets/characters/sibylla/walk_vertical_v14.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":"walk_everyday_v7.png","source_sha256":FileAccess.get_sha256("res://assets/characters/sibylla/walk_everyday_v7.png"),"columns":keys,"offsets":offsets,"scale":1,"foot_overlay":false,"lower_body":"whole original pixels, no resizing/cropping seam","head":"original idle y0..39"},"\t"))
	print("Whole original leg/boot silhouettes restored")
	quit()
