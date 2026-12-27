extends "res://scripts/arrival_piece.gd"
const Style=preload("res://scripts/arrival_style.gd")
# Ground depth is projected by the SAME factor as the hall floor. Height is
# separate: screen_y = ground_y * D - physical_height. No perspective taper.
const TABLE_GROUND_DEPTH=56.0
const TABLE_SLAB=6.0
const HallTable=preload("res://scripts/hall_long_table.gd")
var hall_table=false

func table_top_depth_px() -> float: return TABLE_GROUND_DEPTH*D
func table_front_height_px() -> float: return height-table_top_depth_px()

func stone(left: float,span: float,base: float,tall: float):
	Style.wall(self,Rect2(left,(base-tall)/D,span,tall/D),1.0/D)

func pixel_rect(rect: Rect2,color: Color):
	draw_rect(Rect2(rect.position/Vector2(1,D),rect.size/Vector2(1,D)),color)

func timber_top():
	var depth=table_top_depth_px()
	pixel_rect(Rect2(-width/2,-height,width,depth),Color("80614c"))
	# Authored LPC planks fill a rectangular plane. The old miniature-table
	# end caps encoded a different viewing angle; do not mix that silhouette in.
	var x=-width/2+3
	while x<width/2-3:
		# y=288..315 of the upstream large table contains a white cloth.
		# Keep the repeated grain strictly inside the bare y=248..279 wood.
		var span=minf(32,width/2-3-x)
		# Turn the atlas grain along the long axis, rather than displaying
		# floorboards upright like cabinet doors on the horizontal surface.
		var y=(-height+2)/D
		var bottom=(-height+depth-3)/D
		var corners=PackedVector2Array([Vector2(x,y),Vector2(x+span,y),Vector2(x+span,bottom),Vector2(x,bottom)])
		var uv=PackedVector2Array([Vector2(16,248),Vector2(16,248+span),Vector2(16+depth-5,248+span),Vector2(16+depth-5,248)])
		for i in range(uv.size()): uv[i]/=palace.get_size()
		draw_polygon(corners,PackedColorArray([Color("97aaa9")]),uv,palace)
		x+=span
	pixel_rect(Rect2(-width/2+3,-height+2,width-6,depth-5),Color(0.35,0.38,0.39,0.12))
	for knot in range(-int(width/2)+14,int(width/2)-22,43):
		var band=7+posmod(knot,3)*8
		pixel_rect(Rect2(knot,-height+band,14,1),Color(0.57,0.39,0.28,0.28))
		pixel_rect(Rect2(knot+6,-height+band+2,9,1),Color(0.16,0.12,0.10,0.23))
	pixel_rect(Rect2(-width/2+1,-height+depth-2,width-2,2),Color("977254"))
	pixel_rect(Rect2(-width/2,-height,2,depth),Color("9c7b5c"))
	pixel_rect(Rect2(width/2-2,-height,2,depth),Color("4b3830"))

