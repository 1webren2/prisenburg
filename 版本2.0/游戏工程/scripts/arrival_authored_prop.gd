extends Node2D
const Art=preload("res://scripts/arrival_authored_art.gd")
const D=preload("res://scripts/world_projection.gd").DEPTH
var kind="bucket"
const SHEET=preload("res://assets/environment/structure_sample_v8/structure_sheet.png")
const CUTOUT=preload("res://assets/environment/structure_sample_v8/cutout.gdshader")
var specimen_art=false

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	match kind:
		"well": specimen(Rect2(1090,35,420,454),0.257,0)
		"barrels":
			specimen(Rect2(67,541,371,458),0.08,-20)
			specimen(Rect2(67,541,371,458),0.08,16)
		"leaf_planter": specimen(Rect2(565,515,385,486),0.12,0)
		"ornamental_trough":
			specimen(Rect2(565,515,385,486),0.094,-18)
			specimen(Rect2(565,515,385,486),0.094,18)

func specimen(region: Rect2,factor: float,x: float):
	specimen_art=true
	var image=Sprite2D.new();image.texture=SHEET;image.centered=false
	image.region_enabled=true;image.region_rect=region
	image.position=Vector2(x-region.size.x*factor/2,-region.size.y*factor/D)
	image.scale=Vector2(factor,factor/D)
	var cutout=ShaderMaterial.new();cutout.shader=CUTOUT;image.material=cutout
	add_child(image)

func _draw():
	if specimen_art:
		var span=51 if kind=="well" else (34 if kind in ["barrels","ornamental_trough"] else 22)
		paint_ellipse(Vector2(3,0),Vector2(span,9),Color(0.04,0.06,0.06,0.16))
		paint_ellipse(Vector2(0,-1),Vector2(span*0.75,4),Color(0.04,0.06,0.05,0.22))
		return
	if kind in ["leaf_planter","ornamental_trough"]:
		Art.planter(self,kind=="ornamental_trough");return
	draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	match kind:
		"well":
			paint_ellipse(Vector2(0,2),Vector2(54,12),Color("344b49"))
			draw_rect(Rect2(-43,-30,86,30),Color("596a65"))
			for row in range(3):
				for x in range(-40+(row%2)*9,40,19):
					draw_rect(Rect2(x,-28+row*9,16,7),Color("8b9480") if (x+row)%3 else Color("6e7d71"))
			paint_ellipse(Vector2(0,-30),Vector2(44,13),Color("aaa88c"))
			paint_ellipse(Vector2(0,-31),Vector2(31,8),Color("304744"))
			for x in [-38,34]: draw_rect(Rect2(x,-88,5,62),Color("67543d"))
			draw_rect(Rect2(-44,-91,88,7),Color("927a53"));draw_line(Vector2(0,-84),Vector2(0,-30),Color("b3a580"),2)
		"barrels":
			for x in [-22,15]:
				draw_rect(Rect2(x-14,-34,28,32),Color("80613e"))
				for k in [-9,-2,6]: draw_rect(Rect2(x+k,-32,3,28),Color("a08050"))
				for y in [-29,-9]: draw_rect(Rect2(x-15,y,30,4),Color("3d4c47"))
				paint_ellipse(Vector2(x,-34),Vector2(14,4),Color("b19a6b"))
		"bench":
			for x in [-34,29]: draw_rect(Rect2(x,-26,5,26),Color("4c4435"))
			draw_rect(Rect2(-44,-32,88,8),Color("8c7050"));draw_rect(Rect2(-43,-32,85,2),Color("b19a6e"))
		"chest":
			draw_rect(Rect2(-24,-39,48,38),Color("7e6343"))
			draw_rect(Rect2(-23,-39,46,4),Color("ad956a"))
			for x in [-18,13]: draw_rect(Rect2(x,-39,5,37),Color("3c4c49"))
			draw_rect(Rect2(-4,-26,8,10),Color("b2a379"))
		"logs":
			for y in range(3):
				for x in range(4-y):
					var at=Vector2(-32+x*19+y*8,-6-y*11)
					draw_rect(Rect2(at-Vector2(0,9),Vector2(20,10)),Color("66533a"))
					paint_ellipse(at+Vector2(2,-4),Vector2(6,5),Color("af9364"))
		"sacks":
			for x in [-9,9]:
				paint_ellipse(Vector2(x,-15),Vector2(11,14),Color("a29169"))
				draw_line(Vector2(x-5,-25),Vector2(x+5,-25),Color("5d634a"),2)
		_:
			draw_rect(Rect2(-12,-17,24,16),Color("8b7954"))
			for x in [-8,-2,5]: draw_rect(Rect2(x,-15,2,13),Color("b4a179"))
			draw_rect(Rect2(-13,-19,26,4),Color("b8aa87"));draw_rect(Rect2(-10,-19,20,2),Color("4a5845"))
	draw_set_transform(Vector2.ZERO)

func paint_ellipse(center: Vector2,radius: Vector2,color: Color):
	var points=PackedVector2Array()
	for i in range(20): points.append(center+Vector2(cos(i*TAU/20),sin(i*TAU/20))*radius)
	draw_colored_polygon(points,color)
