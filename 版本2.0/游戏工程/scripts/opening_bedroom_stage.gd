extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const Actor=preload("res://scripts/opening_gate_actor.gd")
const Portal=preload("res://scripts/arrival_authored_portal.gd")
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const Prop=preload("res://scripts/opening_bedroom_prop.gd")
const Piece=preload("res://scripts/opening_arrival_piece_polished.gd")
const Decor=preload("res://scripts/opening_arrival_furnishing.gd")
const Details=preload("res://scripts/opening_room_details.gd")
const HOUSE=preload("res://assets/environment/lpc/interior.png")
const FLOOR=Rect2(314,460,524,760)
const BED_FOOTPRINT=Rect2(358,630,100,220)
var location="bedroom"
var floor_number=3
var adjacent_room="伊莎贝尔"
var brown_residence_floor=2
var sibylla
var haier
var seated: Sprite2D
var seated_empty: Sprite2D
var haier_seated: Sprite2D
var haier_boots: Sprite2D
var seat_shadow
var door
var desk
var bed
var luggage
var clothes
var hand
var clothes_owner="haier"
var luggage_owner="lap"
var door_target=0.0
var haier_inside=false
var shell: Node2D
var footprints=[BED_FOOTPRINT,Rect2(334,472,52,28),Rect2(426,472,48,28),Rect2(529,610,112,50),Rect2(650,675,30,24)]
var fixtures={}
var pose_config: Dictionary
var adult_sitting=true
var child_sitting=false
var child_swing=false
var clock=0.0
var queue: Array=[]
var current_action=""
var performed=[]
var completed_actions=[]
var wait=0.0
var waiting_paths=false
var finish_op=""
var action_age=0.0
const ADULT_SEAT=Vector2(35,-90)
const CHILD_SEAT=Vector2(39,-30)

func actor(path: String,at: Vector2,idle=""):
	var person=Actor.new();add_child(person);person.select_atlas(path,idle)
	person.position=at;person.speed=76
	return person

func small_prop(kind: String,parent: Node,at: Vector2):
	var item=Prop.new();item.kind=kind;item.position=at;parent.add_child(item);return item

func fixture(key: String,region: Rect2,at: Vector2,scale_factor=1.5):
	var item=Sprite2D.new();item.texture=HOUSE;item.region_enabled=true;item.region_rect=region
	item.centered=false;item.position=at-Vector2(region.size.x*scale_factor/2,region.size.y*scale_factor/D)
	item.scale=Vector2(scale_factor,scale_factor/D);item.modulate=Color("c7c0ad")
	shell.add_child(item);fixtures[key]=item

func make_pose(person,key: String) -> Sprite2D:
	var spec=pose_config[key]
	var item=Sprite2D.new();item.texture=load(pose_config.sheet);item.centered=false;item.region_enabled=true
	item.region_rect=Rect2(spec.region[0],spec.region[1],spec.region[2],spec.region[3])
	var factor=float(spec.height)/float(spec.region[3])
	item.scale=Vector2(factor,factor/D);item.hide();person.add_child(item);return item

func attach_seat(item: Sprite2D,person,seat_ground: Vector2,hip: Vector2):
	var contact=bed.position+seat_ground-Vector2(0,Prop.MATTRESS_HEIGHT/D)
	item.position=contact-person.position-hip*item.scale

func hip_for(key: String) -> Vector2:
	return Vector2(pose_config[key].hip[0],pose_config[key].hip[1])

func seat_contact(item: Sprite2D,key: String) -> Vector2:
	return item.to_global(Vector2(125,711) if key=="luggage" else hip_for(key))

