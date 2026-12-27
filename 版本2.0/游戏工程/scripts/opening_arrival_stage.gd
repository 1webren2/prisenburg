extends Node2D
const Actor=preload("res://scripts/opening_gate_actor.gd")
const Piece=preload("res://scripts/opening_arrival_piece_polished.gd")
const Style=preload("res://scripts/arrival_style.gd")
const Dais=preload("res://scripts/opening_hall_dais.gd")
const D=preload("res://scripts/world_projection.gd").DEPTH
const Decor=preload("res://scripts/opening_arrival_furnishing.gd")
const Gardener=preload("res://scripts/corridor_gardener.gd")
const Authored=preload("res://scripts/arrival_authored_art.gd")
const NativeProp=preload("res://scripts/arrival_authored_prop.gd")
const Portal=preload("res://scripts/arrival_authored_portal.gd")
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const GalleryPlant=preload("res://scripts/arrival_corridor_ornament.gd")
const HallPlan=preload("res://scripts/hall_floor_plan.gd")
const LongTable=preload("res://scripts/hall_long_table.gd")
static var HallView := preload("res://scripts/great_hall_view.gd").new()
const BROWN_HALL=Vector2(600,616)
const SIBYLLA_HALL=Vector2(665,630)
var location="courtyard"
var area: Node2D
var brown
var sibylla
var haier
var aubrey
var isabelle
var door
var maids=[]
var bridge={"fraction":1.0}
var at_door=false
var haier_at_hall_door=false
var audience_ready=false
var hold=0.0
var clock=0.0
var bow_time=-1.0
var child_lap=false
const CHILD_SEAT=Vector2(600,394)
var corridor_watch=false
var child_target=CHILD_SEAT
var seated_isabelle: Sprite2D
var empty_child_chair
var aubrey_chair
var head_table
var aubrey_hall_pose: Sprite2D
var isabelle_hands: Node2D
var decor_footprints: Array[Rect2]=[]
var furnishings: Array=[]
var dais_group: Node2D
var dais_height_px=Dais.HEIGHT_PX
var courtyard_dorm: Rect2=Rect2(70,710,480,35)
var door_clock=-1.0
var corridor_entry_requested=false
var dining_tables: Array[Node2D]=[]
var dining_benches: Array[Node2D]=[]
var hall_sideboard: Node2D
var garden_gate: Node2D
var laundry_door_fraction=0.0

func actor(path: String,at: Vector2,idle=""):
	var item=Actor.new();add_child(item);item.select_atlas(path,idle)
	item.position=at;item.face(1);item.speed=64
	return item

func piece(kind: String,at: Vector2,width: float,height: float):
	var item=Piece.new();item.kind=kind;item.position=at
	item.width=width;item.height=height;item.solid=false;area.add_child(item);return item

func decorate(kind: String,at: Vector2,width=0.0,depth=0.0):
	var item=Decor.new() if location=="hall" else NativeProp.new();item.kind=kind;item.position=at;area.add_child(item)
	if location=="hall":item.set_meta("project_upright",true)
	furnishings.append(item)
	if width>0 and depth>0: decor_footprints.append(Rect2(at-Vector2(width/2,depth/2),Vector2(width,depth)))
	return item

func place_on(support,kind: String,dx: float,top_px: float,width: float,ground_y: float):
	# Store tabletop objects in their furniture's coordinate space. Furniture
	# relocation cannot leave dishes/candles floating at old world positions.
	var item=decorate(kind,Vector2.ZERO)
	var contact:=Vector2(dx,ground_y)
	item.reparent(support,false);item.z_index=1
	item.set_meta("project_upright",false)
	if support is LongTable or support==head_table or support==hall_sideboard:
		item.position=HallView.at_height(contact,top_px)
		item.z_index=0
		item.set_meta("hall_surface",true)
	else:
		item.position=contact-Vector2(0,top_px/D)
	item.set_meta("support_top",top_px);item.set_meta("support_width",width)
	item.set_meta("support_contact",contact)
	return item

