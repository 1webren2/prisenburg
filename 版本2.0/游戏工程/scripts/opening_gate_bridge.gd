extends Node2D

const D=preload("res://scripts/world_projection.gd").DEPTH
const SPAN=240.0
var fraction=0.0
var lowering=false
var clock=0.0
const LOWER_SECONDS=2.8

func lower(): lowering=true

func advance(delta: float):
	if lowering:
		clock=minf(LOWER_SECONDS,clock+delta)
		fraction=smoothstep(0,1,clock/LOWER_SECONDS)
		if clock>=LOWER_SECONDS: lowering=false
	queue_redraw()

func _draw():
	var angle=(1-fraction)*PI/2
	var end=SPAN*cos(angle)-200*sin(angle)/D
	var points=PackedVector2Array([Vector2(-72,0),Vector2(72,0),Vector2(72,end),Vector2(-72,end)])
	# Rectangular planked leaf, not the atlas's arched door cutout.
	draw_colored_polygon(points,Color("65503a"))
	for i in range(12):
		var a=lerpf(0,end,float(i)/12)
		var b=lerpf(0,end,float(i+1)/12)
		var plank=PackedVector2Array([Vector2(-69,a),Vector2(69,a),Vector2(69,b),Vector2(-69,b)])
		draw_colored_polygon(plank,Color("806348") if i%3 else Color("725940"))
		draw_line(Vector2(-69,b),Vector2(69,b),Color("453e32"),1,false)
	for t in [0.12,0.5,0.88]:
		var at=end*t
		draw_line(Vector2(-69,at),Vector2(69,at),Color("494d49"),3,false)
	for edge in [-72,72]: draw_line(Vector2(edge,0),Vector2(edge,end),Color("3c3d34"),3,false)
	for x in [-66,66]:
		draw_line(Vector2(x,-148/D),Vector2(x,end),Color("969084"),2,false)