func seat_surface(ground: Vector2) -> Vector2:
	return to_global(bed.position+ground-Vector2(0,Prop.MATTRESS_HEIGHT/D))

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;y_sort_enabled=true
	shell=Node2D.new();shell.z_index=-20;shell.draw.connect(draw_shell.bind(shell));add_child(shell)
	fixture("cabinet",Rect2(0,192,32,64),Vector2(360,500))
	fixture("bookshelf",Rect2(32,192,32,64),Vector2(450,500))
	fixture("mirror",Rect2(288,0,16,32),Vector2(646,424),1.6)
	bed=small_prop("bed",self,Vector2(408,850));bed.z_index=-1
	fixtures["bed_head"]=small_prop("bed_head",self,bed.position-Vector2(0,Prop.BED_DEPTH))
	desk=Piece.new();desk.kind="table";desk.width=112;desk.height=64;desk.position=Vector2(585,660);add_child(desk)
	var chair=Decor.new();chair.kind="chair";chair.position=Vector2(665,685);chair.scale=Vector2(0.75,0.75);add_child(chair)
	fixtures["bed"]=bed;fixtures["desk"]=desk;fixtures["chair"]=chair
	# Service furniture stays against the east wall, clear of the bed/door route.
	Details.put(self,"washstand",Vector2(805,650))
	footprints.append(Rect2(779,630,52,32))
	Details.put(shell,"lantern",Vector2(685,435))
	var chest=Decor.new();chest.kind="chest";chest.position=Vector2(375,940);add_child(chest)
	footprints.append(Rect2(351,924,48,32))
	Details.put(desk,"books",Vector2(-33,-108))

	# Sort at the threshold, on the same plane as actors' feet. A fixed front
	# layer cuts the jamb/leaves across Haier even after she enters the room.
	door=Portal.new();door.width=84;door.HEIGHT=130;door.position=Vector2(760,460);door.draw_backdrop=false;add_child(door)
	var door_back=Polygon2D.new();door_back.polygon=door.opening();door_back.color=Color("6c7367");door_back.position=door.position;door_back.z_index=-1;add_child(door_back)
	sibylla=actor("res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(473,760));sibylla.face(2);sibylla.sprite.hide()
	pose_config=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/bedroom_v2/seated_anchors.json"))
	seated=make_pose(sibylla,"sibylla")
	attach_seat(seated,sibylla,ADULT_SEAT,hip_for("sibylla"));seated.show()
	seat_shadow=small_prop("seat_contact",sibylla,Vector2(-8,0));seat_shadow.show_behind_parent=true
	luggage=small_prop("luggage",self,Vector2.ZERO);luggage.scale=Vector2(0.65,0.65);luggage.hide()
	hand=small_prop("cabinet_hand",sibylla,Vector2.ZERO);hand.hide()
	haier=actor("res://assets/characters/haier/walk_child_v4.png",Vector2(760,452),"res://assets/characters/haier/standing_child_v3.png");haier.face(0);haier.hide()
	# Ordinary items are stowed while owned by an actor, never attached in midair.
	clothes=small_prop("clothes",haier,Vector2(0,-30/D));clothes.scale=Vector2(0.7,0.7)
	clothes.hide()
	seated_empty=seated
	haier_seated=make_pose(haier,"haier")
	# Separate only the shoes below the fixed hem/legs; the pelvis never bobs.
	var full=haier_seated.region_rect
	var cut=floorf(full.size.y*0.87)
	haier_seated.region_rect.size.y=cut
	haier_boots=Sprite2D.new();haier_boots.texture=haier_seated.texture;haier_boots.centered=false;haier_boots.region_enabled=true
	haier_boots.region_rect=Rect2(full.position+Vector2(0,cut),Vector2(full.size.x,full.size.y-cut));haier_boots.position=Vector2(0,cut);haier_seated.add_child(haier_boots)

func enqueue(name: String):
	queue.append(name)

func _stand_adult():
	adult_sitting=false;seated.hide();seated_empty.hide();seat_shadow.hide();sibylla.sprite.show()

func _start(name: String):
	current_action=name;performed.append(name);action_age=0;wait=0;waiting_paths=false;finish_op="";hand.hide()
	match name:
		"stand_up":
			_stand_adult();luggage.hide();luggage_owner="sibylla";wait=0.45
		"put_luggage":
			finish_op="luggage_bed";wait=0.35
		"inspect_cabinet":
			sibylla.walk_to([Vector2(505,760),Vector2(505,530),Vector2(380,530)]);waiting_paths=true;finish_op="touch_cabinet"
		"hear_haier":
			# Receive the bundle on the doorway axis, not through its left jamb.
			sibylla.walk_to([Vector2(380,560),Vector2(760,560),Vector2(760,540)]);waiting_paths=true
		"crack_door": door_target=0.7;haier.show();haier.face(0)
		"take_clothes":
			clothes.hide();finish_op="clothes_stowed";wait=0.35
		"haier_hesitates": wait=1.0
		"close_door": door_target=0.25
		"hold_door": door_target=0.7;wait=0.35
		"open_inside": door_target=1.0
		"indicate_bed": sibylla.face(3);wait=0.55
		"put_clothes":
			sibylla.walk_to([Vector2(760,735),Vector2(585,735),Vector2(585,680)]);waiting_paths=true;finish_op="clothes_to_desk"
		"haier_enters":
			haier.walk_to([Vector2(760,835),Vector2(510,835)]);haier_inside=true;waiting_paths=true
		"sit_together":
			sibylla.walk_to([Vector2(585,735),Vector2(505,735),Vector2(505,760),Vector2(473,760)])
			haier.walk_to([Vector2(510,820),Vector2(473,820)]);waiting_paths=true;finish_op="seat_both"
		"haier_feet": child_swing=true;wait=0.6
		"haier_stands":
			child_sitting=false;child_swing=false;haier_seated.hide();haier.sprite.show();wait=0.45
		"haier_turns": haier.face(1);wait=0.3
		"escort_out":
			_stand_adult()
			sibylla.walk_to([Vector2(505,760),Vector2(690,760),Vector2(690,560)])
			haier.walk_to([Vector2(505,820),Vector2(760,820),Vector2(760,452)])
			waiting_paths=true
		"haier_bows": haier.face(0);wait=0.7
		"close_farewell": door_target=0.0

func action_busy() -> bool:
	return current_action!="" or not queue.is_empty()

func _finish_operation():
	match finish_op:
		"touch_cabinet":
			sibylla.face(1);hand.show();wait=0.8;fixtures.cabinet.set_meta("touched",true)
		"luggage_bed":
			luggage.reparent(bed,false);luggage.position=Vector2(35,-90-Prop.MATTRESS_HEIGHT/D);luggage.show();luggage_owner="bed"
		"clothes_stowed":
			clothes.hide();clothes_owner="sibylla"
		"clothes_to_desk":
			clothes.reparent(desk,false);clothes.position=Vector2(0,-40/D);clothes.show();clothes_owner="desk";wait=0.4
		"seat_both":
			adult_sitting=true;child_sitting=true;sibylla.sprite.hide();haier.sprite.hide()
			attach_seat(seated_empty,sibylla,ADULT_SEAT,hip_for("sibylla"));seated_empty.show()
			attach_seat(haier_seated,haier,CHILD_SEAT,hip_for("haier"));haier_seated.show()
			seat_shadow.show();wait=0.5
	finish_op=""

func advance(delta: float):
	clock+=delta
	if current_action=="" and not queue.is_empty(): _start(queue.pop_front())
	sibylla.advance_path(delta);haier.advance_path(delta)
	for person in [sibylla,haier]: person.sprite.scale.y=1/D
	door.open_fraction=move_toward(door.open_fraction,door_target,delta*0.9);door.queue_redraw()
	if current_action=="":
		if child_swing: haier_boots.position.x=sin(clock*2.0)*0.65/haier_seated.scale.x
		return
	action_age+=delta;wait=maxf(0,wait-delta)
	if current_action=="haier_hesitates": haier.face(3 if action_age<0.5 else 0)
	if current_action=="haier_stands":
		var t=clampf(action_age/0.45,0,1);haier.sprite.position.y-=(24*(1-t)+sin(t*PI)*6)/D
	if current_action=="haier_bows":
		var dip=sin(minf(1,action_age/0.7)*PI)*0.07
		haier.sprite.scale.y=(1-dip)/D;haier.sprite.position.y=-92*(1-dip)/D
	if current_action=="close_farewell" and door.open_fraction<0.12: haier.hide()
	if waiting_paths and (not sibylla.path.is_empty() or not haier.path.is_empty()): return
	waiting_paths=false
	if finish_op!="" and wait<=0:
		_finish_operation()
		if finish_op!="" or wait>0: return
	if wait>0 or absf(door.open_fraction-door_target)>0.001: return
	completed_actions.append(current_action)
	if current_action=="haier_enters": haier.face(2);sibylla.face(3)
	current_action=""


func draw_shell(c: CanvasItem):
	# Stone cross-section surrounds a private room, with no neighbouring room's
	# furnishings shown through its closed walls. Floor continues below the UI.
	Gallery.material(c,Rect2(-700,-1400,2600,3700),0,Vector2(270,270/D),Color("929c8b"))
	Gallery.material(c,FLOOR,1,Vector2(260,260),Color("e0daca"))
	var wall=Rect2(FLOOR.position.x,460-166/D,FLOOR.size.x,166/D)
	Gallery.ashlar(c,wall)
	Gallery.dressed(c,Rect2(FLOOR.position.x,wall.position.y-30,FLOOR.size.x,30),Color("ded5b8"))
	Gallery.box(c,FLOOR.position.x,444,FLOOR.size.x,16,"625d4c")
	Gallery.box(c,FLOOR.position.x,441,FLOOR.size.x,3,"b8a37e")
	for x in [FLOOR.position.x,FLOOR.end.x-16]:
		Gallery.dressed(c,Rect2(x,460,16,FLOOR.size.y),Color("b3b39a"))
		Gallery.box(c,x+13,460,3,FLOOR.size.y,"596757")
	# A small glazed window, set into the actual north wall with a ledge.
	preload("res://scripts/arrival_authored_art.gd").window(c,556,460,38)
	preload("res://scripts/arrival_style.gd").rug(c,Rect2(490,760,185,325))
	Gallery.poly(c,[Vector2(529,460),Vector2(580,460),Vector2(700,690),Vector2(585,690)],Color(0.86,0.89,0.76,0.08))
