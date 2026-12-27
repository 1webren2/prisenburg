extends SceneTree
func _initialize():
	var source:Image=load("res://assets/characters/sibylla/walk_vertical_v14.png").get_image()
	var result=source.duplicate()
	var shifts=[-4,-4,0,5,5,0]
	for row in range(2):
		for column in range(6):
			var dx=shifts[column]
			if dx==0: continue
			# Same original pixels and vertical stepping. Only the lateral
			# landing track changes; blend the ankle over two scanlines.
			for y in range(84,96):
				var shift=roundi(dx*clampf((y-84)/2.0,0,1))
				for x in range(64): result.set_pixel(column*64+x,row*96+y,Color.TRANSPARENT)
				for x in range(64):
					var target=x+shift
					if target>=0 and target<64:
						result.set_pixel(column*64+target,row*96+y,source.get_pixel(column*64+x,row*96+y))
	result.save_png("res://assets/characters/sibylla/walk_vertical_v16.png")
	var file=FileAccess.open("res://assets/characters/sibylla/walk_vertical_v16.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"base":"walk_vertical_v14.png","base_sha256":FileAccess.get_sha256("res://assets/characters/sibylla/walk_vertical_v14.png"),"horizontal_offsets":shifts,"unchanged_rows":[0,83],"ankle_transition_rows":[84,85],"full_shift_from_row":86,"vertical_offsets":0,"scale":1,"new_art":false},"\t"))
	print("Original foot trajectories adjusted laterally only")
	quit()
