extends SceneTree
var g
var failures=0
var checks=0
var visual=false
const Catalog=preload("res://scripts/debug/story_catalog.gd")
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func setup(phase,region,point):
	Catalog.fixture(g,phase,region,{"first":"etiquette","method":"steps"});g.stage.sibylla.position=point;g.automatic=false;g.checkpoint_ready=false
func ticks(seconds):
	for i in range(ceili(seconds/0.04)):g.step(0.04)
func finish():
	for i in range(10000):
		if g.mode=="free" and g.props.pending=="":return
		g.step(0.04)
		if g.mode=="journal":g.journal.close()
		else:g.advance_dialogue()
	check(false,"pending action eventually completes")
func click(point):
	g.camera.force_update_scroll();await process_frame
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=g.stage.get_global_transform_with_canvas()*point;e.global_position=e.position
	root.push_input(e,true);await process_frame
	e=e.duplicate();e.pressed=false;root.push_input(e,true);await process_frame
func photo(name):
	if not visual:return
	g.hud.sync();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/props_"+name+".png")==OK,"render "+name)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	g=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(g);current_scene=g;await process_frame;g.set_process(false);g.checkpoint_ready=false;g.sound.muted=true
	setup("record","bedroom",Vector2(585,685));g.interact();ticks(4)
	check(g.mode=="journal","write the diary from the current window desk")
	g.journal.close();check(not g.facts.book_packed and g.stage.book_available(),"written book stays supported on the bedroom desk until collected")
	check(g.current_objective().contains("收起"),"objective explicitly asks to pick up the book before delivery")
	await photo("book_on_desk")
	g.stage.sibylla.position=Vector2(760,950)
	var book_point=g.stage.to_local(g.stage.journal_prop.to_global(Vector2(0,-9/g.stage.D)))
	await click(book_point)
	check(g.props.pending=="desk","actual viewport mouse click starts furniture approach")
	var contact=false
	for i in range(1000):
		if g.props.pending=="":break
		g.step(0.04);contact=contact or g.blocked(g.stage.sibylla.position,g.stage.sibylla)
	check(not contact and g.facts.get("book_packed",false) and not g.stage.book_available(),"one click approaches without collision and collects the book into the bag")
	check(g.Store.valid(g.snapshot()),"new inventory state is accepted by saved-game validation")
	var packed=g.facts.book_packed;g.interact_bedroom("desk");finish();check(g.facts.book_packed==packed,"repeat interaction cannot collect a second copy")
	setup("record","bedroom",Vector2(760,540))
	await click(g.stage.desk.position+Vector2(0,(-g.stage.desk.height+16)/g.stage.D));finish()
	check(g.facts.get("written",false) and g.mode=="free","clicking from the east side routes around the desk before sitting to write")
	setup("return_book","study_return",Vector2(800,900));g.facts.book_packed=true
	var old=g.stage.desk.position
	g.stage.desk.position+=Vector2(45,100)
	var point=g.stage.desk.position+Vector2(0,(-g.stage.desk.height+14)/g.stage.D)
	check(g.props.hit(point)=="return","clickable tabletop follows a moved study desk")
	check(g.props.hit(old+Vector2(0,(-g.stage.desk.height+14)/g.stage.D))!="return","old tabletop location stops accepting return clicks after the desk moves")
	check(g.props.contacts()["return"].position.x==g.stage.desk.position.x-g.stage.desk.width/2,"return contact is derived from the live furniture transform")
	await click(point);finish()
	check(g.facts.returned and g.phase=="home_prepare" and g.stage.book.visible,"mouse-only return puts the book on its supported desk and advances the task")
	await photo("book_returned")
	setup("sleep","bedroom",Vector2(505,900));g.interact("bed")
	check(g.work.kind=="unpack","first bedtime starts clearing the luggage")
	for i in range(500):
		g.step(0.04)
		if g.work.get("kind","")=="unpack" and g.work.elapsed>1.0:break
	await photo("unpacking")
	for i in range(500):
		g.step(0.04)
		if g.stage.resting:break
	check(g.facts.get("unpacked",false) and not g.stage.luggage.visible and not g.stage.clothes.visible,"clothes are stored and the luggage is removed before lying down")
	await photo("clear_bed");finish()
	check(g.phase=="dress" and not g.stage.luggage.visible,"bed stays clear after the morning scene reload")
	setup("help_child","child_room",Vector2(555,791));var child=g.stage.get_meta("student")
	for i in range(6):
		g.stage.animate_help(child,float(i)/5);await photo("dressing_"+str(i))
	check(g.stage.nightgown.kind=="bed_edge" and not child.sprite.visible and g.stage.nightgown.rotation==0,"the dressed child stays supported on the bed until Sibylla helps her down")
	g.stage.nightgown.hide();child.sprite.show()
	child.position=g.stage.MIRROR_SPOT;child.face(1);g.stage.sibylla.position=g.stage.COMB_SPOT
	for i in range(5):
		g.stage.animate_comb(child,float(i)/4);await photo("combing_"+str(i))
	check(g.stage.sibylla.sprite.visible and not is_instance_valid(g.stage.comb_pose),"comb action restores the normal actor after its final frame")
	setup("class_start","classroom",Vector2(830,850));g.student_seat.hide();child=g.stage.student;child.position=Vector2(740,850);child.sprite.show();g.face_pair(g.stage.sibylla,child)
	var poses=[]
	for person in [g.stage.sibylla,child]:
		var pose=preload("res://scripts/play/actor_action_pose.gd").new();person.add_child(pose);pose.setup(person,"curtsy");person.sprite.hide();poses.append(pose)
	for i in range(9):
		for pose in poses:pose.frame_at((i+0.1)/9)
		await photo("curtsy_"+str(i))
	check(poses[0].KEYS.size()==9 and poses[0].rotation==0 and poses[0].scale==Vector2.ONE,"nine curtsy poses redraw knees, skirt, hands and head without whole-body transforms")
	check(g.stage.sibylla.position==Vector2(830,850) and child.position==Vector2(740,850),"both actors retain their ground anchors throughout the courtesy action")
	setup("wake","corridor3",Vector2(450,625))
	var teacher=g.stage.sibylla
	var vertically_seen=[]
	for key in [KEY_W,KEY_S]:
		g.held=[key]
		var frame_columns={}
		for i in range(32):
			g.step(0.016)
			if teacher.moving:frame_columns[teacher.frame]=true
			if i in [5,16]:await photo("teacher_walk_%s_%s" % [key,i])
		vertically_seen.append(frame_columns.size())
		check(teacher.sprite.texture.resource_path.ends_with("walk_vertical_vest_v1.png"),"teacher uses her own gait atlas while moving vertically")
		g.held=[]
		g.step(0.016)
		check(not teacher.moving and teacher.frame==teacher.idle_frame(),"teacher returns to the standing pose on release")
	check(vertically_seen.min()>=3,"forward and backward travel sample distinct consecutive phases")
	g.held=[KEY_D]
	ticks(0.5)
	check(teacher.sprite.texture==teacher.animation_texture and teacher.gait_order()==[0,2,4,2],"teacher keeps her own side silhouettes and skips the mismatched inserts")
	g.held=[]
	g.sound.shutdown();g.effects.shutdown();g.knock.stop();g.knock.stream=null;g.queue_free();await process_frame;await process_frame;await create_timer(0.1).timeout
	print("PROPS AND GESTURES RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
