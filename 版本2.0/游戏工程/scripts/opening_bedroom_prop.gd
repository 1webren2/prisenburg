extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const HOUSE=preload("res://assets/environment/lpc/interior.png")
const BED_WIDTH=100.0
const BED_DEPTH=210.0
const MATTRESS_HEIGHT=24.0
var kind="luggage"

func block(r: Rect2,color: String):
	draw_rect(Rect2(r.position/Vector2(1,D),r.size/Vector2(1,D)),Color(color))

func art(source: Rect2,r: Rect2):
	draw_texture_rect_region(HOUSE,Rect2(r.position/Vector2(1,D),r.size/Vector2(1,D)),source,Color("c9c3af"))

func _draw():
	match kind:
		"bed":
			draw_bed()
		"bed_head":
			draw_headboard()
		"seat_contact":
			var points=PackedVector2Array()
			for i in range(20): points.append(Vector2(cos(i*TAU/20)*10,sin(i*TAU/20)*3))
			draw_colored_polygon(points,Color(0.08,0.07,0.05,0.18))
		"cabinet_hand":
			block(Rect2(-11,-50,4,6),"263543")
			block(Rect2(-14,-52,4,4),"25252a")
		"luggage":
			block(Rect2(-15,-17,30,16),"745039")
			block(Rect2(-13,-19,25,13),"b08b60")
			block(Rect2(-12,-18,23,3),"c7a477")
			for x in [-8,6]: block(Rect2(x,-19,3,18),"564331")
			block(Rect2(-4,-23,9,5),"5b4833")
		"clothes":
			# Two folded costumes, not a costume change: navy teacher garment
			# beneath an ivory-and-dark servant set.
			block(Rect2(-16,-12,32,10),"293d51")
			block(Rect2(-14,-12,28,3),"52677d")
			block(Rect2(-13,-18,27,8),"d7d0b9")
			block(Rect2(-12,-17,25,2),"f0e5cb")
			block(Rect2(-4,-18,5,8),"444446")
			block(Rect2(-15,-4,29,2),"a48a58")

func ground_box(x: float,y: float,w: float,depth: float,height: float,color: String):
	draw_rect(Rect2(x,y-height/D,w,depth),Color(color))

func draw_bed():
	# One complete frame and mattress. Top surfaces are in ground coordinates;
	# posts, the apron and mattress side are upright physical heights.
	# Side rails connect both pairs of posts along the whole bed length.
	ground_box(-50,-BED_DEPTH,8,BED_DEPTH,20,"715035")
	ground_box(42,-BED_DEPTH,8,BED_DEPTH,20,"563e2d")
	ground_box(-46,-BED_DEPTH,92,BED_DEPTH,MATTRESS_HEIGHT,"d0c4a7")
	block(Rect2(-46,-MATTRESS_HEIGHT,92,11),"a49375")
	block(Rect2(-44,-MATTRESS_HEIGHT+1,88,2),"e0d1b1")
	# A whole blue-grey cover, a folded lip and a fitted linen pillow.
	ground_box(-43,-154,86,150,MATTRESS_HEIGHT+1,"687b81")
	ground_box(-43,-154,86,7,MATTRESS_HEIGHT+2,"a6b3b0")
	ground_box(-41,-143,82,133,MATTRESS_HEIGHT+1,"829392")
	for i in range(6):
		ground_box(-34+i*13,-136+(i%2)*15,2,96-(i%3)*10,MATTRESS_HEIGHT+1,"768785")
	ground_box(-35,-201,70,38,MATTRESS_HEIGHT+2,"e7ddc3")
	ground_box(-32,-198,64,29,MATTRESS_HEIGHT+3,"f2e8d0")
	ground_box(-29,-172,58,4,MATTRESS_HEIGHT+2,"c8bda3")
	# Front rail and feet are complete and never hidden by a mismatched crop.
	block(Rect2(-50,-19,100,9),"725236")
	block(Rect2(-48,-19,96,3),"a78655")
	for x in [-50,42]:
		block(Rect2(x,-39,8,39),"65472f")
		block(Rect2(x+1,-38,3,37),"b18a59")
		block(Rect2(x-1,-40,10,4),"bc9865")

func draw_headboard():
	# Separate sorting anchor at the rear feet: someone north of the bed is
	# correctly hidden by the headboard, while seated people remain in front.
	for x in [-50,42]:
		block(Rect2(x,-66,8,66),"684b33")
		block(Rect2(x+1,-65,3,64),"a48155")
	block(Rect2(-50,-60,100,31),"805b3c")
	block(Rect2(-48,-60,96,4),"b29260")
	for x in range(-42,45,17): block(Rect2(x,-54,2,23),"63442e")

