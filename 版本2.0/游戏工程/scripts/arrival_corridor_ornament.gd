extends Node2D
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const D=Gallery.D
var kind="gallery_urn"

func _draw():
	# Hand-made stone container, fitted to this gallery's sill and masonry palette.
	# The upper foliage meets the gardener's right hand; no floating flower sprite.
	for layer in range(2):
		contact_shadow(Vector2(4,-2),Vector2(29+layer*3,8+layer*2),Color(0.08,0.14,0.09,0.10))
	Gallery.stone_face(self,[Vector2(-22,-28/D),Vector2(23,-28/D),Vector2(17,-5/D),Vector2(-16,-5/D)],Color("c7bfa3"))
	Gallery.poly(self,[Vector2(-21,-27/D),Vector2(-12,-25/D),Vector2(-9,-6/D),Vector2(-16,-6/D)],Color("a49b7b"))
	Gallery.poly(self,[Vector2(15,-27/D),Vector2(23,-28/D),Vector2(17,-5/D),Vector2(12,-5/D)],Color("525f4e"))
	Gallery.box(self,-19,-6/D,38,5/D,"9b9374")
	Gallery.box(self,-24,-30/D,49,6/D,"b0a585")
	Gallery.box(self,-20,-30/D,40,3/D,"3d4d3c")
	for x in [-10,0,10]:
		Gallery.box(self,x,-23/D,2,13/D,"6c715b")
	Gallery.foliage(self,Vector2(0,-43/D),29,int(position.x),true)
	Gallery.foliage(self,Vector2(-15,-35/D),15,7)
	Gallery.foliage(self,Vector2(17,-34/D),14,19)

func contact_shadow(at: Vector2,r: Vector2,color: Color):
	var points=[]
	for i in range(20): points.append(at+Vector2(cos(i*TAU/20)*r.x,sin(i*TAU/20)*r.y))
	draw_colored_polygon(PackedVector2Array(points),color)
