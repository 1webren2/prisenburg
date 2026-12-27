extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const Gallery=preload("res://scripts/arrival_corridor_gallery.gd")
const Actor=preload("res://scripts/opening_gate_actor.gd")
const Portal=preload("res://scripts/arrival_authored_portal.gd")
const UpperGallery=preload("res://scripts/play/castle_gallery.gd")
const GalleryDoor=preload("res://scripts/play/gallery_door.gd")
var kind="corridor3"
var sibylla
var haier
var student
var aubrey
var doors={}
var footprints=[]
var bounds=Rect2(144,490,864,310)
var performed=[]
var completed_actions=[]
var queue=[]
var plants_watered=false
var watered=[false,false]
var exit_active=false
var haier_arriving=false
var collision_test: Callable
var desk
var shelf
var plants=[]
var lesson_book
var lesson_materials
var teacher_desk
var teacher_book
var teacher_open_book
var wax_surface
var note_pose
var lesson_chair
var pupil_stalled=0.0
var classroom_foley: AudioStreamPlayer2D
const Writing = preload("res://scripts/play/classroom_writing.gd")
const Chair = preload("res://scripts/play/classroom_chair.gd")
const SEAT = Vector2(620,742)
const PAPER_SOUND = preload("res://assets/audio/gate/cloth_1.ogg")
const CHAIR_SOUND = preload("res://assets/audio/gate/carriage_creak.ogg")
func actor(path,point,idle=""):
	var a=Actor.new();add_child(a);a.select_atlas(path,idle);a.position=point;a.speed=95;return a
