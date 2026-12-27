extends Node2D

# Selected from the existing, attributed LPC atlases. Ground footprints remain
# separate from the upright artwork, as with the accepted character models.
const D=preload("res://scripts/world_projection.gd").DEPTH
const Style=preload("res://scripts/arrival_style.gd")
const PALACE=preload("res://assets/environment/lpc/castle.png")
const HOUSE=preload("res://assets/environment/lpc/interior.png")
const OUTSIDE=preload("res://assets/environment/arrival/castle.png")
const HEIRLOOMS=preload("res://assets/environment/arrival_polish_v1/heirlooms.png")
const HallMaterial=preload("res://scripts/great_hall_material.gd")
const LION=preload("res://assets/environment/great_hall/lion_tapestry.png")
var kind="barrels"
var tint=Color.WHITE

func _ready(): texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func art(texture: Texture2D,source: Rect2,size: Vector2,offset=Vector2.ZERO):
	draw_texture_rect_region(texture,Rect2(Vector2(-size.x/2,-size.y/D)+offset/Vector2(1,D),size/Vector2(1,D)),source,tint*Color("b9b5a6"))

func block(rect: Rect2,color: Color): draw_rect(Rect2(rect.position/Vector2(1,D),rect.size/Vector2(1,D)),color)

func shadow(width: float,depth=9.0):
	var points=PackedVector2Array()
	for i in range(16): points.append(Vector2(cos(i*TAU/16)*width/2,sin(i*TAU/16)*depth))
	draw_colored_polygon(points,Color(0.04,0.06,0.08,0.24))

