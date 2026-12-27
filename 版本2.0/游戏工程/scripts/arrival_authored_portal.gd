extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
var width=140.0
var HEIGHT=174.0
var open_fraction=0.0
var show_interior=false
var draw_backdrop=true

func set_open(value: bool,_animated=false): open_fraction=1.0 if value else 0.0;queue_redraw()

func opening() -> PackedVector2Array:
	var r=width/2;var spring=HEIGHT-r
	var points=PackedVector2Array([Vector2(-r,0),Vector2(-r,-spring/D)])
	for i in range(17):
		var a=PI+PI*i/16
		points.append(Vector2(cos(a)*r,(-spring+sin(a)*r)/D))
	points.append(Vector2(r,0));return points

func project(x: float,z: float,side: int) -> Vector2:
	var hinge=-width/2 if side==0 else width/2
	var angle=open_fraction*1.22
	return Vector2(hinge+(x-hinge)*cos(angle),-absf(x-hinge)*sin(angle)*0.5-z/D)

func clipped(points: PackedVector2Array) -> Array[PackedVector2Array]: return Geometry2D.intersect_polygons(points,opening())

func interior_quad(rect: Rect2,color: Color):
	var points=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	for face in clipped(points): draw_colored_polygon(face,color)

func draw_interior():
	if not show_interior:
		draw_colored_polygon(opening(),Color("1e2d31"));return
	# A shallow glimpse of the hall: raised wooden panelling and continued
	# stone floor. No garden or uniform void stands in for the room behind it.
	draw_colored_polygon(opening(),Color("777364"))
	for x in range(-int(width/2),int(width/2),28):
		interior_quad(Rect2(x,-110/D,26,60/D),Color("5b4c3c"))
		interior_quad(Rect2(x+3,-106/D,20,52/D),Color("6e5c47"))
	interior_quad(Rect2(-width/2,-50/D,width,50/D),Color("8d8875"))
	for y in [-40.0,-20.0]:
		interior_quad(Rect2(-width/2,y/D,width,2),Color("676e5f"))
	for x in [-34.0,16.0]:
		interior_quad(Rect2(x,-40/D,2,40/D),Color("737864"))
	interior_quad(Rect2(-width/2,-HEIGHT/D,9,HEIGHT/D),Color("4b574c"))
	interior_quad(Rect2(width/2-9,-HEIGHT/D,9,HEIGHT/D),Color("5c6353"))

func _draw():
	var r=width/2;var spring=HEIGHT-r
	if draw_backdrop: draw_interior()
	for side in range(2):
		var start=-r if side==0 else 0.0
		for i in range(9):
			var a=start+i*r/9;var b=a+r/9-1
			var za=spring+sqrt(maxf(0,r*r-a*a));var zb=spring+sqrt(maxf(0,r*r-b*b))
			var shape=PackedVector2Array([project(a,0,side),project(b,0,side),project(b,zb,side),project(a,za,side)])
			for face in clipped(shape): draw_colored_polygon(face,Color("72553d") if i%3==0 else Color("5c4435"))
		for z in [32.0,87.0]:
			var band=PackedVector2Array([project(start+3,z,side),project(start+r-3,z,side),project(start+r-3,z+5,side),project(start+3,z+5,side)])
			for face in clipped(band): draw_colored_polygon(face,Color("343e3b"))
	# Jamb and voussoirs are OUTSIDE the identical arch used for clipping.
	for x in [-r-11,r]:
		draw_rect(Rect2(x,-spring/D,11,spring/D),Color("a3a28b"))
		for y in range(0,int(spring),19): draw_line(Vector2(x,-y/D),Vector2(x+11,-y/D),Color("65776f"),1)
	for i in range(16):
		var a=PI+i*PI/16;var b=a+PI/16-0.015
		var quad=PackedVector2Array([Vector2(cos(a)*r,(-spring+sin(a)*r)/D),Vector2(cos(b)*r,(-spring+sin(b)*r)/D),Vector2(cos(b)*(r+12),(-spring+sin(b)*(r+12))/D),Vector2(cos(a)*(r+12),(-spring+sin(a)*(r+12))/D)])
		draw_colored_polygon(quad,Color("ada88e") if i%3 else Color("8c9682"))
	draw_rect(Rect2(-r-12,0,width+24,5/D),Color("9fa78e"))
