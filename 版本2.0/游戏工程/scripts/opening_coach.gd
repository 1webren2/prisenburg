extends Node2D

const D = preload("res://scripts/world_projection.gd").DEPTH
const CART = preload("res://assets/environment/arrival/carriage.png")
const HORSE = preload("res://assets/environment/arrival/horse.png")
var travelled = 0.0
var pace = 0.0
var phase = 0.0
var hoof_rows=[]
var cart_ground=0.0

func _ready():
	var pixels=HORSE.get_image()
	cart_ground=-119.0+(CART.get_image().get_used_rect().end.y-1)*0.8
	for frame in range(3): hoof_rows.append(pixels.get_region(Rect2i(frame*64,85,64,85)).get_used_rect().end.y-1)

func rig_geometry() -> Dictionary:
	var frame=[0,1,2,1][int(phase*4)%4] if pace>1 else 1
	var bounce=roundf(sin(phase*TAU*2)) if pace>1 else 0.0
	# Both axles and the lowest visible hoof share one projected ground line.
	var cart_sole=cart_ground
	var horse_at=Vector2(101,cart_sole-hoof_rows[frame]*1.5)
	return {"frame":frame,"bounce":bounce,"ground":cart_sole,"horse_at":horse_at,
		"far_shaft":Vector2(-102+248*0.8,-119+89*0.8+bounce),
		"near_shaft":Vector2(-102+248*0.8,-119+106*0.8+bounce),
		"far_collar":horse_at+Vector2(45,48)*1.5,
		"near_collar":horse_at+Vector2(45,60)*1.5}

func advance(distance: float,delta: float):
	travelled+=distance
	pace=distance/maxf(delta,0.001)
	phase=fmod(travelled/42.0,1.0)
	queue_redraw()

func ellipse(at: Vector2,radius: Vector2,color: Color):
	var points=PackedVector2Array()
	for i in range(20): points.append(at+Vector2(cos(i*TAU/20)*radius.x,sin(i*TAU/20)*radius.y))
	draw_colored_polygon(points,color)

func _draw():
	if hoof_rows.is_empty(): return
	var rig=rig_geometry()
	var bounce=rig.bounce
	# Ground is compressed by the parent; upright art is compensated once.
	ellipse(Vector2(-5,-5),Vector2(106,19),Color(0.04,0.06,0.08,0.25))
	ellipse(Vector2(149,rig.ground),Vector2(45,12),Color(0.04,0.06,0.08,0.22))
	var cart_at=Vector2(-102,(-119+bounce)/D)
	draw_texture_rect(CART,Rect2(cart_at,Vector2(204.8,119.2/D)),false,Color("c5c4bd"))
	# Dark hubs cover old spokes, leaving the original outer wooden rims.
	for cx in [-64.5,18.8]:
		var hub=Vector2(cx,(-22.2+bounce)/D)
		var radius=Vector2(13,12.5/D)
		ellipse(hub,radius,Color("352e27"))
		for spoke in range(8):
			var angle=travelled/17.0+spoke*TAU/8
			var end=(hub+Vector2(cos(angle)*radius.x,sin(angle)*radius.y)).round()
			draw_line(hub.round(),end,Color("80705a"),1.4,false)
		ellipse(hub,Vector2(3,3/D),Color("a08a62"))
	# Far trace goes behind the barrel; near trace follows the visible flank.
	draw_line(project(rig.far_shaft),project(rig.far_collar),Color("574b37"),2)
	draw_texture_rect_region(HORSE,Rect2(project(rig.horse_at),Vector2(96,127.5/D)),Rect2(rig.frame*64,85,64,85),Color("c2c5bf"))
	draw_line(project(rig.near_shaft),project(rig.near_collar),Color("806b4b"),2)
	draw_line(project(rig.far_collar),project(rig.near_collar),Color("493c2d"),2)

func project(point: Vector2) -> Vector2: return Vector2(point.x,point.y/D)
