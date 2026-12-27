extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const Actor=preload("res://scripts/opening_gate_actor.gd")
const Portal=preload("res://scripts/arrival_authored_portal.gd")
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const Piece=preload("res://scripts/opening_arrival_piece_polished.gd")
const Decor=preload("res://scripts/opening_arrival_furnishing.gd")
const Details=preload("res://scripts/opening_room_details.gd")
const HOUSE=preload("res://assets/environment/lpc/interior.png")
var sibylla
var haier
var aubrey
var door
var desk
var book: Node2D
var shell: Node2D
var furniture: Node2D
var location="corridor"
var clothes_owner=""
var book_owner="desk"
var queue=[]
var performed=[]
var completed_actions=[]
var current_action=""
var age=0.0
var clock=0.0
var door_target=0.0
var transition_alpha=0.0
var changed_room=false
var hand: Node2D
const ESCORT_OFFSET=Vector2(-60,50)
const KNOCK_STAND=Vector2(800,500)
var knock_age=0.0
var knock_contacts=0
var arm_elbow=Vector2.ZERO
var arm_wrist=Vector2.ZERO
var knock_pose=false
var exchange_phase=""
var exchange_clock=0.0
var exchange_history=[]
const AUBREY_DESK=Vector2(500,600)
const CONVERSATION_SPOT=Vector2(500,740)
const EXIT_HANDLE=Vector2(800,500)
var exit_phase=""
var exit_clock=0.0
var entry_phase=""
const ActionPose=preload("res://scripts/study_action_pose.gd")
var pose_s: Sprite2D
var pose_a: Sprite2D
var pose_a_upper: Sprite2D

func actor(path: String,at: Vector2,idle=""):
	var person=Actor.new();add_child(person);person.select_atlas(path,idle)
	person.position=at;person.speed=76;return person

