extends "res://tests/player_agency_test.gd"
var observed={}
var route_contacts={}
func _initialize():
	result_label="SPATIAL";super._initialize()
func advance_time(delta):
	s.step(delta)
	if s.region=="classroom" and s.mode=="message" and not s.performance.concealed():
		var who=s.story.lines[s.line_index].speaker
		if who=="奥布里":
			var actor=s.stage.haier if who=="海尔" else s.stage.aubrey
			if not actor.visible:observed[who+" speaks while absent"]=true
	if s.mode=="scene":
		var a=s.stage.sibylla;var b=s.stage.haier
		if a.visible and b.visible and a.sprite.visible and b.sprite.visible:
			var distance=((a.position-b.position)/Vector2(27,30)).length()
			if distance<0.98:route_contacts[s.stage.current_action if "current_action" in s.stage else "scene"]=distance
func photo(name):
	if name=="morning_end":
		check(observed.is_empty(),"all classroom speakers are present: "+str(observed))
		check(route_contacts.is_empty(),"authored standing actors do not share the same foot contact: "+str(route_contacts))
	await super.photo(name)
	if name=="morning_end":await extra_checks()
func setup(p,r,at):
	s.mode="free";s.phase=p;s.facts={"luggage":true,"haier_arrived":true,"clothes":true,"summoned":true,"book":true,"written":true,"returned":true,"prepared":true,"night_complete":true,"teacher":true,"child_ready":true};s.diary=["day1_195","day1_196","day1_197","day1_198","day1_199"];s.outfit="vest";s.set_region(r,at);s.free_control()
