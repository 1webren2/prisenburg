extends "res://scripts/study_door.gd"

func _draw():
	# This domestic opening has a fitted stone surround in the building;
	# never inherit the oversized great-hall lintel from the door laboratory.
	var tall=HEIGHT/DEPTH
	for side in range(2):
		var hinge=Vector2(-96 if side==0 else 96,0)
		var free=free_edge(side)
		var points=PackedVector2Array([hinge-Vector2(0,tall),free-Vector2(0,tall),free,hinge])
		var source=Rect2(96+side*32,416,32,64)
		var uv=PackedVector2Array([source.position,source.position+Vector2(32,0),source.end,source.position+Vector2(0,64)])
		for j in range(4): uv[j]/=texture.get_size()
		draw_polygon(points,PackedColorArray([Color("b2aaa0")]),uv,texture)
