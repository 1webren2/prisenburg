extends RefCounted
# Roof-cutaway reception gallery, authored geometry rather than atlas buildings.
# All heights are physical screen pixels; positions/depth use the opening plane.
const D=preload("res://scripts/world_projection.gd").DEPTH
const FLOOR=Rect2(-128,570,2512,830)
const END_WALL=Rect2(1780,570,604,205)
# The arcade faces an enclosed garden; the hall is a separate building wing
# occupying the ground BEHIND its door. These ground footprints never overlap.
const GARDEN=Rect2(-600,-1800,2358,2370)
const HALL_VOLUME=Rect2(1758,-1800,1400,2370)
const FRONT_Y=1400.0
const WALK_BAND=Rect2(160,780,1910,170)
const BAYS=[340.0,760.0,1180.0,1600.0]
const WALL_HEIGHT=205.0
const MAID_SPOTS=[Vector2(780,690),Vector2(1300,690)]
const PLANT_SPOTS=[Vector2(825,685),Vector2(1345,685)]
const MATERIAL=preload("res://assets/environment/corridor_rebuild_v1/materials_v1.png")

static func box(c: CanvasItem,x: float,y: float,w: float,h: float,col: String):
	c.draw_rect(Rect2(x,y,w,h),Color(col))

static func poly(c: CanvasItem,points: Array,col: Color):
	c.draw_colored_polygon(PackedVector2Array(points),col)

static func tone(x: int,y: int) -> int:
	return posmod(x*17+y*31+x*y*7,97)

static func material(c: CanvasItem,r: Rect2,quadrant: int,span: Vector2,tint=Color.WHITE):
	if r.size.x<=0 or r.size.y<=0: return
	var half=MATERIAL.get_size()/2
	var origin=Vector2(quadrant%2,floori(quadrant/2.0))*half+Vector2(2,2)
	var source_size=half-Vector2(4,4)
	for row in range(floori(r.position.y/span.y),ceili(r.end.y/span.y)):
		for col in range(floori(r.position.x/span.x),ceili(r.end.x/span.x)):
			var cell=Rect2(Vector2(col,row)*span,span)
			var clip=r.intersection(cell)
			var uv=Rect2(origin+(clip.position-cell.position)/span*source_size,clip.size/span*source_size)
			c.draw_texture_rect_region(MATERIAL,clip,uv,tint)

static func dressed(c: CanvasItem,r: Rect2,tint=Color.WHITE):
	material(c,r,2,Vector2(220,220/D),tint)

static func stone_face(c: CanvasItem,points: Array,tint: Color):
	var vertices=PackedVector2Array(points)
	var uv=PackedVector2Array()
	var anchor=vertices[0]
	for point in vertices:
		anchor=Vector2(minf(anchor.x,point.x),minf(anchor.y,point.y))
	for point in vertices:
		uv.append(Vector2(0.01,0.51)+(point-anchor)*Vector2(1,D)/440)
	c.draw_polygon(vertices,PackedColorArray([tint]),uv,MATERIAL)

static func ashlar(c: CanvasItem,r: Rect2,dark=false):
	material(c,r,0,Vector2(270,270/D),Color("a4ad9f") if dark else Color("d5d8c6"))

static func floor_tiles(c: CanvasItem):
	# Same physical material, on a foreshortened horizontal plane.
	material(c,FLOOR,1,Vector2(320,320),Color("d6dacd"))
	# Border courses terminate at the masonry and at the cutaway front wall.
	for y in [582,1344]:
		box(c,FLOOR.position.x,y,FLOOR.size.x,18,"59635b")
		for x in range(int(FLOOR.position.x)+2,int(FLOOR.end.x),34):
			box(c,x,y+2,30,14,"aa9d7f")
			box(c,x+2,y+3,26,2,"bcb092")
	box(c,FLOOR.position.x,570,FLOOR.size.x,10,"3f4a44")
	box(c,FLOOR.position.x,580,FLOOR.size.x,3,"7b806e")
	# Recessed wall-foot shadows and broad diffuse daylight from the arcade.
	box(c,FLOOR.position.x,600,FLOOR.size.x,18,"717766")
	for x in BAYS:
		poly(c,[Vector2(x-130,608),Vector2(x+115,608),Vector2(x+210,920),Vector2(x-72,920)],Color(0.91,0.90,0.73,0.075))

static func foliage(c: CanvasItem,at: Vector2,radius: float,seed: int,flowers=false):
	# Connected leaf clusters share a dark silhouette and a single top-left light.
	var points=[]
	for i in range(20):
		var a=i*TAU/20
		var r=radius*(0.93+0.07*sin(i*2.2+seed))
		points.append((at+Vector2(cos(a)*r,sin(a)*r*0.52/D)).snapped(Vector2(2,2)))
	poly(c,points,Color("293f36"))
	for i in range(110):
		var a=i*2.39996+seed
		var r=sqrt(float(i)/110)*radius*0.91
		var pos=(at+Vector2(cos(a)*r,sin(a)*r*0.50/D)).snapped(Vector2(2,2))
		var light=clampi(int((-cos(a)*0.4-sin(a)*0.6+1)*1.2),0,3)
		var color=[Color("344e3b"),Color("456047"),Color("5e7350"),Color("778461")][light]
		c.draw_rect(Rect2(pos,Vector2(4+posmod(i,3)*2,4/D)),color)
		if flowers and i%19==0:
			c.draw_rect(Rect2(pos,Vector2(3,3/D)),Color("c5bda1"))