func _draw():
	if kind=="table" and hall_table:
		HallTable.draw_furniture(self,Rect2(-width/2,-TABLE_GROUND_DEPTH,width,TABLE_GROUND_DEPTH),table_front_height_px(),false)
		return
	if kind=="table":
		var depth=table_top_depth_px()
		var elevation=table_front_height_px()
		# Four ground contacts, two at each depth; every leg is plumb and
		# the same physical height. Shorter rear legs were a projection bug.
		draw_ellipse_shadow(Vector2(0,-TABLE_GROUND_DEPTH/2+6),Vector2(width*0.49,TABLE_GROUND_DEPTH/2+6))
		for rear in [true,false]:
			var foot=-depth if rear else 0.0
			for x in [-width/2+20,width/2-31]:
				pixel_rect(Rect2(x,foot-elevation+TABLE_SLAB,11,elevation-TABLE_SLAB),Color("3e302b"))
				pixel_rect(Rect2(x+1,foot-elevation+TABLE_SLAB,5,elevation-TABLE_SLAB-1),Color("73533f"))
				pixel_rect(Rect2(x-2,foot-3,15,3),Color("4a372c"))
			pixel_rect(Rect2(-width/2+23,foot-10,width-46,4),Color("4d382e"))
		# Front apron is a vertical face, not a second horizontal tabletop.
		pixel_rect(Rect2(-width/2,-elevation,width,TABLE_SLAB),Color("50382c"))
		pixel_rect(Rect2(-width/2+2,-elevation+1,width-4,2),Color("76513b"))
		pixel_rect(Rect2(-width/2,-elevation+TABLE_SLAB-1,width,1),Color("302824"))
		timber_top()
		return
	if kind in ["building","dorm"]:
		draw_rect(Rect2(-width/2,0,width,13),Color(0.04,0.09,0.09,0.25))
		stone(-width/2,width,0,height)
		pixel_rect(Rect2(-width/2,-7,width,7),Color("485354"))
		pixel_rect(Rect2(-width/2,-height,width,8),Color("849087"))
		if kind=="building":
			for x in range(-int(width/2)+64,int(width/2)-40,144):
				art(castle,Rect2(168,86,24,42),Vector2(x,-height+56),Vector2(48,84),Color("a5b1ab"))
			pixel_rect(Rect2(-width/2,-90,width,4),Color("78847f"))
			pixel_rect(Rect2(-width/2,-84,width,3),Color("485456"))
			for x in range(-int(width/2),int(width/2),48):
				pixel_rect(Rect2(x,-height-20,minf(38,width/2-x),22),Color("737e78"))
				pixel_rect(Rect2(x,-height-20,minf(38,width/2-x),3),Color("939c8f"))
			draw_rect(Rect2(-96,-192/D,192,192/D),Color("182427"))
		else:
			# Scene-specific domestic range: masonry return, roof slope, eaves,
			# plinth and fitted opening replace the unrelated battlement strip.
			var side=PackedVector2Array([Vector2(width/2,-height),Vector2(width/2+24,-height-22),Vector2(width/2+24,-22),Vector2(width/2,0)])
			for i in range(side.size()): side[i].y/=D
			draw_colored_polygon(side,Color("454f50"))
			var roof=PackedVector2Array([Vector2(-width/2-7,-height),Vector2(width/2+8,-height),Vector2(width/2+20,-height-52),Vector2(-width/2+15,-height-52)])
			for i in range(roof.size()): roof[i].y/=D
			draw_colored_polygon(roof,Color("5c4940"))
			for row in range(5):
				var yy=-height-4-row*10
				pixel_rect(Rect2(-width/2+4,yy,width-2,2),Color("8a6b54"))
				for xx in range(-int(width/2)+12+8*(row%2),int(width/2)-5,26): pixel_rect(Rect2(xx,yy-7,1,7),Color("443d36"))
			pixel_rect(Rect2(-width/2-7,-height,width+15,7),Color("3e3c36"))
			pixel_rect(Rect2(-width/2+15,-height-54,width+5,4),Color("9a7b60"))
			if width<300:
				pixel_rect(Rect2(-width/4,-height-91,25,51),Color("626c64"))
				pixel_rect(Rect2(-width/4-3,-height-94,31,6),Color("9b9b83"))
				pixel_rect(Rect2(-width/4+3,-height-93,18,3),Color("343f3c"))
			for x in [-width*0.32,width*0.24]: art(castle,Rect2(168,86,24,42),Vector2(x,-height+48),Vector2(36,63),Color("a5b1ab"))
			pixel_rect(Rect2(-56,-108,8,108),Color("89928a"));pixel_rect(Rect2(48,-108,8,108),Color("68766f"))
			pixel_rect(Rect2(-56,-114,112,7),Color("8f998c"))
			pixel_rect(Rect2(-57,0,114,5),Color("9ba28f"))
			if open_dorm: pixel_rect(Rect2(-48,-107,96,107),Color("172124"))
			else: art(castle,Rect2(64,180,32,44),Vector2(-48,-108),Vector2(96,108),Color("a3a697"))
		return
	super._draw()