func _ready():
	y_sort_enabled=true;texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	shell=Node2D.new();shell.z_index=-20;add_child(shell);shell.draw.connect(draw_shell.bind(shell))
	furniture=Node2D.new();furniture.y_sort_enabled=true;add_child(furniture)
	door=Portal.new();door.width=90;door.HEIGHT=130;door.position=Vector2(800,460);add_child(door)
	sibylla=actor("res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(430,700))
	haier=actor("res://assets/characters/haier/walk_child_v4.png",Vector2(490,650),"res://assets/characters/haier/standing_child_v3.png")
	aubrey=actor("res://assets/characters/aubrey/model_v3.png",AUBREY_DESK);aubrey.face(0);aubrey.hide()
	hand=Node2D.new();hand.draw.connect(draw_hand.bind(hand));sibylla.add_child(hand);hand.hide()
	aubrey.speed=54
	book=Node2D.new();book.draw.connect(draw_book.bind(book));book.hide();add_child(book)
	pose_s=ActionPose.new();sibylla.add_child(pose_s)
	pose_s.z_index=1
	pose_a=ActionPose.new();aubrey.add_child(pose_a)
	pose_a_upper=Sprite2D.new();pose_a_upper.centered=false;pose_a_upper.region_enabled=true;pose_a_upper.z_index=1;aubrey.add_child(pose_a_upper);pose_a_upper.hide()

func update_action_art():
	var key=""
	if not sibylla.moving and sibylla.facing==1:
		if knock_pose:
			var touching=false
			for moment in [0.88,1.38]:
				if knock_age>=moment-0.08 and knock_age<=moment+0.12: touching=true
			key="sibylla_knock" if touching else ("sibylla_raise" if knock_age>=0.2 and knock_age<1.95 else "sibylla_rest")
		elif hand.visible:
			key="sibylla_latch"
	if key!="":
		pose_s.select_pose(key);sibylla.sprite.hide()
	else:
		pose_s.hide();sibylla.sprite.show()
	if location=="study":
		pose_a.select_pose("aubrey_pick")
		aubrey.sprite.hide()
		# Upper body/hands are above the tabletop; the seated legs remain
		# behind it. Never lift the whole character above furniture.
		pose_a_upper.texture=pose_a.texture;pose_a_upper.region_rect=pose_a.region_rect
		pose_a_upper.region_rect.size.y=260
		pose_a_upper.position=pose_a.position;pose_a_upper.scale=pose_a.scale;pose_a_upper.show()
	else: pose_a.hide();pose_a_upper.hide()

func draw_hand(_c: CanvasItem):
	# Kept as an interaction contact marker; complete limbs belong to the sprite.
	pass

func exchange_to(phase: String):
	exchange_phase=phase;exchange_clock=0;exchange_history.append(phase)

func advance_exchange(delta: float) -> bool:
	exchange_clock+=delta
	match exchange_phase:
		"accept":
			# Ordinary items stay on their support until the narrated receipt.
			# Receipt records possession, then stows the prop immediately.
			if exchange_clock<0.35: return false
			book_owner="sibylla";book.hide();exchange_to("stowed")
		"stowed":
			if exchange_clock<0.25: return false
			exchange_to("done");return true
	return false

func update_knock_pose():
	knock_pose=true;hand.position=Vector2.ZERO;hand.show()
	var raised=Vector2(23,-65/D)
	var rest=Vector2(17,-32/D)
	var blend=smoothstep(0.18,0.62,knock_age)*(1-smoothstep(1.65,2.12,knock_age))
	arm_wrist=rest.lerp(raised,blend)
	arm_elbow=Vector2(18,-40/D).lerp(Vector2(27,-46/D),blend)
	knock_contacts=0
	for contact in [0.88,1.38]:
		if knock_age>=contact: knock_contacts+=1
		# A short approach, contact, then a slower recoil; no sine jitter.
		var pulse=clampf((knock_age-(contact-0.16))/0.16,0,1)*(1-clampf((knock_age-contact)/0.22,0,1))
		arm_wrist.y-=pulse*3/D
	hand.queue_redraw()
	sibylla.sprite.position.x+=blend*0.6

func draw_book(c: CanvasItem):
	c.draw_rect(Rect2(-13,-10/D,26,11/D),Color("3f3435"))
	c.draw_rect(Rect2(-11,-8/D,22,6/D),Color("d9c9a4"))
	c.draw_rect(Rect2(-13,-11/D,26,3/D),Color("704c45"))
	c.draw_rect(Rect2(-13,-11/D,4,12/D),Color("a28555"))

func fixture(region: Rect2,at: Vector2):
	var item=Sprite2D.new();item.texture=HOUSE;item.region_enabled=true;item.region_rect=region;item.centered=false
	item.scale=Vector2(1.5,1.5/D)
	item.position=at-Vector2(region.size.x*1.5/2,region.size.y*1.5/D)
	furniture.add_child(item)

func enter_room():
	location="study";haier.hide();aubrey.show()
	door.position=Vector2(800,460);door.open_fraction=1;door_target=1
	sibylla.position=Vector2(800,540)
	sibylla.walk_to([Vector2(800,520)]);aubrey.face(0)
	fixture(Rect2(32,192,32,64),Vector2(335,500))
	fixture(Rect2(32,192,32,64),Vector2(405,500))
	fixture(Rect2(0,192,32,64),Vector2(870,720))
	var chair=Decor.new();chair.kind="chair";chair.position=Vector2(500,580);add_child(chair)
	desk=Piece.new();desk.kind="table";desk.width=190;desk.height=52
	desk.position=Vector2(500,640);furniture.add_child(desk)
	for at in [Vector2(-60,-104),Vector2(65,-104)]:
		var candle=Decor.new();candle.kind="candle";candle.scale=Vector2(0.7,0.7);candle.position=at;desk.add_child(candle)
	book.reparent(desk,false);book.position=Vector2(35,-76);book.show()
	Details.put(desk,"writing",Vector2(-30,-78))
	var side=Decor.new();side.kind="sideboard";side.position=Vector2(330,680);furniture.add_child(side)
	# Stack rests on the sideboard top, not in front of the cabinet.
	Details.put(side,"books",Vector2(0,-175))
	for x in [710,875]: Details.put(shell,"lantern",Vector2(x,435))
	var cloth=Decor.new();cloth.kind="tapestry";cloth.scale=Vector2(0.8,0.8);cloth.position=Vector2(490,430);shell.add_child(cloth)
	var bench=Decor.new();bench.kind="bench";bench.position=Vector2(360,840);furniture.add_child(bench)

	shell.queue_redraw()

func enqueue(event: String): queue.append(event)
func action_busy() -> bool: return current_action!="" or not queue.is_empty()

func start(event: String):
	current_action=event;performed.append(event);age=0;changed_room=false;hand.hide()
	hand.show_behind_parent=false
	knock_pose=false
	match event:
		"approach":
			# Parallel slots use equal path lengths and speed. The pair turns
			# together, rather than one arriving early and leaving the other.
			haier.walk_to([Vector2(760,650),Vector2(760,550)])
			sibylla.walk_to([Vector2(700,700),Vector2(700,600)])
		"knock_study":
			knock_age=0;knock_contacts=0
			haier.walk_to([Vector2(855,550)])
			sibylla.walk_to([Vector2(800,600),KNOCK_STAND])
		"enter_study": door_target=1;entry_phase="opening"
		"give_book":
			aubrey.face(0);sibylla.face(1)
			exchange_to("accept")
		"leave_study":
			exit_phase="approach";exit_clock=0
			sibylla.walk_to([Vector2(690,740),Vector2(690,540),Vector2(800,540),EXIT_HANDLE])
		"close_study": hand.position=Vector2(18,-45/D);hand.show()

func advance(delta: float):
	clock+=delta
	if current_action=="" and not queue.is_empty(): start(queue.pop_front())
	sibylla.advance_path(delta);haier.advance_path(delta);aubrey.advance_path(delta)
	for person in [sibylla,haier,aubrey]: person.sprite.scale.y=1/D
	door.open_fraction=move_toward(door.open_fraction,door_target,delta*1.25);door.queue_redraw()
	if current_action=="": return
	age+=delta
	match current_action:
		"approach":
			if not sibylla.path.is_empty() or not haier.path.is_empty(): return
			sibylla.face(1);haier.face(2)
		"knock_study":
			if not sibylla.path.is_empty() or not haier.path.is_empty(): return
			sibylla.face(1)
			haier.face(3)
			knock_age+=delta;update_knock_pose()
			if knock_age<2.2: return
			knock_pose=false;sibylla.face(1)
		"enter_study":
			if entry_phase=="opening":
				if door.open_fraction<1: return
				transition_alpha=clampf(1-absf(age-1.4)/0.55,0,1)
				if age>=1.4 and not changed_room: enter_room();changed_room=true
				if age<2.0 or not sibylla.path.is_empty(): return
				transition_alpha=0;sibylla.face(1);hand.position=Vector2(18,-65/D);hand.show()
				door_target=0;entry_phase="closing";return
			if entry_phase=="closing":
				if door.open_fraction>0: return
				hand.hide();sibylla.walk_to([Vector2(800,740),CONVERSATION_SPOT]);entry_phase="walk";return
			if not sibylla.path.is_empty(): return
			sibylla.face(1)
		"nod":
			sibylla.sprite.position.y+=sin(minf(age/0.6,1)*PI)*2/D
			if age<0.6: return
		"give_book":
			if not advance_exchange(delta): return
		"leave_study":
			if exit_phase=="approach":
				if not sibylla.path.is_empty(): return
				sibylla.face(1);hand.position=Vector2(18,-65/D);hand.show()
				exit_phase="touch";exit_clock=0;return
			if exit_phase=="touch":
				exit_clock+=delta
				if exit_clock<0.3: return
				door_target=1;exit_phase="opening";return
			if exit_phase=="opening":
				if door.open_fraction<1: return
				hand.hide();sibylla.walk_to([Vector2(800,445)]);exit_phase="cross";return
			if not sibylla.path.is_empty(): return
			sibylla.face(0);exit_phase="outside"
		"close_study":
			if age<0.25: return
			door_target=0;hand.hide()
			if door.open_fraction>0: return
			sibylla.hide()
	completed_actions.append(current_action);current_action="";hand.hide()

func draw_shell(c: CanvasItem):
	Gallery.material(c,Rect2(-700,-1400,2600,3700),0,Vector2(270,270/D),Color("929c8b"))
	var floor_rect=Rect2(280,460,620,800)
	Gallery.material(c,floor_rect,1,Vector2(260,260),Color("ded6c3"))
	Gallery.ashlar(c,Rect2(280,460-166/D,620,166/D))
	Gallery.dressed(c,Rect2(280,460-166/D-20,620,20),Color("ded5b8"))
	for x in [280,884]: Gallery.dressed(c,Rect2(x,460,16,800),Color("b3b39a"))
	Gallery.box(c,280,444,620,16,"625d4c")
	if location=="study":
		preload("res://scripts/arrival_style.gd").rug(c,Rect2(380,700,330,370))
		preload("res://scripts/arrival_authored_art.gd").window(c,600,460,46)
	else:
		preload("res://scripts/arrival_authored_art.gd").window(c,400,460,38)
		Gallery.dressed(c,Rect2(280,1030,620,20),Color("b3b39a"))
