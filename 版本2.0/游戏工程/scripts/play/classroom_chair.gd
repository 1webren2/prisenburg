extends Node2D

# Both seated and empty states use the same chair and floor anchor.
const D = preload("res://scripts/world_projection.gd").DEPTH
const CHILD = preload("res://assets/characters/isabelle/standing_child_v3.png")
const GROUND = Rect2(-16,-8,32,16)
var occupied = false
var restless = false
var attention = 1
var lean = 0.0

func dress_seat(seated: bool, facing: int = 1, shift: float = 0.0, fidget: bool = false):
	if occupied == seated and attention == facing and lean == shift and restless == fidget:return
	occupied = seated
	attention = facing
	lean = shift
	restless = fidget
	queue_redraw()

func _draw():
	# Build the seat and back in two layers so the backrest is in front of
	# the pupil, while the legs and seat still meet the floor behind her.
	draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	draw_colored_polygon(PackedVector2Array([Vector2(-17,4),Vector2(-11,-3),Vector2(10,-3),Vector2(18,4),Vector2(13,9),Vector2(-12,9)]),Color(0.17,0.14,0.11,0.25))
	for x in [-14,10]:
		draw_rect(Rect2(x,-14,4,16),Color("504033"))
		draw_rect(Rect2(x,-14,1,15),Color("856749"))
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-21),Vector2(11,-21),Vector2(16,-10),Vector2(-16,-10)]),Color("876748"))
	draw_rect(Rect2(-16,-10,32,3),Color("604733"))
	if occupied:
		# Whole atlas frames keep shoulders, head and hair connected at every turn.
		var row = Rect2(attention*64+16,34,33,58)
		draw_texture_rect_region(CHILD,Rect2(-16+lean,-54+float(restless),33,58),row)
	for x in [-16,12]:
		draw_rect(Rect2(x,-31,4,36),Color("684d36"))
		draw_rect(Rect2(x,-31,1,35),Color("ab885e"))
	for x in [-9,0,8]:
		draw_rect(Rect2(x,-29,2,17),Color("775940"))
	draw_rect(Rect2(-16,-33,32,7),Color("705039"))
	draw_rect(Rect2(-15,-32,30,2),Color("b19065"))
	draw_rect(Rect2(-14,-15,28,4),Color("60442f"))
