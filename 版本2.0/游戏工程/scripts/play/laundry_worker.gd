extends Node2D

const D=preload("res://scripts/world_projection.gd").DEPTH
const SCALE=0.95
const BLUE=preload("res://assets/characters/generic_npcs_style_v2/maid_blue_idle.png")
const DARK=preload("res://assets/characters/generic_npcs_style_v2/maid_dark_idle.png")
var wringing=false
var clock=0.0
var lean: Node2D
var hands: Node2D

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	# Keep the skirt and feet rooted, with the torso pivoting at the waist.
	var frame_x=192 if wringing else 128
	var atlas=DARK if wringing else BLUE
	var body=Vector2(SCALE,SCALE/D)
	part(atlas,Rect2(frame_x,64,64,32),Vector2(-32,-28)*body,self)
	lean=Node2D.new()
	lean.position=Vector2(0,-28/D)*SCALE
	add_child(lean)
	part(atlas,Rect2(frame_x,0,64,64),Vector2(-32,-64)*body,lean)
	hands=Node2D.new()
	hands.z_index=1
	hands.draw.connect(draw_work.bind(hands))
	add_child(hands)
	advance(0.0)

func part(atlas: Texture2D,frame: Rect2,at: Vector2,parent: Node2D) -> Sprite2D:
	var sprite=Sprite2D.new()
	sprite.texture=atlas
	sprite.region_enabled=true
	sprite.region_rect=frame
	sprite.centered=false
	sprite.position=at
	sprite.scale=Vector2(SCALE,SCALE/D)
	parent.add_child(sprite)
	return sprite

func advance(delta: float):
	clock=fmod(clock+delta,24.0)
	var direction=-1.0 if wringing else 1.0
	var bend=direction*(0.17+sin(clock*TAU/2.4)*0.055)
	lean.transform=Transform2D(Vector2(cos(bend),sin(bend)/D),Vector2(-sin(bend)*D,cos(bend)),lean.position)
	hands.queue_redraw()

func draw_work(canvas: Node2D):
	var direction=-1.0 if wringing else 1.0
	var lift=(1.0-cos(clock*TAU/2.4))/2.0
	var reach=Vector2(roundf(26.0+sin(clock*TAU/0.8)*3.0),-30.0)
	if wringing:reach=Vector2(25,-32-roundf(lift*9.0))
	var shoulder=lean.transform*Vector2(4*direction,-20/D)
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2(direction,1.0/D))
	shoulder*=Vector2(direction,D)
	var elbow=Vector2(13,roundf((shoulder.y+reach.y)/2)+5)
	# Paint the cloth behind the fingers and the cuffs over the bent sleeve.
	var hem=reach+Vector2(5,8)
	canvas.draw_colored_polygon(PackedVector2Array([reach+Vector2(-3,-2),reach+Vector2(4,-1),hem,hem+Vector2(-8,2)]),Color("b9b9a4"))
	canvas.draw_line(reach+Vector2(1,1),hem+Vector2(-2,0),Color("777c72"),2)
	canvas.draw_polyline(PackedVector2Array([shoulder,elbow,reach]),Color("493b31"),7)
	canvas.draw_polyline(PackedVector2Array([shoulder,elbow,reach-Vector2(3,0)]),Color("c4b9a7"),5)
	canvas.draw_line(elbow+Vector2(-1,-1),reach-Vector2(4,2),Color("ded1b8"),1)
	canvas.draw_line(reach-Vector2(3,0),reach+Vector2(3,1),Color("cf9c80"),4)
	if wringing and lift>0.36:
		for i in range(2):
			var drop=hem+Vector2(i*4,3+fmod(clock*33.0+i*6,10.0))
			canvas.draw_line(drop,drop+Vector2(0,2),Color("b8c6b7"),1)
