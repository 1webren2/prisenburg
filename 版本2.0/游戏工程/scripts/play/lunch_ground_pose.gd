extends Node2D

const D=preload("res://scripts/world_projection.gd").DEPTH
const SIBYLLA=preload("res://assets/characters/sibylla/walk_servant_v7.png")
const HAIER=preload("res://assets/characters/haier/standing_child_v3.png")
var child=false
var frame=0

func show_pose(key: int):
	frame=key
	show()
	queue_redraw()

func shape(points: Array,color: String):
	draw_colored_polygon(PackedVector2Array(points),Color(color))

func _draw():
	# Ground contact stays fixed through lean, touch and settle.
	var direction=-1 if child else 1
	draw_set_transform(Vector2.ZERO,0,Vector2(direction,1/D))
	var drop=[0,5,10][frame]
	var lean=[6,5,0][frame]
	draw_set_transform(Vector2(0,1),0,Vector2(direction,0.32/D))
	draw_circle(Vector2(5,0),20 if not child else 15,Color(0.08,0.10,0.075,0.37),true,-1,false)
	draw_set_transform(Vector2.ZERO,0,Vector2(direction,1/D))
	var top=Rect2(128,0,64,70) if child else Rect2(128,192,64,62)
	var height=top.size.y
	var base_y=-height-23+drop
	if child:base_y=-height-12+drop
	draw_texture_rect_region(HAIER if child else SIBYLLA,Rect2(-32+lean,base_y,64,height),top)
	var skirt_base=-12+drop
	var far_knee=12 if child else 18
	var near_knee=19 if child else 26
	var end=25 if child else 33
	var cloth="3a3544" if child else "d8cbb8"
	var face="5a5061" if child else "eee3ce"
	var dark="292533" if child else "9c8b76"
	# Under the bodice, the pelvis is supported on the folded skirt.
	shape([Vector2(-10+lean/2.0,skirt_base-19),Vector2(5+lean/2.0,skirt_base-21),Vector2(12,skirt_base-12),Vector2(10,skirt_base-6),Vector2(-12,skirt_base-3),Vector2(-14,skirt_base-8)],"35303a" if child else "343037")
	shape([Vector2(-12,skirt_base-4),Vector2(2,skirt_base-10),Vector2(far_knee,skirt_base-14),Vector2(near_knee,skirt_base-9),Vector2(end,skirt_base-6),Vector2(end,1),Vector2(14,4),Vector2(-9,4),Vector2(-16,-1)],"30282d")
	shape([Vector2(-11,skirt_base-3),Vector2(3,skirt_base-9),Vector2(far_knee,skirt_base-13),Vector2(near_knee,skirt_base-8),Vector2(end-2,skirt_base-5),Vector2(end-1,0),Vector2(13,2),Vector2(-8,3),Vector2(-14,-1)],cloth)
	shape([Vector2(-11,skirt_base-2),Vector2(2,skirt_base-8),Vector2(far_knee,skirt_base-12),Vector2(far_knee+3,skirt_base-9),Vector2(10,skirt_base-5),Vector2(0,1),Vector2(-12,1)],face)
	shape([Vector2(6,skirt_base-3),Vector2(near_knee-1,skirt_base-8),Vector2(near_knee+3,skirt_base-6),Vector2(15,1),Vector2(10,2)],dark)
	draw_line(Vector2(3,skirt_base-8),Vector2(-5,0),Color(dark))
	draw_line(Vector2(13,skirt_base-8),Vector2(7,1),Color(cloth).lightened(0.11))
	for i in range(2):
		var x=end-5-i*7
		var y=0 if i==0 else 2
		shape([Vector2(x-3,y-4),Vector2(x+3,y-4),Vector2(x+5,y),Vector2(x+4,y+3),Vector2(x-3,y+3),Vector2(x-4,y+1)],"292731")
		draw_line(Vector2(x-2,y-1),Vector2(x+3,y-1),Color("625651"),1)
