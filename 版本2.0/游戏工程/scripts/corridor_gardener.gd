extends Node2D
# Upper body bends at the pelvis; legs stay planted. Arms touch foliage.
const D=preload("res://scripts/world_projection.gd").DEPTH
const TEX=preload("res://assets/characters/generic_npcs_style_v2/maid_dark_idle.png")
var watching=false
var look_facing=2
var phase=0.0
var upper: Sprite2D
var lower: Sprite2D
var pivot: Node2D
var working_frame=Rect2(128,0,64,96)

func part(region: Rect2,at: Vector2,parent: Node):
	var s=Sprite2D.new();s.texture=TEX;s.region_enabled=true;s.region_rect=region
	s.centered=false;s.scale=Vector2(1,1/D);s.position=at/Vector2(1,D);parent.add_child(s);return s

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	lower=part(Rect2(128,68,64,28),Vector2(-32,-24),self)
	pivot=Node2D.new();add_child(pivot)
	upper=part(Rect2(128,0,64,68),Vector2(-32,-68),pivot)
	advance(0,false)

func advance(delta: float,look: bool,target: Vector2=Vector2.ZERO):
	phase+=delta;watching=look;set_meta("watching",watching)
	look_facing=2
	if watching:
		# Compare in the projected ground plane. Visitors pass south of the
		# plants: face them, then follow them east rather than stare back west.
		var offset=(target-position)*Vector2(1,D)
		if absf(offset.y)>=absf(offset.x): look_facing=0 if offset.y>=0 else 1
		else: look_facing=2 if offset.x>=0 else 3
	var frame_x=look_facing*64
	lower.region_rect.position.x=frame_x;upper.region_rect.position.x=frame_x
	var a=0.0 if watching else 0.19+sin(phase*1.4)*0.025
	pivot.transform=Transform2D(Vector2(cos(a),sin(a)/D),Vector2(-sin(a)*D,cos(a)),Vector2(0,-24/D))
	queue_redraw()

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	if not watching:
		var hand=Vector2(36,-41+roundf(sin(phase*1.5)))
		# Sleeve, wrist and fingertips remain connected to the upper body.
		draw_line(Vector2(12,-44),Vector2(25,-37),Color("d7d1bd"),7)
		draw_line(Vector2(25,-37),hand,Color("e3d9c6"),5)
		draw_rect(Rect2(hand-Vector2(2,2),Vector2(5,4)),Color("d8b298"))
		# Small discarded leaf beside the basket, not water in a rain scene.
		draw_rect(Rect2(28,-2,4,2),Color("74835a"))
	draw_set_transform(Vector2.ZERO)