func extra_checks():
	setup("wake","corridor3",Vector2(180,650))
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	click.position=s.stage.get_global_transform_with_canvas()*Vector2(560,435)
	s._unhandled_input(click)
	check(s.mode=="free" and s.phase=="wake","a remote door click cannot start Isabelle's wake-up dialogue")
	s.place_player(Vector2(560,540));s.interact()
	check(s.mode=="message" and s.after_message=="child_response","the same scene starts from the door")
	setup("class_react","classroom",Vector2(706,650))
	s.finish_message("class_intervention")
	ticks(10)
	check(s.phase=="class_continue" and s.student_seat.visible and s.stage.student.position==s.stage.SEAT,"pupil reroutes around a stationary player on her original path to the chair")
	setup("morning_done","classroom",Vector2(820,535))
	ticks(0.1)
	check(s.nearest_target()=="exit_class","the finished lesson exposes the working classroom exit")
	setup("home_prepare","study_return",Vector2(530,740))
	check(s.return_room_button.visible,"the book return makes the room shortcut available")
	s.return_room_after_book();ticks(1.2)
	check(s.region=="bedroom" and s.phase=="prepare" and s.mode=="free","the shortcut arrives with preparation active and control restored")
	setup("meet","bedroom",Vector2(690,560));s.stage.haier.show();s.scene_result="visit_done";s.finish_scene()
	var met=s.Store.read_slot(s.autosave_slot)
	check(met!=null and not met.actors.haier.visible,"end-of-visit checkpoint records Haier already outside rather than restoring her ghost in the room")
	setup("class_continue","classroom",Vector2(580,780));s.save_game(s.autosave_slot,false);s.finish_message("lesson_end")
	var prior=JSON.parse_string(FileAccess.get_file_as_string(s.Store.ROOT+s.autosave_slot+".json.bak"))
	check(prior.phase=="class_continue","class transition saves once after movement, pose and task agree; backup retains the previous stable phase")
	setup("class_start","classroom",Vector2(820,530));s.stage.exit_active=true;s.stage.student.show();s.stage.student.position=Vector2(820,580)
	check(s.blocked(Vector2(820,530),s.stage.student),"open doorway never bypasses a stationary player's body")
	setup("help_child","corridor3",Vector2(175,735));s.interact()
	check(s.region=="corridor3","helping a child cannot enter a floor where the task cannot be saved")
	setup("class_react","classroom",Vector2(745,650));s.stage.student.position=Vector2(710,620);s.stage.student.walk_to([Vector2(800,620),Vector2(800,540)]);s.interact()
	check(s.mode=="free" and not s.stage.student.path.is_empty(),"responding near a moving pupil does not cancel her route mid-floor")
	setup("lead_child","corridor3",Vector2(820,540));s.stage.student.position=Vector2(700,650);s.interact();ticks(3.5)
	check(s.region=="bedroom","pupil-wait test actually enters the home room")
	if s.region=="bedroom":
		s.stage.sibylla.position=Vector2(760,540);s.interact();ticks(1.3);s.stage.sibylla.position=Vector2(760,480);advance_time(0.04)
		check(s.stage.student.position.distance_to(Vector2(700,650))<4,"pupil waits outside the room instead of teleporting to the player's exit")
	setup("class_react","classroom",Vector2(800,800));s.stage.student.position=Vector2(710,620);s.stage.student.walk_to([Vector2(800,620),Vector2(800,540)])
	check(s.save_game("slot2",false),"moving pupil's stable task can be saved")
	s.load_game("slot2")
	check(s.stage.student.position.distance_to(Vector2(710,620))<1 and not s.stage.student.path.is_empty(),"loading keeps the pupil's actual position and pending route")

	setup("class_start","classroom",Vector2(760,800));s.stage.student.position=Vector2(760,860)
	check(s.blocked(Vector2(785,860),s.stage.sibylla) and not s.blocked(Vector2(790,860),s.stage.sibylla),"adult and child have distinct, bounded side contact rather than one shared large circle")
	for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		s.stage.sibylla.position=s.stage.student.position-direction*80
		for i in range(45):s.move_actor(s.stage.sibylla,direction,0.04,true)
		var gap=s.stage.sibylla.position-s.stage.student.position
		check(not s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,s.stage.student.position,s.stage.student) and gap.dot(-direction)>25,"stationary pupil blocks player from direction "+str(direction))
	setup("class_react","classroom",Vector2(835,570));s.interact()
	for i in range(160):
		if s.mode=="message" and s.story.lines[s.line_index].speaker=="奥布里" and not s.performance.concealed():break
		advance_time(0.05);s.advance_dialogue()
	check(s.stage.aubrey.visible and not s.bodies_overlap(s.stage.aubrey.position,s.stage.aubrey,s.stage.sibylla.position,s.stage.sibylla),"Aubrey enters through the threshold without spawning on a nearby player")
	ticks(1.8)
	check(s.stage.aubrey.path.is_empty() and s.stage.sibylla.position.distance_to(Vector2(740,650))<5,"conversation forms a clear triangle and the child never blocks Aubrey at the door")
	check(not s.bodies_overlap(s.stage.aubrey.position,s.stage.aubrey,s.stage.sibylla.position,s.stage.sibylla),"Aubrey's entry route waits instead of pushing through the player")
	s.face_pair(s.stage.sibylla,s.stage.aubrey)
	check((s.stage.sibylla.facing==2 and s.stage.aubrey.facing==3) or (s.stage.sibylla.facing==3 and s.stage.aubrey.facing==2) or (s.stage.sibylla.facing==0 and s.stage.aubrey.facing==1) or (s.stage.sibylla.facing==1 and s.stage.aubrey.facing==0),"offset dialogue partners always face opposite directions")
	await spatial_photo("intervention_contacts")
	setup("class_continue","classroom",Vector2(580,780));s.say(s.Dialogues.data.blocks.lesson_end,"lesson_end")
	for i in range(160):
		if s.story.lines[s.line_index].speaker=="海尔":break
		advance_time(0.05);s.advance_dialogue()
	ticks(1.3);check(not s.stage.haier.visible and s.stage.doors[820].open_fraction==0,"Haier gives the lunch reminder from behind the closed door")
	await spatial_photo("haier_arrival")
	read_all();s.place_player(Vector2(820,535));ticks(2)
	check(not s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,s.stage.student.position,s.stage.student),"player arrival near the child-operated exit preserves separate foot contacts")
	s.stage.sibylla.position=Vector2(760,820);ticks(12)
	check(not s.stage.student.visible and not s.stage.haier.visible,"pupil and maid both finish their exit after the player yields")
	var old=s.snapshot();old.erase("actors");old.erase("waiting_student");old.erase("seated");old.erase("exit_active")
	check(s.Store.valid(old),"existing saves without the new actor fields remain compatible")
	check(s.Store.write("slot2",old),"legacy completed-class checkpoint remains writable")
	s.load_game("slot2");check(not s.stage.student.visible,"loading an older completed lesson does not bring the pupil back to class")
	var invalid=s.snapshot();invalid.actors.student.path=[[NAN,500]]
	check(not s.Store.valid(invalid),"invalid saved NPC routes are rejected")
	setup("lead_child","corridor3",Vector2(820,600));s.stage.student.position=Vector2(820,540);s.interact();ticks(3.5)
	s.stage.sibylla.position=Vector2(760,540);s.interact();ticks(1.3);s.stage.sibylla.position=Vector2(760,480);advance_time(0.04)
	check(not s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,s.stage.student.position,s.stage.student),"returning through a pupil-occupied threshold places the player beside her without overlap")
	var before=s.stage.sibylla.position;s.move_actor(s.stage.sibylla,Vector2.LEFT,0.1,true)
	check(s.stage.sibylla.position.distance_to(before)>1,"player can move after returning to an occupied threshold")
	setup("lead_child","corridor3",Vector2(820,600));s.stage.student.position=Vector2(760,650);s.interact();ticks(3.5)
	check(s.save_game("slot2",false) and s.load_game("slot2") and s.waiting_student.position.distance_to(Vector2(760,650))<1,"a pupil waiting outside survives saving and loading from inside the bedroom")
	s.stage.sibylla.position=Vector2(5000,5000);s.save_game("slot2",false);s.load_game("slot2")
	check(not s.blocked(s.stage.sibylla.position,s.stage.sibylla),"an obsolete out-of-room coordinate recovers to a safe standing position")
	for fixture in [["prepare","bedroom",Vector2(740,820)],["help_child","child_room",Vector2(760,850)],["return_book","study_return",Vector2(800,740)],["lead_child","corridor3",Vector2(820,650)],["return_book","corridor2",Vector2(800,650)],["class_try","classroom",Vector2(800,800)]]:
		setup(fixture[0],fixture[1],fixture[2]);check_targets_reachable()
	setup("class_react","classroom",Vector2(700,620));s.stage.student.position=Vector2(620,620);s.stage.student.walk_to([Vector2(710,620),Vector2(800,620),Vector2(800,540)])
	ticks(2);check(s.current_objective().contains("让出通道"),"a blocked pupil's task explicitly tells the player to yield rather than wait forever")
	s.stage.sibylla.position=Vector2(740,800);ticks(4)
	check(s.stage.student.path.is_empty() and s.current_objective()=="到门边回应伊莎贝尔","the objective naturally changes from yielding to responding after arrival")