func raise_to_dais(item):
	item.reparent(dais_group,false)
	item.set_meta("elevation_px",dais_height_px)
	return item

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;y_sort_enabled=true
	area=Node2D.new();area.y_sort_enabled=true;add_child(area)
	brown=actor("res://assets/characters/brown/walk_v2.png",Vector2(610,890),"res://assets/characters/brown/idle_v2.png")
	sibylla=actor("res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(695,890))
	haier=preload("res://scripts/opening_haier.gd").new();haier.position=Vector2(660,855);add_child(haier);haier.shelter_party()
	var dorm_door=Portal.new();dorm_door.width=96;dorm_door.HEIGHT=108;dorm_door.position=Vector2(310,730);area.add_child(dorm_door);dorm_door.open_fraction=0.62
	door=Portal.new();door.position=Vector2(660,390);area.add_child(door)
	decorate("well",Vector2(930,835),100,40)
	decorate("barrels",Vector2(165,775),82,28)
	decorate("chest",Vector2(240,785),48,26)
	decorate("logs",Vector2(470,755),88,30)
	decorate("bench",Vector2(445,840),92,26)
	decorate("sacks",Vector2(1040,715),40,28)
	decorate("barrels",Vector2(835,735),82,28)
	decorate("bucket",Vector2(1010,863),28,18)
	decorate("bucket",Vector2(865,850),28,18)
	decorate("clippings",Vector2(510,800),32,20)

func foot_surface(_at: Vector2) -> String: return "stone"

func event(name: String):
	match name:
		"courtyard_walk":
			brown.walk_to([Vector2(610,400)])
			sibylla.walk_to([Vector2(695,400)])
		"maids_watch":
			corridor_watch=true
		"hall_walk":
			brown.walk_to([Vector2(600,800),BROWN_HALL])
			sibylla.walk_to([Vector2(665,800),SIBYLLA_HALL])
		"salute": bow_time=0;hold=1.5
		"lift_child": child_lap=true;child_target=Vector2(610,420);hold=3.0
		"return_child": child_lap=false;child_target=CHILD_SEAT;hold=3.0
		"leave_hall":
			garden_gate.set_open(true)
			brown.walk_to([Vector2(600,1160)])
			sibylla.walk_to([Vector2(665,1160)])
		"portrait_look": sibylla.path.clear();sibylla.face(1);hold=1.2

func prepare_entry():
	if location=="corridor": corridor_entry_requested=true
	else: door_clock=0

func enter_corridor():
	location="corridor";area.queue_free();area=Node2D.new();area.y_sort_enabled=true;add_child(area)
	furnishings.clear();decor_footprints.clear()
	brown.position=Vector2(210,820);sibylla.position=Vector2(155,920)
	brown.speed=84;sibylla.speed=84
	brown.walk_to([Vector2(1930,820),Vector2(1930,650)])
	sibylla.walk_to([Vector2(2005,920),Vector2(2005,680)])
	haier.queue_free()
	haier=actor("res://assets/characters/haier/walk_child_v4.png",Vector2(270,860),"res://assets/characters/haier/standing_child_v3.png")
	haier.speed=84;haier.walk_to([Vector2(1970,860),Vector2(1970,610)])
	for visitor in [brown,sibylla,haier]: visitor.face(2)
	for i in range(Gallery.MAID_SPOTS.size()):
		var at=Gallery.MAID_SPOTS[i]
		var maid=Gardener.new();maid.position=at;add_child(maid);maids.append(maid)
		var plant=GalleryPlant.new();plant.position=Gallery.PLANT_SPOTS[i];area.add_child(plant)
		furnishings.append(plant);decor_footprints.append(Rect2(plant.position-Vector2(28,14),Vector2(56,28)))
		decorate("clippings",at+Vector2(28,24))
	var front=preload("res://scripts/arrival_corridor_front.gd").new();front.position.y=Gallery.FRONT_Y;area.add_child(front)
	door=Portal.new();door.width=HallPlan.DOOR_WIDTH;door.HEIGHT=HallPlan.DOOR_HEIGHT;door.position=Vector2(1970,570);door.show_interior=true;area.add_child(door)
	door_clock=-1;at_door=false;corridor_entry_requested=false
	queue_redraw()

func enter_hall():
	location="hall";haier_at_hall_door=true;haier.hide()
	HallView.configure(self)
	area.queue_free();area=Node2D.new();area.y_sort_enabled=true;add_child(area)
	for maid in maids: maid.queue_free()
	maids.clear()
	decor_footprints.clear()
	furnishings.clear()
	dining_tables.clear()
	dining_benches.clear()
	dais_group=Node2D.new();dais_group.y_sort_enabled=true;dais_group.position=HallView.at_height(Vector2.ZERO,dais_height_px);add_child(dais_group)
	dais_group.set_meta("ground_view",HallView)
	brown.position=Vector2(600,1108);sibylla.position=Vector2(665,1130)
	brown.speed=64;sibylla.speed=64
	brown.face(1);sibylla.face(1)
	for x in HallPlan.TABLE_X:
		var dining_table=LongTable.new()
		dining_table.position=Vector2(x,HallPlan.TABLE_FRONT_Y)
		area.add_child(dining_table)
		dining_tables.append(dining_table)
		for offset in [-126,-29]:
			var bench_depth:=91.0
			place_on(dining_table,"tableware",0,dining_table.height,dining_table.width,offset-bench_depth/2)
			for side in [-1,1]:
				var bench=LongTable.new()
				bench.bench=true;bench.width=20;bench.depth=bench_depth;bench.height=23
				bench.position=dining_table.position+Vector2(side*HallPlan.BENCH_OFFSET,offset)
				area.add_child(bench)
				dining_benches.append(bench)
	garden_gate=preload("res://scripts/hall_south_door.gd").new()
	garden_gate.position=HallPlan.DOOR
	area.add_child(garden_gate)
	garden_gate.set_open(true)
	# Right hand of the lord looking south is the viewer's left.
	aubrey_chair=decorate("chair",Vector2(640,425))
	aubrey=actor("res://assets/characters/aubrey/model_v3.png",Vector2(640,430));aubrey.face(0)
	raise_to_dais(aubrey);raise_to_dais(aubrey_chair)
	aubrey.sprite.region_rect.size.y=74
	aubrey.sprite.hide()
	aubrey_hall_pose=Sprite2D.new();aubrey_hall_pose.texture=load("res://assets/environment/arrival_polish_v1/aubrey_wool.png")
	aubrey_hall_pose.centered=false;aubrey_hall_pose.position=Vector2(-32,-104/D);aubrey_hall_pose.scale=Vector2(1,1/D);aubrey.add_child(aubrey_hall_pose)
	empty_child_chair=decorate("child_chair",CHILD_SEAT)
	isabelle=actor("res://assets/characters/isabelle/walk_child_v4.png",CHILD_SEAT,"res://assets/characters/isabelle/standing_child_v3.png");isabelle.face(0)
	raise_to_dais(isabelle);raise_to_dais(empty_child_chair)
	isabelle.sprite.region_rect.size.y=74;isabelle.sprite.hide()
	seated_isabelle=Sprite2D.new();seated_isabelle.texture=load("res://assets/environment/arrival_polish_v1/isabelle_seated.png")
	seated_isabelle.centered=false;seated_isabelle.position=Vector2(-32,-92/D);seated_isabelle.scale=Vector2(1,1/D);isabelle.add_child(seated_isabelle)
	head_table=piece("table",Vector2(640,480),360,74);head_table.z_index=2;head_table.hall_table=true
	raise_to_dais(head_table)
	# Only the two forearms/elbows are drawn above the tabletop. The chair,
	# torso and face remain behind it; never bring the whole child in front.
	isabelle_hands=Node2D.new();isabelle_hands.position=CHILD_SEAT;isabelle_hands.z_index=3;dais_group.add_child(isabelle_hands)
	for x in [21,36]:
		var forearm=Sprite2D.new();forearm.texture=seated_isabelle.texture;forearm.region_enabled=true;forearm.region_rect=Rect2(x,60,7,8);forearm.centered=false
		forearm.scale=Vector2(1,1/D);forearm.position=Vector2(x-32,(-92+60)/D);isabelle_hands.add_child(forearm)
	# The actual seated sprite remains behind the table. Do not paste any
	# extra knees/shoes in front: they would have no valid ground position.
	for setting in [["tableware",-42.0,-28.0],["tableware",6.0,-28.0],["candle",-135.0,-28.0],["candle",135.0,-28.0]]:
		place_on(head_table,setting[0],setting[1],head_table.table_front_height_px(),360,setting[2])
	for x in [235,935]: raise_to_dais(decorate("column",Vector2(x,348)))
	for x in [423,875]: raise_to_dais(decorate("tapestry",Vector2(x,305)))
	var hearth=raise_to_dais(decorate("fireplace",Vector2(322,348)));hearth.set_meta("wall_y",330)
	hall_sideboard=decorate("sideboard",Vector2(244,1016))
	place_on(hall_sideboard,"jugs",0,49,48,-15)
	for at in [Vector2(285,509),Vector2(865,509)]: raise_to_dais(decorate("flowers",at))
	raise_to_dais(decorate("armour",Vector2(500,320)))
	raise_to_dais(decorate("sword",Vector2(790,320)))
	for item in furnishings:
		if item.kind in ["flowers","column","sideboard"]:
			item.set_meta("hall_fixture",true)
		elif item.get_meta("project_upright",false):
			HallView.stand_at_foot(item,item.kind in ["tapestry","armour","sword","fireplace"])
	HallView.upright(aubrey_hall_pose,1.0,1.0/D)
	HallView.upright(seated_isabelle,1.0,1.0/D)
	HallView.stand_at_foot(isabelle_hands)
	sibylla.update_frame()
	brown.update_frame()
	queue_redraw()

func action_busy() -> bool: return hold>0 or (location=="hall" and not audience_ready)

func advance(delta: float):
	clock+=delta;hold=maxf(0,hold-delta)
	brown.advance_path(delta);sibylla.advance_path(delta)
	if location=="courtyard":
		if door_clock>=0:
			door_clock+=delta;door.open_fraction=minf(1,door_clock/0.6);door.queue_redraw()
		var before=haier.position
		haier.position=haier.position.move_toward((brown.position+sibylla.position)/2+Vector2(5,-35),64*delta)
		haier.advance_escort(haier.position-before)
		at_door=brown.path.is_empty() and sibylla.path.is_empty()
		if at_door: brown.face(1);sibylla.face(1)
	elif location=="corridor":
		if corridor_entry_requested and door_clock<0 and sibylla.position.distance_to(Vector2(2005,680))<190:
			door_clock=0
		if door_clock>=0:
			door_clock+=delta;door.open_fraction=minf(1,door_clock/0.6);door.queue_redraw()
		haier.advance_path(delta)
		for maid in maids:
			var watching=corridor_watch and brown.position.x>maid.position.x-110
			maid.advance(delta,watching,(brown.position+sibylla.position)/2)
		at_door=brown.path.is_empty() and sibylla.path.is_empty() and haier.path.is_empty()
	else:
		if not audience_ready and brown.path.is_empty() and sibylla.path.is_empty(): audience_ready=true
		isabelle.position=isabelle.position.move_toward(child_target,80*delta)
		isabelle.z_index=1 if child_lap else 0
		var in_chair=not child_lap and isabelle.position.distance_to(CHILD_SEAT)<0.1
		seated_isabelle.visible=in_chair;isabelle.sprite.visible=not in_chair
		empty_child_chair.visible=not in_chair
		isabelle_hands.visible=in_chair
		# Being picked up changes physical elevation, not the ground-plane
		# perspective or the child's scale. The table continues to occlude her.
		isabelle.sprite.position=HallView.inverse*Vector2(-32,-92.0-(18.0 if child_lap else 0.0))
		# One-pixel listening motion, deterministic and paused with the scene.
		seated_isabelle.position=HallView.inverse*Vector2(-32+roundf(sin(clock*1.2)*0.6),-92)
		if bow_time>=0:
			bow_time+=delta
			var dip=sin(minf(1,bow_time/1.5)*PI)*0.035
			for person in [brown,sibylla]:
				person.sprite.position=Vector2(-32,-92*(1-dip)/D)
				HallView.upright(person.sprite,1.0,(1-dip)/D)
			if bow_time>=1.5: bow_time=-1
	# Architecture is static; its thousands of authored stone/leaf draw commands
	# are cached by Godot. Only actors, the working maids and the door animate.
	if location=="courtyard":queue_redraw()

func tile(rect: Rect2,texture: Texture2D,source: Rect2,tint: Color):
	for y in range(int(rect.position.y),int(rect.end.y),64):
		for x in range(int(rect.position.x),int(rect.end.x),64):
			var size=Vector2(minf(64,rect.end.x-x),minf(64,rect.end.y-y))
			draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(source.position,source.size*size/64),tint)