func _ready():
	y_sort_enabled=true
	var depth:=float(D)
	if kind in ["corridor2","corridor3"]:
		UpperGallery.view.configure(self)
		depth=UpperGallery.view.GROUND.y.y
		global_position.y+=98
	var shell=Node2D.new();shell.z_index=-20;add_child(shell);shell.draw.connect(draw_shell.bind(shell))
	sibylla=actor("res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(820,550))
	haier=actor("res://assets/characters/haier/walk_child_v4.png",Vector2(750,600),"res://assets/characters/haier/standing_child_v3.png");haier.hide()
	student=actor("res://assets/characters/isabelle/walk_child_v4.png",Vector2(620,650),"res://assets/characters/isabelle/standing_child_v3.png");student.hide()
	aubrey=actor("res://assets/characters/aubrey/model_v3.png",Vector2(830,560));aubrey.hide()
	var xs=[300,560,820] if kind=="corridor3" else [800]
	if kind=="classroom":xs=[820]
	for x in xs:
		var door=Portal.new() if kind=="classroom" else GalleryDoor.new()
		door.width=80;door.HEIGHT=125;door.position=Vector2(x,460);add_child(door);doors[x]=door
		door.scale.y=D/depth
		var title="教室" if kind=="classroom" else ({300:"教室",560:"伊莎贝尔",820:"西比拉"}[x] if kind=="corridor3" else "书房")
		var sign=Label.new();sign.text=title;sign.position=Vector2(x-40,460-148/depth);sign.scale=Vector2(1,1/depth)
		if kind!="classroom":
			sign.size.x=80
			sign.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			sign.position.y=460-161/depth
		var font=FontVariation.new();font.base_font=load("res://assets/ui/fonts/NotoSansSC.ttf");font.variation_opentype={2003265652:400.0}
		sign.add_theme_font_override("font",font);sign.add_theme_font_size_override("font_size",13);sign.modulate=Color("dfcfaa");add_child(sign)
	if kind!="classroom":
		for x in [430,690]:
			var plant=preload("res://scripts/play/planter.gd").new();plant.position=Vector2(x,800);plant.scale=Vector2.ONE*0.75;add_child(plant);plants.append(plant)
			plant.scale.y*=D/depth
		add_stair_sign(shell,"上三楼" if kind=="corridor2" else "下二楼",148)
		if kind=="corridor2":add_stair_sign(shell,"下一楼",935)
	if kind=="classroom":
		build_classroom(shell)

func add_stair_sign(shell: Node2D,title: String,x: float):
		var stair_sign=Label.new()
		stair_sign.text=title
		var depth:=UpperGallery.view.GROUND.y.y
		stair_sign.position=Vector2(x,694-17/depth)
		stair_sign.scale=Vector2(1,1/depth)
		stair_sign.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSansSC.ttf"))
		stair_sign.add_theme_font_size_override("font_size",13)
		stair_sign.add_theme_color_override("font_color",Color("f7e9c7"))
		var plaque=StyleBoxFlat.new()
		plaque.bg_color=Color("39352c")
		plaque.border_color=Color("8d7955")
		plaque.set_border_width_all(1)
		plaque.content_margin_left=4
		plaque.content_margin_right=4
		stair_sign.add_theme_stylebox_override("normal",plaque)
		shell.add_child(stair_sign)
func build_classroom(shell: Node2D):
		bounds=Rect2(300,500,570,570)
		desk=preload("res://scripts/opening_arrival_piece_polished.gd").new();desk.kind="table";desk.width=170;desk.height=52;desk.position=Vector2(580,700);add_child(desk)
		footprints=[Rect2(490,640,180,65)]
		var props=preload("res://scripts/opening_room_details.gd")
		lesson_materials=props.put(desk,"books",Vector2(-35,-90))
		lesson_book=props.put(desk,"open_book",Vector2(27,-87));lesson_book.hide()
		var board=Writing.new();board.wall_board=true;board.position=Vector2(SEAT.x,446);shell.add_child(board)
		teacher_desk=preload("res://scripts/opening_arrival_piece_polished.gd").new()
		teacher_desk.kind="table";teacher_desk.width=100;teacher_desk.height=43
		teacher_desk.position=Vector2(467,542);add_child(teacher_desk)
		teacher_book=props.put(teacher_desk,"books",Vector2(-17,-74))
		teacher_open_book=props.put(teacher_desk,"open_book",Vector2(-22,-87));teacher_open_book.hide()
		wax_surface=Writing.new();wax_surface.position=Vector2(26,-77);wax_surface.scale=Vector2(0.68,0.68)
		teacher_desk.add_child(wax_surface);wax_surface.hide()
		lesson_chair=Chair.new();lesson_chair.position=SEAT;add_child(lesson_chair)
		classroom_foley=AudioStreamPlayer2D.new();classroom_foley.max_distance=520;add_child(classroom_foley)
		shelf=Sprite2D.new();shelf.texture=load("res://assets/environment/lpc/interior.png");shelf.region_enabled=true;shelf.region_rect=Rect2(32,192,32,64);shelf.centered=false;shelf.scale=Vector2(1.5,1.5/D);shelf.position=Vector2(350,500-96/D);add_child(shelf)
		footprints.append(Rect2(350,480,48,28))
		props.put(self,"lantern",Vector2(740,435))
func lecture_spot() -> Vector2:
	return Vector2(SEAT.x,574)
func writing_spot() -> Vector2:
	return teacher_desk.position+Vector2(-8,29)
func supply_spot() -> Vector2:
	return teacher_desk.position+Vector2(12,29)
func class_desk_spot() -> Vector2:
	return desk.position+Vector2(43,-89)
func pupil_to_door(stop: Vector2):
	student.walk_to([Vector2(710,SEAT.y),Vector2(800,700),stop])
func pupil_to_seat():
	pupil_stalled=0.0
	student.walk_to([Vector2(800,586),Vector2(706,586),Vector2(706,SEAT.y),SEAT])

func seat_approach(delta: float):
	if student.path.is_empty() or student.moving:
		pupil_stalled=0.0
		return
	pupil_stalled+=delta
	if pupil_stalled<0.55:return
	pupil_stalled=0.0
	if collision_test.call(SEAT,student):return
	var planner=preload("res://scripts/play/path_follower.gd").new()
	planner.bind_to(sibylla,student,bounds,collision_test,Callable())
	var path=planner.path_to(student.position,SEAT)
	if path.is_empty():return
	path.append(SEAT)
	var origin: Vector2=student.position
	for point in path:
		var samples=maxi(1,ceili(origin.distance_to(point)/3.0))
		for i in range(1,samples+1):
			if collision_test.call(origin.lerp(point,float(i)/samples),student):return
		origin=point
	student.walk_to(path)
func show_lesson_notes(plan: Dictionary,marks: int):
	teacher_book.hide()
	teacher_open_book.show()
	wax_surface.order = [0,1,2] if plan.first == "etiquette" else [1,0,2]
	wax_surface.by_row = plan.method == "steps"
	wax_surface.set_terms(marks)
	wax_surface.show()
func write_lesson_notes(active: bool):
	if not active:
		if is_instance_valid(note_pose):note_pose.hide()
		sibylla.sprite.show()
		return
	sibylla.face(1)
	if not is_instance_valid(note_pose):
		note_pose=preload("res://scripts/play/actor_action_pose.gd").new()
		sibylla.add_child(note_pose)
		note_pose.setup(sibylla,"write_notes")
	var contact: Vector2=to_local(wax_surface.global_position)-sibylla.position
	note_pose.reach=Vector2(32+contact.x,92+D*contact.y-10)
	note_pose.frame_at(fmod(wax_surface.terms*0.21,1.0))
	sibylla.sprite.hide()
	note_pose.show()
func lesson_sound(cue: String,at: Vector2,sound):
	if sound.muted or sound.levels.hooves<=0:return
	classroom_foley.position=at
	classroom_foley.stream=CHAIR_SOUND if cue=="chair" else PAPER_SOUND
	classroom_foley.pitch_scale=1.8 if cue=="stylus" else (1.4 if cue=="chair" else 1.05)
	classroom_foley.volume_linear=sound.levels.hooves*(0.10 if cue=="stylus" else 0.18)
	classroom_foley.play()
func enqueue(event):queue.append(event)
func set_plant_watered(i,value):
	watered[i]=value
	if i<plants.size():plants[i].watered=value;plants[i].queue_redraw()
func action_busy():return false
func advance(delta):
	for p in [sibylla,haier,student,aubrey]:
		if not collision_test.is_valid() or p.path.is_empty():p.advance_path(delta);continue
		var count=maxi(1,ceili(delta/0.03))
		for i in range(count):
			var original=p.position;var path=p.path.duplicate();p.advance_path(delta/count)
			if collision_test.call(p.position,p):
				p.position=original;p.path.assign(path);p.moving=false;p.frame=p.idle_frame();p.update_frame();break
	for door in doors.values():door.open_fraction=move_toward(door.open_fraction,1 if exit_active else 0,delta*0.8);door.queue_redraw()
func draw_shell(c):
	if kind in ["corridor2","corridor3"]:
		UpperGallery.draw(c,kind=="corridor3")
		return
	Gallery.material(c,Rect2(-700,-1400,2600,3700),0,Vector2(270,270/D),Color("929c8b"))
	var rect=Rect2(280,460,620,680)
	Gallery.material(c,rect,1,Vector2(260,260),Color("ded6c3"))
	Gallery.ashlar(c,Rect2(rect.position.x,460-166/D,rect.size.x,166/D))
	Gallery.box(c,rect.position.x,444,rect.size.x,16,"625d4c")
	Gallery.dressed(c,Rect2(rect.position.x,rect.end.y,rect.size.x,16),Color("b3b39a"))
	if kind=="classroom":
		preload("res://scripts/arrival_authored_art.gd").window(c,731,460,38)
		preload("res://scripts/arrival_style.gd").rug(c,Rect2(440,740,300,250))