func check_targets_reachable():
	var origin=s.stage.sibylla.position;var cell=12.0;var queue=[Vector2i.ZERO];var seen={Vector2i.ZERO:true};var found={};var cursor=0;var destinations=s.targets()
	while cursor<queue.size() and cursor<10000:
		var key=queue[cursor];cursor+=1;var point=origin+Vector2(key)*cell
		for target in destinations:
			if point.distance_to(destinations[target])<64:found[target]=true
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=key+offset
			if not seen.has(next) and not s.blocked(origin+Vector2(next)*cell,s.stage.sibylla):seen[next]=true;queue.append(next)
	check(found.size()==destinations.size(),"every interaction has a reachable standing position in "+s.region+": "+str(found.keys()))
func spatial_photo(name):
	if not visual:return
	var overlay=Node2D.new();s.stage.add_child(overlay);overlay.z_index=100
	overlay.draw.connect(func():
		for actor in s.scene_actors().values():
			if not actor.visible:continue
			var points=PackedVector2Array()
			for i in range(33):points.append(actor.position+Vector2(cos(i*TAU/32),sin(i*TAU/32))*actor.footprint_size/2)
			overlay.draw_polyline(points,Color(0.2,1,0.8,0.9),2)
	)
	s.fade.color.a=0;s.hud.sync();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/spatial_"+name+".png")==OK,"render ground contacts: "+name)
	overlay.queue_free();await process_frame
