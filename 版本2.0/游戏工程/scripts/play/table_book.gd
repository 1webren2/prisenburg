extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
func box(x,y,w,h,c):draw_rect(Rect2(x,y/D,w,h/D),Color(c))
func _draw():
	box(-16,-13,33,16,"302925");box(-14,-11,29,13,"b5a47f")
	box(-15,-17,32,14,"634536");box(-13,-16,28,11,"7c5840")
	box(-15,-17,4,17,"42332b");box(-9,-15,1,10,"a17b50")
	for y in [-14,-7]:box(-15,y,4,2,"b89a62")
	box(11,-12,5,3,"b79a60");box(12,-11,2,1,"dec58c")
