extends Node2D

const D=preload("res://scripts/world_projection.gd").DEPTH
var bread=true
var porridge=true

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	draw_colored_polygon(PackedVector2Array([Vector2(-27,-6),Vector2(24,-6),Vector2(28,4),Vector2(24,10),Vector2(-27,10),Vector2(-30,4)]),Color("543d2f"))
	draw_rect(Rect2(-25,-5,49,12),Color("966d4c"))
	draw_line(Vector2(-26,7),Vector2(25,7),Color("b48a60"),2)
	if bread:
		draw_colored_polygon(PackedVector2Array([Vector2(-22,3),Vector2(-19,-4),Vector2(-13,-9),Vector2(-3,-9),Vector2(2,-5),Vector2(1,1),Vector2(-4,5),Vector2(-18,6)]),Color("392820"))
		draw_colored_polygon(PackedVector2Array([Vector2(-20,1),Vector2(-17,-4),Vector2(-11,-7),Vector2(-3,-7),Vector2(0,-4),Vector2(-5,2),Vector2(-17,4)]),Color("744a32"))
		for x in [-15,-10,-5]:draw_line(Vector2(x,-5),Vector2(x-2,-1),Color("b08050"))
	draw_colored_polygon(PackedVector2Array([Vector2(3,-5),Vector2(23,-5),Vector2(21,3),Vector2(17,6),Vector2(9,6),Vector2(5,3)]),Color("514941"))
	draw_circle(Vector2(13,-4),10.0,Color("b9aa87"),true,-1,false)
	draw_circle(Vector2(13,-5),7.5,Color("c4a274") if porridge else Color("6d6556"),true,-1,false)
	if porridge:
		for at in [Vector2(10,-6),Vector2(15,-8),Vector2(15,-2)]:draw_rect(Rect2(at,Vector2(2,1)),Color("e1c595"))