func _draw():
	if has_meta("hall_fixture"):
		preload("res://scripts/hall_service.gd").fixture(self,kind)
		return
	if has_meta("hall_surface"):
		preload("res://scripts/hall_service.gd").setting(self,kind,get_meta("support_width")>200)
		return
	match kind:
		"leaf_planter", "ornamental_trough":
			var span=42.0 if kind=="leaf_planter" else 68.0
			shadow(span+8,7)
			block(Rect2(-span/2,-31,span,29),Color("6f6955"))
			block(Rect2(-span/2+3,-27,6,23),Color("a19778"))
			block(Rect2(span/2-6,-27,6,26),Color("4d584b"))
			block(Rect2(-span/2-2,-33,span+4,5),Color("b1a485"))
			block(Rect2(-span/2+2,-33,span-4,2),Color("343e2e"))
			if kind=="leaf_planter":
				block(Rect2(-2,-65,3,34),Color("655b3b"))
				art(PALACE,Rect2(224,544,32,32),Vector2(38,38),Vector2(0,-40))
			else:
				for x in [-19,15]:
					art(PALACE,Rect2(162,586,28,18),Vector2(32,28),Vector2(x,-28))
		"bucket", "clippings":
			shadow(27,5)
			block(Rect2(-12,-17,24,15),Color("796649"))
			for x in [-10,-4,3,9]: block(Rect2(x,-14,2,12),Color("9f8760"))
			block(Rect2(-13,-19,26,4),Color("b1a384"))
			block(Rect2(-10,-18,20,2),Color("404c45"))
			if kind=="bucket":
				draw_arc(Vector2(0,-17)/Vector2(1,D),11,PI,TAU,12,Color("767f75"),1)
			else:
				for x in [-7,0,7]: block(Rect2(x,-20,5,3),Color("536e43"))
		"armour":
			block(Rect2(-18,-90,36,90),Color("544035"));block(Rect2(-16,-88,32,86),Color("2f2e2e"))
			art(HEIRLOOMS,Rect2(16,9,23,84),Vector2(23,84),Vector2(0,-3))
		"sword":
			block(Rect2(-10,-90,20,90),Color("544035"));block(Rect2(-8,-88,16,86),Color("2f2e2e"))
			art(HEIRLOOMS,Rect2(39,9,9,84),Vector2(9,84),Vector2(0,-3))
		"banner": art(OUTSIDE,Rect2(416,96,32,64),Vector2(40,80))
		"window": art(OUTSIDE,Rect2(168,86,24,42),Vector2(40,70))
		"tapestry":
			block(Rect2(-33,-105,68,101),Color(0.025,0.026,0.026,0.59))
			draw_texture_rect(LION,Rect2(-34,-110/D,68,102/D),false,Color("c9bba4"))
			HallMaterial.cover(self,Rect2(-42,-113/D,84,4/D),HallMaterial.OAK,Vector2(90,20),Color("b4a488"))
			for x in [-42,39]: block(Rect2(x,-114,3,6),Color("b39a61"))
			for x in range(-31,34,3): block(Rect2(x,-8,1,3+posmod(x,4)),Color("9b8156"))
		"column":
			shadow(40,7)
			art(PALACE,Rect2(224,96,32,96),Vector2(32,96))
		"chair": shadow(38);art(PALACE,Rect2(224,432,32,48),Vector2(42,63))
		"child_chair":
			# Empty counterpart to the new seated sprite's simple oak chair.
			shadow(34,6)
			for x in [-16,11]:
				draw_rect(Rect2(x,-43/D,5,42/D),Color("4c3a2d"))
				draw_rect(Rect2(x-1,-45/D,7,5/D),Color("76543d"))
				draw_rect(Rect2(x,-44/D,4,2/D),Color("9a7757"))
			for x in [-8,-1,6]: draw_rect(Rect2(x,-38/D,3,23/D),Color("614632"))
			draw_rect(Rect2(-16,-18/D,32,6/D),Color("5e4430"))
			draw_rect(Rect2(-15,-18/D,30,2/D),Color("987653"))
			for x in [-14,10]: draw_rect(Rect2(x,-12/D,4,12/D),Color("614632"))
		"bench":
			shadow(94)
			for x in [-36,28]:
				block(Rect2(x,-20,7,20),Style.WOOD_DARK)
				block(Rect2(x+1,-19,3,18),Color("78543d"))
			block(Rect2(-44,-23,88,4),Color("43332c"))
			# Same LPC wood bevel as the table, cropped into a narrow bench.
			art(PALACE,Rect2(88,560,12,10),Vector2(24,10),Vector2(-32,-23))
			art(PALACE,Rect2(100,560,24,10),Vector2(40,10),Vector2(0,-23))
			art(PALACE,Rect2(124,560,12,10),Vector2(24,10),Vector2(32,-23))
			block(Rect2(-35,-8,70,4),Color("49382f"))
		"barrels": shadow(82,12);art(HOUSE,Rect2(32,272,64,36),Vector2(82,46))
		"chest": shadow(52);art(HOUSE,Rect2(96,272,32,32),Vector2(48,48))
		"sacks": shadow(44);art(HOUSE,Rect2(192,192,32,32),Vector2(40,40))
		"jugs": art(HOUSE,Rect2(320,64,32,32),Vector2(30,30))
		"fireplace":
			shadow(118,8)
			HallMaterial.cover(self,Rect2(-56,-86/D,112,86/D),HallMaterial.ASHLAR,Vector2(112,200),Color("b1a492"))
			var opening:=PackedVector2Array([Vector2(-39,-8/D),Vector2(-39,-36/D),Vector2(-28,-49/D),Vector2(-13,-58/D),Vector2(0,-63/D),Vector2(13,-58/D),Vector2(28,-49/D),Vector2(39,-36/D),Vector2(39,-8/D)])
			draw_colored_polygon(opening,Color("20191a"))
			draw_polyline(opening,Color("b1a28a"),3)
			HallMaterial.cover(self,Rect2(-62,-8/D,124,7/D),HallMaterial.SANDSTONE,Vector2(124,25),Color("bfb4a0"))
			HallMaterial.cover(self,Rect2(-60,-88/D,120,7/D),HallMaterial.SANDSTONE,Vector2(120,25),Color("a69a84"))
			for x in [-19,6]:
				draw_line(Vector2(x,-12/D),Vector2(x+24,-16/D),Color("59372b"),5)
				draw_line(Vector2(x,-13/D),Vector2(x+20,-17/D),Color("b65f37"),1.5)
			HallMaterial.pool(self,Vector2(0,-16/D),Vector2(36,36/D),Color(1.0,0.52,0.22,0.42))
		"sideboard": shadow(64);art(HOUSE,Rect2(0,192,32,64),Vector2(48,96))
		"laundry_tub":
			shadow(52,14)
			block(Rect2(-21,-33,42,30),Color("67503c"))
			for x in range(-18,20,7):block(Rect2(x,-30,3,24),Color("94724f"))
			for y in [-23,-10]:block(Rect2(-21,y,42,3),Color("45483f"))
			draw_set_transform(Vector2(0,-34/D),0,Vector2(1,0.53/D))
			draw_circle(Vector2.ZERO,24,Color("4a4136"))
			draw_circle(Vector2(0,-1),22,Color("a59577"))
			draw_circle(Vector2(0,-1),18,Color("586e68"))
			draw_colored_polygon(PackedVector2Array([Vector2(-15,-3),Vector2(-6,-12),Vector2(5,-11),Vector2(11,-2),Vector2(4,5),Vector2(-12,3)]),Color("bfc2aa"))
			draw_line(Vector2(-9,-3),Vector2(3,-6),Color("e1dac0"),2)
			draw_line(Vector2(-10,9),Vector2(8,10),Color("98a99a"),1)
		"flowers":
			shadow(28,5)
			block(Rect2(-10,-16,20,14),Color("815b40"))
			block(Rect2(-8,-14,5,11),Color("a77b54"))
			block(Rect2(6,-14,3,12),Color("574839"))
			block(Rect2(-8,-3,16,3),Color("594639"))
			block(Rect2(-12,-19,24,5),Color("b08a60"))
			block(Rect2(-10,-19,20,2),Color("363e2d"))
			art(PALACE,Rect2(162,586,28,18),Vector2(28,18),Vector2(0,-17))
		"watering_can":
			block(Rect2(-6,-13,12,12),Color("78817a"))
			block(Rect2(-4,-12,3,9),Color("a4aaa0"))
			block(Rect2(6,-10,10,3),Color("626e68"))
			draw_arc(Vector2(-7,-9)/Vector2(1,D),6,PI/2,PI*1.5,8,Color("8f998b"),2)
		"candle":
			shadow(12,3)
			draw_rect(Rect2(-7,-4/D,14,4/D),Color("b29758"))
			draw_rect(Rect2(-2,-22/D,4,20/D),Color("a28447"))
			draw_rect(Rect2(-7,-24/D,14,3/D),Color("d1b879"))
			draw_rect(Rect2(-3,-34/D,6,11/D),Color("e6d6a9"))
			draw_rect(Rect2(-2,-39/D,4,6/D),Color("d89d55"))
			draw_rect(Rect2(-1,-38/D,2,4/D),Color("fff0bc"))
		"tableware":
			# Low relief rather than oversized inventory icons on the tabletop.
			for x in [-25,25]:
				draw_rect(Rect2(x-6,-8/D,12,6/D),Color("55565b"))
				draw_rect(Rect2(x-5,-9/D,10,4/D),Color("9da89e"))
				draw_rect(Rect2(x-3,-8/D,6,2/D),Color("c5c6ac"))
			art(HOUSE,Rect2(320,64,32,32),Vector2(22,22),Vector2(0,-5))
		"logs":
			shadow(84,12)
			for y in range(3):
				for x in range(4):
					var at=Vector2(-36+x*20,-6-y*12)/Vector2(1,D)
					draw_rect(Rect2(at,Vector2(18,11/D)),Color("49382b"))
					draw_rect(Rect2(at+Vector2(2,1/D),Vector2(12,8/D)),Color("806344"))
					draw_rect(Rect2(at+Vector2(1,3/D),Vector2(14,4/D)),Color("9b7950"))
					draw_rect(Rect2(at+Vector2(4,3/D),Vector2(8,2/D)),Color("b09568"))
					draw_rect(Rect2(at+Vector2(7,2/D),Vector2(1,5/D)),Color("6f573d"))
			for x in [-43,42]: draw_rect(Rect2(x,-43/D,4,46/D),Color("4a3e31"))
		"well":
			shadow(100,20)
			# Existing Evert/Xenodora LPC masonry has a readable elliptical rim,
			# inner wall and rounded front; retain that authored volume.
			art(OUTSIDE,Rect2(320,0,96,64),Vector2(96,64),Vector2(0,4))
			for x in [-40,36]: draw_rect(Rect2(x,-82/D,5,69/D),Color("554330"))
			draw_rect(Rect2(-48,-85/D,96,7/D),Color("796044"))
			draw_line(Vector2(0,-79/D),Vector2(0,-25/D),Color("b5a078"),2)
			draw_rect(Rect2(23,-18/D,15,14/D),Color("8a7049"))
			for y in [-15,-6]: draw_line(Vector2(23,y/D),Vector2(38,y/D),Color("454c4e"),2)