static func garden(c: CanvasItem):
	# An enclosed ornamental court beyond the arcade, without a competing road.
	material(c,GARDEN,3,Vector2(460,460),Color("687b68"))
	for i in range(600):
		var x=-300+posmod(i*157,2860)
		var y=-200+posmod(i*83,720)
		if x+12<GARDEN.end.x: box(c,x,y,4+posmod(i,4)*2,2,"465648" if i%2 else "35493e")
	ashlar(c,Rect2(GARDEN.position.x,-180,GARDEN.size.x,150),true)
	box(c,GARDEN.position.x,-182,GARDEN.size.x,9,"a09b7e")
	box(c,GARDEN.position.x,-23,GARDEN.size.x,14,"283e35")
	# A continuous raised perimeter bed, with sparse climbing roses, not crop rows.
	# Dense ornamental hedge fills its bed; no untextured dark rectangle is
	# exposed between the clipped foliage and its retaining kerb.
	material(c,Rect2(-100,175,1850,112),3,Vector2(460,460),Color("77836a"))
	box(c,-100,278,1850,28,"66715b")
	box(c,-100,276,1850,5,"a3a38a")
	for x in range(-80,1720,46):
		box(c,x,283,43,18,"7e826a")
	for i in range(23):
		foliage(c,Vector2(i*79-80,220),42+(i%3)*7,i,i%4==0)
	for x in [420,1080,1600]:
		box(c,x,100,6,150,"665d47")
		for j in range(4): foliage(c,Vector2(x+sin(j*2.0)*12,102-j*52),36-j*3,int(x)+j)

static func hall_wing(c: CanvasItem):
	# Hall's west return separates the garden from the inhabited building.
	# Roof continues north/east beyond the view, with its eave seated on the
	# entrance wall. Grass is never drawn anywhere inside this footprint.
	ashlar(c,Rect2(HALL_VOLUME.position.x,HALL_VOLUME.position.y,22,HALL_VOLUME.size.y),true)
	dressed(c,Rect2(HALL_VOLUME.position.x-8,HALL_VOLUME.position.y,8,HALL_VOLUME.size.y),Color("b2b69d"))
	var roof_end=570-WALL_HEIGHT/D-48
	var roof_rect=Rect2(1780,-2400,HALL_VOLUME.end.x-1780,roof_end+2400)
	material(c,roof_rect,2,Vector2(230,230/D),Color("697b8c"))
	# Slates are a roof surface, with staggered laps and a supported eave.
	for row in range(floori(roof_rect.position.y/36),ceili(roof_rect.end.y/36)):
		var yy=row*36.0
		var stagger=23 if posmod(row,2) else 0
		for x in range(1780-stagger,int(roof_rect.end.x),46):
			var r=Rect2(x,yy,44,33).intersection(roof_rect)
			if not r.has_area(): continue
			c.draw_line(Vector2(r.position.x,r.end.y-1),Vector2(r.end.x,r.end.y-1),Color("343f47"),2)
			c.draw_line(r.position+Vector2(1,1),Vector2(r.end.x-1,r.position.y+1),Color("7d898b"),1)
			c.draw_line(r.position,Vector2(r.position.x,r.end.y-2),Color("45545b"),1)
	box(c,1770,roof_end-2,roof_rect.size.x+20,8,"9b9e8a")
	box(c,1775,roof_end+6,roof_rect.size.x+10,7,"49564f")

static func arch(c: CanvasItem,x: float):
	# Each opening is a real void: garden first, then the reveal and voussoirs.
	var base=570.0
	var spring=128.0
	var rx=140.0
	var ry=52.0
	for side in [-1,1]:
		var left=x-rx-18 if side<0 else x+rx
		ashlar(c,Rect2(left,base-spring/D,18,(spring-28)/D),side>0)
		box(c,left+(15 if side<0 else 0),base-spring/D,3,(spring-28)/D,"454f44")
	# A shaded inner reveal occupies the garden side of the aperture. The sill
	# receives it, so the opening has thickness rather than a drawn-on outline.
	poly(c,[Vector2(x-rx,base-28/D),Vector2(x-rx,base-spring/D),Vector2(x-rx+12,base-(spring-8)/D),Vector2(x-rx+12,base-28/D)],Color("4d5c4c"))
	poly(c,[Vector2(x+rx-10,base-28/D),Vector2(x+rx-10,base-(spring-8)/D),Vector2(x+rx,base-spring/D),Vector2(x+rx,base-28/D)],Color("65745e"))
	for i in range(24):
		var a=PI+i*PI/24
		var b=a+PI/24-0.006
		var inside_a=Vector2(x+cos(a)*rx,base+(-spring+sin(a)*ry)/D)
		var inside_b=Vector2(x+cos(b)*rx,base+(-spring+sin(b)*ry)/D)
		var outside_a=Vector2(x+cos(a)*(rx+18),base+(-spring+sin(a)*(ry+15))/D)
		var outside_b=Vector2(x+cos(b)*(rx+18),base+(-spring+sin(b)*(ry+15))/D)
		stone_face(c,[inside_a,inside_b,outside_b,outside_a],[Color("ddd8be"),Color("c2cab0"),Color("eee1c2")][i%3])
		c.draw_line(outside_a,outside_b,Color("c0b79b"),2)
	# Sill has visible top depth and an upright front face with the same baseline.
	dressed(c,Rect2(x-rx-20,base-28/D,2*rx+40,22/D),Color("bfc6aa"))
	box(c,x-rx-23,base-31/D,2*rx+46,8,"b4ad91")
	box(c,x-rx-20,base-27/D,2*rx+40,3,"5d6b59")

