extends Node2D

# Circular eight-panel dome, projected and snapped to the native pixel grid.
const D=preload("res://scripts/world_projection.gd").DEPTH
const CANOPY_WIDTH=64
const CROWN=Vector2(-9,-108)
const GRIP=Vector2(-9,-32)
const SHAFT_END=GRIP+Vector2(0,-3)
var canopy_width_scale=1.0
var canopy_depth_scale=1.0
var canopy_shift=Vector2.ZERO
var draw_shaft=true
var draw_canopy=true

func p(point: Vector2) -> Vector2: return Vector2(point.x,point.y/D)
func canopy(point: Vector2) -> Vector2:
	return p(Vector2(CROWN.x+(point.x-CROWN.x)*canopy_width_scale,CROWN.y+(point.y-CROWN.y)*canopy_depth_scale)+canopy_shift)

func surface(radius: float,angle: float) -> Vector2:
	var span=CANOPY_WIDTH*0.5*canopy_width_scale
	var at=Vector2(CROWN.x+cos(angle)*span*radius,CROWN.y+20*radius*radius+sin(angle)*span*0.5*canopy_depth_scale*radius)
	return p((at+canopy_shift).round())

func _ready(): texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
func _draw():
	if draw_shaft:
		draw_line(canopy(CROWN),p(SHAFT_END),Color("8f7854"),1,false)
		var runner=Vector2(GRIP.x,CROWN.y+42+canopy_shift.y)
		draw_rect(Rect2(p(runner),Vector2(2,3/D)),Color("756044"))
	if not draw_canopy: return
	# Dark fabric lip underneath the near half gives the rim thickness.
	var lip=PackedVector2Array()
	for i in range(25): lip.append(surface(1,i*PI/24))
	for i in range(24,-1,-1): lip.append(surface(1,i*PI/24)+Vector2(0,2/D))
	# Snapped arc points may share x coordinates. A single thin strip can
	# then self-intersect; draw only nondegenerate adjacent rim quads.
	for i in range(24):
		var a=surface(1,i*PI/24)
		var b=surface(1,(i+1)*PI/24)
		if absf(a.x-b.x)<0.01: continue
		draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(0,2/D),a+Vector2(0,2/D)]),Color("202936"))
	var shades=["4b505d","454b58","3d4451","373e4a","404753","4b525e","565c67","565b66"]
	var triangles=[]
	for sector in range(8):
		for ring in range(4):
			var r0=ring/4.0;var r1=(ring+1)/4.0
			for sub in range(3):
				var a=(sector+sub/3.0)*TAU/8
				var b=(sector+(sub+1)/3.0)*TAU/8
				var v=[surface(r0,a),surface(r1,a),surface(r1,b),surface(r0,b)]
				var depth=sin((a+b)/2)*(r0+r1)/2
				for indices in [[0,1,2],[0,2,3]]:
					var points=PackedVector2Array([v[indices[0]],v[indices[1]],v[indices[2]]])
					if (points[1]-points[0]).cross(points[2]-points[0])>0:
						triangles.append({"points":points,"depth":depth,"shade":Color(shades[sector]).lightened(0.08*(1-r1))})
	triangles.sort_custom(func(a,b): return a.depth<b.depth)
	for triangle in triangles: draw_colored_polygon(triangle.points,triangle.shade)
	for sector in range(8):
		var line=PackedVector2Array()
		for step in range(6): line.append(surface(step/5.0,sector*TAU/8))
		draw_polyline(line,Color("707581"),1,false)
	var rim=PackedVector2Array()
	for i in range(49): rim.append(surface(1,i*TAU/48))
	draw_polyline(rim,Color("252d38"),1,false)
	draw_rect(Rect2(canopy(CROWN)+Vector2(-1,-3/D),Vector2(2,4/D)),Color("958269"))
