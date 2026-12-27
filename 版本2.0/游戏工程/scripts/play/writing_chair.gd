extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const GROUND=Rect2(-14,-18,28,18)
func box(x,y,w,h,color):draw_rect(Rect2(x,y/D,w,h/D),Color(color))
func _draw():
	# Joined oak stool: separate projected seat and upright legs.
	for y in [-9,0]:
		for x in [-12,8]:
			box(x,y-19,4,19,"48382c");box(x,y-18,2,17,"8f704d")
	box(-11,-9,23,3,"5e4632");box(-11,-8,23,1,"9e7a4f")
	box(-15,-31,30,12,"49372a");box(-14,-30,28,9,"a17b50")
	box(-13,-29,26,2,"c19b67");box(-14,-21,28,2,"705137")
	for x in [-5,5]:box(x,-28,1,7,"805c3b")