static func draw_gallery(c: CanvasItem):
	garden(c)
	hall_wing(c)
	floor_tiles(c)
	# Only piers and arch spandrels are filled. No wall is painted over a doorway.
	var top=570-WALL_HEIGHT/D
	# Roof cutaway exposes the wall's real depth: a lit horizontal coping above
	# the darker vertical face, projected by exactly the same D as the floor.
	dressed(c,Rect2(FLOOR.position.x,top-48,FLOOR.size.x,48),Color("e3dbc0"))
	box(c,FLOOR.position.x,top-49,FLOOR.size.x,3,"c6bb9e")
	for x in range(int(FLOOR.position.x),int(FLOOR.end.x),72): box(c,x,top-47,2,46,"7e8770")
	box(c,FLOOR.position.x,top,1780-FLOOR.position.x,16/D,"787e6c")
	box(c,FLOOR.position.x,top-4,1780-FLOOR.position.x,5,"b7af92")
	var edge=FLOOR.position.x
	for x in BAYS:
		ashlar(c,Rect2(edge,top,x-158-edge,570-top))
		# Fill only the exterior of the shallow arch, down to its outer curve.
		for i in range(79):
			var xx=x-158+i*4
			var norm=clampf((xx+2-x)/158,-1,1)
			var curve=570-(128+sqrt(maxf(0,1-norm*norm))*67)/D
			material(c,Rect2(xx,top,4,maxf(0,curve-top)),0,Vector2(270,270/D),Color("d5d8c6"))
		arch(c,x)
		# Recessed pilaster, capital and a supported wall-foot.
		var pier=x-187
		box(c,pier,top+10,26,570-top-10,"687563")
		dressed(c,Rect2(pier+3,top+12,14,570-top-24),Color("d8d5b9"))
		box(c,pier-5,top+12,36,12,"b1aa8d")
		box(c,pier-4,558,34,12,"a6a187")
		edge=x+158
	ashlar(c,Rect2(edge,top,1780-edge,570-top))
	ashlar(c,Rect2(END_WALL.position.x,570-END_WALL.size.y/D,END_WALL.size.x,END_WALL.size.y/D))
	box(c,1780,top-4,END_WALL.size.x,8,"b7af92")
	box(c,1780,546,END_WALL.size.x,24,"586654")
	box(c,1780,543,END_WALL.size.x,4,"a7a389")
	# Low end-return / threshold define the cutaway building's thickness.
	box(c,FLOOR.position.x,570,26,FLOOR.size.y,"536450")
	box(c,FLOOR.position.x+5,575,13,FLOOR.size.y-12,"949881")
	box(c,FLOOR.end.x-22,570,22,FLOOR.size.y,"536450")
	box(c,FLOOR.end.x-22,575,10,FLOOR.size.y-12,"a5a38b")
	for x in [1782,FLOOR.end.x-33]:
		box(c,x,top,26,570-top,"626e5c")
		dressed(c,Rect2(x+3,top,14,570-top-4),Color("dedbc1"))
		box(c,x-5,top+6,36,10,"b8af93")
		box(c,x-4,558,34,12,"aaa389")
	# Stone threshold belongs to the floor; portal itself is depth-sorted separately.
	box(c,1880,570,180,20,"5a6658")
	box(c,1884,572,172,9,"b9b093")

static func draw_front(c: CanvasItem):
	# Roof is deliberately cut away. A low south wall shows a closed room volume
	# while leaving actors legible, instead of exposing a raw rectangular map edge.
	box(c,FLOOR.position.x,-26/D,FLOOR.size.x,26/D,"5a6657")
	for x in range(int(FLOOR.position.x)+2,int(FLOOR.end.x),62):
		box(c,x,-22/D,58,19/D,"7b806c")
		box(c,x+2,-21/D,54,2,"8f937a")
	dressed(c,Rect2(FLOOR.position.x-6,-30/D-16,FLOOR.size.x+12,16),Color("ded2ae"))
	box(c,FLOOR.position.x-6,-30/D,FLOOR.size.x+12,7/D,"b2a98b")
	box(c,FLOOR.position.x-3,-23/D,FLOOR.size.x+6,3,"525f50")
