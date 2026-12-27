extends StaticBody2D
# Foot-sorted, upright atlas art. The parent projects the ground only.
const D = preload("res://scripts/world_projection.gd").DEPTH
var kind = "tree"
var width = 128.0
var height = 180.0
var body_depth = 72.0
var solid = true
var variant = 0
var storeys = 3
var open_dorm = false
var faded = false
var castle = preload("res://assets/environment/arrival/castle.png")
var forest = preload("res://assets/environment/arrival/forest.png")
var house = preload("res://assets/environment/lpc/interior.png")
var palace = preload("res://assets/environment/lpc/castle.png")
var leaves = preload("res://assets/environment/arrival/treetop.png")
var trunk = preload("res://assets/environment/arrival/trunk.png")
var horse = preload("res://assets/environment/arrival/horse.png")
var carriage = preload("res://assets/environment/arrival/carriage.png")
var collider: CollisionShape2D

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if solid:
		collider = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(width,body_depth)
		collider.shape = shape
		collider.position.y = -body_depth/2
		add_child(collider)

func art(tex: Texture2D,source: Rect2,at: Vector2,size: Vector2,tint = Color.WHITE):
	draw_texture_rect_region(tex,Rect2(at.x,at.y/D,size.x,size.y/D),source,tint)

func stone(left: float,span: float,base: float,tall: float):
	preload("res://scripts/castle_masonry.gd").draw_wall(self,Rect2(left,(base-tall)/D,span,tall/D))

func _draw():
	if kind == "tree":
		draw_ellipse_shadow(Vector2.ZERO,Vector2(width*0.55,32))
		art(trunk,Rect2(0,0,64,96),Vector2(-width*0.25,-height*0.8),Vector2(width*0.5,height*0.8),Color("9b9589"))
		art(leaves,Rect2(0,0,96,96),Vector2(-width/2,-height),Vector2(width,height*0.7),Color("778774") if variant%2 else Color("83917a"))
	elif kind == "wall":
		stone(-width/2,width,0,height)
		for x in range(0,int(width),64):
			var span=minf(64,width-x)
			art(preload("res://assets/environment/castle_v1/architecture.png"),Rect2(560,660,span,88),Vector2(-width/2+x,-height-42),Vector2(span,88))
	elif kind == "tower":
		art(castle,Rect2(320,160,96,96),Vector2(-width/2,-height+64),Vector2(width,height-64),Color("cac5b8"))
		art(castle,Rect2(320,64,96,64),Vector2(-width/2,-height),Vector2(width,128),Color("cac5b8"))
		art(castle,Rect2(448,96,32,64),Vector2(-24,-height+50),Vector2(48,96))
	elif kind == "building":
		# Three stacked facade levels; the roof is not the walkable room interior.
		stone(-width/2,width,0,height)
		for level in range(storeys):
			var y = -height+level*176+56
			for x in range(-int(width/2)+64,int(width/2)-40,144):
				art(castle,Rect2(168,86,24,42),Vector2(x,y),Vector2(48,84))
			draw_line(Vector2(-width/2,(y+112)/D),Vector2(width/2,(y+112)/D),Color("777466"),6)
		for x in range(-int(width/2),int(width/2),64):
			art(castle,Rect2(224,160,32,32),Vector2(x,-height-42),Vector2(64,64))
		# An actual dark opening masks facade tiles behind the hinged doorway.
		draw_rect(Rect2(-96,-192/D,192,192/D),Color("161b21"))
	elif kind == "dorm":
		stone(-width/2,width,0,height)
		# Simple fortified service roof uses the existing wooden atlas.
		for x in range(-int(width/2),int(width/2),64):
			art(forest,Rect2(352,64,32,32),Vector2(x,-height-36),Vector2(64,72),Color("93847a"))
		for x in [-120,72]:
			art(castle,Rect2(168,86,24,42),Vector2(x,-height+48),Vector2(48,84))
		if open_dorm:
			draw_rect(Rect2(-36,-88/D,72,88/D),Color("181b1d"))
		else: art(castle,Rect2(64,180,32,44),Vector2(-32,-88),Vector2(64,88))
	elif kind == "crate":
		art(forest,Rect2(224,192,32,32),Vector2(-32,-64),Vector2(64,64),Color("b4aa90"))
	elif kind == "arch":
		# The header remains above a real, unobstructed opening.
		stone(-128,256,-192,64)
		for x in [-128,96]: stone(x,32,0,192)
	elif kind == "horse":
		art(horse,Rect2(64,85,64,85),Vector2(-64,-170),Vector2(128,170))
	elif kind == "table":
		art(palace,Rect2(88,560,48,24),Vector2(-width/2,-height),Vector2(width,height))
	elif kind == "carriage":
		draw_ellipse_shadow(Vector2.ZERO,Vector2(106,32))
		art(carriage,Rect2(Vector2.ZERO,carriage.get_size()),Vector2(-128,-carriage.get_height()),carriage.get_size())

func draw_ellipse_shadow(at: Vector2,radius: Vector2):
	var poly = PackedVector2Array()
	for i in range(20): poly.append(at+Vector2(cos(i*TAU/20)*radius.x,sin(i*TAU/20)*radius.y))
	draw_colored_polygon(poly,Color(0.08,0.12,0.10,0.24))