func _draw():
	if location=="courtyard":
		Authored.courtyard(self)
	elif location=="corridor":
		Authored.gallery(self)
	else:
		draw_rect(Rect2(-1400,-1600,4400,4200),Color("141719"))
		HallPlan.draw_base(self)
		HallPlan.draw_audience_architecture(self)
		HallPlan.draw_partitions(self)
		HallPlan.draw_laundry_exterior(self,laundry_door_fraction)
		HallPlan.draw_stair(self)
		var pivot=HallView.at_height(Vector2(640,320),dais_height_px)
		var portrait_transform=HallView.inverse*Transform2D(HallView.GROUND.x,HallView.LEVEL.y,Vector2.ZERO)
		portrait_transform.origin=pivot-portrait_transform*Vector2(640,320)
		draw_set_transform_matrix(portrait_transform)
		draw_rect(Rect2(602,142,76,121),Color("2a2928"));draw_rect(Rect2(605,144,70,117),Color("786249"))
		draw_rect(Rect2(607,146,66,113),Color("ac9366"));draw_rect(Rect2(610,149,60,107),Color("4e4033"))
		draw_rect(Rect2(613,152,54,101),Color("3d4c4b"))
		# Tonal painting study only: face remains unresolved pending author design.
		for y in range(160,250,6): draw_line(Vector2(616,y),Vector2(664,y),Color(0.48,0.48,0.39,0.08),2)
		draw_colored_polygon(PackedVector2Array([Vector2(617,249),Vector2(622,213),Vector2(632,203),Vector2(648,203),Vector2(658,213),Vector2(663,249)]),Color("30393c"))
		draw_rect(Rect2(630,204,20,40),Color("66706c"));draw_rect(Rect2(633,207,14,3),Color("9d9b80"))
		draw_circle(Vector2(640,188),10,Color("7d7c67"));draw_rect(Rect2(630,178,20,6),Color("363e3e"))
		for x in [608,668]:
			for y in [147,254]: draw_rect(Rect2(x,y,4,4),Color("c0a475"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
