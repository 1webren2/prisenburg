extends Node2D

const Piece=preload("res://scripts/arrival_piece.gd")
const Haier=preload("res://scripts/opening_haier.gd")
const PAVING=preload("res://assets/environment/arrival/castlefloors_outside.png")
const D=preload("res://scripts/world_projection.gd").DEPTH
var clock=0.0
var haier: Node2D

func _ready():
	y_sort_enabled=true
	# The rear curtain has a real central opening aligned with the arch.
	for side in [-1,1]:
		var curtain=Piece.new();curtain.kind="wall";curtain.width=(660-160)/2.0;curtain.height=160
		curtain.position=Vector2(0+side*(80+curtain.width/2),-220);curtain.solid=false;add_child(curtain)

	var architecture=preload("res://scripts/formal_gate_architecture.gd").new()
	architecture.position=Vector2.ZERO;add_child(architecture)

	haier=Haier.new();haier.position=Vector2(130,90);add_child(haier)

func _draw():
	for y in range(0,137,64):
		for x in range(-85,85,64):
			var size=Vector2(minf(64,85-x),minf(64,137-y))
			draw_texture_rect_region(PAVING,Rect2(Vector2(x,y),size),Rect2(Vector2(32,32),size/2),Color("858b85"))
	var gate_top=-180/D
	draw_rect(Rect2(-75,gate_top,150,180/D),Color("252c2d"))
	for y in range(int(gate_top),0,12): draw_line(Vector2(-75,y),Vector2(75,y),Color("605748"),4)
	for x in range(-69,75,18): draw_line(Vector2(x,gate_top),Vector2(x,0),Color("333b3c"),3)
	for x in [-175,175]:
		var top=Vector2(x,-240/D)
		draw_line(top+Vector2(0,25),top-Vector2(0,24),Color("777a75"),2)
		var sway=roundf(sin(clock/0.7+x)*2)
		draw_colored_polygon(PackedVector2Array([top-Vector2(0,24),top+Vector2(31,-22+sway),top+Vector2(26,-2+sway),top]),Color("244b72"))
