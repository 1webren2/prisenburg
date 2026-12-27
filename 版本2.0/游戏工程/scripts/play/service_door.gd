extends "res://scripts/arrival_authored_portal.gd"

const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
var toward_garden=false

func opening() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-width/2,0),Vector2(-width/2,-HEIGHT/D),Vector2(width/2,-HEIGHT/D),Vector2(width/2,0)])

func _draw():
	var half=width/2
	var top=-HEIGHT/D
	# Deep reveal, weathered inner jamb and a flush threshold.
	Gallery.dressed(self,Rect2(-half-12,top-9,width+24,-top+14),Color("9c9d8c"))
	draw_rect(Rect2(-half,top,width,-top),Color("302e28"))
	draw_rect(Rect2(-half+8,top+18,width-16,-top-19),Color("6f784f") if toward_garden else Color("544b3e"))
	Gallery.material(self,Rect2(-half+8,-54,width-16,54),1,Vector2(186,160),Color("aca28d"))
	draw_rect(Rect2(-half,top,8,-top),Color("504c40"))
	draw_rect(Rect2(half-8,top,8,-top),Color("827763"))
	var leaf=width-16
	var swing=leaf*cos(open_fraction*1.34)
	var slope=sin(open_fraction*1.34)*23
	for i in range(7):
		var left=-half+8+i*swing/7
		var y=-i*slope/7
		var step=swing/7
		Gallery.poly(self,[Vector2(left,top+18+y),Vector2(left+step,top+18+y-slope/7),Vector2(left+step,y-slope/7),Vector2(left,y)],Color("67503c").lightened((i%3)*0.07))
		draw_line(Vector2(left,top+18+y),Vector2(left,y),Color("413329"),1)
	for y in [top+52,-37]:
		draw_line(Vector2(-half+9,y),Vector2(-half+8+swing,y-slope),Color("383932"),5)
	draw_circle(Vector2(-half+6+swing*0.82,-67-slope*0.82),3,Color("bd9671"))
	Gallery.dressed(self,Rect2(-half-8,-2,width+16,10),Color("bdb19a"))
